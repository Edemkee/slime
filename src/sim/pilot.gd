class_name Pilot
extends RefCounted
## A scripted player: sees the goo late, reacts imperfectly. Used by tests and the balance tool.

var delay := 0.25
var noise := 0.05
var kp := 0.20
var kd := 0.20
var rng := RandomNumberGenerator.new()
var _seen: Array[Vector2] = []
var _aim := 0.0
var _err := 0.0
var _clock := 0


func _init(delay_s := 0.25, noise_rad := 0.05, seed_value := 1) -> void:
	delay = delay_s
	noise = noise_rad
	rng.seed = seed_value * 7919


## Returns the tilt the player asks for, trying to bring the goo to local x `goal`.
func tilt(sim: GooSim, goal := 0.0) -> float:
	var q := sim.to_local(sim.centroid)
	_seen.append(Vector2(q.x, sim.centroid_vel.x))
	var lag := int(delay / GooSim.DT)
	if _seen.size() > lag + 1:
		_seen.pop_front()
	_clock += 1
	if _clock % 12 == 0:  # the hand is corrected ten times a second
		var s := _seen[0]
		_err = lerpf(_err, rng.randfn(0.0, noise), 0.5)
		_aim = -(kp * clampf(s.x - goal, -1.2, 1.2) + kd * s.y) + _err
	return _aim
