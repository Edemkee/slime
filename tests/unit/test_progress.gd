extends GutTest
## The incremental promise, checked with the scripted player: short first runs, longer ones
## with upgrades, and every challenge can be won. scripts/balance.sh plays the whole game.


func _median(p: Profile, n: int) -> float:
	var bot := BotPlayer.new()
	var times := []
	for i in n:
		times.append(bot.play(p.make_stats(), 100 + i).time)
	times.sort()
	return times[n / 2]


func test_first_runs_are_short_and_upgrades_make_them_longer() -> void:
	var fresh := _median(Profile.new(), 15)
	assert_between(fresh, 14.0, 38.0, "an empty save lasts about 25 seconds")
	var p := Profile.new()
	p.upgrades = {"sticky": 6, "cool": 6, "thick": 3, "steady": 3}
	var better := _median(p, 15)
	assert_gt(better, fresh * 1.25, "upgrades buy time")
	p.perks = {"r_grip": 5, "r_calm": 5}
	assert_gt(_median(p, 9), better * 1.25, "perks buy more")


func test_first_upgrade_is_affordable_after_a_run_or_two() -> void:
	var bot := BotPlayer.new()
	var p := Profile.new()
	for i in 2:
		p.finish(bot.play(p.make_stats(), 40 + i))
	assert_true(p.can_buy(Catalog.find(Catalog.UPGRADES, "sticky")))


func test_every_challenge_can_be_won() -> void:
	var p := Profile.new()
	for u: Dictionary in Catalog.UPGRADES:
		p.upgrades[u.id] = u.max
	for u: Dictionary in Catalog.PERKS:
		p.perks[u.id] = u.max
	var bot := BotPlayer.new()
	for c: Dictionary in Catalog.CHALLENGES:
		var won := false
		for i in 4:
			if bot.play(p.make_stats(), 7 + i, c).new_challenge_done:
				won = true
				break
		assert_true(won, c.name)
