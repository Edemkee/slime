class_name Cards
extends Control
## The chest: it hops up, flies open, and three cards jump out.

signal picked(index: int)
signal rerolled

var _shade: ColorRect
var _chest: TextureRect
var _row: HBoxContainer
var _title: Label
var _reroll: Button
var _tier := 0
var _t := -1.0
var _ready_at := 0.0
var _count := 0
var _shine: Node2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade = ColorRect.new()
	_shade.color = Color(0.06, 0.03, 0.14, 0.72)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_shine = Node2D.new()
	_shine.draw.connect(_draw_shine)
	add_child(_shine)
	_chest = Ui.image(Look.chest_frame(0, 0), 380)
	add_child(_chest)
	_title = Ui.label("", 54, Look.GOLD, 900, 14)
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_row = Ui.row(34)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)
	_reroll = Ui.button("", func() -> void: rerolled.emit(), Look.BLUE, 28)
	add_child(_reroll)
	visible = false


func open(run: Run, tier: int, again := false) -> void:
	visible = true
	_tier = tier
	_count = run.cards.size()
	Ui.clear(_row)
	_reroll.visible = false
	_title.text = ""
	_t = 0.0 if not again else 0.62
	_chest.texture = Look.chest_frame(tier, 0)
	_layout()
	if again:
		_deal(run)
	else:
		get_tree().create_timer(0.62).timeout.connect(func() -> void:
			if visible and not run.cards.is_empty():
				_deal(run))


func close() -> void:
	visible = false
	_t = -1.0


func _layout() -> void:
	_chest.size = Vector2(380, 380)
	_chest.position = Vector2(size.x * 0.5 - 190, size.y - 400)


func _deal(run: Run) -> void:
	_title.text = ["A chest!", "A silver chest!", "A golden chest!"][_tier]
	_title.reset_size()
	_title.position = Vector2((size.x - _title.size.x) * 0.5, 60)
	_ready_at = Time.get_ticks_msec() + 220
	for i in run.cards.size():
		_row.add_child(_card(run, i))
	_row.reset_size()
	_row.position = Vector2((size.x - _row.size.x) * 0.5, 170)
	for i in _row.get_child_count():
		Ui.pop_in(_row.get_child(i), 0.07 * i, 0.3)
	_reroll.visible = run.rerolls > 0
	_reroll.text = "Reroll (%d)  R" % run.rerolls
	_reroll.reset_size()
	_reroll.position = Vector2(size.x * 0.5 + 260, size.y - 150)


func _card(run: Run, i: int) -> Control:
	var c := run.cards[i]
	var rar: Dictionary = Catalog.RARITIES[c.rarity]
	var b := Button.new()
	b.custom_minimum_size = Vector2(330, 440)
	b.focus_mode = Control.FOCUS_NONE
	var st := Look.box(Look.PANEL.lerp(rar.color, 0.12), 30, 7, rar.color, 20)
	st.shadow_color = Color(rar.color, 0.35)
	st.shadow_size = 14 + 8 * int(c.rarity)
	var hi := st.duplicate() as StyleBoxFlat
	hi.bg_color = Look.PANEL_HI.lerp(rar.color, 0.22)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hi)
	b.add_theme_stylebox_override("pressed", hi)
	Ui.bouncy(b, 1.06)
	b.pressed.connect(func() -> void: _pick(i))
	var v := Ui.col(8)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var tag := Ui.label("EVOLUTION" if c.evo else String(rar.name).to_upper(), 22, rar.color, 900)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)
	v.add_child(Ui.image(Look.icon(c.id), 160))
	var n := Ui.label(c.name, 34, Color.WHITE, 900)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var d := Ui.label(c.desc, 24, Look.MUTED.lightened(0.3), 600)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d)
	var max_level: int = Catalog.find(Catalog.LOOT, c.id).get("max", 1)
	var foot := "NEW" if c.level == 1 and not c.evo else ("" if c.evo else "Level %d / %d" % [c.level, max_level])
	var recipe := _recipe_hint(run, c.id)
	var f := Ui.label("%s%s" % [foot, recipe], 20, Look.GOLD if c.level == 1 else Color.WHITE, 800)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(f)
	var key := Ui.label(str(i + 1), 24, Color(1, 1, 1, 0.45), 900)
	key.position = Vector2(20, 14)
	b.add_child(key)
	return b


## With the Recipe Book the card says which partner would let it evolve.
func _recipe_hint(run: Run, id: String) -> String:
	if not run.recipes:
		return ""
	for ev: Dictionary in Catalog.EVOLUTIONS:
		var other := ""
		if ev.from == id:
			other = ev.with
		elif ev.with == id:
			other = ev.from
		if other != "":
			return "   + %s" % Catalog.find(Catalog.LOOT, other).name
	return ""


func _pick(i: int) -> void:
	if Time.get_ticks_msec() < _ready_at or i >= _count or _row.get_child_count() == 0:
		return
	picked.emit(i)


func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not e.is_pressed() or e.is_echo():
		return
	var k := (e as InputEventKey).keycode
	if k >= KEY_1 and k <= KEY_4:
		_pick(k - KEY_1)
	elif k == KEY_R and _reroll.visible:
		rerolled.emit()


func _process(dt: float) -> void:
	if _t < 0.0:
		return
	_t += dt
	_chest.texture = Look.chest_frame(_tier, clampi(int(_t * 20.0), 0, 13))
	_shine.queue_redraw()


func _draw_shine() -> void:
	if _t < 0.35:
		return
	var at := Vector2(size.x * 0.5, size.y - 235)
	var a := minf((_t - 0.35) * 2.0, 1.0)
	var col: Color = [Look.GOLD, Look.ICE, Look.PURPLE][_tier]
	for i in 12:
		var r := TAU * i / 12 + _t * 0.35
		var p := PackedVector2Array([at, at + Vector2.from_angle(r - 0.09) * 900.0, at + Vector2.from_angle(r + 0.09) * 900.0])
		_shine.draw_polygon(p, PackedColorArray([Color(col, 0.4 * a), Color(col, 0.0), Color(col, 0.0)]))
