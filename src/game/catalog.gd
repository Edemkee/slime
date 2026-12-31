class_name Catalog
extends RefCounted
## All content and all balance numbers live here. Adding an item needs no new code
## unless it introduces a new stat.

## Stats that add up from zero. Every other stat is a multiplier around 1:
## (1 + upgrades) * (1 + jelly perks) * (1 + loot) * modifiers.
const ADDITIVE := ["saves", "buddies", "tongue", "aura", "luck", "gold", "combo_cap", "rerolls",
	"choices", "start_chest", "head_start", "keep_levels", "hop", "pantry", "recipes", "start_drops"]

const FINAL_LEVEL := 30
const ASCEND_LEVEL := 10
const LEVEL_SECONDS := 10.0

const ZONES := [
	{"name": "Breakfast", "from": 1}, {"name": "Lunch Rush", "from": 6}, {"name": "Tea Time", "from": 11},
	{"name": "Dinner Service", "from": 16}, {"name": "Midnight Feast", "from": 21}, {"name": "The Grand Banquet", "from": 26},
]

## Bought with Drops, reset by ascending. `need` = best level ever reached before it shows up.
const UPGRADES := [
	{"id": "sticky", "name": "Sticky Slime", "desc": "Grips the plate %s better", "fx": {"grip": 0.12}, "max": 12, "cost": 10, "grow": 1.75, "need": 0},
	{"id": "cool", "name": "Cool Head", "desc": "Wobbles %s less", "fx": {"calm": 0.10}, "max": 12, "cost": 12, "grow": 1.85, "need": 0},
	{"id": "juicy", "name": "Juicy Drops", "desc": "Drops are worth %s more", "fx": {"drop_value": 0.25}, "max": 15, "cost": 12, "grow": 1.8, "need": 0},
	{"id": "hop", "name": "Hop!", "desc": "Click to bounce the slime off the plate", "fx": {"hop": 1.0}, "max": 1, "cost": 40, "grow": 1.0, "need": 2},
	{"id": "rain", "name": "Drop Rain", "desc": "Drops fall %s more often", "fx": {"drop_rate": 0.12}, "max": 10, "cost": 40, "grow": 1.9, "need": 2},
	{"id": "plate", "name": "Bigger Plate", "desc": "Plate is %s wider", "fx": {"width": 0.04}, "max": 8, "cost": 80, "grow": 2.2, "need": 3},
	{"id": "magnet", "name": "Magnetic Goo", "desc": "Pulls drops from %s further", "fx": {"magnet": 0.25}, "max": 8, "cost": 60, "grow": 1.9, "need": 3},
	{"id": "pantry", "name": "Powerup Pantry", "desc": "Adds a new powerup to the kitchen", "fx": {"pantry": 1.0}, "max": 6, "cost": 120, "grow": 2.8, "need": 4},
	{"id": "steady", "name": "Steady Wrist", "desc": "Plate answers the mouse %s faster", "fx": {"servo": 0.15}, "max": 6, "cost": 120, "grow": 2.3, "need": 4},
	{"id": "nose", "name": "Treasure Nose", "desc": "Chests come %s sooner", "fx": {"chest_rate": 0.10}, "max": 8, "cost": 200, "grow": 2.1, "need": 5},
	{"id": "thick", "name": "Thick Skin", "desc": "Hazards hurt %s less", "fx": {"tough": 0.15}, "max": 6, "cost": 300, "grow": 2.3, "need": 6},
	{"id": "spring", "name": "Spring Legs", "desc": "Hops recharge %s faster", "fx": {"hop_rate": 0.20}, "max": 5, "cost": 400, "grow": 2.5, "need": 7},
	{"id": "combo", "name": "Combo Appetite", "desc": "Combo can grow by another x0.5", "fx": {"combo_cap": 0.5}, "max": 6, "cost": 600, "grow": 2.4, "need": 8},
	{"id": "bubble", "name": "Safety Bubble", "desc": "Saves one fall every run", "fx": {"saves": 1.0}, "max": 2, "cost": 2500, "grow": 12.0, "need": 9},
	{"id": "buddy", "name": "Little Buddy", "desc": "A slimeling collects drops for you", "fx": {"buddies": 1.0}, "max": 3, "cost": 1500, "grow": 6.0, "need": 10},
	{"id": "linger", "name": "Long Lasting", "desc": "Powerups last %s longer", "fx": {"power_dur": 0.12}, "max": 6, "cost": 2000, "grow": 2.4, "need": 12},
	{"id": "clover", "name": "Lucky Clover", "desc": "Better loot in chests", "fx": {"luck": 0.12}, "max": 8, "cost": 3000, "grow": 2.1, "need": 14},
	{"id": "gold", "name": "Golden Touch", "desc": "%s more drops turn to gold (x8)", "fx": {"gold": 0.015}, "max": 8, "cost": 6000, "grow": 2.1, "need": 16},
	{"id": "reroll", "name": "Second Helping", "desc": "One more loot reroll per run", "fx": {"rerolls": 1.0}, "max": 3, "cost": 10000, "grow": 4.0, "need": 18},
]

