extends GutTest
## The meta game and the save file.

const FILE := "user://test_slime.json"


func after_each() -> void:
	for f in [FILE, FILE + ".bak", FILE + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _u(id: String) -> Dictionary:
	return Catalog.find(Catalog.UPGRADES, id)


func test_buying_costs_drops_and_gets_dearer() -> void:
	var p := Profile.new()
	p.drops = 1000
	var first := p.cost(_u("sticky"))
	assert_true(p.buy(_u("sticky")))
	assert_eq(p.drops, 1000 - first)
	assert_gt(p.cost(_u("sticky")), first)
	p.drops = 0
	assert_false(p.buy(_u("sticky")), "no money")
	assert_false(p.drops < 0)


func test_locked_and_maxed_upgrades_cannot_be_bought() -> void:
	var p := Profile.new()
	p.drops = 1 << 40
	assert_false(p.buy(_u("gold")), "locked by level")
	p.best_level = 30
	assert_true(p.buy(_u("hop")))
	assert_false(p.buy(_u("hop")), "only one level")
	assert_true("hop" in p.maxed)


func test_ascending_trades_upgrades_for_jelly() -> void:
	var p := Profile.new()
	p.upgrades = {"sticky": 7, "hop": 1}
	p.drops = 500
	p.climb_level = 9
	assert_eq(p.ascend(), 0, "too early")
	assert_eq(p.level_of("sticky"), 7)
	p.climb_level = 15
	p.perks = {"r_keep": 2}
	p.challenges = ["saucer"]
	var got := p.ascend()
	assert_gt(got, 0)
	assert_eq(p.jelly, got)
	assert_eq(p.drops, 0)
	assert_eq(p.level_of("sticky"), 2, "Old Habits keeps two")
	assert_eq(p.level_of("hop"), 1)
	assert_eq(p.perk_of("r_keep"), 2)
	assert_eq(p.challenges, ["saucer"])
	assert_eq(p.climb_level, 0)


func test_higher_climbs_pay_more_jelly() -> void:
	var last := 0
	for l in range(Catalog.ASCEND_LEVEL, 32):
		var j := Catalog.jelly_for(l)
		assert_gt(j, last)
		last = j


func test_save_round_trip() -> void:
	var p := Profile.new()
	p.save_path = FILE
	p.drops = 1234
	p.upgrades = {"cool": 3}
	p.perks = {"r_calm": 2}
	p.challenges = ["butter"]
	p.best_level = 14
	p.hat = "bow"
	p.settings.music = 0.25
	p.save()
	assert_true(p.can_save)
	var q := Profile.new()
	q.save_path = FILE
	assert_true(q.load_file())
	assert_eq(q.to_dict(), p.to_dict())


func test_broken_save_falls_back_to_the_backup() -> void:
	var p := Profile.new()
	p.save_path = FILE
	p.drops = 10
	p.save()
	p.drops = 20
	p.save()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	var q := Profile.new()
	q.save_path = FILE
	assert_true(q.load_file())
	assert_eq(q.drops, 10)


func test_nonsense_in_a_save_is_ignored() -> void:
	var p := Profile.new()
	p.from_dict({"drops": -5, "upgrades": {"sticky": 999, "nope": 3}, "perks": "text", "challenges": ["nope", "moon"], "best_level": "high"})
	assert_eq(p.drops, 0)
	assert_eq(p.level_of("sticky"), 12)
	assert_false(p.upgrades.has("nope"))
	assert_eq(p.perks, {})
	assert_eq(p.challenges, ["moon"])
	assert_eq(p.best_level, 0)


func test_finishing_a_challenge_gives_its_prize_once() -> void:
	var p := Profile.new()
	var c: Dictionary = Catalog.CHALLENGES[0]
	var run := Run.new(p.make_stats(), 1, c)
	run.new_challenge_done = true
	run.level = c.goal
	var news := p.finish(run)
	assert_true(news.has("challenge"))
	assert_eq(p.best_level, 0, "challenge levels do not count as a record")
	assert_almost_eq(p.make_stats().val("width"), 1.0 + c.prize.width, 0.0001)
	assert_false(p.finish(run).has("challenge"))


func test_completion_goes_from_zero_to_one() -> void:
	var p := Profile.new()
	assert_lt(p.completion(), 0.02)
	p.best_level = 30
	p.served = true
	for u: Dictionary in Catalog.UPGRADES: p.maxed.append(u.id)
	for u: Dictionary in Catalog.PERKS: p.perks[u.id] = u.max
	for u: Dictionary in Catalog.CHALLENGES: p.challenges.append(u.id)
	for u: Dictionary in Catalog.EVOLUTIONS: p.evolutions.append(u.id)
	assert_eq(p.completion(), 1.0)


func test_every_item_has_an_icon_and_a_working_stat() -> void:
	for list: Array in [Catalog.UPGRADES, Catalog.PERKS, Catalog.LOOT, Catalog.EVOLUTIONS, Catalog.POWERUPS, Catalog.CHALLENGES]:
		for d: Dictionary in list:
			assert_not_null(Look.icon(d.id), d.id)
			assert_false("%s" in Catalog.describe(d) if d.has("fx") else false, d.id)
	for id: String in Catalog.GOALS:
		assert_not_null(Look.icon(id), id)


func test_version_matches() -> void:
	var v := FileAccess.get_file_as_string("res://VERSION").strip_edges()
	assert_eq(str(ProjectSettings.get_setting("application/config/version")), v)
