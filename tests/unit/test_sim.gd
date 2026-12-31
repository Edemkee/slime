extends GutTest
## The physics: no safe spot, no jitter, no surprises.


func _run_sim(tilt: Callable, seed_value: int, limit := 30.0, p: SimParams = null) -> GooSim:
	var s := GooSim.new(p if p else SimParams.new(), seed_value)
	while not s.lost and s.t < limit:
		s.step(tilt.call(s))
	return s


func test_level_plate_is_never_safe() -> void:
	for k in range(1, 6):
		var s := _run_sim(func(_s: GooSim) -> float: return 0.0, k)
		assert_true(s.lost, "a level plate must lose the goo, seed %d" % k)
		assert_lt(s.t, 20.0)


func test_same_seed_same_result() -> void:
	var a := GooSim.new(SimParams.new(), 9)
	var b := GooSim.new(SimParams.new(), 9)
	for i in 3000:
		var tilt := sin(i * 0.01) * 0.2
		a.step(tilt)
		b.step(tilt)
	assert_eq(a.pos, b.pos)
	assert_eq(a.theta, b.theta)


func test_goo_rests_as_a_puddle_and_keeps_its_area() -> void:
	var p := SimParams.new()
	p.wobble = 0.0
	var s := GooSim.new(p, 1)
	for i in 240:
		s.step(0.0)
	var box := Rect2(s.pos[0], Vector2.ZERO)
	var area := 0.0
	for i in s.pos.size():
		box = box.expand(s.pos[i])
		area += s.pos[i].cross(s.pos[(i + 1) % s.pos.size()]) * 0.5
	assert_gt(box.size.x / box.size.y, 1.6, "wider than tall")
	assert_almost_eq(area, p.fill * PI * p.radius * p.radius, 0.08)


func test_frozen_slime_stays_round() -> void:
	# Regression: firmness without enough area crumpled the skin into a spiky star.
	var run := Run.new(Stats.new(), 3)
	run.powers["freeze"] = 99.0
	run.power_len["freeze"] = 99.0
	var pilot := Pilot.new(0.1, 0.0)
	for i in 480:
		run.step(pilot.tilt(run.sim))
		run.powers["freeze"] = 99.0
	var hull := Geometry2D.convex_hull(run.sim.pos)
	assert_gt(_area(run.sim.pos) / _area(hull), 0.93, "nearly convex")


func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()]) * 0.5
	return absf(a)


func test_plate_follows_the_mouse() -> void:
	var p := SimParams.new()
	p.mass = 0.0001
	var s := GooSim.new(p, 1)
	for i in 60:
		s.step(0.3)
	assert_almost_eq(s.theta, 0.3, 0.03, "there within half a second")


func test_plate_never_passes_its_limit() -> void:
	var s := GooSim.new(SimParams.new(), 1)
	for i in 400:
		s.step(9.0)
		assert_true(absf(s.theta) <= s.p.theta_max + 0.0001)
		if s.lost:
			break


func test_hop_throws_the_goo_up() -> void:
	var p := SimParams.new()
	p.wobble = 0.0
	var s := GooSim.new(p, 1)
	for i in 200:
		s.step(0.0)
	var before := s.centroid.y
	s.hop(11.0)
	var top := before
	for i in 120:
		s.step(0.0)
		top = minf(top, s.centroid.y)
	assert_lt(top, before - 1.2, "at least 1.2 units into the air")


func test_rim_guard_keeps_the_goo_on() -> void:
	var p := SimParams.new()
	p.wall = 0.9
	var s := _run_sim(func(sim: GooSim) -> float: return 0.5 * signf(sin(sim.t * 0.8)), 2, 12.0, p)
	assert_false(s.lost)


func test_a_better_player_lasts_longer() -> void:
	var p := SimParams.new()
	p.wobble = 6.2
	p.grip = 1.5
	var slow := 0.0
	var fast := 0.0
	for k in 6:
		var a := Pilot.new(0.40, 0.10, k)
		var b := Pilot.new(0.12, 0.01, k)
		slow += _run_sim(func(s: GooSim) -> float: return a.tilt(s), k, 30.0, p).t
		fast += _run_sim(func(s: GooSim) -> float: return b.tilt(s), k, 30.0, p).t
	assert_gt(fast, slow)
