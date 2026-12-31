class_name GooView
extends Node2D
## Draws the slime: silhouette into a small viewport, jelly shader on top, then face and hat.
## Works in world units scaled by the parent; reads the outline it is given and never touches the simulation.

const SCALE := 1.0                      ## mask pixels per screen pixel
const AREA := Rect2(-1320, -960, 2640, 1560)   ## around the pivot, in screen pixels
const UNIT := 120.0

var outline := PackedVector2Array()     ## smooth outline in pixels around the pivot
var center := Vector2.ZERO
var top := Vector2.ZERO
var velocity := Vector2.ZERO
var fear := 0.0                         ## 0 calm .. 1 panicking
var heat := 0.0
var frost := 0.0
var burn := 0.0
var tilt := 0.0
var size := 1.0
var dead := false
var star := false
var hat := "none"

var _vp: SubViewport
var _shape: Node2D
var _skin: ColorRect
var _mat: ShaderMaterial
var _face: Node2D
var _t := 0.0
var _blink := 2.0
var _happy := 0.0
var _look := Vector2.ZERO
var _hat_rot := 0.0
var _hat_v := 0.0


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(AREA.size * SCALE)
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.disable_3d = true
	add_child(_vp)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = AREA.size * SCALE
	_vp.add_child(bg)
	_shape = Node2D.new()
	_shape.scale = Vector2.ONE * SCALE
	_shape.position = -AREA.position * SCALE
	_shape.draw.connect(_draw_shape)
	_vp.add_child(_shape)
	var soft := SubViewport.new()
	soft.size = Vector2i(AREA.size * SCALE * 0.5)
	soft.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	soft.disable_3d = true
	add_child(soft)
	var pass_rect := ColorRect.new()
	pass_rect.size = soft.size
	var blur := ShaderMaterial.new()
	blur.shader = load("res://src/view/blur.gdshader")
	blur.set_shader_parameter("mask", _vp.get_texture())
	blur.set_shader_parameter("px", Vector2.ONE / Vector2(_vp.size))
	pass_rect.material = blur
	soft.add_child(pass_rect)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/view/goo.gdshader")
	_mat.set_shader_parameter("mask", _vp.get_texture())
	_mat.set_shader_parameter("soft", soft.get_texture())
	_mat.set_shader_parameter("px", Vector2.ONE / Vector2(_vp.size))
	_skin = ColorRect.new()
	_skin.material = _mat
	_skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_skin)
	_face = Node2D.new()
	_face.draw.connect(_draw_face)
	add_child(_face)