## Bought with Royal Jelly, kept forever.
const PERKS := [
	{"id": "r_grip", "name": "Royal Grip", "desc": "Grips the plate %s better", "fx": {"grip": 0.14}, "max": 10, "cost": 2, "step": 1.0},
	{"id": "r_calm", "name": "Royal Calm", "desc": "Wobbles %s less", "fx": {"calm": 0.14}, "max": 10, "cost": 2, "step": 1.0},
	{"id": "r_value", "name": "Golden Appetite", "desc": "Drops are worth %s more", "fx": {"drop_value": 0.60}, "max": 10, "cost": 1, "step": 1.0},
	{"id": "r_cheap", "name": "Bulk Buyer", "desc": "Upgrades cost %s less", "fx": {"discount": 0.10}, "max": 4, "cost": 2, "step": 2.0},
	{"id": "r_turbo", "name": "Fast Service", "desc": "Levels pass %s faster", "fx": {"turbo": 0.12}, "max": 4, "cost": 3, "step": 2.0},
	{"id": "r_head", "name": "Head Start", "desc": "Start one level later, with the drops you skipped", "fx": {"head_start": 1.0}, "max": 4, "cost": 3, "step": 2.0},
	{"id": "r_keep", "name": "Old Habits", "desc": "Keep one more level of every upgrade when ascending", "fx": {"keep_levels": 1.0}, "max": 4, "cost": 3, "step": 2.0},
	{"id": "r_chest", "name": "Packed Lunch", "desc": "Start every run with a chest", "fx": {"start_chest": 1.0}, "max": 2, "cost": 4, "step": 6.0},
	{"id": "r_saves", "name": "Nine Lives", "desc": "Saves one more fall every run", "fx": {"saves": 1.0}, "max": 2, "cost": 6, "step": 8.0},
	{"id": "r_choice", "name": "Picky Eater", "desc": "Chests offer a fourth card", "fx": {"choices": 1.0}, "max": 1, "cost": 4, "step": 0.0},
	{"id": "r_recipe", "name": "Recipe Book", "desc": "Maxed loot can evolve with the right partner", "fx": {"recipes": 1.0}, "max": 1, "cost": 5, "step": 0.0},
	{"id": "r_jelly", "name": "Jelly Press", "desc": "Ascending gives %s more jelly", "fx": {"jelly": 0.20}, "max": 4, "cost": 3, "step": 2.0},
]

## Loot from chests, only for the current run. `rare` = lowest rarity it can show up with.
const LOOT := [
	{"id": "toes", "name": "Sticky Toes", "desc": "+%s grip", "fx": {"grip": 0.12}, "max": 5},
	{"id": "chill", "name": "Chill Pill", "desc": "-%s wobble", "fx": {"calm": 0.10}, "max": 5},
	{"id": "dish", "name": "Bigger Dish", "desc": "+%s plate width", "fx": {"width": 0.06}, "max": 5},
	{"id": "wrist", "name": "Iron Wrist", "desc": "+%s plate control, tougher against hazards", "fx": {"servo": 0.22, "tough": 0.22}, "max": 5},
	{"id": "pull", "name": "Magnet Snack", "desc": "+%s pull range", "fx": {"magnet": 0.40}, "max": 5},
	{"id": "sweet", "name": "Sweet Tooth", "desc": "+%s drop value", "fx": {"drop_value": 0.30}, "max": 5},
	{"id": "dance", "name": "Rain Dance", "desc": "+%s drops falling", "fx": {"drop_rate": 0.20}, "max": 5},
	{"id": "ling", "name": "Slimeling", "desc": "A buddy that gathers drops", "fx": {"buddies": 1.0}, "max": 4, "flat": true, "rare": 1},
	{"id": "frog", "name": "Frog Tongue", "desc": "Snatches the best thing on the plate now and then", "fx": {"tongue": 1.0}, "max": 5, "flat": true},
	{"id": "aura", "name": "Ice Cube", "desc": "Freezes the wobble for a moment every 12 s", "fx": {"aura": 1.0}, "max": 5, "flat": true},
	{"id": "float", "name": "Rubber Ring", "desc": "Saves one more fall", "fx": {"saves": 1.0}, "max": 3, "flat": true, "rare": 2},
	{"id": "coil", "name": "Coil Spring", "desc": "+%s hop recharge and height", "fx": {"hop_rate": 0.25, "hop_power": 0.06}, "max": 5, "hop": true},
	{"id": "map", "name": "Treasure Map", "desc": "+%s chest speed and better loot", "fx": {"chest_rate": 0.20, "luck": 0.12}, "max": 5},
	{"id": "chef", "name": "Chef's Hat", "desc": "Combo can grow by another x0.5", "fx": {"combo_cap": 0.5}, "max": 5, "flat": true},
]

