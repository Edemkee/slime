class_name World
extends Node2D
## Shows one Run: kitchen, plate, slime, everything falling. Reads the run, never changes it.

const UNIT := 120.0
const PIVOT_FROM_BOTTOM := 480.0
const FLOOR := 3.5

var run: Run
var goo: GooView
var fx: Fx
var hat := "none"
var zone := -1

var _bg: Array[TextureRect] = []
var _stage: Node2D
var _back: Node2D
var _plate: Sprite2D
var _stand: Sprite2D
var _items: Node2D
var _shadow: Node2D
var _dark: ColorRect
var _dark_mat: ShaderMaterial
var _t := 0.0
var _prev := PackedVector2Array()
var _prev_theta := 0.0
var _prev_lift := 0.0
var _theta := 0.0
var _lift := 0.0
var _idle_ring := PackedVector2Array()
var _wind_lines: Array[Vector3] = []
var _tongue := 0.0
var _tongue_to := Vector2.ZERO


func _ready() -> void:
	for i in 2:
		var r := TextureRect.new()
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_bg.append(r)
	_stage = Node2D.new()
	add_child(_stage)
	_back = Node2D.new()
	_back.draw.connect(_draw_back)
	_stage.add_child(_back)
	_stand = Sprite2D.new()
	_stand.texture = Look.tex("stand.png")
	_stand.scale = Vector2(0.6, 0.6)
	_stage.add_child(_stand)
	_plate = Sprite2D.new()
	_plate.texture = Look.tex("plate.png")
	_plate.scale = Vector2(0.6, 0.6)
	_stage.add_child(_plate)
	_items = Node2D.new()
	_items.draw.connect(_draw_items)
	_shadow = Node2D.new()
	_shadow.draw.connect(_draw_shadow)
	_stage.add_child(_shadow)
	goo = GooView.new()
	_stage.add_child(goo)
	_stage.add_child(_items)
	fx = Fx.new()
	_stage.add_child(fx)
	_dark = ColorRect.new()
	_dark_mat = ShaderMaterial.new()
	_dark_mat.shader = load("res://src/view/dark.gdshader")
	_dark.material = _dark_mat
	_dark.visible = false
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	for i in 14:
		_wind_lines.append(Vector3(randf_range(-1000, 1000), randf_range(-560, 100), randf_range(0.6, 1.4)))
	get_viewport().size_changed.connect(_layout)
	set_zone(0, true)
	_layout()


func _layout() -> void:
	var v := get_viewport_rect().size
	var k := maxf(v.x / 1920.0, v.y / 1080.0)
	for r in _bg:
		r.size = Vector2(1920, 1080) * k
		r.position = Vector2((v.x - r.size.x) * 0.5, v.y - r.size.y)
	_stage.position = Vector2(v.x * 0.5, v.y - PIVOT_FROM_BOTTOM)
	_dark.size = v


func pivot() -> Vector2:
	return _stage.position


func set_zone(z: int, instant := false) -> void:
	if z == zone:
		return
	zone = z
	_bg[0].texture = _bg[1].texture
	_bg[1].texture = Look.tex("kitchen%d.webp" % z)
	_bg[1].modulate.a = 1.0
	if not instant:
		_bg[1].modulate.a = 0.0
		create_tween().tween_property(_bg[1], "modulate:a", 1.0, 1.2)


func start(r: Run) -> void:
	run = r
	fx.clear()
	_prev = run.sim.pos
	goo.dead = false
	goo.hat = hat
	_dark.visible = run.challenge.has("dark")
	set_zone(Catalog.zone_index(run.level))


## Call before each simulation tick, so that frames can be drawn between two ticks.
func remember() -> void:
	_prev = run.sim.pos
	_prev_theta = run.sim.theta
	_prev_lift = run.sim.lift


func px(world: Vector2) -> Vector2:
	return world * UNIT


## Point on the drawn (interpolated) plate.
func _on_plate(x: float, h: float) -> Vector2:
	var q := Vector2(x, run.sim.surf(x) - h)
	return (q.rotated(_theta) + Vector2(0, _lift)) * UNIT


## The part resting on the plate bulges toward the viewer, so the slime looks round and not cut off.
func _belly(ring: PackedVector2Array) -> PackedVector2Array:
	var s := run.sim
	var lo := INF
	var hi := -INF
	var on := PackedInt32Array()
	for i in ring.size():
		var q := (ring[i] - Vector2(0, _lift)).rotated(-_theta)
		if absf(q.x) <= s.p.half_width and absf(q.y - s.surf(q.x)) < 0.05:
			on.append(i)
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
	if on.size() < 3:
		return ring
	var mid := (lo + hi) * 0.5
	var half := (hi - lo) * 0.5
	var down := Vector2(-sin(_theta), cos(_theta)) * minf(0.16, half * 0.2)
	for i in on:
		var q := (ring[i] - Vector2(0, _lift)).rotated(-_theta)
		var u := (q.x - mid) / half
		ring[i] += down * sqrt(maxf(0.0, 1.0 - u * u))
	return ring


