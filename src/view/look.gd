class_name Look
extends RefCounted
## Colours, textures and the text style shared by the world and the menus.

const GREEN := Color("5be37d")
const GOLD := Color("ffc23d")
const RED := Color("ff4d5e")
const PINK := Color("ff8fb8")
const PURPLE := Color("a66bff")
const BLUE := Color("4fb3ff")
const ICE := Color("bfeaff")
const CREAM := Color("fff3dd")
const DARK := Color("241a3d")
const PANEL := Color("33265a")
const PANEL_HI := Color("453478")
const INK := Color("150e29")
const MUTED := Color("b5a8dc")

const ICONS := {
	"sticky": "sticky", "cool": "cool", "juicy": "drop", "hop": "hop", "rain": "cloud", "plate": "plate", "magnet": "magnet",
	"pantry": "jar", "steady": "dumbbell", "nose": "chest", "thick": "shield", "spring": "spring", "combo": "x", "bubble": "bubble",
	"buddy": "slime", "linger": "hourglass", "clover": "clover", "gold": "coin", "reroll": "dice",
	"r_grip": "sticky", "r_calm": "ice", "r_value": "golddrop", "r_cheap": "tag", "r_turbo": "clock", "r_head": "flag", "r_keep": "heart",
	"r_chest": "chest", "r_saves": "ring", "r_choice": "cards", "r_recipe": "book", "r_jelly": "jelly",
	"toes": "toes", "chill": "pill", "dish": "plate", "wrist": "dumbbell", "pull": "magnet", "sweet": "candy", "dance": "cloud", "ling": "slime",
	"frog": "frog", "aura": "ice", "float": "ring", "coil": "spring", "map": "map", "chef": "chef",
	"glue": "sticky", "zero": "snow", "parade": "slime", "vacuum": "frog", "feast": "golddrop", "platter": "plate",
	"freeze": "snow", "guard": "fence", "frenzy": "candy", "slow": "clock", "star": "star",
	"glow": "star", "stars": "star", "tag": "flag", "air": "hop", "flies": "fly", "gust": "wind", "clean": "chili",
	"saucer": "plate", "butter": "butter", "spice": "chili", "bigblob": "slime", "windy": "wind", "diet": "apple", "dark": "candle",
	"moon": "moon", "balls": "meatball", "rush": "clock",
}

static var _cache := {}
static var _fonts := {}


## Static caches outlive the renderer, and freeing them after it crashes the game on exit.
static func clear() -> void:
	_cache.clear()
	_fonts.clear()


static func tex(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load("res://assets/art/" + path)
	return _cache[path]


static func icon(id: String) -> Texture2D:
	var file: String = ICONS.get(id, id)
	if file == "chest":
		return chest_frame(0, 0)
	return tex("icons/%s.png" % file)


static func chest_frame(tier: int, frame: int) -> AtlasTexture:
	var key := "chest%d_%d" % [tier, frame]
	if not _cache.has(key):
		var a := AtlasTexture.new()
		a.atlas = tex("chest%d.png" % tier)
		a.region = Rect2(frame * 256, 0, 256, 256)
		_cache[key] = a
	return _cache[key]


static func font(weight := 800) -> Font:
	if not _fonts.has(weight):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Inter.woff2")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		f.spacing_glyph = 0
		_fonts[weight] = f
	return _fonts[weight]


## 1234567 -> "1.23M"
static func num(v: float) -> String:
	if v < 10000.0:
		return str(int(v))
	var units := ["K", "M", "B", "T", "Qa", "Qi"]
	var i := -1
	while v >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	return ("%.0f%s" if v >= 100.0 else "%.1f%s" if v >= 10.0 else "%.2f%s") % [v, units[i]]


static func box(color: Color, radius := 22, border := 0, border_color := Color.TRANSPARENT, pad := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.set_content_margin_all(pad)
	s.corner_detail = 10
	return s
