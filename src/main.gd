class_name Main
extends Node2D
## Ties everything together: title -> run -> chest cards -> kitchen -> run.

enum { TITLE, RUN, CARDS, DYING, KITCHEN }
const REACH := 560.0       ## mouse distance from the middle for full tilt, in pixels

var profile := Profile.new()
var state := TITLE
var run: Run
var world: World
var hud: Hud
var cards: Cards
var kitchen: Kitchen
var menu: Menu
var sound: Sound
var paused := false
var _acc := 0.0
var _ramp := 1.0           ## time eases back in after a chest
var _dying := 0.0
var _hop := false
var _keys := 0.0
var _use_keys := false
var _splat := false
var _card_tier := 0
var autopilot: Callable    ## used by the capture tool to play by itself


func _ready() -> void:
	RenderingServer.set_default_clear_color(Look.DARK)
	profile.load_file()
	world = World.new()
	add_child(world)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	hud.visible = false
	ui.add_child(hud)
	kitchen = Kitchen.new()
	kitchen.visible = false
	ui.add_child(kitchen)
	cards = Cards.new()
	ui.add_child(cards)
	menu = Menu.new()
	ui.add_child(menu)
	sound = Sound.new()
	add_child(sound)
	Ui.click = func() -> void: sound.play("click")
	kitchen.play.connect(start_run)
	kitchen.play_challenge.connect(func(c: Dictionary) -> void: start_run(c))
	kitchen.bought.connect(func(kind: String) -> void: sound.play("perk" if kind == "perk" else "buy", randf_range(0.95, 1.1)))
	kitchen.denied.connect(func() -> void: sound.play("deny"))
	kitchen.ascended.connect(_on_ascended)
	kitchen.settings_wanted.connect(func() -> void: _pause(true))
	kitchen.hat_chosen.connect(func() -> void: world.hat = profile.hat)
	cards.picked.connect(_on_card)
	cards.rerolled.connect(func() -> void:
		if run.reroll():
			sound.play("card", 1.3)
			cards.open(run, _card_tier, true))
	menu.start.connect(_leave_title)
	menu.resume.connect(func() -> void: _pause(false))
	menu.give_up.connect(func() -> void:
		_pause(false)
		run.over = true
		_end_run())
	menu.changed.connect(_apply_settings)
	menu.wiped.connect(func() -> void:
		var keep := profile.settings
		profile = Profile.new()
		profile.settings = keep
		profile.save()
		_pause(false)
		to_title())
	_apply_settings()
	await get_tree().process_frame
	to_title()


func _apply_settings() -> void:
	sound.sfx_volume = profile.settings.sfx
	sound.music_volume = profile.settings.music
	world.fx.shake_on = profile.settings.shake
	world.hat = profile.hat
	if DisplayServer.get_name() != "headless":
		var full: bool = profile.settings.fullscreen
		var mode := DisplayServer.window_get_mode()
		if full != (mode == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)


func to_title() -> void:
	state = TITLE
	run = null
	hud.visible = false
	kitchen.visible = false
	world.set_zone(Catalog.zone_index(maxi(1, profile.best_level)), true)
	menu.title(profile)
	sound.intensity(false, 0.0)


func _leave_title() -> void:
	menu.close()
	if profile.runs == 0:
		start_run()
	else:
		to_kitchen({})


func to_kitchen(news: Dictionary) -> void:
	state = KITCHEN
	hud.visible = false
	kitchen.open(profile, news)
	sound.intensity(false, 0.0)


func start_run(challenge := {}, seed_value := 0) -> void:
	if seed_value == 0:
		seed_value = randi()
	run = Run.new(profile.make_stats(), seed_value, challenge)
	state = RUN
	kitchen.visible = false
	hud.visible = true
	hud.start(run)
	world.hat = profile.hat
	world.start(run)
	_acc = 0.0
	_ramp = 1.0
	_hop = false
	_splat = false
	hud.hint("Move the mouse to tilt the plate. Eat the green drops!" if profile.runs == 0 else
		("Click to hop!" if profile.level_of("hop") > 0 and profile.runs < 12 else ""))
	if not challenge.is_empty():
		hud.banner(challenge.name, challenge.desc, Look.GOLD)
	sound.play("start")


