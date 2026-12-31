class_name Menu
extends Control
## Title screen and pause/settings panel.

signal start
signal resume
signal give_up
signal wiped
signal changed

var profile: Profile
var _logo: TextureRect
var _panel: PanelContainer
var _t := 0.0
var _mode := ""
var _wipe := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func title(p: Profile) -> void:
	profile = p
	_mode = "title"
	visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.clear(self)
	_logo = Ui.image(Look.tex("title.png"), 100)
	_logo.size = Vector2(1000, 420)
	add_child(_logo)
	var b := Ui.button("PLAY" if p.runs == 0 else "CONTINUE", func() -> void: start.emit(), Look.GREEN, 60)
	b.custom_minimum_size = Vector2(460, 120)
	add_child(b)
	b.reset_size()
	b.position = Vector2((size.x - b.size.x) * 0.5, size.y - 190)
	b.grab_focus()
	var v := Ui.label("v%s" % ProjectSettings.get_setting("application/config/version"), 22, Color(1, 1, 1, 0.6), 600, 6)
	v.position = Vector2(24, size.y - 50)
	add_child(v)


## `in_run`: opened over a running game.
func pause(p: Profile, in_run: bool) -> void:
	profile = p
	_mode = "pause_run" if in_run else "pause"
	_wipe = false
	_build_pause()


func _build_pause() -> void:
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_logo = null
	Ui.clear(self)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.03, 0.14, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	_panel = Ui.panel(Look.DARK, 34, 40)
	_panel.custom_minimum_size.x = 720
	c.add_child(_panel)
	var v := Ui.col(20)
	_panel.add_child(v)
	var h := Ui.label("Paused" if _mode == "pause_run" else "Menu", 54, Color.WHITE, 900)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	for k: Array in [["Sound", "sfx"], ["Music", "music"]]:
		var r := Ui.row(20)
		var l := Ui.label(k[0], 30)
		l.custom_minimum_size.x = 170
		r.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = profile.settings[k[1]]
		s.custom_minimum_size = Vector2(420, 40)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.value_changed.connect(func(x: float) -> void:
			profile.settings[k[1]] = x
			changed.emit())
		r.add_child(s)
		v.add_child(r)
	for k: Array in [["Screen shake", "shake"], ["Fullscreen", "fullscreen"]]:
		var b := Ui.button("%s: %s" % [k[0], "on" if profile.settings[k[1]] else "off"], func() -> void:
			profile.settings[k[1]] = not profile.settings[k[1]]
			changed.emit()
			_build_pause(), Color("6a58a8"), 28, Color.WHITE)
		v.add_child(b)
	v.add_child(Ui.button("Resume" if _mode == "pause_run" else "Back", func() -> void: resume.emit(), Look.GREEN, 38))
	if _mode == "pause_run":
		v.add_child(Ui.button("End run and keep the drops", func() -> void: give_up.emit(), Look.GOLD, 28))
	else:
		v.add_child(Ui.button("Really erase everything?" if _wipe else "Erase progress", func() -> void:
			if _wipe:
				wiped.emit()
			else:
				_wipe = true
				_build_pause(), Look.RED, 24, Color.WHITE))
		v.add_child(Ui.button("Quit game", func() -> void: get_tree().quit(), Look.MUTED, 24))


func close() -> void:
	visible = false
	Ui.clear(self)
	_logo = null


func _process(dt: float) -> void:
	_t += dt
	if _logo:
		_logo.position = Vector2((size.x - 1000) * 0.5, 40 + sin(_t * 1.6) * 8.0)
