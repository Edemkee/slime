extends GutTest
## The real scene, driven like a player would.

var main: Main


func before_each() -> void:
	main = (load("res://src/main.tscn") as PackedScene).instantiate()
	main.profile.save_path = "user://test_game.json"
	add_child_autofree(main)
	await wait_process_frames(3)


func after_each() -> void:
	for f in ["user://test_game.json", "user://test_game.json.bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _frames(n: int) -> void:
	for i in n:
		main._process(1.0 / 60.0)


func test_first_play_goes_straight_into_a_run() -> void:
	assert_eq(main.state, Main.TITLE)
	main.menu.start.emit()
	assert_eq(main.state, Main.RUN)
	assert_true(main.hud.visible)


func test_run_to_kitchen_to_run() -> void:
	main.menu.start.emit()
	main.autopilot = func(_r: Run) -> float: return 0.6
	main.run.drops = 77.0
	_frames(60 * 12)
	assert_eq(main.state, Main.KITCHEN)
	assert_true(main.profile.drops >= 77)
	assert_eq(main.profile.runs, 1)
	main.kitchen.play.emit()
	assert_eq(main.state, Main.RUN)


func test_chest_opens_cards_and_play_goes_on() -> void:
	main.menu.start.emit()
	var pilot := Pilot.new(0.05, 0.0)
	main.autopilot = func(r: Run) -> float: return pilot.tilt(r.sim)
	_frames(20)
	var e := main.run._spawn("chest", 0.0)
	e.state = Ent.FLOAT
	e.pos = main.run.sim.centroid
	_frames(5)
	assert_eq(main.state, Main.CARDS)
	# Escape and losing focus must not open the menu, or giving up would leave the cards on the shop.
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	main._unhandled_input(esc)
	main._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(main.paused)
	main._on_card(0)
	assert_false(main.cards.visible)
	assert_eq(main.state, Main.RUN)
	assert_eq(main.run.loot.size(), 1)


func test_pause_stops_time_and_give_up_keeps_drops() -> void:
	main.menu.start.emit()
	main.autopilot = func(_r: Run) -> float: return 0.0
	_frames(30)
	main._pause(true)
	var t := main.run.time
	_frames(60)
	assert_eq(main.run.time, t)
	main.run.drops = 40.0
	main.menu.give_up.emit()
	assert_eq(main.state, Main.KITCHEN)
	assert_eq(main.profile.drops, 40)


func test_every_kitchen_tab_opens() -> void:
	main.profile.best_level = 30
	main.profile.climb_level = 20
	main.profile.ascensions = 1
	main.to_kitchen({})
	for i in 4:
		main.kitchen.tab = i
		main.kitchen.refresh()
		assert_gt(main.kitchen._body.get_child_count(), 0)


func test_every_event_can_be_shown() -> void:
	main.menu.start.emit()
	for e: Dictionary in [{"type": "burn", "at": Vector2.ZERO}, {"type": "boom", "at": Vector2.ZERO}, {"type": "squash", "at": Vector2.ZERO}, {"type": "power", "id": "star", "at": Vector2.ZERO},
			{"type": "aura"}, {"type": "tongue", "at": Vector2.ZERO}, {"type": "chest_drop", "tier": 1}, {"type": "goal", "id": "glow"}, {"type": "tick"}, {"type": "goal_done", "bonus": 5.0, "name": "x"},
			{"type": "goal_failed", "name": "x"}, {"type": "level", "level": 6, "bonus": 1.0}, {"type": "served"}, {"type": "saved"}, {"type": "land", "speed": 5.0}, {"type": "hop"}, {"type": "gain", "value": 3.0, "at": Vector2.ZERO, "gold": true}]:
		main.run.events.append(e)
	main._play_events()
	assert_eq(main.world.zone, 1, "level 6 changes the kitchen")