func _pause(on: bool) -> void:
	paused = on
	if on:
		menu.pause(profile, state == RUN)
	else:
		menu.close()
		profile.save()


func _exit_tree() -> void:
	Ui.click = Callable()
	Look.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == RUN and not paused and not autopilot.is_valid():
		_pause(true)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		profile.save()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_use_keys = false
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and state == RUN and not paused:
		_hop = true
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if paused:
				_pause(false)
			elif state == RUN or state == KITCHEN:
				_pause(true)
		elif e.keycode in [KEY_SPACE, KEY_UP, KEY_W] and state == RUN and not paused:
			_hop = true
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A and state == RUN:
		_hop = true


## The tilt the player asks for: mouse left or right of the plate's middle, or keys, or the stick.
func _tilt(dt: float) -> float:
	if autopilot.is_valid():
		return autopilot.call(run)
	var axis := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(axis) > 0.12:
		return axis * run.sim.p.theta_max
	var key := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	if key != 0.0:
		_use_keys = true
	if _use_keys:
		_keys = move_toward(_keys, key * 0.75, dt * 5.0)
		return _keys * run.sim.p.theta_max
	var x := (get_viewport().get_mouse_position().x - world.pivot().x) / REACH
	return clampf(x, -1.0, 1.0) * run.sim.p.theta_max


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if paused:
		return
	match state:
		TITLE, KITCHEN:
			world.show_idle(dt)
		CARDS:
			world.show_run(1.0, 0.0)
		RUN:
			_step_run(dt)
		DYING:
			_step_dying(dt)


func _step_run(dt: float) -> void:
	_ramp = move_toward(_ramp, 1.0, dt * 1.1)
	var speed := (0.6 if run.powers.has("slow") else 1.0) * _ramp
	_acc += dt * speed
	var tilt := _tilt(dt)
	var n := 0
	while _acc >= GooSim.DT and n < 12 and state == RUN:
		_acc -= GooSim.DT
		n += 1
		world.remember()
		run.step(tilt, _hop)
		_hop = false
		if not run.cards.is_empty() or run.over:
			break
	if n >= 12:
		_acc = 0.0
	world.show_run(clampf(_acc / GooSim.DT, 0.0, 1.0), dt * speed)
	_play_events()
	sound.intensity(true, run.heat())
	if run.time > 7.0 and profile.runs == 0:
		hud.hint("")
	elif run.time > 5.0:
		hud.hint("")
	if run.over:
		state = DYING
		_dying = 0.0
		hud.hint("")
	elif not run.cards.is_empty():
		state = CARDS
		hud.visible = false
		cards.open(run, _card_tier)


func _on_card(i: int) -> void:
	if state != CARDS or run.cards.is_empty():
		return
	run.choose(i)
	cards.close()
	hud.visible = true
	sound.play("card")
	state = RUN
	_ramp = 0.12
	_hop = false


## The slime misses the plate: slow motion, then it hits the counter.
func _step_dying(dt: float) -> void:
	_dying += dt
	run.sim.floor_y = World.FLOOR
	_acc += dt * (0.45 if _dying < 0.35 else 1.0)
	while _acc >= GooSim.DT:
		_acc -= GooSim.DT
		world.remember()
		run.sim.step(0.0)
	world.show_run(clampf(_acc / GooSim.DT, 0.0, 1.0), dt)
	world.goo.fear = 1.0
	if not _splat and run.sim.centroid.y > World.FLOOR - 0.75:
		_splat = true
		world.goo.dead = true
		world.fx.burst(world.goo.center, Look.GREEN, 40, 700.0, 15.0)
		world.fx.kick(16.0)
		sound.play("splat")
	if _dying > 1.5:
		_end_run()


func _end_run() -> void:
	var news := profile.finish(run)
	if not run.challenge.is_empty() and not run.new_challenge_done:
		news.failed_challenge = true
	profile.save()
	if news.best_level or news.has("challenge"):
		sound.play("fanfare")
	to_kitchen(news)