## Evolutions: loot `from` at its max level plus at least one level of `with`.
const EVOLUTIONS := [
	{"id": "glue", "name": "Superglue", "from": "toes", "with": "wrist", "desc": "Grip x1.6", "fx": {"grip": 0.6}},
	{"id": "zero", "name": "Absolute Zero", "from": "chill", "with": "aura", "desc": "Wobble cut by another third", "fx": {"calm": 0.5}},
	{"id": "parade", "name": "Slime Parade", "from": "ling", "with": "dance", "desc": "Three more buddies, twice as quick", "fx": {"buddies": 3.0, "buddy_speed": 1.0}},
	{"id": "vacuum", "name": "Hungry Frog", "from": "frog", "with": "pull", "desc": "The tongue takes everything at once", "fx": {"tongue": 5.0}},
	{"id": "feast", "name": "Golden Feast", "from": "sweet", "with": "chef", "desc": "One drop in eight turns to gold", "fx": {"gold": 0.125}},
	{"id": "platter", "name": "Royal Platter", "from": "dish", "with": "float", "desc": "Plate +25%, one more save", "fx": {"width": 0.25, "saves": 1.0}},
]

const RARITIES := [
	{"name": "Common", "mult": 1.0, "color": Color("9fb4c7")},
	{"name": "Rare", "mult": 1.4, "color": Color("4fb3ff")},
	{"name": "Epic", "mult": 1.9, "color": Color("c77dff")},
	{"name": "Legendary", "mult": 2.6, "color": Color("ffb52e")},
]

## Unlocked in this order by the Powerup Pantry.
const POWERUPS := [
	{"id": "freeze", "name": "Deep Freeze", "desc": "Almost no wobble", "dur": 6.0},
	{"id": "guard", "name": "Rim Guard", "desc": "Walls on both rims", "dur": 6.0},
	{"id": "magnet", "name": "Mega Magnet", "desc": "Pulls in everything", "dur": 7.0},
	{"id": "frenzy", "name": "Feeding Frenzy", "desc": "It rains drops", "dur": 6.0},
	{"id": "slow", "name": "Slow Motion", "desc": "Time slows down", "dur": 5.0},
	{"id": "star", "name": "Star Slime", "desc": "Hazards bounce off, drops x3", "dur": 7.0},
]

## Goals that pop up during a run and pay with a chest.
const GOALS := {
	"glow": {"name": "Hold the glow", "desc": "Stay in the light", "need": 3.0, "time": 10.0, "from": 2},
	"stars": {"name": "Star snack", "desc": "Eat the stars", "need": 4.0, "time": 11.0, "from": 2},
	"tag": {"name": "Rim runner", "desc": "Touch both rims, twice", "need": 4.0, "time": 14.0, "from": 4},
	"air": {"name": "Hang time", "desc": "Spend a second in the air", "need": 1.0, "time": 10.0, "from": 4, "hop": true},
	"flies": {"name": "Fly swatter", "desc": "Squash the flies", "need": 3.0, "time": 12.0, "from": 6},
	"gust": {"name": "Open window", "desc": "Hold on in the wind", "need": 7.0, "time": 7.2, "from": 7},
	"clean": {"name": "No spice", "desc": "Don't touch a chili", "need": 8.0, "time": 8.2, "from": 9},
}

const HAZARDS := {
	"chili": {"from": 3, "weight": 3.0}, "fly": {"from": 4, "weight": 2.0},
	"bomb": {"from": 6, "weight": 2.0}, "meatball": {"from": 8, "weight": 2.0},
}

