class_name Hud
extends Control
## Everything on screen during a run, drawn in one place.

var run: Run
var profile: Profile
var _drops := 0.0
var _pulse := 0.0
var _combo_pop := 0.0
var _last_combo := 0
var _banner := ""
var _banner_sub := ""
var _banner_t := 9.0
var _banner_color := Color.WHITE
var _hint := ""
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func start(r: Run) -> void:
	run = r
	_drops = r.drops
	_banner_t = 9.0
	_last_combo = 0


func banner(text: String, sub := "", color := Color.WHITE) -> void:
	_banner = text
	_banner_sub = sub
	_banner_color = color
	_banner_t = 0.0


func hint(text: String) -> void:
	_hint = text


func _process(dt: float) -> void:
	_t += dt
	_banner_t += dt
	if run == null or not visible:
		return
	if run.drops > _drops + 0.5:
		_pulse = 1.0
	_drops = lerpf(_drops, run.drops, 1.0 - exp(-12.0 * dt))
	_pulse = maxf(0.0, _pulse - dt * 5.0)
	if run.combo > _last_combo:
		_combo_pop = 1.0
	_last_combo = run.combo
	_combo_pop = maxf(0.0, _combo_pop - dt * 5.0)
	queue_redraw()


## Text. Animate it with `zoom`, never with `size`: every new size makes the font redraw all its letters,
## which froze the game for more than a second on a 4K screen.
func _str(at: Vector2, body: String, size: int, color := Color.WHITE, align := 0, outline := 10, weight := 900, zoom := 1.0) -> float:
	var f := Look.font(weight)
	var w := f.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_set_transform(at, 0.0, Vector2.ONE * zoom)
	var from := Vector2(-w * 0.5 * align, 0)
	if outline > 0:
		draw_string_outline(f, from, body, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(Look.INK, color.a))
	draw_string(f, from, body, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	draw_set_transform(Vector2.ZERO)
	return w


func _bar(r: Rect2, k: float, color: Color, back := Color(0.08, 0.05, 0.16, 0.75)) -> void:
	draw_style_box(Look.box(back, int(r.size.y * 0.5), 0, back, 0), r)
	k = clampf(k, 0.0, 1.0)
	if k > 0.01:
		var inner := r.grow(-4.0)
		inner.size.x = maxf(inner.size.y, inner.size.x * k)
		draw_style_box(Look.box(color, int(inner.size.y * 0.5), 0, color, 0), inner)


func _icon(t: Texture2D, at: Vector2, size: float, tint := Color.WHITE) -> void:
	draw_texture_rect(t, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)


func _draw() -> void:
	if run == null:
		return
	var w := size.x
	var mid := w * 0.5
	# drops, score
	_icon(Look.tex("icons/drop.png"), Vector2(58, 60), 84.0 + 14.0 * _pulse)
	_str(Vector2(104, 80), Look.num(_drops), 54, Look.GREEN, 0, 10, 900, 1.0 + 0.11 * _pulse)
	_str(Vector2(34, 132), "Score %s" % Look.num(run.score), 26, Look.MUTED, 0, 8, 700)
	if run.combo > 1:
		var m := run.combo_mult()
		var c := Look.GOLD if m >= run.combo_cap() - 0.001 else Color.WHITE
		_str(Vector2(34, 184), "x%.1f" % m, 42, c, 0, 10, 900, 1.0 + 0.28 * _combo_pop)
		_bar(Rect2(166, 160, 130, 16), run.combo_left / 3.5, c)
	# level
	var l := run.level
	var goal_text := " / %d" % run.challenge.goal if not run.challenge.is_empty() else ""
	_str(Vector2(mid, 70), "Level %d%s" % [l, goal_text], 52, Color.WHITE, 1, 12)
	var frac := fmod(run.depth(), 1.0)
	_bar(Rect2(mid - 170, 88, 340, 22), frac, Color("5be37d").lerp(Look.RED, run.heat()))
	_str(Vector2(mid, 136), run.challenge.get("name", Catalog.ZONES[Catalog.zone_index(l)].name), 24, Look.MUTED, 1, 8, 700)
	# chest meter
	if run.stats.val("chest_rate") > 0:
		_icon(Look.chest_frame(0, 0), Vector2(mid - 195, 172), 64.0)
		_bar(Rect2(mid - 160, 158, 320, 18), run.chest_meter / run.chest_need, Look.GOLD)
	# saves and hop
	var x := w - 60.0
	for i in run.saves_left:
		_icon(Look.tex("icons/ring.png"), Vector2(x, 60), 76.0)
		x -= 78.0
	if run.stats.val("hop") > 0:
		var at := Vector2(w - 66, 150)
		var k := 1.0 - run.hop_ready / run.hop_cooldown()
		draw_circle(at, 44.0, Color(0.08, 0.05, 0.16, 0.7))
		_icon(Look.tex("icons/hop.png"), at, 70.0, Color.WHITE if k >= 1.0 else Color(1, 1, 1, 0.35))
		draw_arc(at, 44.0, -PI * 0.5, -PI * 0.5 + TAU * k, 40, Look.GREEN if k >= 1.0 else Look.MUTED, 6.0, true)
		_str(at + Vector2(-96, 9), "click", 22, Color.WHITE if k >= 1.0 else Color(1, 1, 1, 0.3), 1, 6, 700)
	# active powerups
	var py := 236.0
	for id: String in run.powers:
		var at := Vector2(w - 66, py)
		draw_circle(at, 40.0, Color(0.08, 0.05, 0.16, 0.7))
		_icon(Look.icon(id), at, 58.0)
		draw_arc(at, 40.0, -PI * 0.5, -PI * 0.5 + TAU * run.powers[id] / run.power_len[id], 40, Look.BLUE, 7.0, true)
		_str(at + Vector2(-54, 9), Catalog.find(Catalog.POWERUPS, id).name, 24, Color.WHITE, 2, 7, 800)
		py += 92.0
	if run.burn > 0.0:
		_icon(Look.tex("icons/chili.png"), Vector2(w - 66, py), 64.0)
		_str(Vector2(w - 120, py + 9), "Burned: slippery!", 24, Look.RED, 2, 7, 800)
	# loot
	var lx := 52.0
	var ly := size.y - 52.0
	for id: String in run.loot:
		var evo := false
		for ev: Dictionary in Catalog.EVOLUTIONS:
			if ev.from == id and ev.id in run.evolved:
				evo = true
		draw_style_box(Look.box(Color(0.1, 0.07, 0.2, 0.75), 16, 3, Look.GOLD if evo else Color("5a4699"), 0), Rect2(lx - 36, ly - 36, 72, 72))
		_icon(Look.icon(id), Vector2(lx, ly - 4), 56.0)
		_str(Vector2(lx + 32, ly + 34), str(run.loot[id]), 24, Look.GOLD if evo else Color.WHITE, 2, 7)
		lx += 82.0
	# goal
	if not run.goal.is_empty():
		var g := run.goal
		var r := Rect2(28, 214, 500, 86)
		draw_style_box(Look.box(Color(0.12, 0.08, 0.25, 0.85), 20, 3, Look.GOLD, 0), r)
		_icon(Look.icon(g.id), r.position + Vector2(46, 42), 66.0)
		var progress := "" if g.id in ["gust", "clean"] else "  %s/%s" % ["%.1f" % g.done if g.id in ["glow", "air"] else str(int(g.done)), str(int(g.need))]
		_str(r.position + Vector2(90, 38), g.desc + progress, 26, Color.WHITE, 0, 0, 800)
		_bar(Rect2(r.position + Vector2(90, 54), Vector2(384, 18)), g.left / g.time, Look.GOLD if g.left > 3.0 else Look.RED)
	# banner
	if _banner_t < 1.9:
		var k := minf(_banner_t * 5.0, 1.0)
		var a := clampf((1.9 - _banner_t) * 3.0, 0.0, 1.0)
		var zoom := lerpf(1.63, 1.0, 1.0 - pow(1.0 - k, 3.0))
		_str(Vector2(mid, size.y * 0.40), _banner, 92, Color(_banner_color, a * k), 1, 20, 900, zoom)
		if _banner_sub != "":
			_str(Vector2(mid, size.y * 0.40 + 58), _banner_sub, 34, Color(1, 1, 1, a * k), 1, 10, 800)
	if _hint != "":
		_str(Vector2(mid, size.y - 60), _hint, 34, Color(1, 1, 1, 0.75 + 0.25 * sin(_t * 4.0)), 1, 10, 800)
