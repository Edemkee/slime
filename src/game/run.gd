class_name Run
extends RefCounted
## One run, start to splat. Pure logic on top of GooSim: the view only reads it,
## tests and the balance tool drive it without a scene.

const LOOT_SLOTS := 6      ## different kinds of loot per run, so every pick is a decision
const HOP_COOLDOWN := 5.0
const FALL_SPEED := 2.6
const SKY := -7.2

var sim: GooSim
var stats: Stats
var rng := RandomNumberGenerator.new()
var ents: Array[Ent] = []
var events: Array[Dictionary] = []   ## drained by the view every frame

var time := 0.0
var level := 1
var start_level := 1
var drops := 0.0
var score := 0.0
var over := false
var served := false          ## reached the end of the final level
var new_challenge_done := false
var challenge := {}
var recipes := false

var combo := 0
var combo_left := 0.0
var best_combo := 0
var saves_left := 0
var hop_ready := 0.0         ## seconds until the next hop
var burn := 0.0
var safe := 0.0              ## seconds of protection after a save
var powers := {}             ## powerup id -> seconds left
var power_len := {}
var loot := {}               ## loot id -> level
var evolved: Array[String] = []
var rerolls := 0
var cards: Array[Dictionary] = []    ## waiting for the player to choose
var chest_queue := 0
var chest_meter := 0.0
var chest_need := 10.0
var chests_opened := 0
var goal := {}
var goals_done := 0
var wind := 0.0
var aura_left := 0.0
var caught := {}

var _unlocked_powers: Array = []
var _drop_t := 0.6
var _air_t := 7.0
var _hazard_t := 5.0
var _power_t := 6.0
var _tongue_t := 5.0
var _aura_t := 12.0
var _tick := 0
var _card_tier := 0


func _init(st: Stats, seed_value: int, challenge_data := {}) -> void:
	stats = st
	challenge = challenge_data
	rng.seed = seed_value
	if challenge.has("mod"):
		stats.modify(challenge.mod)
	start_level = 1 + int(stats.val("head_start")) if challenge.is_empty() else 1
	level = start_level
	saves_left = int(stats.val("saves"))
	rerolls = int(stats.val("rerolls"))
	recipes = stats.val("recipes") > 0
	_unlocked_powers = Catalog.POWERUPS.slice(0, int(stats.val("pantry")))
	sim = GooSim.new(SimParams.new(), seed_value, rng.randf_range(-0.8, 0.8))
	_fill_params()
	for l in range(1, start_level):
		drops += 9.0 * _level_value(l) * stats.val("drop_value")
	for i in int(stats.val("buddies")):
		_add_buddy()
	if stats.val("start_chest") > 0 and stats.val("chest_rate") > 0:
		var c := _spawn("chest", 0.0)
		c.tier = int(stats.val("start_chest")) - 1


func depth() -> float:
	return start_level + time / level_seconds()


func level_seconds() -> float:
	return Catalog.LEVEL_SECONDS / stats.val("turbo")


func hop_cooldown() -> float:
	return HOP_COOLDOWN / stats.val("hop_rate")


func _level_value(d: float) -> float:
	return pow(1.11, d - 1.0)


## 0..1, how close the goo is to being uncontrollable. Drives colours and music.
func heat() -> float:
	return clampf((sim.p.wobble / maxf(sim.p.grip, 0.4)) / 4.0, 0.0, 1.0)


func _fill_params() -> void:
	var p := sim.p
	var d := depth()
	p.half_width = 3.0 * minf(stats.val("width"), 1.75)
	p.servo = 260.0 * stats.val("servo")
	p.gravity = 9.8 * stats.val("gravity")
	p.grip = 2.4 / (1.0 + 0.05 * (d - 1.0)) * stats.val("grip")
	p.wobble = Catalog.wobble_at(d) / stats.val("calm")
	p.wind = 0.0
	if burn > 0.0:
		p.grip *= lerpf(1.0, 0.4, 1.0 / stats.val("tough"))
		p.wobble *= lerpf(1.0, 1.5, 1.0 / stats.val("tough"))
	if powers.has("freeze"):
		p.wobble *= 0.2
		p.firmness = 0.004
	elif aura_left > 0.0:
		p.wobble *= 0.35
		p.firmness = 0.002
	else:
		p.firmness = 0.0
	# A firm slime needs its full area, or the slack skin crumples into spikes.
	p.fill = move_toward(p.fill, 0.97 if p.firmness > 0.0 else 0.65, 0.04)
	if safe > 0.0:
		p.wobble *= 0.3
	p.wall = 0.9 if powers.has("guard") or safe > 0.0 else 0.0
	if challenge.has("wind"):
		p.wind += challenge.wind * sin(time * 0.55) / sqrt(stats.val("calm"))
	p.wind += wind
	sim.size = minf(1.0 + 0.012 * (d - 1.0), 1.35) * stats.val("goo")


