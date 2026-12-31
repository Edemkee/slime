extends GutTest
## Rules inside a run: drops, chests, loot, powerups, hazards, goals, saves.


func _run(upgrades := {}, seed_value := 5, challenge := {}) -> Run:
	var p := Profile.new()
	p.upgrades = upgrades
	return Run.new(p.make_stats(), seed_value, challenge)


func _hold(run: Run, seconds: float) -> void:
	var pilot := Pilot.new(0.05, 0.0)
	for i in int(seconds / GooSim.DT):
		if run.over or not run.cards.is_empty():
			return
		run.step(pilot.tilt(run.sim))


func _put(run: Run, kind: String) -> Ent:
	var e := run._spawn(kind, 0.0)
	e.state = Ent.FLOAT
	e.pos = run.sim.centroid
	return e


func test_drop_pays_and_builds_a_combo() -> void:
	var run := _run()
	_put(run, "drop")
	_hold(run, 0.1)
	assert_gt(run.drops, 0.0)
	assert_eq(run.combo, 1)
	_hold(run, 0.1)
	run.combo_left = 0.01
	run.ents.clear()
	_hold(run, 0.05)
	assert_eq(run.combo, 0, "a combo runs out")


func test_chest_stops_the_run_until_a_card_is_picked() -> void:
	var run := _run()
	_put(run, "chest")
	_hold(run, 0.1)
	assert_eq(run.cards.size(), 3)
	var t := run.time
	run.step(0.0)
	assert_eq(run.time, t, "time stands still")
	var id: String = run.cards[0].id
	run.choose(0)
	assert_eq(run.loot[id], 1)
	run.step(0.0)
	assert_gt(run.time, t)


func test_cards_are_different_and_respect_limits() -> void:
	var run := _run({"hop": 1})
	for n in 60:
		run.deal_cards()
		if run.cards.is_empty():
			break
		var seen := []
		for c in run.cards:
			assert_false(c.id in seen, "no doubles")
			seen.append(c.id)
			assert_true(c.level <= Catalog.find(Catalog.LOOT, c.id).max)
		run.choose(0)
		assert_true(run.loot.size() <= Run.LOOT_SLOTS)


func test_no_hop_card_without_hop() -> void:
	var run := _run()
	for n in 80:
		run.deal_cards()
		for c in run.cards:
			assert_ne(c.id, "coil")


func test_evolution_needs_the_book_the_max_and_the_partner() -> void:
	var run := _run()
	run.loot = {"toes": 5, "wrist": 1}
	run.deal_cards()
	assert_false(run.cards.any(func(c: Dictionary) -> bool: return c.evo), "no book, no evolution")
	run.recipes = true
	run.deal_cards()
	assert_eq(run.cards[0].id, "glue")
	run.choose(0)
	assert_true("glue" in run.evolved)
	run.deal_cards()
	assert_false(run.cards.any(func(c: Dictionary) -> bool: return c.evo), "only once")
	run.loot = {"chill": 4, "aura": 1}
	run.deal_cards()
	assert_false(run.cards.any(func(c: Dictionary) -> bool: return c.evo), "not maxed yet")


func test_powerup_runs_out_and_leaves_no_trace() -> void:
	var run := _run({"pantry": 6})
	_hold(run, 0.5)
	var e := _put(run, "power")
	e.sub = "freeze"
	_hold(run, 0.1)
	assert_true(run.powers.has("freeze"))
	assert_lt(run.sim.p.wobble, 0.5)
	run.powers["freeze"] = 0.01
	_hold(run, 0.3)
	assert_false(run.powers.has("freeze"))
	assert_almost_eq(run.sim.p.wobble, Catalog.wobble_at(run.depth()), 0.2)
	assert_eq(run.sim.p.firmness, 0.0)


func test_chili_burns_and_toughness_helps() -> void:
	var soft := _run()
	var hard := _run({"thick": 6})
	for r: Run in [soft, hard]:
		_put(r, "chili")
		_hold(r, 0.1)
		assert_gt(r.burn, 0.0)
	assert_gt(hard.sim.p.grip, soft.sim.p.grip)


func test_bomb_shoves_the_goo_away() -> void:
	var run := _run()
	_hold(run, 0.8)
	var e := run._spawn("bomb", 0.0)
	e.state = Ent.REST
	e.x = run.sim.to_local(run.sim.centroid).x - 0.8
	e.fuse = 0.01
	_hold(run, 0.05)
	assert_gt(run.sim.centroid_vel.x, 1.0, "pushed to the right")


func test_save_brings_the_slime_back_once() -> void:
	var run := _run({"bubble": 1})
	assert_eq(run.saves_left, 1)
	run.sim.place(Vector2(9, 5))
	run.step(0.0)
	assert_false(run.over)
	assert_eq(run.saves_left, 0)
	assert_lt(run.sim.centroid.y, 0.0, "above the plate again")
	run.sim.place(Vector2(9, 5))
	run.step(0.0)
	assert_true(run.over)


func test_goal_pays_a_chest_and_a_missed_one_does_not() -> void:
	var run := _run()
	run._start_goal("glow")
	run.goal.done = 3.0
	var before := run.drops
	run.step(0.0)
	assert_true(run.goal.is_empty())
	assert_eq(run.goals_done, 1)
	assert_gt(run.drops, before)
	assert_eq(run._count("chest"), 1)
	run._start_goal("glow")
	run.goal.left = 0.001
	run.step(0.0)
	assert_true(run.goal.is_empty())
	assert_eq(run.goals_done, 1)


func test_every_goal_starts_and_ends() -> void:
	for id: String in Catalog.GOALS:
		var run := _run({"hop": 1, "sticky": 12, "cool": 12})
		run._start_goal(id)
		assert_false(run.goal.is_empty(), id)
		run.saves_left = 50
		var pilot := Pilot.new(0.1, 0.02)
		for i in int(16.0 / GooSim.DT):
			if not run.cards.is_empty():
				run.choose(0)
			if run.goal.is_empty():
				break
			run.step(pilot.tilt(run.sim))
		assert_true(run.goal.is_empty() or run.goal.id != id or run.goal.left < run.goal.time - 5.0, "%s must not hang" % id)


func test_hop_needs_the_upgrade_and_recharges() -> void:
	var no := _run()
	_hold(no, 0.6)
	no.step(0.0, true)
	assert_eq(no.hop_ready, 0.0)
	var yes := _run({"hop": 1})
	_hold(yes, 0.6)
	yes.step(0.0, true)
	assert_gt(yes.hop_ready, 4.0)


func test_strict_diet_never_drops_a_chest() -> void:
	var run := _run({}, 5, Catalog.find(Catalog.CHALLENGES, "diet"))
	for i in 60:
		_put(run, "drop")
		_hold(run, 0.05)
	assert_eq(run._count("chest"), 0)
	assert_true(run.cards.is_empty())


func test_head_start_skips_levels_but_not_in_challenges() -> void:
	var p := Profile.new()
	p.perks = {"r_head": 3}
	assert_eq(Run.new(p.make_stats(), 1).level, 4)
	assert_gt(Run.new(p.make_stats(), 1).drops, 0.0)
	assert_eq(Run.new(p.make_stats(), 1, Catalog.CHALLENGES[0]).level, 1)


func test_things_that_leave_the_plate_are_cleaned_up() -> void:
	var run := _run()
	run.saves_left = 999
	var pilot := Pilot.new(0.1, 0.02)
	for i in 120 * 60:
		if not run.cards.is_empty():
			run.choose(0)
		run.step(pilot.tilt(run.sim))
	assert_lt(run.ents.size(), 60)
