class_name Stats
extends RefCounted
## Adds up every bonus. Multiplier stats: (1+upgrades)*(1+perks)*(1+loot)*modifier. Additive stats: plain sum.

const GROUPS := ["up", "perk", "loot"]
var _sum := {"up": {}, "perk": {}, "loot": {}}
var _mod := {}
var _cache := {}


func add(group: String, fx: Dictionary, times := 1.0) -> void:
	for k: String in fx:
		_sum[group][k] = _sum[group].get(k, 0.0) + fx[k] * times
	_cache.clear()


func modify(mods: Dictionary) -> void:
	for k: String in mods:
		_mod[k] = _mod.get(k, 1.0) * mods[k]
	_cache.clear()


func val(stat: String) -> float:
	if _cache.has(stat):
		return _cache[stat]
	var v: float
	if stat in Catalog.ADDITIVE:
		v = 0.0
		for g: String in GROUPS:
			v += _sum[g].get(stat, 0.0)
	else:
		v = 1.0
		for g: String in GROUPS:
			v *= 1.0 + _sum[g].get(stat, 0.0)
		v *= _mod.get(stat, 1.0)
	_cache[stat] = v
	return v