func _emit(type: String, data := {}) -> void:
	data.type = type
	events.append(data)


## One 120 Hz tick. `tilt` is the angle the player asks for.
func step(tilt: float, hop := false) -> void:
	if over or not cards.is_empty():
		return
	var dt := GooSim.DT
	_tick += 1
	time += dt
	hop_ready = maxf(0.0, hop_ready - dt)
	burn = maxf(0.0, burn - dt)
	safe = maxf(0.0, safe - dt)
	aura_left = maxf(0.0, aura_left - dt)
	if combo_left > 0.0:
		combo_left -= dt
		if combo_left <= 0.0:
			combo = 0
	for k: String in powers.keys():
		powers[k] -= dt
		if powers[k] <= 0.0:
			powers.erase(k)
			_emit("power_end", {"id": k})
	if hop and hop_ready <= 0.0 and stats.val("hop") > 0:
		hop_ready = hop_cooldown()
		sim.hop(11.0 * stats.val("hop_power"))
		_emit("hop")
	if _tick % 4 == 0:
		_fill_params()
	_step_goal(dt)
	_spawn_things(dt)
	_step_auto(dt)
	_step_ents(dt)
	sim.step(tilt)
	if sim.land_speed > 2.5:
		_emit("land", {"speed": sim.land_speed})
	var l := int(depth())
	if l > level:
		_level_up(l)
	if sim.lost:
		_fall()


func _level_up(l: int) -> void:
	level = l
	var bonus := 4.0 * _level_value(l) * stats.val("drop_value")
	drops += bonus
	score += 50.0 * l
	_emit("level", {"level": l, "bonus": bonus})
	if l == Catalog.FINAL_LEVEL + 1 and not served:
		served = true
		_emit("served")
	if not challenge.is_empty() and l >= challenge.goal and not new_challenge_done:
		new_challenge_done = true
		_emit("challenge_done")
	if (l - start_level) % 2 == 1:
		_start_goal()


func _fall() -> void:
	if saves_left > 0:
		saves_left -= 1
		safe = 3.0
		burn = 0.0
		sim.place(Vector2(0.0, sim.on_plate(0.0).y - 2.2))
		_emit("saved")
		return
	over = true
	_emit("over")


# --- spawning ---------------------------------------------------------------

func _spawn(kind: String, u: float) -> Ent:
	var e := Ent.new()
	e.kind = kind
	e.x = u * sim.p.half_width
	e.pos = Vector2(e.x * 0.95, SKY)
	ents.append(e)
	return e


func _add_buddy() -> void:
	var b := _spawn("buddy", rng.randf_range(-0.6, 0.6))
	b.r = 0.2
	b.life = INF


func _count(kind: String) -> int:
	var n := 0
	for e in ents:
		if e.kind == kind:
			n += 1
	return n


func spawn_drop(kind := "drop") -> Ent:
	var u := rng.randf_range(-0.9, 0.9)
	if rng.randf() < 0.35:   # richer near the rim, on purpose
		u = signf(u) * rng.randf_range(0.65, 0.93)
	var e := _spawn(kind, u)
	e.value = 1.0 + u * u
	if rng.randf() < 0.02 + stats.val("gold"):
		e.tier = 1
		e.value *= 8.0
	e.life = rng.randf_range(5.0, 6.5)
	return e


func _spawn_things(dt: float) -> void:
	var d := depth()
	_drop_t -= dt * stats.val("drop_rate") * (4.0 if powers.has("frenzy") else 1.0)
	if _drop_t <= 0.0:
		_drop_t += rng.randf_range(0.85, 1.35)
		spawn_drop()
	if stats.val("hop") > 0:
		_air_t -= dt
		if _air_t <= 0.0:
			_air_t = rng.randf_range(6.0, 9.0)
			var side := rng.randf_range(-1.8, 1.8)
			for i in 3:
				var e := _spawn("drop", 0.0)
				e.state = Ent.FLOAT
				e.pos = Vector2(side + (i - 1) * 0.55, -2.5 - (0.25 if i == 1 else 0.0))
				e.value = 3.0
				e.life = 6.0
	if not _unlocked_powers.is_empty():
		_power_t -= dt
		if _power_t <= 0.0:
			_power_t = rng.randf_range(13.0, 18.0)
			var e := _spawn("power", rng.randf_range(-0.8, 0.8))
			e.sub = _unlocked_powers[rng.randi() % _unlocked_powers.size()].id
			e.r = 0.3
			e.life = 7.0
	_hazard_t -= dt * stats.val("hazards")
	if _hazard_t <= 0.0:
		_hazard_t = rng.randf_range(0.8, 1.2) * maxf(2.6, 7.5 - 0.17 * d)
		_spawn_hazard()


