extends SceneTree
## Plays the real game with the scripted player and saves pictures. Needs a display.
## godot --audio-driver Dummy --resolution 1920x1080 -s tools/capture.gd -- out=C:/tmp shots=title,run,cards,shop
## Never touches the player's save: it uses its own file.

var out := ""
var main: Main
var pilot := Pilot.new(0.12, 0.02, 3)
var bot := BotPlayer.new()
var _goal := 0.0
var _n := 0


func _init() -> void:
	_go.call_deferred()


func _drive(run: Run) -> float:
	_n += 1
	if _n % 12 == 0:
		_goal = bot._want(run)
	var a := 0.0
	for i in 2:
		a = pilot.tilt(run.sim, _goal)
	return a


func snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.save_png("%s/%s.png" % [out, name])
	print("saved ", name)


func wait(s: float) -> void:
	await create_timer(s).timeout


func _go() -> void:
	var opt := {"out": ".", "shots": "title,run,cards,shop,perks,challenges,wardrobe,late,events,splat"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = kv[1]
	out = opt.out
	var shots: PackedStringArray = String(opt.shots).split(",")
	main = (load("res://src/main.tscn") as PackedScene).instantiate()
	main.profile.save_path = "user://capture.json"
	DirAccess.remove_absolute("user://capture.json")
	root.add_child(main)
	await wait(0.6)
	main.autopilot = _drive
	for s in shots:
		seed(5)
		main.cards.close()   # the tool jumps between screens; the game itself never leaves open cards
		match s:
			"title":
				await snap(s)
			"run":
				main.menu.close()
				main.start_run({}, 11)
				await wait(3.0)
				await snap("run_a")
				await wait(5.0)
				await snap("run_b")
			"cards":
				main.menu.close()
				main.kitchen.visible = false
				main.start_run({}, 12)
				await wait(1.0)
				main.run._spawn("chest", 0.0).tier = 1
				while main.state == Main.RUN:
					await process_frame
				await wait(0.3)
				await snap("chest_opening")
				await wait(1.2)
				await snap(s)
			"shop":
				_rich()
				main.menu.close()
				var r := Run.new(main.profile.make_stats(), 1)
				r.level = 8
				r.drops = 2350
				r.score = 81234
				main.profile.best_level = 7
				main.to_kitchen(main.profile.finish(r))
				main.kitchen.tab = 0
				main.kitchen.refresh()
				await wait(0.3)
				await snap(s)
			"perks", "challenges", "wardrobe":
				_rich()
				main.menu.close()
				main.to_kitchen({})
				main.kitchen.tab = ["perks", "challenges", "wardrobe"].find(s) + 1
				main.kitchen.refresh()
				await wait(0.3)
				await snap(s)
			"late":
				_rich()
				main.menu.close()
				main.start_run({}, 21)
				main.run.time = 165.0
				main.run.level = 17
				main.run.stats.add("loot", {"calm": 3.0, "grip": 1.0, "buddies": 0.0, "tongue": 2.0})
				for k in 3:
					main.run._add_buddy()
				main.run.loot = {"toes": 5, "chill": 4, "ling": 3, "sweet": 2, "frog": 2}
				main.run.evolved.append("glue")
				main.world.set_zone(3, true)
				main.run.powers["guard"] = 30.0
				main.run.power_len["guard"] = 30.0
				await wait(2.0)
				main.run._start_goal("glow")
				main.run.spawn_hazard("bomb")
				main.run.spawn_hazard("fly")
				main.run.spawn_hazard("meatball")
				main.run._drop_chest(2)
				await wait(2.3)
				await snap("late_a")
				main.run.powers.erase("guard")
				main.run.powers["freeze"] = 5.0
				main.run.power_len["freeze"] = 6.0
				await wait(0.5)
				await snap("late_b")
			"splat":
				main.menu.close()
				main.kitchen.visible = false
				main.start_run({}, 31)
				await wait(1.5)
				main.autopilot = func(_r: Run) -> float: return 0.62
				while main.state == Main.RUN:
					await process_frame
				await snap("falling")
				await wait(0.75)
				await snap(s)
				main.autopilot = _drive
			"pause":
				main.menu.close()
				main.start_run({}, 11)
				await wait(1.0)
				main._pause(true)
				await wait(0.2)
				await snap(s)
				main._pause(false)
			"perf":
				# A busy late run without vsync: prints the frame rate at this window size.
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
				_rich()
				main.menu.close()
				main.start_run({}, 21)
				main.run.stats.add("loot", {"calm": 9.0, "grip": 2.0, "drop_rate": 3.0})
				for k in 6:
					main.run._add_buddy()
				main.run.powers["frenzy"] = 30.0
				main.run.power_len["frenzy"] = 30.0
				await wait(1.5)
				var t0 := Time.get_ticks_usec()
				var worst := 0
				var last := t0
				for k in 400:
					await process_frame
					var now := Time.get_ticks_usec()
					worst = maxi(worst, now - last)
					last = now
				print("PERF %s: %.0f fps, worst frame %.1f ms, %d things" % [root.size, 400e6 / (last - t0), worst / 1000.0, main.run.ents.size()])
			"dark":
				_rich()
				main.menu.close()
				main.start_run(Catalog.find(Catalog.CHALLENGES, "dark"), 11)
				await wait(3.0)
				await snap(s)
	quit()


func _rich() -> void:
	var p := main.profile
	p.drops = 5400
	p.jelly = 14
	p.ascensions = 2
	p.best_level = 17
	p.climb_level = 14
	p.hat = "chef"
	p.upgrades = {"sticky": 6, "cool": 5, "juicy": 7, "hop": 1, "rain": 4, "plate": 2, "magnet": 3, "pantry": 3, "nose": 2}
	p.perks = {"r_grip": 2, "r_value": 3}
	p.maxed = ["hop"]
	p.challenges = ["saucer", "butter"]
