class_name Profile
extends RefCounted
## Everything that survives a run: wallet, upgrades, perks, challenges, records. Saved as one JSON file.

const VERSION := 1
const PATH := "user://slime.json"

var drops := 0
var jelly := 0
var upgrades := {}          ## id -> level
var perks := {}
var challenges: Array = []  ## finished ids
var maxed: Array = []       ## upgrades that were maxed at least once
var best_level := 0         ## ever
var climb_level := 0        ## best since the last ascension
var best_score := 0
var best_drops := 0
var best_time := 0.0
var runs := 0
var ascensions := 0
var served := false
var play_seconds := 0.0
var hat := "none"
var evolutions: Array = []
var settings := {"sfx": 0.8, "music": 0.6, "shake": true, "fullscreen": false}
var seen: Array = []        ## upgrades already shown, for the NEW badge
var save_path := PATH
var can_save := true


func level_of(id: String) -> int:
	return int(upgrades.get(id, 0))


func perk_of(id: String) -> int:
	return int(perks.get(id, 0))


func make_stats() -> Stats:
	var s := Stats.new()
	for u: Dictionary in Catalog.UPGRADES:
		if level_of(u.id) > 0:
			s.add("up", u.fx, level_of(u.id))
	for u: Dictionary in Catalog.PERKS:
		if perk_of(u.id) > 0:
			s.add("perk", u.fx, perk_of(u.id))
	for c: Dictionary in Catalog.CHALLENGES:
		if c.id in challenges:
			s.add("perk", c.prize)
	return s


func visible_upgrades() -> Array:
	return Catalog.UPGRADES.filter(func(u: Dictionary) -> bool: return best_level >= u.need)


## Best level at which the next hidden upgrade appears, or 0.
func next_unlock() -> int:
	for u: Dictionary in Catalog.UPGRADES:
		if best_level < u.need:
			return u.need
	return 0


func cost(u: Dictionary) -> int:
	return Catalog.upgrade_cost(u, level_of(u.id), 0.08 * perk_of("r_cheap"))


func can_buy(u: Dictionary) -> bool:
	return best_level >= u.need and level_of(u.id) < u.max and drops >= cost(u)


func buy(u: Dictionary) -> bool:
	if not can_buy(u):
		return false
	drops -= cost(u)
	upgrades[u.id] = level_of(u.id) + 1
	if level_of(u.id) >= u.max and not u.id in maxed:
		maxed.append(u.id)
	return true


func can_buy_perk(u: Dictionary) -> bool:
	return perk_of(u.id) < u.max and jelly >= Catalog.perk_cost(u, perk_of(u.id))


func buy_perk(u: Dictionary) -> bool:
	if not can_buy_perk(u):
		return false
	jelly -= Catalog.perk_cost(u, perk_of(u.id))
	perks[u.id] = perk_of(u.id) + 1
	return true


func jelly_reward() -> int:
	return Catalog.jelly_for(climb_level, 0.15 * perk_of("r_jelly"))


func ascend() -> int:
	var gain := jelly_reward()
	if gain <= 0:
		return 0
	jelly += gain
	ascensions += 1
	drops = 0
	climb_level = 0
	var keep := perk_of("r_keep")
	for id: String in upgrades.keys():
		upgrades[id] = mini(upgrades[id], keep)
		if upgrades[id] <= 0:
			upgrades.erase(id)
	return gain


func challenges_open() -> bool:
	return ascensions > 0


## Books a finished run. Returns what was new, for the results screen.
func finish(run: Run) -> Dictionary:
	var news := {"level": run.level, "drops": int(run.drops), "score": int(run.score), "best_level": false, "best_score": false, "hats": [], "unlocks": []}
	runs += 1
	play_seconds += run.time
	drops += int(run.drops)
	best_drops = maxi(best_drops, int(run.drops))
	best_time = maxf(best_time, run.time)
	for id in run.evolved:
		if not id in evolutions:
			evolutions.append(id)
	if int(run.score) > best_score:
		best_score = int(run.score)
		news.best_score = true
	if run.challenge.is_empty():
		climb_level = maxi(climb_level, run.level)
		if run.level > best_level:
			news.best_level = true
			for u: Dictionary in Catalog.UPGRADES:
				if u.need > best_level and u.need <= run.level:
					news.unlocks.append(u)
			for h: Dictionary in Catalog.HATS:
				if h.level > best_level and h.level <= run.level:
					news.hats.append(h)
			best_level = run.level
		if run.served:
			served = true
	elif run.new_challenge_done and not run.challenge.id in challenges:
		challenges.append(run.challenge.id)
		news.challenge = run.challenge
	return news


## 0..1: upgrades maxed at least once, perks, challenges, evolutions, hats and the final level.
func completion() -> float:
	var done := 0
	var total := 0
	total += Catalog.UPGRADES.size() + Catalog.CHALLENGES.size() + Catalog.EVOLUTIONS.size() + 1
	done += maxed.size() + challenges.size() + evolutions.size() + (1 if served else 0)
	for u: Dictionary in Catalog.PERKS:
		total += u.max
		done += perk_of(u.id)
	for h: Dictionary in Catalog.HATS:
		total += 1
		done += 1 if best_level >= h.level else 0
	return float(done) / total


# --- storage ----------------------------------------------------------------

const _FIELDS := ["drops", "jelly", "upgrades", "perks", "challenges", "maxed", "best_level", "climb_level", "best_score",
	"best_drops", "best_time", "runs", "ascensions", "served", "play_seconds", "hat", "evolutions", "settings", "seen"]


func to_dict() -> Dictionary:
	var d := {"version": VERSION}
	for f: String in _FIELDS:
		d[f] = get(f)
	return d


func from_dict(d: Dictionary) -> void:
	for f: String in _FIELDS:
		if not d.has(f):
			continue
		var mine: Variant = get(f)
		var v: Variant = d[f]
		if mine is int and (v is float or v is int):
			set(f, int(v))
		elif mine is float and (v is float or v is int):
			set(f, float(v))
		elif typeof(mine) == typeof(v):
			if f == "settings":
				settings.merge(v, true)
			else:
				set(f, v)
	# A hand-edited or damaged file must not hand out more than exists.
	upgrades = _clamp_levels(upgrades, Catalog.UPGRADES)
	perks = _clamp_levels(perks, Catalog.PERKS)
	challenges = challenges.filter(func(id: Variant) -> bool: return not Catalog.find(Catalog.CHALLENGES, str(id)).is_empty())
	drops = maxi(drops, 0)
	jelly = maxi(jelly, 0)


func _clamp_levels(src: Dictionary, list: Array) -> Dictionary:
	var out := {}
	for u: Dictionary in list:
		var v: Variant = src.get(u.id, 0)
		if (v is float or v is int) and int(v) > 0:
			out[u.id] = clampi(int(v), 0, u.max)
	return out


func save() -> void:
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		can_save = false
		return
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	can_save = DirAccess.rename_absolute(tmp, save_path) == OK


func load_file() -> bool:
	for path: String in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
			from_dict(json.data)
			return true
	return false
