class_name BotPlayer
extends RefCounted
## Plays whole runs and the whole meta game, for the balance report and the end-to-end tests.

const CARD_LOVE := {"toes": 5, "chill": 6, "ling": 5, "sweet": 3, "dish": 3, "wrist": 3, "frog": 3, "aura": 4, "float": 7, "dance": 3, "pull": 3, "coil": 1, "map": 3, "chef": 2}
const HUMAN_CARD := 4.0     ## seconds to read and pick a card
const HUMAN_RUN := 7.0      ## results screen and restart
const HUMAN_BUY := 2.5      ## per purchase

var delay := 0.27
var noise := 0.07
var chase := true
var aim := {}               ## evolution the player is after, once the recipe book is there
var clock := 0.0            ## human seconds spent so far
var run_seconds := 0.0


func play(st: Stats, seed_value: int, challenge := {}, limit := 420.0) -> Run:
	var run := Run.new(st, seed_value, challenge)
	var pilot := Pilot.new(delay, noise, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 5
	var goal := 0.0
	var next := 0
	var n := 0
	while not run.over and run.time < limit and not run.new_challenge_done:
		n += 1
		if not run.cards.is_empty():
			run.choose(pick(run))
			clock += HUMAN_CARD
			continue
		if n >= next:
			next = n + 30
			goal = _want(run)
		var slow := run.powers.has("slow")
		pilot.delay = delay * (0.65 if slow else 1.0)
		# People also look away or misjudge now and then.
		pilot.noise = noise * (4.0 if rng.randf() < 0.0 else 1.0)
		run.step(pilot.tilt(run.sim, goal), run.hop_ready <= 0.0 and _air_drop_above(run))
		run.events.clear()
	clock += run.time
	run_seconds += run.time
	return run


func _air_drop_above(run: Run) -> bool:
	for e in run.ents:
		if e.state == Ent.FLOAT and absf(e.pos.x - run.sim.centroid.x) < 0.5:
			return run.sim.contacts > 0 and absf(run.sim.centroid_vel.x) < 1.0
	return false


func pick(run: Run) -> int:
	var best := 0
	var top := -1.0
	for i in run.cards.size():
		var c := run.cards[i]
		var s: float = 99.0 if c.evo else CARD_LOVE[c.id] * (1.0 + 0.5 * c.rarity) + (2.0 if c.level > 1 else 0.0)
		if not aim.is_empty() and not aim.id in run.evolved and (c.id == aim.from or (c.id == aim.with and not run.loot.has(c.id))):
			s += 40.0
		if s > top:
			top = s
			best = i
	return best


## Where to take the goo: to something worth having, but not to the rim when it is wobbly.
func _want(run: Run) -> float:
	if not chase:
		return 0.0
	var hw := run.sim.p.half_width
	var x := run.sim.to_local(run.sim.centroid).x
	if run.goal.get("id", "") == "glow":
		return clampf(run.goal.x * hw, -hw * 0.6, hw * 0.6)
	var brave := 0.75 - 0.35 * run.heat()
	var best := 0.0
	var top := 0.0
	for e in run.ents:
		if e.state != Ent.REST or absf(e.x) > hw * brave:
			continue
		var w := 0.0
		match e.kind:
			"drop", "star": w = 1.0 + e.value * 0.3
			"chest": w = 8.0
			"power": w = 5.0
			"fly": w = 1.5
		w /= 0.6 + absf(e.x - x)
		if w > top:
			top = w
			best = e.x
	return best * 0.92


## Spends the wallet the way a sensible player does: whatever is cheapest for how much it helps.
func shop(p: Profile) -> int:
	var bought := 0
	const LOVE := {"sticky": 1.3, "cool": 1.5, "juicy": 1.3, "hop": 0.8, "nose": 1.2, "bubble": 1.6, "buddy": 1.2}
	while true:
		var best := {}
		var top := 0.0
		for u: Dictionary in p.visible_upgrades():
			if p.level_of(u.id) < u.max:
				var w: float = LOVE.get(u.id, 1.0) / p.cost(u)
				if w > top:
					top = w
					best = u
		if best.is_empty() or not p.buy(best):
			break
		bought += 1
	clock += bought * HUMAN_BUY
	return bought


func shop_perks(p: Profile) -> int:
	var bought := 0
	const LOVE := {"r_value": 1.4, "r_grip": 1.6, "r_calm": 1.8, "r_keep": 1.2, "r_saves": 1.2, "r_recipe": 2.0, "r_choice": 1.5}
	while true:
		var best := {}
		var top := 0.0
		for u: Dictionary in Catalog.PERKS:
			if p.can_buy_perk(u):
				var w: float = LOVE.get(u.id, 1.0) / Catalog.perk_cost(u, p.perk_of(u.id))
				if w > top:
					top = w
					best = u
		if best.is_empty() or not p.buy_perk(best):
			break
		bought += 1
	clock += bought * HUMAN_BUY
	return bought
