class_name GooSim
extends RefCounted
## Soft-body goo on a tilting plate. Pure simulation: no nodes, no engine input, no global random.
## A closed ring of particles keeps its skin length and its area (position based dynamics),
## rests on a crowned plate and is dragged by it viscously. There is no static friction,
## so the goo never parks by itself.

const DT := 1.0 / 120.0
const N := 24
const ITERS := 4

var p := SimParams.new()
var t := 0.0
var theta := 0.0
var omega := 0.0
var lift := 0.0           ## vertical plate offset, negative = up
var lift_v := 0.0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var hit_x := PackedFloat32Array()
var contacts := 0
var lost := false
var goo_torque := 0.0
var ext_torque := 0.0     ## set by the run each tick (things sitting on the plate)
var push := 0.0           ## one-tick sideways acceleration on the goo (bombs, meatballs)
var size := 1.0
var centroid := Vector2.ZERO
var centroid_vel := Vector2.ZERO
var land_speed := 0.0     ## impact speed on the tick the goo lands, else 0
var air_time := 0.0
var floor_y := 1e9        ## the counter below; only used for show, once the run is over

var _rest := PackedVector2Array()
var _phase := PackedFloat32Array()
var _cos := 1.0
var _sin := 0.0


func _init(params: SimParams = null, seed_value := 1, drop_x := 0.0) -> void:
	if params:
		p = params
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 3:
		_phase.append(rng.randf_range(0.0, TAU))
	_rest.resize(N)
	pos.resize(N)
	vel.resize(N)
	hit_x.resize(N)
	for i in N:
		_rest[i] = Vector2.from_angle(TAU * i / N) * p.radius
	place(Vector2(drop_x, -p.crown - 1.6))


## Puts the goo back as a round ball centred at `at` with no speed.
func place(at: Vector2, v := Vector2.ZERO) -> void:
	for i in N:
		pos[i] = at + _rest[i]
		vel[i] = v
	centroid = at
	centroid_vel = v
	lost = false


func surf(x: float) -> float:
	var u := x / p.half_width
	return -p.crown * (1.0 - u * u)


func to_world(q: Vector2) -> Vector2:
	return Vector2(q.x * _cos - q.y * _sin, q.x * _sin + q.y * _cos + lift)


func to_local(w: Vector2) -> Vector2:
	var y := w.y - lift
	return Vector2(w.x * _cos + y * _sin, -w.x * _sin + y * _cos)


## World position of a point resting on the plate at local x, `h` above the surface.
func on_plate(x: float, h := 0.0) -> Vector2:
	return to_world(Vector2(x, surf(x) - h))


func hop(speed: float) -> void:
	lift_v = -speed