func _spawn_hazard() -> void:
	var kind := ""
	if challenge.has("only_hazard"):
		kind = challenge.only_hazard
	else:
		var total := 0.0
		for k: String in Catalog.HAZARDS:
			if level >= Catalog.HAZARDS[k].from:
				total += Catalog.HAZARDS[k].weight
		if total <= 0.0:
			return
		var roll := rng.randf() * total
		for k: String in Catalog.HAZARDS:
			if level >= Catalog.HAZARDS[k].from:
				roll -= Catalog.HAZARDS[k].weight
				if roll <= 0.0:
					kind = k
					break
	spawn_hazard(kind)


func spawn_hazard(kind: String) -> Ent:
	if kind == "meatball" and _count("meatball") >= 2:
		return null
	var e := _spawn(kind, rng.randf_range(-0.85, 0.85))
	match kind:
		"chili":
			e.life = 6.5
		"bomb":
			e.fuse = 3.0
			e.life = 20.0
			e.r = 0.3
		"fly":
			e.x = (1.0 if rng.randf() < 0.5 else -1.0) * sim.p.half_width * 0.86
			e.pos = Vector2(signf(e.x) * 9.0, -5.0)
			e.life = 9.0
			e.r = 0.32
		"meatball":
			e.life = 11.0
			e.r = 0.36
			e.vx = 0.0
	_emit("warn", {"kind": kind})
	return e


# --- goals ------------------------------------------------------------------

