class_name Kitchen
extends Control
## Between runs: what the last run brought, the shop, jelly perks, challenges and the wardrobe.

signal play
signal play_challenge(challenge: Dictionary)
signal bought(kind: String)
signal denied
signal ascended(jelly: int)
signal settings_wanted
signal hat_chosen

const TABS := ["Upgrades", "Royal Jelly", "Challenges", "Wardrobe"]

var profile: Profile
var tab := 0
var news := {}

var _top: HBoxContainer
var _tabs: HBoxContainer
var _body: Control
var _side: VBoxContainer
var _detail: VBoxContainer
var _detail_panel: PanelContainer
var _play: Button
var _confirm := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.04, 0.16, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 34)
	add_child(m)
	var v := Ui.col(18)
	m.add_child(v)
	_top = Ui.row(28)
	_top.custom_minimum_size.y = 74
	v.add_child(_top)
	var h := Ui.row(26)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var left := Ui.col(0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(left)
	_tabs = Ui.row(10)
	left.add_child(_tabs)
	var p := Ui.panel(Color(0.17, 0.12, 0.33, 0.96), 26, 20)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(p)
	_body = MarginContainer.new()
	p.add_child(_body)
	_side = Ui.col(18)
	_side.custom_minimum_size.x = 500
	h.add_child(_side)


func open(p: Profile, what_is_new := {}) -> void:
	profile = p
	news = what_is_new
	_confirm = false
	visible = true
	refresh()


func refresh() -> void:
	_fill_top()
	_fill_tabs()
	_fill_side()
	Ui.clear(_body)
	match tab:
		0: _fill_upgrades()
		1: _fill_perks()
		2: _fill_challenges()
		3: _fill_wardrobe()


func _fill_top() -> void:
	Ui.clear(_top)
	_top.add_child(Ui.image(Look.tex("icons/drop.png"), 70))
	_top.add_child(Ui.label(Look.num(profile.drops), 54, Look.GREEN, 900, 12))
	if profile.ascensions > 0 or profile.jelly_reward() > 0:
		_top.add_child(Ui.image(Look.tex("icons/jelly.png"), 70))
		_top.add_child(Ui.label(str(profile.jelly), 54, Look.PURPLE.lightened(0.3), 900, 12))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_child(gap)
	_top.add_child(Ui.label("Best level %d" % profile.best_level, 32, Color.WHITE, 800, 10))
	_top.add_child(Ui.label("Complete %d%%" % int(profile.completion() * 100.0), 32, Look.GOLD, 800, 10))
	_top.add_child(Ui.button("Menu", func() -> void: settings_wanted.emit(), Look.MUTED, 26))


func _fill_tabs() -> void:
	Ui.clear(_tabs)
	for i in TABS.size():
		var open_tab := i == 0 or i == 3 or (i == 1 and (profile.ascensions > 0 or profile.best_level >= Catalog.ASCEND_LEVEL)) or (i == 2 and profile.challenges_open())
		if not open_tab:
			continue
		var b := Ui.button(TABS[i], func() -> void:
			tab = i
			_confirm = false
			refresh(), Look.GREEN if tab == i else Color("6a58a8"), 28, Look.INK if tab == i else Color.WHITE)
		_tabs.add_child(b)
		if i == 1 and (profile.jelly_reward() > 0 or Catalog.PERKS.any(func(u: Dictionary) -> bool: return profile.can_buy_perk(u))):
			_dot(b)
		if i == 0 and Catalog.UPGRADES.any(func(u: Dictionary) -> bool: return profile.can_buy(u)):
			_dot(b)


func _dot(b: Control) -> void:
	var d := Panel.new()
	d.add_theme_stylebox_override("panel", Look.box(Look.RED, 11, 3, Color.WHITE, 0))
	d.size = Vector2(22, 22)
	d.position = Vector2(4, -4)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(d)


func _fill_side() -> void:
	Ui.clear(_side)
	if not news.is_empty():
		var p := Ui.panel(Color(0.17, 0.12, 0.33, 0.96), 26, 22, Look.GOLD if news.best_level else Color("5a4699"))
		var v := Ui.col(6)
		p.add_child(v)
		var head: String = "New best: level %d!" % news.level if news.best_level else "You reached level %d" % news.level
		if news.has("challenge"):
			head = "Challenge done!"
		elif news.get("failed_challenge", false):
			head = "Not this time"
		v.add_child(Ui.label(head, 36, Look.GOLD if news.best_level or news.has("challenge") else Color.WHITE, 900))
		var r := Ui.row(8)
		r.add_child(Ui.image(Look.tex("icons/drop.png"), 40))
		r.add_child(Ui.label("+%s" % Look.num(news.drops), 34, Look.GREEN, 900))
		r.add_child(Ui.label("   Score %s%s" % [Look.num(news.score), "  best!" if news.best_score else ""], 26, Look.GOLD if news.best_score else Look.MUTED, 700))
		v.add_child(r)
		if news.has("challenge"):
			v.add_child(_wrap(news.challenge.prize_text, 24, Look.GREEN))
		for u: Dictionary in news.unlocks:
			v.add_child(Ui.label("New upgrade: %s" % u.name, 24, Look.BLUE.lightened(0.2), 800))
		for u: Dictionary in news.hats:
			v.add_child(Ui.label("New hat: %s" % u.name, 24, Look.PINK, 800))
		_side.add_child(p)
	_detail_panel = Ui.panel(Color(0.17, 0.12, 0.33, 0.96), 26, 22)
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail = Ui.col(10)
	_detail_panel.add_child(_detail)
	_side.add_child(_detail_panel)
	_show_tip()
	_play = Ui.button("PLAY", func() -> void: play.emit(), Look.GREEN, 64)
	_play.custom_minimum_size.y = 128
	_side.add_child(_play)


func _wrap(text: String, size := 24, color := Color.WHITE, weight := 700) -> Label:
	var l := Ui.label(text, size, color, weight)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 100
	return l


func _show_tip() -> void:
	Ui.clear(_detail)
	var next := profile.next_unlock()
	var head := "What next?"
	var text := "Buy upgrades to last longer. Space starts the next run."
	if profile.served:
		text = "The banquet is served! Finish the collection: every upgrade, perk, challenge and evolution."
	elif profile.jelly_reward() > 0:
		text = "Stuck? Ascending trades your upgrades for %d Royal Jelly. Jelly perks stay forever and get you back here faster." % profile.jelly_reward()
	elif next > 0:
		text = "Reach level %d for a new upgrade. Reach level %d to ascend." % [next, Catalog.ASCEND_LEVEL]
	_detail.add_child(Ui.label(head, 32, Color.WHITE, 900))
	_detail.add_child(_wrap(text, 25, Look.MUTED.lightened(0.25), 600))


func _describe(icon: Texture2D, title: String, text: String, extra: Array) -> void:
	Ui.clear(_detail)
	var r := Ui.row(14)
	r.add_child(Ui.image(icon, 96))
	var l := _wrap(title, 34, Color.WHITE, 900)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(l)
	_detail.add_child(r)
	_detail.add_child(_wrap(text, 26, Look.MUTED.lightened(0.3), 600))
	for e: Array in extra:
		_detail.add_child(_wrap(e[0], 26, e[1], 800))


## One tile of any grid.
func _tile(icon: Texture2D, title: String, level: int, max_level: int, price: String, price_icon: String, can: bool, done: bool, tint: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(214, 178)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var edge := Look.GOLD if done else (tint if can else Color("4a3a80"))
	var st := Look.box(Look.PANEL_HI if can else Look.PANEL, 22, 4, edge, 10)
	var hi := st.duplicate() as StyleBoxFlat
	hi.bg_color = Look.PANEL_HI.lightened(0.12)
	hi.border_color = edge.lightened(0.25)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hi)
	b.add_theme_stylebox_override("pressed", hi)
	b.add_theme_stylebox_override("focus", hi)
	Ui.bouncy(b, 1.04)
	var v := Ui.col(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var im := Ui.image(icon, 78)
	im.modulate = Color.WHITE if can or done or level > 0 else Color(0.75, 0.72, 0.9)
	v.add_child(im)
	var n := Ui.label(title, 21, Color.WHITE, 800)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	v.add_child(n)
	if max_level > 1:
		var pips := Control.new()
		pips.custom_minimum_size.y = 12
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.draw.connect(func() -> void:
			var w := minf(15.0, (pips.size.x - 10.0) / max_level)
			var x := (pips.size.x - w * max_level) * 0.5
			for i in max_level:
				pips.draw_rect(Rect2(x + i * w + 1, 2, w - 3, 8), (Look.GOLD if done else tint) if i < level else Color(0, 0, 0, 0.4)))
		v.add_child(pips)
	var r := Ui.row(6)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if price_icon != "" and not done:
		r.add_child(Ui.image(Look.tex("icons/%s.png" % price_icon), 28))
	r.add_child(Ui.label("MAX" if done else price, 24, Look.GOLD if done else (tint.lightened(0.3) if can else Look.MUTED), 900))
	v.add_child(r)
	return b


func _grid(columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


func _buy(ok: bool, b: Button, kind := "buy") -> void:
	if ok:
		bought.emit(kind)
		profile.save()
		refresh()
	else:
		denied.emit()
		var x := b.position.x
		var t := b.create_tween()
		for k: float in [9.0, -9.0, 6.0, -6.0, 0.0]:
			t.tween_property(b, "position:x", x + k, 0.04)


func _fill_upgrades() -> void:
	var g := _grid(5)
	_body.add_child(g)
	for u: Dictionary in Catalog.UPGRADES:
		if profile.best_level < u.need:
			var lock := _tile(Look.tex("icons/jar.png"), "Level %d" % u.need, 0, 1, "locked", "", false, false, Look.MUTED)
			lock.modulate.a = 0.35
			lock.disabled = true
			g.add_child(lock)
			break
		var lv := profile.level_of(u.id)
		var b := _tile(Look.icon(u.id), u.name, lv, u.max, Look.num(profile.cost(u)), "drop", profile.can_buy(u), lv >= u.max, Look.GREEN)
		b.pressed.connect(func() -> void: _buy(profile.buy(u), b))
		var tell := func() -> void:
			var extra := [["Level %d / %d" % [lv, u.max], Color.WHITE]]
			if u.id == "pantry" and lv < u.max:
				var w: Dictionary = Catalog.POWERUPS[lv]
				extra.append(["Next: %s. %s." % [w.name, w.desc], Look.BLUE.lightened(0.2)])
			_describe(Look.icon(u.id), u.name, Catalog.describe(u) + ("" if u.max == 1 else " per level" if "%s" in u.desc else ""), extra)
		b.mouse_entered.connect(tell)
		b.focus_entered.connect(tell)
		g.add_child(b)


func _fill_perks() -> void:
	var v := Ui.col(16)
	_body.add_child(v)
	var g := _grid(4)
	v.add_child(g)
	for u: Dictionary in Catalog.PERKS:
		var lv := profile.perk_of(u.id)
		var b := _tile(Look.icon(u.id), u.name, lv, u.max, str(Catalog.perk_cost(u, lv)), "jelly", profile.can_buy_perk(u), lv >= u.max, Look.PURPLE)
		b.pressed.connect(func() -> void: _buy(profile.buy_perk(u), b, "perk"))
		var tell := func() -> void:
			_describe(Look.icon(u.id), u.name, Catalog.describe(u) + (" per level" if "%s" in u.desc else ""), [["Level %d / %d" % [lv, u.max], Color.WHITE], ["Stays when you ascend", Look.PURPLE.lightened(0.3)]])
		b.mouse_entered.connect(tell)
		b.focus_entered.connect(tell)
		g.add_child(b)
	var p := Ui.panel(Color("3d2370"), 22, 16, Look.PURPLE)
	v.add_child(p)
	var r := Ui.row(18)
	p.add_child(r)
	r.add_child(Ui.image(Look.tex("icons/jelly.png"), 90))
	var gain := profile.jelly_reward()
	var text := "Reach level %d in this climb to ascend." % Catalog.ASCEND_LEVEL
	if gain > 0:
		text = "Ascend for %d Royal Jelly. Drops and upgrades reset; jelly perks, challenges and hats stay." % gain
		if _confirm:
			text = "Sure? Your %s drops and all upgrades will be gone." % Look.num(profile.drops)
	var l := _wrap(text, 26, Color.WHITE, 700)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	var b := Ui.button("Yes, ascend" if _confirm else "ASCEND", func() -> void:
		if not _confirm:
			_confirm = true
			refresh()
		else:
			_confirm = false
			var got := profile.ascend()
			profile.save()
			news = {}
			ascended.emit(got)
			refresh(), Look.PURPLE, 34, Color.WHITE)
	b.disabled = gain <= 0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)


func _fill_challenges() -> void:
	var g := _grid(4)
	_body.add_child(g)
	for c: Dictionary in Catalog.CHALLENGES:
		var done: bool = c.id in profile.challenges
		var b := _tile(Look.icon(c.id), c.name, 0, 1, "Reach level %d" % c.goal, "", not done, false, Look.GOLD if done else Look.BLUE)
		if done:
			var tick := Ui.label("Done", 24, Look.GREEN, 900, 8)
			tick.position = Vector2(14, 8)
			b.add_child(tick)
		b.pressed.connect(func() -> void: play_challenge.emit(c))
		var tell := func() -> void:
			_describe(Look.icon(c.id), c.name, c.desc, [["Goal: reach level %d" % c.goal, Color.WHITE], ["Prize: %s" % c.prize_text, Look.GREEN], ["Click to play. Head Start does not count here.", Look.MUTED]])
		b.mouse_entered.connect(tell)
		b.focus_entered.connect(tell)
		g.add_child(b)


func _fill_wardrobe() -> void:
	var v := Ui.col(16)
	_body.add_child(v)
	var g := _grid(4)
	v.add_child(g)
	for h: Dictionary in Catalog.HATS:
		var own: bool = profile.best_level >= h.level
		var worn: bool = profile.hat == h.id
		var im: Texture2D = Look.tex("icons/slime.png") if h.id == "none" else Look.tex("hats/%s.png" % h.id)
		var b := _tile(im, h.name, 0, 1, "Wearing" if worn else ("Wear" if own else "Level %d" % h.level), "", own, false, Look.GOLD if worn else Look.PINK)
		b.disabled = not own
		b.pressed.connect(func() -> void:
			profile.hat = h.id
			profile.save()
			hat_chosen.emit()
			refresh())
		g.add_child(b)
	var p := Ui.panel(Look.PANEL, 22, 18)
	v.add_child(p)
	var r := Ui.row(40)
	p.add_child(r)
	for t: Array in [["Runs", str(profile.runs)], ["Best time", "%d s" % int(profile.best_time)], ["Best score", Look.num(profile.best_score)], ["Best haul", Look.num(profile.best_drops)], ["Ascensions", str(profile.ascensions)],
			["Upgrades maxed", "%d/%d" % [profile.maxed.size(), Catalog.UPGRADES.size()]], ["Evolutions", "%d/%d" % [profile.evolutions.size(), Catalog.EVOLUTIONS.size()]]]:
		var c := Ui.col(2)
		c.add_child(Ui.label(t[0], 20, Look.MUTED, 700))
		c.add_child(Ui.label(t[1], 30, Color.WHITE, 900))
		r.add_child(c)


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and not e.is_echo() and (e as InputEventKey).keycode in [KEY_SPACE, KEY_ENTER]:
		play.emit()
		get_viewport().set_input_as_handled()