func _on_ascended(jelly: int) -> void:
	sound.play("ascend")
	world.fx.confetti(Vector2(0, -200), 120)
	kitchen.news = {}
	hud.banner("+%d jelly" % jelly)


func _play_events() -> void:
	for e in run.events:
		var at: Vector2 = world.px(e.at) if e.has("at") else world.goo.center
		match e.type:
			"gain":
				var gold: bool = e.gold
				world.goo.smile()
				world.fx.text(at, "+" + Look.num(maxf(1.0, e.value)), Look.GOLD if gold else Look.GREEN.lightened(0.3), 44 if gold else 30)
				world.fx.burst(at, Look.GOLD if gold else Look.GREEN, 20 if gold else 7, 330.0, 8.0)
				sound.play("gold" if gold else "drop", 1.0 if gold else minf(0.85 + run.combo * 0.035, 2.0), 0.8)
			"hop":
				sound.play("hop")
				world.fx.burst(at + Vector2(0, 40), Color.WHITE, 10, 300.0, 7.0)
			"land":
				sound.play("land", randf_range(0.9, 1.1), clampf(e.speed / 9.0, 0.2, 1.0))
				world.fx.burst(at + Vector2(0, 30), Look.GREEN, int(e.speed * 1.5), 90.0 + e.speed * 30.0, 7.0)
			"landed":
				if e.kind in ["bomb", "meatball", "chest"]:
					world.fx.kick(5.0)
					sound.play("thud")
			"burn":
				sound.play("burn")
				world.fx.burst(at, Look.RED, 26, 480.0, 11.0)
				world.fx.text(at, "Hot!", Look.RED, 44)
				world.fx.kick(7.0)
			"boom":
				sound.play("boom")
				world.fx.burst(at, Color("ffb347"), 46, 850.0, 15.0)
				world.fx.ring(at, Color("fff0b0"), 260.0, 0.5, 26.0)
				world.fx.kick(20.0)
			"squash":
				sound.play("squash")
				world.fx.burst(at, Color("6b5a8c"), 14)
			"power":
				sound.play("power")
				world.fx.ring(at, Look.BLUE, 200.0)
				var d := Catalog.find(Catalog.POWERUPS, e.id)
				hud.banner(d.name, d.desc, Look.ICE)
			"aura":
				sound.play("freeze", 1.1, 0.6)
				world.fx.ring(world.goo.center, Look.ICE, 170.0)
			"tongue":
				world.tongue(e.at)
				sound.play("tongue")
			"chest_drop":
				sound.play("chest_drop")
			"chest":
				_card_tier = e.tier
				sound.play("chest")
			"goal":
				sound.play("goal")
			"tick":
				sound.play("drop", 1.6)
			"goal_done":
				sound.play("goal_done")
				world.fx.confetti(Vector2(0, -330), 40)
				hud.banner("Nice!", "+%s drops and a chest" % Look.num(e.bonus), Look.GOLD)
			"goal_failed":
				sound.play("goal_failed", 1.0, 0.7)
			"level":
				sound.play("level")
				var z := Catalog.zone_index(e.level)
				world.fx.text(Vector2(0, -260), "Level %d" % e.level, Color.WHITE, 60, 1.2)
				if z != world.zone:
					world.set_zone(z)
					hud.banner(Catalog.ZONES[z].name, "Level %d" % e.level, Look.GOLD)
			"challenge_done":
				hud.banner("Challenge done!", run.challenge.prize_text, Look.GOLD)
				sound.play("fanfare")
				world.fx.confetti(Vector2(0, -300), 100)
			"served":
				hud.banner("Banquet served!", "You did it. Everything after this is dessert.", Look.GOLD)
				sound.play("fanfare")
				world.fx.confetti(Vector2(0, -300), 160)
			"saved":
				sound.play("saved")
				world.fx.ring(at, Look.ICE, 260.0, 0.6, 22.0)
				hud.banner("Saved!", "%d left" % run.saves_left, Look.ICE)
			"fly_away":
				pass
	run.events.clear()