func tongue(to: Vector2) -> void:
	_tongue = 0.22
	_tongue_to = px(to)


## `alpha` is how far the frame is between the last two ticks.
func show_run(alpha: float, dt: float) -> void:
	_t += dt
	_tongue = maxf(0.0, _tongue - dt)
	_stage.position = Vector2(get_viewport_rect().size.x * 0.5, get_viewport_rect().size.y - PIVOT_FROM_BOTTOM) + fx.offset()
	if run == null:
		return
	var s := run.sim
	_theta = lerp_angle(_prev_theta, s.theta, alpha)
	_lift = lerpf(_prev_lift, s.lift, alpha)
	var ring := PackedVector2Array()
	for i in s.pos.size():
		ring.append(_prev[i].lerp(s.pos[i], alpha))
	goo.size = s.size
	goo.tilt = _theta if s.contacts > 0 else goo.tilt * 0.97
	goo.velocity = s.centroid_vel
	var lx := s.to_local(s.centroid).x / s.p.half_width
	var falling := s.contacts == 0 and s.centroid_vel.y > 3.0 and absf(lx) > 0.9
	goo.fear = lerpf(goo.fear, 1.0 if falling else smoothstep(0.55, 0.95, absf(lx)), 0.2)
	goo.heat = lerpf(goo.heat, run.heat(), 0.05)
	goo.burn = run.burn
	goo.star = run.powers.has("star")
	goo.frost = lerpf(goo.frost, 1.0 if run.powers.has("freeze") else (0.6 if run.aura_left > 0.0 else 0.0), 0.12)
	goo.set_ring(_belly(ring))
	_plate.position = Vector2(0, _lift * UNIT)
	_plate.rotation = _theta
	_plate.scale = Vector2(0.6 * s.p.half_width / 3.0, 0.6)
	# The stand's top follows the plate; its foot stays on the counter.
	var stretch := 1.0 - _lift * 0.32
	_stand.scale = Vector2(0.6 / sqrt(stretch), 0.6 * stretch)
	_stand.position = Vector2(0, 432.0 - 180.0 * stretch)
	_back.queue_redraw()
	_items.queue_redraw()
	if _dark.visible:
		var v := get_viewport_rect().size
		_dark_mat.set_shader_parameter("at", (_stage.position + goo.center) / v)
		_dark_mat.set_shader_parameter("aspect", v.x / v.y)
		_dark_mat.set_shader_parameter("radius", 0.24)


## The slime idling on the plate behind the menus.
func show_idle(dt: float) -> void:
	_t += dt
	run = null
	_dark.visible = false
	_theta = sin(_t * 0.9) * 0.05
	_lift = 0.0
	_plate.position = Vector2.ZERO
	_plate.rotation = _theta
	_plate.scale = Vector2(0.6, 0.6)
	_stand.position = Vector2(0, 252)
	_stand.scale = Vector2(0.6, 0.6)
	var ring := PackedVector2Array()
	var breathe := 1.0 + 0.06 * sin(_t * 2.4)
	for i in 24:
		var a := TAU * i / 24
		var q := Vector2(cos(a) * 0.86 / breathe, sin(a) * 0.46 * breathe)
		q.y = minf(q.y, 0.20 * breathe + 0.14 * sqrt(maxf(0.0, 1.0 - q.x * q.x * 1.3)))
		q.x += sin(_t * 0.9 + 1.0) * 0.25
		ring.append((q + Vector2(0, -0.20 - 0.20 * breathe)).rotated(_theta))
	goo.size = 1.0
	goo.tilt = _theta
	goo.fear = 0.0
	goo.heat = 0.0
	goo.burn = 0.0
	goo.frost = 0.0
	goo.star = false
	goo.dead = false
	goo.hat = hat
	goo.velocity = Vector2(sin(_t * 0.5), cos(_t * 0.37)) * 2.0
	goo.set_ring(ring)
	_back.queue_redraw()
	_items.queue_redraw()


# --- drawing ----------------------------------------------------------------

