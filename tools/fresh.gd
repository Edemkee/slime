extends SceneTree
## How long runs last with given upgrades. godot --headless -s tools/fresh.gd -- delay=0.27 noise=0.07 n=60 chase=1 sticky=3 cool=2
func _init() -> void:
	var opt := {"delay": "0.27", "noise": "0.07", "n": "60", "chase": "1"}
	var p := Profile.new()
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if opt.has(kv[0]): opt[kv[0]] = kv[1]
		else: p.upgrades[kv[0]] = int(kv[1])
	var bot := BotPlayer.new()
	bot.delay = float(opt.delay)
	bot.noise = float(opt.noise)
	bot.chase = opt.chase == "1"
	var ts := []
	var drops := 0.0
	var why := {}
	for i in int(opt.n):
		var r := bot.play(p.make_stats(), i + 1)
		ts.append(int(r.time))
		drops += r.drops
	ts.sort()
	print("%s %s  median %d s, quartiles %d-%d, mean drops %d  %s" % [opt, p.upgrades, ts[ts.size() / 2], ts[ts.size() / 4], ts[ts.size() * 3 / 4], int(drops / ts.size()), ts])
	quit()