func _start_goal(forced := "") -> void:
	if not goal.is_empty():
		return
	var pool: Array[String] = []
	for id: String in Catalog.GOALS:
		var g: Dictionary = Catalog.GOALS[id]
		if level >= g.from and (not g.has("hop") or stats.val("hop") > 0):
			pool.append(id)
	var id := forced if forced != "" else pool[rng.randi() % pool.size()]
	var g: Dictionary = Catalog.GOALS[id]
	goal = {"id": id, "name": g.name, "desc": g.desc, "need": g.need, "left": g.time, "time": g.time,
		"done": 0.0, "x": 0.0, "side": 0, "dir": 1.0}
	match id:
		"glow":
			goal.x = rng.randf_range(0.3, 0.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		"stars":
			for i in 7:
				var e := spawn_drop("star")
				e.pos.y -= i * 1.7
				e.life = 5.0
		"flies":
			for i in 4:
				var e := spawn_hazard("fly")
				e.pos += Vector2(signf(e.pos.x) * i * 2.5, -i * 0.8)
		"clean":
			for i in 5:
				var e := spawn_hazard("chili")
				e.pos.y -= i * 3.2
		"gust":
			goal.dir = 1.0 if rng.randf() < 0.5 else -1.0
	_emit("goal", {"id": id})


func _step_goal(dt: float) -> void:
	wind = 0.0
	if goal.is_empty():
		return
	goal.left -= dt
	var lx := sim.to_local(sim.centroid).x
	var hw := sim.p.half_width
	match goal.id:
		"glow":
			if absf(lx - goal.x * hw) < 0.85 and sim.contacts > 0:
				goal.done += dt
		"air":
			if sim.contacts == 0 and safe <= 0.0:
				goal.done += dt
		"tag":
			var side := int(signf(lx)) if absf(lx) > hw * 0.62 else 0
			if side != 0 and side != goal.side:
				goal.side = side
				goal.done += 1.0
				_emit("tick")
		"gust":
			goal.done += dt
			var k := sin(minf(goal.done / 1.2, 1.0) * PI * 0.5)
			wind = goal.dir * k * (1.8 + 0.16 * level) * signf(sin(goal.done * 1.35 + 0.3)) / stats.val("calm")
		"clean":
			goal.done += dt
	if goal.done >= goal.need:
		goals_done += 1
		var bonus := (6.0 + level) * _level_value(level) * stats.val("drop_value")
		drops += bonus
		score += 100.0 * level
		_emit("goal_done", {"bonus": bonus, "name": goal.name})
		goal = {}
		_clear_stars()
		if stats.val("chest_rate") > 0:
			_drop_chest(1)
	elif goal.left <= 0.0:
		_fail_goal()


func _fail_goal() -> void:
	_emit("goal_failed", {"name": goal.name})
	goal = {}
	_clear_stars()


func _clear_stars() -> void:
	for e in ents:
		if e.kind == "star":
			e.life = 0.0


# --- helpers that act on their own ------------------------------------------

func _step_auto(dt: float) -> void:
	var tongue := int(stats.val("tongue"))
	if tongue > 0:
		_tongue_t -= dt
		if _tongue_t <= 0.0:
			var all := "vacuum" in evolved
			var got := false
			var best: Ent = null
			for e in ents:
				if e.state != Ent.REST or e.kind == "buddy" or e.kind == "meatball":
					continue
				if all:
					e.state = Ent.PULLED
					got = true
				elif best == null or _worth(e) > _worth(best):
					best = e
			if best:
				best.state = Ent.PULLED
				got = true
				_emit("tongue", {"at": best.pos})
			elif got:
				_emit("tongue", {"at": sim.centroid})
			_tongue_t = 7.0 / (1.0 + 0.35 * minf(tongue, 6)) if got else 0.3
	var aura := int(stats.val("aura"))
	if aura > 0:
		_aura_t -= dt
		if _aura_t <= 0.0:
			_aura_t = 12.0
			aura_left = 2.0 + 0.8 * aura
			_emit("aura")


func _worth(e: Ent) -> float:
	match e.kind:
		"chest": return 1000.0
		"power": return 500.0
		"star": return 300.0
		"bomb": return 200.0
		"fly": return 40.0
		"chili": return 3.0
	return e.value


# --- entities ---------------------------------------------------------------

func _step_ents(dt: float) -> void:
	var hw := sim.p.half_width
	var torque := 0.0
	var check := _tick % 4 == 0
	var pull := (0.30 * stats.val("magnet") + 0.12) if not powers.has("magnet") else 8.0
	var gx := sim.to_local(sim.centroid).x
	var goo_reach := sim.p.radius * sim.size * 1.35
	for e in ents:
		e.age += dt
		match e.state:
			Ent.FALL:
				_fall_ent(e, dt)
			Ent.REST:
				e.life -= dt
				if absf(e.x) > hw + 0.05:
					e.state = Ent.FALL
					e.vx = signf(e.x) * 1.5
					e.fuse = 0.0 if e.kind == "bomb" else e.fuse
					e.x = 99.0
					continue
				e.pos = sim.on_plate(e.x, e.r * 0.9)
				if e.life <= 0.0:
					e.state = Ent.GONE
					if e.kind == "fly":
						_emit("fly_away", {"at": e.pos})
				match e.kind:
					"fly":
						torque += e.x * 5.0 / stats.val("tough")
					"meatball":
						e.vx += (sim.p.gravity * sin(sim.theta + 2.0 * sim.p.crown * e.x / (hw * hw)) * 0.75 - 0.35 * e.vx) * dt
						e.x += e.vx * dt
						torque += e.x * 4.0
						var gap := gx - e.x
						if absf(gap) < goo_reach + e.r and sim.contacts > 0 and not powers.has("star"):
							var press := (1.0 - absf(gap) / (goo_reach + e.r))
							sim.push += signf(gap) * press * 26.0 / stats.val("tough")
							e.vx -= signf(gap) * press * 14.0 * dt
					"bomb":
						e.fuse -= dt
						if e.fuse <= 0.0:
							_explode(e, gx)
					"buddy":
						_step_buddy(e, dt)
			Ent.FLOAT:
				e.life -= dt
				if e.life <= 0.0:
					e.state = Ent.GONE
			Ent.PULLED:
				e.speed += 40.0 * dt
				e.pos = e.pos.move_toward(sim.centroid, (4.0 + e.speed) * dt)
		if check and e.kind != "buddy" and e.state != Ent.GONE:
			_check_touch(e, pull)
	sim.ext_torque = clampf(torque, -60.0, 60.0)
	for i in range(ents.size() - 1, -1, -1):
		if ents[i].state == Ent.GONE:
			ents.remove_at(i)


func _fall_ent(e: Ent, dt: float) -> void:
	if e.kind == "fly" and e.x < 90.0:
		var to := sim.on_plate(e.x, e.r)
		e.pos = e.pos.move_toward(to, 5.0 * dt)
		if e.pos.distance_to(to) < 0.05:
			e.state = Ent.REST
			_emit("landed", {"kind": e.kind, "at": e.pos})
		return
	if e.x > 90.0:   # slid off the rim
		e.speed += 9.8 * dt
		e.pos += Vector2(e.vx, e.speed) * dt
	else:
		e.pos.y += FALL_SPEED * (1.5 if e.kind in ["bomb", "meatball"] else 1.0) * dt
		var q := sim.to_local(e.pos)
		if absf(q.x) <= sim.p.half_width and q.y > sim.surf(q.x) - e.r * 0.9 and q.y < sim.surf(q.x) + 1.0:
			e.x = q.x
			e.state = Ent.REST
			_emit("landed", {"kind": e.kind, "at": e.pos})
	if e.pos.y > 5.0:
		if e.kind == "buddy":
			e.pos = Vector2(rng.randf_range(-1.5, 1.5), SKY)
			e.x = e.pos.x
			e.speed = 0.0
		else:
			if e.kind == "meatball":
				_gain(6.0, e.pos)
			e.state = Ent.GONE


func _step_buddy(b: Ent, dt: float) -> void:
	if b.target == null or b.target.state != Ent.REST:
		b.target = null
		var best := INF
		for e in ents:
			if e.kind in ["drop", "star"] and e.state == Ent.REST:
				var claimed := false
				for o in ents:
					if o.kind == "buddy" and o != b and o.target == e:
						claimed = true
				if not claimed and absf(e.x - b.x) < best:
					best = absf(e.x - b.x)
					b.target = e
	var speed := 1.1 * stats.val("buddy_speed")
	if b.target:
		b.vx = signf(b.target.x - b.x) * speed
		if absf(b.target.x - b.x) < 0.2:
			_collect(b.target)
			b.target = null
	else:
		b.vx = move_toward(b.vx, 0.0, 3.0 * dt)
	b.x = clampf(b.x + b.vx * dt, -sim.p.half_width * 0.95, sim.p.half_width * 0.95)


func _explode(e: Ent, gx: float) -> void:
	e.state = Ent.GONE
	var gap := gx - e.x
	var k := clampf(1.0 - absf(gap) / 3.2, 0.0, 1.0)
	if k > 0.0 and not powers.has("star"):
		var kick := (2.0 + 3.5 * k) / stats.val("tough")
		sim.push += signf(gap if gap != 0.0 else 1.0) * kick / GooSim.DT
		sim.hop(3.0)
	_emit("boom", {"at": e.pos})


func _check_touch(e: Ent, pull: float) -> void:
	var good := e.kind in ["drop", "star", "power", "chest"]
	var reach := e.r + 0.06
	var far := sim.p.radius * sim.size * 2.2 + reach + (pull if good else 0.0)
	if absf(e.pos.x - sim.centroid.x) > far or absf(e.pos.y - sim.centroid.y) > far:
		return
	var dist := INF
	for q in sim.pos:
		dist = minf(dist, q.distance_squared_to(e.pos))
	dist = sqrt(dist)
	var inside := dist < 1.2 and Geometry2D.is_point_in_polygon(e.pos, sim.pos)
	if inside or dist < reach:
		_touch(e)
	elif good and e.state != Ent.PULLED and e.age > 0.2 and dist < reach + pull:
		e.state = Ent.PULLED


func _touch(e: Ent) -> void:
	match e.kind:
		"drop", "star", "power", "chest":
			_collect(e)
		"chili":
			e.state = Ent.GONE
			if powers.has("star") or safe > 0.0:
				_gain(3.0, e.pos)
				return
			burn = 3.0
			_emit("burn", {"at": e.pos})
			if goal.get("id", "") == "clean":
				_fail_goal()
		"fly":
			e.state = Ent.GONE
			_gain(5.0, e.pos)
			_emit("squash", {"at": e.pos})
			if goal.get("id", "") == "flies":
				goal.done += 1.0
		"bomb":
			if powers.has("star") or e.state == Ent.PULLED:
				e.state = Ent.GONE
				_gain(8.0, e.pos)


func _gain(value: float, at: Vector2, gold := false) -> void:
	var v := value * _level_value(depth()) * stats.val("drop_value") * combo_mult()
	if powers.has("star"):
		v *= 3.0
	drops += v
	score += v * 10.0 if v < 100.0 else 1000.0 + (v - 100.0)
	_emit("gain", {"value": v, "at": at, "gold": gold})


func combo_cap() -> float:
	return 2.0 + stats.val("combo_cap")


func combo_mult() -> float:
	return minf(1.0 + combo * 0.1, combo_cap())


func _collect(e: Ent) -> void:
	if e.state == Ent.GONE:
		return
	e.state = Ent.GONE
	caught[e.kind] = caught.get(e.kind, 0) + 1
	match e.kind:
		"drop", "star":
			combo += 1
			best_combo = maxi(best_combo, combo)
			combo_left = 3.5
			_gain(e.value, e.pos, e.tier == 1)
			if e.kind == "star" and goal.get("id", "") == "stars":
				goal.done += 1.0
			chest_meter += stats.val("chest_rate")
			if chest_meter >= chest_need and stats.val("chest_rate") > 0:
				chest_meter -= chest_need
				chest_need += 18.0
				_drop_chest(0)
		"power":
			var d := Catalog.find(Catalog.POWERUPS, e.sub)
			powers[e.sub] = d.dur * stats.val("power_dur")
			power_len[e.sub] = powers[e.sub]
			_emit("power", {"id": e.sub, "at": e.pos})
		"chest":
			chests_opened += 1
			_card_tier = e.tier
			_emit("chest", {"tier": e.tier, "at": e.pos})
			deal_cards()


func _drop_chest(tier: int) -> void:
	if rng.randf() < 0.05 + 0.12 * stats.val("luck"):
		tier = mini(tier + 1, 2)
	var c := _spawn("chest", rng.randf_range(-0.75, 0.75))
	c.tier = tier
	c.r = 0.42
	c.life = 14.0
	_emit("chest_drop", {"tier": tier})


# --- loot -------------------------------------------------------------------

func _roll_rarity(lowest: int) -> int:
	var luck := stats.val("luck") + _card_tier * 0.6
	var w := [60.0, 26.0 * (1.0 + luck), 9.0 * (1.0 + 1.6 * luck), 2.5 * (1.0 + 2.2 * luck)]
	var total := 0.0
	for i in range(lowest, 4):
		total += w[i]
	var roll := rng.randf() * total
	for i in range(lowest, 4):
		roll -= w[i]
		if roll <= 0.0:
			return i
	return 3


func deal_cards() -> void:
	cards.clear()
	if recipes:
		for ev: Dictionary in Catalog.EVOLUTIONS:
			var src := Catalog.find(Catalog.LOOT, ev.from)
			if not ev.id in evolved and loot.get(ev.from, 0) >= src.max and loot.get(ev.with, 0) > 0:
				cards.append({"id": ev.id, "evo": true, "rarity": 3, "name": ev.name, "desc": ev.desc, "level": 1, "fx": ev.fx, "mult": 1.0})
				break
	var pool: Array = []
	for l: Dictionary in Catalog.LOOT:
		if loot.size() >= LOOT_SLOTS and not loot.has(l.id):
			continue
		if loot.get(l.id, 0) < l.max and not (l.has("hop") and stats.val("hop") <= 0):
			pool.append(l)
	var want := 3 + int(stats.val("choices"))
	while cards.size() < want and not pool.is_empty():
		var i := rng.randi() % pool.size()
		var l: Dictionary = pool[i]
		pool.remove_at(i)
		var rarity := _roll_rarity(l.get("rare", 0))
		var mult: float = 1.0 if l.has("flat") else Catalog.RARITIES[rarity].mult
		cards.append({"id": l.id, "evo": false, "rarity": rarity, "name": l.name, "level": loot.get(l.id, 0) + 1,
			"desc": Catalog.describe(l, mult), "fx": l.fx, "mult": mult})
	if cards.is_empty():   # everything maxed: a chest full of drops
		_gain(60.0, sim.centroid, true)


func reroll() -> bool:
	if rerolls <= 0 or cards.is_empty():
		return false
	rerolls -= 1
	deal_cards()
	return true


func choose(i: int) -> void:
	var c := cards[i]
	cards.clear()
	var before := int(stats.val("buddies"))
	stats.add("loot", c.fx, c.mult)
	if c.evo:
		evolved.append(c.id)
	else:
		loot[c.id] = c.level
	for k in int(stats.val("buddies")) - before:
		_add_buddy()
	if c.fx.has("saves"):
		saves_left += int(c.fx.saves)
	# Some extra drops, better chests give more.
	_gain(4.0 * (1 + _card_tier * 2), sim.centroid)
	safe = maxf(safe, 0.6)
	_emit("chosen", {"id": c.id})
