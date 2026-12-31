class_name Ui
extends RefCounted
## Builders for the menus, so every button and label looks and moves the same.

static var click := Callable()   ## set by Main: plays the click sound


static func label(text: String, size := 28, color := Color.WHITE, weight := 800, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Look.font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Look.INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, action: Callable, color := Look.GREEN, size := 32, ink := Look.INK) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", Look.font(900))
	b.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	style(b, color)
	b.pressed.connect(func() -> void:
		if click.is_valid():
			click.call()
		action.call())
	bouncy(b)
	return b


static func style(b: Button, color: Color, radius := 20, pad := 16) -> void:
	var up := Look.box(color, radius, 0, Color.TRANSPARENT, pad)
	up.border_width_bottom = 7
	up.border_color = color.darkened(0.35)
	up.content_margin_left = pad + 14
	up.content_margin_right = pad + 14
	var hi := up.duplicate() as StyleBoxFlat
	hi.bg_color = color.lightened(0.18)
	var down := up.duplicate() as StyleBoxFlat
	down.border_width_bottom = 2
	down.content_margin_top = pad + 5
	down.content_margin_bottom = pad - 5
	var off := up.duplicate() as StyleBoxFlat
	off.bg_color = color.lerp(Look.PANEL, 0.72)
	off.border_color = off.bg_color.darkened(0.3)
	var focus := Look.box(Color.TRANSPARENT, radius, 4, Color(1, 1, 1, 0.8), pad)
	focus.draw_center = false
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", hi)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_stylebox_override("focus", focus)


## Grows a little under the mouse.
static func bouncy(c: Control, amount := 1.05) -> void:
	c.resized.connect(func() -> void: c.pivot_offset = c.size * 0.5)
	var to := func(k: float) -> void:
		if c.is_inside_tree():
			c.create_tween().tween_property(c, "scale", Vector2.ONE * k, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	c.mouse_entered.connect(to.bind(amount))
	c.mouse_exited.connect(to.bind(1.0))


static func panel(color := Look.PANEL, radius := 28, pad := 24, border := Color("5a4699")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Look.box(color, radius, 4, border, pad))
	return p


static func row(gap := 12) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func col(gap := 12) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func image(t: Texture2D, size: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func clear(c: Node) -> void:
	for n in c.get_children():
		c.remove_child(n)
		n.queue_free()


static func pop_in(c: Control, delay := 0.0, from := 0.7) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * from
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	t.tween_property(c, "modulate:a", 1.0, 0.15).set_delay(delay)
