extends SceneTree
## Survival of the scripted player at fixed difficulty, per control gain.
## godot --headless -s tools/probe_sim.gd -- delay=0.27 noise=0.07 grip=2.4
func _init() -> void:
	var opt := {"delay": "0.27", "noise": "0.07", "grip": "2.4", "servo": "260"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = kv[1]
	for gains in [[0.12, 0.10], [0.12, 0.2], [0.2, 0.12], [0.2, 0.2], [0.3, 0.2], [0.3, 0.3]]:
		var line := "grip %s servo %s delay %s kp %.2f kd %.2f:" % [opt.grip, opt.servo, opt.delay, gains[0], gains[1]]
		for wob in [0.9, 2.0, 3.0, 4.0, 5.0, 6.5]:
			var ts := []
			for k in 7:
				var p := SimParams.new()
				p.wobble = wob
				p.grip = float(opt.grip)
				p.servo = float(opt.servo)
				var s := GooSim.new(p, k + 1, (k - 3) * 0.25)
				var b := Pilot.new(float(opt.delay), float(opt.noise), k + 1)
				b.kp = gains[0]
				b.kd = gains[1]
				while not s.lost and s.t < 40.0:
					s.step(b.tilt(s))
				ts.append(s.t)
			ts.sort()
			line += "  w%.1f %2.0f/%2.0f" % [wob, ts[1], ts[3]]
		print(line)
	quit()