func step(target: float) -> void:
	var dt := DT
	# 1. Plate: follows the mouse through a spring, but the goo's weight pushes back.
	target = clampf(target, -p.theta_max, p.theta_max)
	var damp := 2.0 * sqrt(p.servo * p.inertia) * 0.85
	var tau := goo_torque + ext_torque + p.servo * (target - theta) - (damp + p.ang_damp) * omega
	omega += tau / p.inertia * dt
	theta += omega * dt
	if absf(theta) > p.theta_max:
		theta = signf(theta) * p.theta_max
		omega = 0.0
	lift_v += (-260.0 * lift - 26.0 * lift_v) * dt
	lift += lift_v * dt
	_cos = cos(theta)
	_sin = sin(theta)

	# 2. Goo: predict.
	var ax := p.wobble * (sin(1.3 * t + _phase[0]) + 0.6 * sin(2.9 * t + _phase[1]) + 0.3 * sin(6.1 * t + _phase[2])) / 1.9
	ax += p.wind + push
	push = 0.0
	var acc := Vector2(ax, p.gravity) * dt
	var old := pos
	var ps := PackedVector2Array()
	ps.resize(N)
	var corr := PackedVector2Array()
	corr.resize(N)
	var hits := PackedByteArray()
	hits.resize(N)
	for i in N:
		ps[i] = old[i] + (vel[i] + acc) * dt
	var l0 := 2.0 * p.radius * size * sin(PI / N)
	var area_target := p.fill * PI * (p.radius * size) * (p.radius * size)
	var hw := p.half_width
	var crown := p.crown
	var thick := p.thick
	var wall := p.wall
	var firm := p.firmness
	for _it in ITERS:
		# skin
		var a := ps[N - 1]
		for i in N:
			var b := ps[i]
			var d := b - a
			var ln := d.length()
			if ln > 1e-9:
				d *= 0.5 * (ln - l0) / ln
				ps[(i + N - 1) % N] = a + d
				b -= d
				ps[i] = b
			a = b
		# volume
		var area := 0.0
		var den := 1e-9
		var prev := ps[N - 1]
		var cur := ps[0]
		var grads := PackedVector2Array()
		grads.resize(N)
		for i in N:
			var nxt := ps[(i + 1) % N]
			area += cur.x * nxt.y - nxt.x * cur.y
			var g := Vector2(nxt.y - prev.y, prev.x - nxt.x) * 0.5
			grads[i] = g
			den += g.length_squared()
			prev = cur
			cur = nxt
		var lam := (area_target - area * 0.5) / den
		for i in N:
			ps[i] += grads[i] * lam
		# firmness: pull toward the rest circle
		if firm > 0.0:
			var c := Vector2.ZERO
			for i in N:
				c += ps[i]
			c /= N
			var sa := 0.0
			var sb := 0.0
			for i in N:
				var q := _rest[i]
				var r := ps[i] - c
				sa += q.dot(r)
				sb += q.cross(r)
			var rot := atan2(sb, sa)
			for i in N:
				ps[i] += (c + _rest[i].rotated(rot) * size - ps[i]) * firm
		# plate, one-sided
		for i in N:
			var w := ps[i]
			var wy := w.y - lift
			var qx := w.x * _cos + wy * _sin
			var qy := wy * _cos - w.x * _sin
			if wall > 0.0 and absf(qx) > hw - 0.05 and absf(qx) < hw + 0.6 and qy > -wall and qy < thick:
				qx = signf(qx) * (hw - 0.05)
				var moved := Vector2(qx * _cos - qy * _sin, qx * _sin + qy * _cos + lift)
				corr[i] += moved - w
				ps[i] = moved
				w = moved
			if absf(qx) <= hw:
				var u := qx / hw
				var ys := -crown * (1.0 - u * u)
				var depth := qy - ys
				if depth > 0.0 and depth <= thick:
					var nw := Vector2(qx * _cos - ys * _sin, qx * _sin + ys * _cos + lift)
					corr[i] += nw - w
					ps[i] = nw
					hits[i] = 1
					hit_x[i] = qx
			if ps[i].y > floor_y:
				ps[i] = Vector2(lerpf(ps[i].x, old[i].x, 0.12), floor_y)

	# 3. Velocities, viscous contact drag, reaction torque on the plate.
	var mi := p.mass / N
	var torque := 0.0
	var was_air := contacts == 0
	var v_before := centroid_vel.y
	contacts = 0
	var keep := exp(-p.grip * dt) - 1.0
	var c_sum := Vector2.ZERO
	var v_sum := Vector2.ZERO
	for i in N:
		var np := ps[i]
		var v := (np - old[i]) / dt
		if hits[i]:
			contacts += 1
			var sl := 2.0 * crown * hit_x[i] / (hw * hw)
			var tl := Vector2(_cos - sl * _sin, _sin + sl * _cos).normalized()
			var ry := np.y - lift
			var vp := Vector2(-ry * omega, np.x * omega + lift_v)
			var dv := tl * ((v - vp).dot(tl) * keep)
			v += dv
			var j := (corr[i] / dt + dv) * mi
			torque -= (np.x * j.y - ry * j.x) / dt
		vel[i] = v
		c_sum += np
		v_sum += v
	pos = ps
	centroid = c_sum / N
	centroid_vel = v_sum / N
	goo_torque = clampf(torque, -90.0, 90.0)
	land_speed = 0.0
	if contacts == 0:
		air_time += dt
	else:
		if was_air:
			land_speed = maxf(0.0, v_before)
		air_time = 0.0
	t += dt

	# 4. Lost once the centre of the goo is below the lower rim.
	var rim := maxf(on_plate(-hw).y, on_plate(hw).y)
	if centroid.y > rim + p.lose_margin:
		lost = true
