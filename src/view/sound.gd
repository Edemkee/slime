class_name Sound
extends Node
## Sound effects and layered music. The run music has three stems in lockstep; the hotter the slime, the more play.

const STEMS := ["music_base", "music_mid", "music_hot"]
var sfx_volume := 0.8
var music_volume := 0.6
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _stems: Array[AudioStreamPlayer] = []
var _want := [1.0, 0.0, 0.0]
var _last := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for s: String in STEMS:
		var p := AudioStreamPlayer.new()
		var w := load("res://assets/audio/%s.wav" % s) as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		p.stream = w
		p.volume_db = -60.0
		add_child(p)
		_stems.append(p)
	for p in _stems:
		p.play()


func play(id: String, pitch := 1.0, volume := 1.0) -> void:
	if sfx_volume <= 0.01:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -1000)) < 25:
		return
	_last[id] = now
	if not _cache.has(id):
		_cache[id] = load("res://assets/audio/%s.wav" % id)
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _cache[id]
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(sfx_volume * volume)
	p.play()


## 0 = menu, up to 1 = everything.
func intensity(in_run: bool, heat: float) -> void:
	_want = [1.0, 1.0 if in_run else 0.0, smoothstep(0.35, 0.8, heat) if in_run else 0.0]


func _process(dt: float) -> void:
	for i in _stems.size():
		var p := _stems[i]
		var now := db_to_linear(p.volume_db)
		var to: float = _want[i] * music_volume * 0.7
		p.volume_db = linear_to_db(maxf(0.0005, lerpf(now, to, 1.0 - exp(-2.5 * dt))))