func _draw_back() -> void:
	var c := _back
	# shadow of the stand on the counter
	c.draw_set_transform(Vector2(0, 432), 0.0, Vector2(1.0, 0.16))
	c.draw_circle(Vector2.ZERO, 150.0, Color(0, 0, 0, 0.25))
	c.draw_set_transform(Vector2.ZERO)
	if run == null:
		return
	_shadow.queue_redraw()
	if run.goal.get("id", "") == "glow":
		var gx: float = run.goal.x * run.sim.p.half_width
		var foot := _on_plate(gx, 0.0)
		var a := 0.22 + 0.06 * sin(_t * 6.0)
		var col := Color(1.0, 0.93, 0.55, a)
		var clear := Color(1.0, 0.93, 0.55, 0.0)
		c.draw_polygon(PackedVector2Array([Vector2(foot.x - 60, -900), Vector2(foot.x + 60, -900), foot + Vector2(118, 0), foot + Vector2(-118, 0)]), PackedColorArray([clear, clear, col, col]))
	if absf(run.sim.p.wind) > 0.3:
		var w := run.sim.p.wind
		for i in _wind_lines.size():
			var l := _wind_lines[i]
			l.x += w * l.z * 5.0
			if absf(l.x) > 1050.0:
				l.x = -signf(w) * 1040.0
				l.y = randf_range(-560, 100)
			_wind_lines[i] = l
			var a := clampf(absf(w) * 0.12, 0.0, 0.5)
			c.draw_line(Vector2(l.x, l.y), Vector2(l.x - w * 34.0 * l.z, l.y + sin(_t * 3.0 + i) * 5.0), Color(1, 1, 1, a), 4.0, true)


func _draw_shadow() -> void:
	if run == null:
		return
	var s := run.sim
	var q := s.to_local(s.centroid)
	if absf(q.x) > s.p.half_width:
		return
	var h := clampf(s.surf(q.x) - q.y - 0.25, 0.0, 4.0)
	var k := 1.0 / (1.0 + h)
	_shadow.draw_set_transform(_on_plate(q.x, -0.07), _theta, Vector2(1.0, 0.2))
	_shadow.draw_circle(Vector2.ZERO, 128.0 * s.size * (0.75 + 0.25 * k), Color(0.12, 0.05, 0.3, 0.30 * k))
	for e in run.ents:
		if e.state == Ent.REST:
			_shadow.draw_set_transform(_on_plate(e.x, -0.02), _theta, Vector2(1.0, 0.25))
			_shadow.draw_circle(Vector2.ZERO, e.r * 105.0, Color(0.12, 0.05, 0.3, 0.22))


func _tex(c: Node2D, t: Texture2D, at: Vector2, size: float, rot := 0.0, squash := Vector2.ONE, tint := Color.WHITE) -> void:
	c.draw_set_transform(at, rot, squash * size / t.get_width())
	c.draw_texture(t, -t.get_size() * 0.5, tint)
	c.draw_set_transform(Vector2.ZERO)


