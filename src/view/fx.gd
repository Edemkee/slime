class_name Fx
extends Node2D
## Particles, floating numbers and rings, all in one draw call list. Positions are pixels around the pivot.

var shake := 0.0
var shake_on := true
var _parts: Array[Dictionary] = []
var _texts: Array[Dictionary] = []
var _rings: Array[Dictionary] = []


func burst(at: Vector2, color: Color, n := 14, speed := 420.0, size := 9.0, gravity := 1100.0, life := 0.7) -> void:
	if _parts.size() > 500:
		return
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * speed * randf_range(0.3, 1.0)
		v.y -= speed * 0.35
		_parts.append({"p": at, "v": v, "c": color.lightened(randf_range(-0.05, 0.3)), "s": size * randf_range(0.5, 1.2), "g": gravity, "l": life * randf_range(0.6, 1.1), "t": 0.0})


func confetti(at: Vector2, n := 60) -> void:
	for i in n:
		var v := Vector2(randf_range(-700, 700), randf_range(-1100, -300))
		_parts.append({"p": at, "v": v, "c": Color.from_hsv(randf(), 0.65, 1.0), "s": randf_range(6, 12), "g": 900.0, "l": randf_range(1.0, 2.0), "t": 0.0, "r": randf() * TAU})


func text(at: Vector2, body: String, color: Color, size := 30, life := 0.9) -> void:
	if _texts.size() > 40:
		_texts.pop_front()
	_texts.append({"p": at, "b": body, "c": color, "s": size, "l": life, "t": 0.0})


func ring(at: Vector2, color: Color, radius := 120.0, life := 0.45, width := 12.0) -> void:
	_rings.append({"p": at, "c": color, "r": radius, "l": life, "w": width, "t": 0.0})


func kick(amount: float) -> void:
	shake = maxf(shake, amount)


func offset() -> Vector2:
	if not shake_on or shake < 0.3:
		return Vector2.ZERO
	return Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake


func clear() -> void:
	_parts.clear()
	_texts.clear()
	_rings.clear()
	shake = 0.0


func _process(dt: float) -> void:
	shake *= exp(-9.0 * dt)
	for list: Array[Dictionary] in [_parts, _texts, _rings]:
		for i in range(list.size() - 1, -1, -1):
			var e := list[i]
			e.t += dt
			if e.t >= e.l:
				list.remove_at(i)
	for e in _parts:
		e.v.y += e.g * dt
		e.v *= exp(-1.2 * dt)
		e.p += e.v * dt
	queue_redraw()


func _draw() -> void:
	for e in _rings:
		var k: float = e.t / e.l
		var c: Color = e.c
		c.a = 1.0 - k
		draw_arc(e.p, e.r * (1.0 - pow(1.0 - k, 3.0)), 0.0, TAU, 48, c, e.w * (1.0 - k) + 1.0, true)
	for e in _parts:
		var k: float = 1.0 - e.t / e.l
		if e.has("r"):
			draw_set_transform(e.p, e.r + e.t * 9.0, Vector2(1.0, 0.3 + 0.7 * absf(sin(e.t * 11.0))))
			draw_rect(Rect2(-e.s * 0.6, -e.s * 0.6, e.s * 1.2, e.s * 1.2), Color(e.c, minf(1.0, k * 3.0)))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(e.p, e.s * sqrt(k), e.c)
	var f := Look.font(900)
	for e in _texts:
		var k: float = e.t / e.l
		var grow := 1.0 + 0.5 * maxf(0.0, 1.0 - e.t * 9.0)
		var size := int(e.s)   # scaled, not resized: see Hud._str
		var w := f.get_string_size(e.b, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at: Vector2 = e.p + Vector2(-w * 0.5, -70.0 * (1.0 - pow(1.0 - k, 2.0)))
		var a := clampf((1.0 - k) * 3.0, 0.0, 1.0)
		draw_set_transform(at + Vector2(w * 0.5 * (1.0 - grow), 0.0), 0.0, Vector2.ONE * grow)
		draw_string_outline(f, Vector2.ZERO, e.b, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(Look.INK, a))
		draw_string(f, Vector2.ZERO, e.b, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(e.c, a))
		draw_set_transform(Vector2.ZERO)