## Closed Catmull-Rom through the particle ring.
static func smooth(ring: PackedVector2Array, steps := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ring.size()
	for i in n:
		var a := ring[(i + n - 1) % n]
		var b := ring[i]
		var c := ring[(i + 1) % n]
		var d := ring[(i + 2) % n]
		for k in steps:
			var t := float(k) / steps
			out.append(b.cubic_interpolate(c, a, d, t))
	return out


func set_ring(ring: PackedVector2Array) -> void:
	var px := PackedVector2Array()
	for q in ring:
		px.append(q * UNIT)
	outline = smooth(px)
	center = Vector2.ZERO
	for q in outline:
		center += q
	center /= outline.size()
	top = Vector2(center.x, INF)
	for q in outline:
		if absf(q.x - center.x) < 26.0 * size and q.y < top.y:
			top.y = q.y
	if top.y == INF:
		top.y = center.y


func smile(seconds := 0.45) -> void:
	_happy = maxf(_happy, seconds)


func _process(dt: float) -> void:
	_t += dt
	_happy = maxf(0.0, _happy - dt)
	_blink -= dt
	if _blink < -0.13:
		_blink = randf_range(1.2, 4.0)
	_look = _look.lerp((velocity * 0.35).limit_length(1.0), 1.0 - exp(-9.0 * dt))
	_hat_v += ((-velocity.x * 0.10 + tilt - _hat_rot) * 90.0 - _hat_v * 7.0) * dt
	_hat_rot += _hat_v * dt
	if outline.is_empty():
		return
	var box := Rect2(outline[0], Vector2.ZERO)
	for q in outline:
		box = box.expand(q)
	box = box.grow(8.0).intersection(AREA)
	_skin.position = box.position
	_skin.size = box.size
	_mat.set_shader_parameter("region", Vector4((box.position.x - AREA.position.x) / AREA.size.x, (box.position.y - AREA.position.y) / AREA.size.y, box.size.x / AREA.size.x, box.size.y / AREA.size.y))
	var warm := smoothstep(0.35, 1.0, heat)
	var body := Look.GREEN.lerp(Color("ffd23f"), minf(warm * 1.6, 1.0)).lerp(Color("ff7a3d"), clampf(warm * 1.8 - 0.8, 0.0, 1.0))
	var deep := Color("127a5c").lerp(Color("b5651d"), minf(warm * 1.6, 1.0)).lerp(Color("a8232f"), clampf(warm * 1.8 - 0.8, 0.0, 1.0))
	if burn > 0.0:
		body = body.lerp(Look.RED, 0.6 + 0.3 * sin(_t * 22.0))
	if star:
		body = Color.from_hsv(fmod(_t * 0.7, 1.0), 0.45, 1.0)
		deep = Color.from_hsv(fmod(_t * 0.7 + 0.1, 1.0), 0.7, 0.7)
	_mat.set_shader_parameter("body", body)
	_mat.set_shader_parameter("deep", deep)
	_mat.set_shader_parameter("frost", frost)
	_mat.set_shader_parameter("time_s", _t)
	_shape.queue_redraw()
	_face.queue_redraw()


func _draw_shape() -> void:
	if outline.size() < 3:
		return
	if Geometry2D.triangulate_polygon(outline).is_empty():   # folded over itself: draw it as a fan of balls
		for i in outline.size():
			_shape.draw_circle(outline[i], 16.0, Color.WHITE)
			_shape.draw_line(outline[i], center, Color.WHITE, 26.0)
	else:
		_shape.draw_colored_polygon(outline, Color.WHITE)


func _draw_face() -> void:
	if outline.is_empty():
		return
	var s := 1.0 + (size - 1.0) * 0.7
	var c := _face
	var mid := center.lerp(top, 0.22) + _look * 7.0 * s
	if hat != "none":
		var tx := Look.tex("hats/%s.png" % hat)
		var hs := 0.55 * s
		c.draw_set_transform(top + Vector2(0, 7), _hat_rot, Vector2(hs, hs))
		c.draw_texture(tx, Vector2(-96, -152 if hat != "halo" else -178))
	c.draw_set_transform(mid, tilt * 0.6, Vector2(s, s))
	var gap := 17.0
	if dead:
		for k: float in [-1.0, 1.0]:
			c.draw_line(Vector2(k * gap - 7, -7), Vector2(k * gap + 7, 7), Look.INK, 4.5, true)
			c.draw_line(Vector2(k * gap - 7, 7), Vector2(k * gap + 7, -7), Look.INK, 4.5, true)
		c.draw_arc(Vector2(0, 19), 7.0, PI, TAU, 12, Look.INK, 4.0, true)
		return
	if _happy > 0.0 and fear < 0.75:
		for k: float in [-1.0, 1.0]:
			c.draw_arc(Vector2(k * gap, 3), 9.0, PI * 1.08, PI * 1.92, 14, Look.INK, 5.0, true)
		c.draw_circle(Vector2(0, 14), 7.5, Color("7a1f3d"))
		c.draw_circle(Vector2(0, 18), 4.0, Look.PINK)
		return
	var open := 1.0 if _blink > 0.0 else 0.12
	var r := 11.5 + 3.5 * fear
	for k: float in [-1.0, 1.0]:
		var e := Vector2(k * gap, 0)
		c.draw_set_transform(mid + e.rotated(tilt * 0.6) * s, tilt * 0.6, Vector2(s, s * open))
		c.draw_circle(Vector2.ZERO, r + 1.5, Color(0.05, 0.1, 0.12, 0.35))
		c.draw_circle(Vector2.ZERO, r, Color.WHITE)
		var pr := 6.6 - 2.6 * fear
		var jitter := Vector2(sin(_t * 47.0), cos(_t * 39.0)) * fear * 1.1
		var pupil := _look * (r - pr - 1.0) + jitter
		c.draw_circle(pupil, pr, Look.INK)
		c.draw_circle(pupil + Vector2(-pr, -pr) * 0.32, pr * 0.34, Color.WHITE)
	c.draw_set_transform(mid, tilt * 0.6, Vector2(s, s))
	if fear > 0.55:
		c.draw_circle(Vector2(0, 19), 4.5 + 3.0 * fear, Color("7a1f3d"))
	elif burn > 0.0:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(Vector2(-9 + i * 3, 17 + (2.5 if i % 2 else -2.5)))
		c.draw_polyline(pts, Look.INK, 3.5, true)
	else:
		c.draw_arc(Vector2(0, 12), 7.0, 0.15 * PI, 0.85 * PI, 12, Look.INK, 3.5, true)