func _draw_items() -> void:
	var c := _items
	if run == null:
		return
	var hw := run.sim.p.half_width
	# rim guard
	if run.sim.p.wall > 0.0:
		var left: float = maxf(run.powers.get("guard", 0.0), run.safe)
		var a := 0.75 if left > 1.2 or fmod(left, 0.24) > 0.12 else 0.25
		for s: float in [-1.0, 1.0]:
			var foot := _on_plate(s * (hw - 0.02), -0.02)
			var head := _on_plate(s * (hw + 0.07), 0.82)
			c.draw_line(foot, head, Color(Look.ICE, a * 0.35), 34.0, true)
			c.draw_line(foot, head, Color(Look.ICE, a), 14.0, true)
			c.draw_line(foot.lerp(head, 0.1), foot.lerp(head, 0.9), Color(1, 1, 1, a), 5.0, true)
			c.draw_circle(head, 15.0, Color(Look.GOLD, a))
			c.draw_circle(head + Vector2(-4, -4), 4.5, Color(1, 1, 1, a))
	for e in run.ents:
		var at := px(e.pos)
		if e.state == Ent.REST:
			at = _on_plate(e.x, e.r * 0.9)
		var blink := e.life < 1.6 and fmod(e.life, 0.25) < 0.12
		var fade := 0.35 if blink else 1.0
		if e.state == Ent.FALL and e.x < 90.0 and e.kind != "fly" and absf(e.x) < hw:
			_landing_mark(c, e)
		var pop := clampf(e.age * 6.0, 0.0, 1.0)
		match e.kind:
			"drop":
				var gold := e.tier == 1
				var size := (46.0 if gold else 34.0 + 7.0 * minf(e.value, 3.0)) * pop
				if gold:
					c.draw_circle(at, size * (0.75 + 0.1 * sin(_t * 9.0)), Color(1, 0.8, 0.3, 0.22))
				_tex(c, Look.tex("icons/golddrop.png" if gold else "icons/drop.png"), at, size * 1.35, sin(_t * 3.0 + e.x * 5.0) * 0.12, Vector2.ONE, Color(1, 1, 1, fade))
			"star":
				c.draw_circle(at, 34.0, Color(1, 0.9, 0.4, 0.2))
				_tex(c, Look.tex("icons/star.png"), at, 66.0, _t * 1.6, Vector2.ONE, Color(1, 1, 1, fade))
			"power":
				_tex(c, Look.icon(e.sub), at, 62.0, 0.0, Vector2.ONE, Color(1, 1, 1, fade))
				c.draw_circle(at, 45.0, Color(0.7, 0.9, 1.0, 0.18))
				c.draw_arc(at, 45.0, 0, TAU, 40, Color(0.85, 0.97, 1.0, 0.9 * fade), 4.0, true)
				c.draw_arc(at, 36.0, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.8 * fade), 5.0, true)
			"chest":
				if e.state == Ent.FALL and e.x < 90.0:
					_parachute(c, at)
				c.draw_circle(at, 62.0 + 5.0 * sin(_t * 5.0), Color(1, 0.85, 0.4, 0.18))
				_tex(c, Look.chest_frame(e.tier, 0), at + Vector2(0, -8), 150.0, sin(_t * 8.0) * 0.05 if e.state == Ent.REST else 0.0)
			"chili":
				_tex(c, Look.tex("icons/chili.png"), at, 66.0, sin(_t * 5.0 + e.x) * 0.15, Vector2.ONE, Color(1, 1, 1, fade))
			"bomb":
				var left := e.fuse
				var beat := 1.0 + 0.12 * maxf(0.0, sin(_t * lerpf(26.0, 9.0, clampf(left / 3.0, 0, 1))))
				_tex(c, Look.tex("icons/bomb.png"), at + Vector2(0, -6), 86.0 * beat, 0.0, Vector2.ONE, Color(1, 1, 1).lerp(Color(1, 0.35, 0.3), (beat - 1.0) * 6.0))
				if e.state == Ent.REST:
					c.draw_arc(at, 52.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / 3.0, 0, 1), 32, Look.RED, 5.0, true)
			"fly":
				_tex(c, Look.tex("icons/fly%d.png" % (int(_t * 26.0) % 2)), at + Vector2(0, sin(_t * 13.0) * 3.0), 84.0)
			"meatball":
				_tex(c, Look.tex("icons/meatball.png"), at, 104.0, e.x / e.r)
			"buddy":
				var hop := absf(sin(_t * 9.0 + e.x)) * minf(absf(e.vx), 1.5) * 9.0
				var sq := 1.0 + 0.09 * sin(_t * 9.0 + e.x)
				_tex(c, Look.tex("icons/slime.png"), at + Vector2(0, -hop + 2), 58.0, _theta if e.state == Ent.REST else 0.0, Vector2(1.0 / sq, sq))
	if _tongue > 0.0:
		var k := sin(_tongue / 0.22 * PI)
		var from := goo.center + Vector2(0, 8)
		var tip := from.lerp(_tongue_to, k)
		c.draw_line(from, tip, Look.PINK, 13.0, true)
		c.draw_circle(tip, 12.0, Look.PINK)


func _landing_mark(c: Node2D, e: Ent) -> void:
	var foot := _on_plate(clampf(e.pos.x, -run.sim.p.half_width, run.sim.p.half_width), 0.0)
	var near := clampf(1.0 - (foot.y - e.pos.y * UNIT) / 900.0, 0.1, 1.0)
	var col := Color(1.0, 0.3, 0.35, 0.65 * near) if e.kind in ["chili", "bomb", "meatball"] else Color(1, 1, 1, 0.30 * near)
	c.draw_set_transform(foot, _theta, Vector2(1.0, 0.28))
	c.draw_arc(Vector2.ZERO, 22.0 + 40.0 * (1.0 - near), 0, TAU, 28, col, 7.0, true)
	c.draw_set_transform(Vector2.ZERO)


func _parachute(c: Node2D, at: Vector2) -> void:
	var top := at + Vector2(sin(_t * 2.0) * 10.0, -150)
	for i in 5:
		var a0 := PI + PI * i / 5.0
		var a1 := PI + PI * (i + 1) / 5.0
		var pts := PackedVector2Array([top])
		for k in 5:
			var a := lerpf(a0, a1, k / 4.0)
			pts.append(top + Vector2(cos(a) * 78.0, sin(a) * 58.0))
		c.draw_colored_polygon(pts, Look.PINK if i % 2 else Look.CREAM)
	for x: float in [-76.0, -30.0, 30.0, 76.0]:
		c.draw_line(top + Vector2(x, 0), at + Vector2(signf(x) * 30.0, -36), Color(1, 1, 1, 0.7), 2.5, true)