## Special runs with a rule and a target level. The prize is permanent.
const CHALLENGES := [
	{"id": "saucer", "name": "Tiny Saucer", "desc": "The plate is a third smaller", "goal": 7, "mod": {"width": 0.67}, "prize": {"width": 0.05}, "prize_text": "Plate +5% wider, forever"},
	{"id": "butter", "name": "Buttered Plate", "desc": "Half the grip", "goal": 8, "mod": {"grip": 0.5}, "prize": {"grip": 0.12}, "prize_text": "Grip +12%, forever"},
	{"id": "spice", "name": "Spice Market", "desc": "Chilies everywhere", "goal": 9, "mod": {"hazards": 2.5}, "only_hazard": "chili", "prize": {"tough": 0.25}, "prize_text": "Hazards hurt 25% less, forever"},
	{"id": "bigblob", "name": "Second Breakfast", "desc": "The slime is huge", "goal": 9, "mod": {"goo": 1.45}, "prize": {"magnet": 0.25}, "prize_text": "Pull range +25%, forever"},
	{"id": "flies", "name": "Fly Season", "desc": "Flies, flies, flies", "goal": 10, "mod": {"hazards": 2.5}, "only_hazard": "fly", "prize": {"drop_rate": 0.10}, "prize_text": "Drops +10%, forever"},
	{"id": "windy", "name": "Windy Patio", "desc": "The wind never stops", "goal": 11, "mod": {}, "wind": 2.2, "prize": {"calm": 0.10}, "prize_text": "Wobble -10%, forever"},
	{"id": "diet", "name": "Strict Diet", "desc": "No chests at all", "goal": 11, "mod": {"chest_rate": 0.0}, "prize": {"chest_rate": 0.12}, "prize_text": "Chests 12% sooner, forever"},
	{"id": "dark", "name": "Candlelight", "desc": "You only see what is near the slime", "goal": 12, "mod": {}, "dark": true, "prize": {"luck": 0.25}, "prize_text": "Better loot, forever"},
	{"id": "moon", "name": "Moon Kitchen", "desc": "Hardly any gravity", "goal": 13, "mod": {"gravity": 0.45}, "prize": {"hop_rate": 0.25}, "prize_text": "Hops 25% faster, forever"},
	{"id": "balls", "name": "Meatball Monday", "desc": "They roll. A lot.", "goal": 14, "mod": {"hazards": 2.2}, "only_hazard": "meatball", "prize": {"servo": 0.15}, "prize_text": "Plate control +15%, forever"},
	{"id": "rush", "name": "Rush Hour", "desc": "Levels fly by at double speed", "goal": 16, "mod": {"turbo": 2.0}, "prize": {"drop_value": 0.40}, "prize_text": "Drops worth 40% more, forever"},
	{"id": "chef", "name": "Head Chef", "desc": "Small plate, less grip, more trouble", "goal": 18, "mod": {"width": 0.8, "grip": 0.75, "hazards": 1.6}, "prize": {"saves": 1.0}, "prize_text": "One more save, forever"},
]

## Hats, worn by the slime. Earned by reaching a level.
const HATS := [
	{"id": "none", "name": "Bare", "level": 0}, {"id": "party", "name": "Party Hat", "level": 5},
	{"id": "cherry", "name": "Cherry", "level": 8}, {"id": "bow", "name": "Bow", "level": 12},
	{"id": "chef", "name": "Chef's Hat", "level": 16}, {"id": "top", "name": "Top Hat", "level": 20},
	{"id": "halo", "name": "Halo", "level": 25}, {"id": "crown", "name": "Crown", "level": 30},
]


static func find(list: Array, id: String) -> Dictionary:
	for d: Dictionary in list:
		if d.id == id:
			return d
	return {}


static func upgrade_cost(u: Dictionary, level: int, discount := 0.0) -> int:
	return int(ceilf(u.cost * pow(u.grow, level) * (1.0 - discount)))


static func perk_cost(u: Dictionary, level: int) -> int:
	return int(u.cost + u.step * level)


## How restless the slime is at a level, before any bonus. The plate can hold about 5.5,
## so this curve divided by the player's calm decides how far a run can go.
static func wobble_at(depth: float) -> float:
	var w := 1.0 + 3.0 * (depth - 1.0)
	if depth > FINAL_LEVEL + 1:   # after the banquet nobody lasts long
		w *= 1.0 + 0.15 * (depth - FINAL_LEVEL - 1)
	return w


static func zone_index(level: int) -> int:
	return clampi((level - 1) / 5, 0, ZONES.size() - 1)


## Royal Jelly for ascending with this best level.
static func jelly_for(level: int, bonus := 0.0) -> int:
	if level < ASCEND_LEVEL:
		return 0
	return int(floorf((5.0 + 1.2 * pow(level - ASCEND_LEVEL, 1.5)) * (1.0 + bonus)))


## "+18%"-style text for a description with a %s in it.
static func describe(d: Dictionary, mult := 1.0) -> String:
	if not "%s" in d.desc:
		return d.desc
	var v: float = d.fx.values()[0] * mult
	var pct := v * 100.0
	return d.desc.replace("%s", ("%.1f%%" if absf(pct - roundf(pct)) > 0.05 else "%.0f%%") % pct)
