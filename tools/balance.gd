extends SceneTree
## Plays the game from an empty save to 100% with a scripted player and reports the pace.
## godot --headless -s tools/balance.gd -- seed=1 delay=0.27 noise=0.07 verbose=1 hours=6

func _init() -> void:
	var opt := {"seed": "1", "delay": "0.27", "noise": "0.07", "verbose": "0", "hours": "6"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = kv[1]
	var sd := int(opt.seed)
	var bot := BotPlayer.new()
	bot.delay = float(opt.delay)
	bot.noise = float(opt.noise)
	var p := Profile.new()
	var verbose: bool = opt.verbose == "1"
	var stuck := 0
	var marks := {}
	var first := []
	var tries := {}
	while p.completion() < 1.0 and bot.clock < float(opt.hours) * 3600.0:
		var ch := {}
		if p.challenges_open() and p.runs % 3 == 0:
			for c: Dictionary in Catalog.CHALLENGES:
				if not c.id in p.challenges and p.best_level >= c.goal + 1 + int(tries.get(c.id, 0)) / 2 and p.climb_level >= c.goal - 1:
					ch = c
					tries[c.id] = tries.get(c.id, 0) + 1
					break
		var before := p.climb_level
		var run := bot.play(p.make_stats(), sd * 10007 + p.runs, ch)
		p.finish(run)
		bot.clock += bot.HUMAN_RUN
		if first.size() < 8:
			first.append(int(run.time))
		stuck = 0 if p.climb_level > before else stuck + (1 if ch.is_empty() else 0)
		var n := bot.shop(p)
		for l in [5, 10, 15, 20, 25, 30]:
			if p.best_level >= l and not marks.has(l):
				marks[l] = int(bot.clock / 60)
		if verbose:
			print("%5.1f min  run %3d  %s L%2d %4ds  drops %7d  chests %2d goals %d  bought %d  best %d  done %2d%%" % [bot.clock / 60, p.runs, ch.get("id", "-").rpad(7), run.level, int(run.time), int(run.drops), run.chests_opened, run.goals_done, n, p.best_level, int(p.completion() * 100)])
		if stuck >= 5 and p.jelly_reward() > 0 or (p.climb_level > 30 and stuck >= 2):
			var j := p.ascend()
			bot.clock += 20.0
			var k := bot.shop_perks(p)
			if verbose:
				print("---- ascend #%d at L%d: +%d jelly, %d perks" % [p.ascensions, p.best_level, j, k])
			stuck = 0
	var missing := []
	for u: Dictionary in Catalog.UPGRADES:
		if not u.id in p.maxed: missing.append(u.id)
	for u: Dictionary in Catalog.PERKS:
		if p.perk_of(u.id) < u.max: missing.append("%s %d/%d" % [u.id, p.perk_of(u.id), u.max])
	for u: Dictionary in Catalog.CHALLENGES:
		if not u.id in p.challenges: missing.append("ch:" + u.id)
	for u: Dictionary in Catalog.EVOLUTIONS:
		if not u.id in p.evolutions: missing.append("ev:" + u.id)
	print("seed %d: %.2f h total (%.2f h in runs), %d runs, %d ascensions, %d%%, best L%d, first runs %s, minute of level %s, missing %s" % [sd, bot.clock / 3600, bot.run_seconds / 3600, p.runs, p.ascensions, int(p.completion() * 100), p.best_level, first, marks, missing])
	quit()
