class_name Upkeep
extends RefCounted
## Looking after the kit, and the kit breaking down: the fridge's condenser coil and the mixer's service.
##
## A fridge with a compressor (not the van's ice cool box) has its condenser coil on top behind the grille, and in a
## pizza kitchen flour dust and grease clog it in about a month: clean it (a brush and the vacuum, a quarter of an hour)
## and it runs as it should. Left, the fridge struggles (past the month it runs 1.5 °C warmer for every month more) and
## its compressor and fans work harder until something gives: past the month, any night it may stop. A mixer (not the
## bowl) wants the engineer's service every three months (the gearbox oil and seals, the belt, the guard switch);
## overdue, a night after it has kneaded a batch it may give out. Kept up, neither breaks.
## Broken, the fridge warms toward the kitchen (the food in it loses its life) and the mixer leaves you kneading by
## hand, a kilo at a time, until the engineer you call has been: three hours after you call (or first thing tomorrow
## if that is past seven in the evening), for the call-out and the part. He cleans the coil or services the mixer while
## he is there. A new fridge or mixer starts clean. The boss's kitchen is the boss's: none of this while you work for one.
##
## A chest freezer (not the frost-free upright or the walk-ins, which defrost themselves) grows ice on its walls every
## time the lid comes up, faster in summer: about 6 mm in six weeks, when it wants defrosting. Each millimetre takes a
## couple of litres of room, and past the 6 mm the ice holds the lid off its seal, so the freezer runs warmer and the
## food in it loses its life. Defrosting is the evening job: the food into cool boxes, the freezer off with a bowl of hot
## water in it, the ice out, a wipe and dry, back on (half an hour of your time and a few minutes more to move the food).
##
## A deck oven wants the engineer once a year (the game's year: four seasons): an electric one has its elements tested
## and its thermostat checked against his probe; a gas one has its gas safety check (the burners and jets cleaned, the
## pilot and its thermocouple, the flue). Overdue, any night something may go: on an electric deck a top element (the
## elements under the ceiling stay dark and the tops bake pale), a bottom element (the stone is heated from above only,
## so it never gets past about 240 °C and the heat lamp never goes out: pale bases) or, long overdue, the contactor
## sticks closed (the elements never switch off: the stone climbs some 90 °C past the setting). On a gas deck the
## pilot's thermocouple wears (the pilot holds 20 to 40 minutes after you light it, then the safety valve shuts the gas
## and the oven goes cold until you hold the knob in and light it again) or the burner jets choke with flour (lazy
## yellow flames, a slow, cooler oven). A rotating hearth's jets choke too, and long overdue its drive motor goes (the
## hearth stops: you turn the pizzas yourself). A wood oven has nothing to break (its ash is the morning's job).
##
## A dishwasher (not the sink) has its filters and wash arms pulled out and rinsed every night: three nights without
## and the scraps get through to the drain pump, and any night after it may jam (or the arms' jets block): you wash up
## in the sink, the tables turn slower, until the engineer has been. The door seals of the fridge and the freezer want
## a wipe every week (warm soapy water in the folds, then dry): grime and flour dry in them and harden, and a fortnight
## on one may split. A split fridge seal lets warm air in (it runs 2.5 °C warmer); a split freezer seal lets the damp
## in (it runs 2 °C warmer, and a chest freezer frosts three times as fast). The engineer fits a new one.

const COIL_DAYS := 30.0         # a month of flour dust clogs the condenser coil
const COIL_WARM := 1.5          # °C warmer for every month the coil goes uncleaned past the first
const COIL_MIN := 15            # minutes to clean it
const MIX_DAYS := 90.0          # the mixer's service interval
const BROKE_WARM := 9.0         # a fridge whose compressor has stopped: this far over what it should read
const CALLOUT := 45             # the engineer's call-out
const COMES := 180              # he comes this many minutes after you call...
const LATE := 19 * 60           # ...unless that is past seven in the evening: then at half past eight the next morning
const NEXT_AM := 8 * 60 + 30
## what gives, by machine; `part` is the part's price as a share of the machine's, `worn` how far past due (in service
## intervals) the machine must be before it can go (the big failures come from neglect)
const FAULTS := {
	"fridge": [
		{"id": "fan", "name": "the condenser fan motor", "part": 0.12},
		{"id": "stat", "name": "the thermostat", "part": 0.08},
		{"id": "comp", "name": "the compressor", "part": 0.45, "worn": 2.0},
	],
	"planetary": [
		{"id": "pin", "name": "the shear pin in the attachment hub", "part": 0.04},
		{"id": "switch", "name": "the bowl guard switch", "part": 0.08},
		{"id": "gear", "name": "a gear in the gearbox", "part": 0.35, "worn": 1.67},
	],
	"spiral": [
		{"id": "belt", "name": "the drive belt", "part": 0.05},
		{"id": "switch", "name": "the bowl guard switch", "part": 0.06},
		{"id": "bearing", "name": "the spiral's bearings", "part": 0.3, "worn": 1.67},
	],
	"electric": [
		{"id": "top", "name": "a top element", "part": 0.08, "min": 70},
		{"id": "bottom", "name": "a bottom element", "part": 0.08, "min": 70},
		{"id": "contactor", "name": "the contactor (its contacts welded shut)", "part": 0.04, "min": 40, "worn": 1.5},
	],
	"gas": [
		{"id": "thermocouple", "name": "the pilot's thermocouple", "part": 0.01, "min": 25},
		{"id": "jets", "name": "the burner jets (choked with flour)", "part": 0.02, "min": 20},
	],
	"rotary": [
		{"id": "jets", "name": "the burner jets (choked with flour)", "part": 0.01, "min": 20},
		{"id": "motor", "name": "the hearth's drive motor", "part": 0.04, "min": 180, "worn": 1.5},
	],
	"dish": [
		{"id": "pump", "name": "the drain pump (jammed with scraps)", "part": 0.05, "min": 60},
		{"id": "arms", "name": "the wash arms (their jets blocked)", "part": 0.03, "min": 25},
	],
	"seals": [
		{"id": "fridge", "name": "the fridge door's seal (split)", "part": 0.05, "min": 45},
		{"id": "freezer", "name": "the freezer's lid seal (split)", "part": 0.08, "min": 35},
	],
}
const MACHINES := ["fridge", "mixer", "oven", "dish", "seals"]
const OVEN_DAYS := 112.0        # a deck oven's service (a gas one's is its gas safety check): once a year, four seasons
const OVEN_KINDS := ["electric", "gas", "rotary"]
const DISH_MIN := 5             # minutes to pull out, rinse and refit the dishwasher's filters and wash arms
const DISH_RISK := 3.0          # nights without before the scraps get through to the pump
const SEAL_DAYS := 7.0          # wipe the door seals every week
const SEAL_MIN := 10            # minutes to wipe them
const SEAL_WARM := 2.5          # °C a split fridge door seal costs
const SEAL_ZWARM := 2.0         # °C a split freezer seal costs
const SEAL_FROST := 3.0         # a chest freezer with a split lid seal frosts this many times as fast
## each machine's care: the key in Game.s.upkeep holding the day it was last done, and how many days it lasts
const CARE := {"fridge": ["coil", 30.0], "mixer": ["mix", 90.0], "oven": ["oven", 112.0], "dish": ["dish", 1.0], "seals": ["seal", 7.0]}
const FROST_MM := 0.14           # mm of ice a day on a chest freezer's walls
const FROST_SEASON := [1.0, 1.4, 1.0, 0.7]   # spring, summer (the damp air), autumn, winter
const FROST_DUE := 6.0           # defrost it at about 6 mm
const FROST_L := 2.0             # litres of room a millimetre of ice takes
const FROST_WARM := 0.9          # °C warmer for every millimetre past due
const DEFROST_MIN := 30          # your time to defrost it (and a minute more for every 10 litres of food to box up)

static var test_roll := -1.0    # tests: the night's dice (0 breaks anything at risk; -1 rolls them)

static func _u() -> Dictionary:
	if not Game.s.has("upkeep"): Game.s.upkeep = fresh(int(Game.s.day))
	return Game.s.upkeep

static func fresh(day: int) -> Dictionary:
	return {"coil": day, "mix": day, "mixed": -1, "broken": {}, "visits": {}, "frost": day, "oven": day, "dish": day, "seal": day}

## the machines you look after: the fridge if it has a compressor, the mixer if it is a machine, a deck oven (not a
## wood one), a dishwasher (not the sink), the door seals of the fridge and the freezer
static func has(m: String) -> bool:
	if Story.employed(): return false
	match m:
		"oven": return String(Game.tier("oven").type) in OVEN_KINDS
		"dish": return int(Game.s.upg.get("dish", 0)) >= 2
		"seals": return has("fridge") or has_freezer()
	return int(Game.s.upg.get(m, 0)) > 0

static func has_freezer() -> bool:
	return float(Game.tier("freezer").get("cap", 0.0)) > 0.0

## how far into its care a machine is (1 = due): the fridge's coil, the mixer's and the oven's services, the
## dishwasher's filters (every night), the door seals' wipe (every week)
static func wear(m: String) -> float:
	var c: Array = CARE[m]
	var u := _u()
	if not u.has(c[0]): u[c[0]] = int(Game.s.day)
	return (float(Game.s.day) - float(u[c[0]])) / float(c[1])

## the condenser coil's dust in months (1 = due)
static func coil() -> float:
	return wear("fridge")

## a chest freezer you look after: one that frosts up
static func frosts() -> bool:
	return not Story.employed() and float(Game.tier("freezer").cap) > 0.0 and bool(Game.tier("freezer").get("frost", false))

## mm of ice on the freezer's walls
static func frost() -> float:
	if not frosts(): return 0.0
	var u := _u()
	if not u.has("frost"): u.frost = int(Game.s.day)
	var rate: float = FROST_MM * float(FROST_SEASON[Game.season()])
	var mm := (float(Game.s.day) - float(u.frost)) * rate
	if split_seal() == "freezer":                  # (the damp gets in round the split: since it split, three times as fast)
		mm += maxf(0.0, float(Game.s.day) - maxf(float(u.frost), float(fault("seals").day))) * rate * (SEAL_FROST - 1.0)
	return mm

## litres of room the ice takes
static func frost_litres() -> float:
	return frost() * FROST_L

## °C the freezer runs warm: the ice holds the lid off its seal
static func freezer_warm() -> float:
	return maxf(0.0, frost() - FROST_DUE) * FROST_WARM + (SEAL_ZWARM if split_seal() == "freezer" else 0.0)

## minutes to defrost it with this much food to box up and put back
static func defrost_minutes() -> int:
	return DEFROST_MIN + int(ceil(Stock.store_used("freezer") / 10.0))

static func defrost_freezer() -> void:
	_u().frost = int(Game.s.day)

## how far into its service interval the mixer is (1 = due)
static func service() -> float:
	return wear("mixer")

static func due(m: String) -> bool:
	return has(m) and not broken(m) and wear(m) >= 1.0

static func broken(m: String) -> bool:
	return has(m) and _u().broken.has(m)

static func fault(m: String) -> Dictionary:
	return _u().broken.get(m, {}) if has(m) else {}

## the engineer is booked for this machine
static func coming(m: String) -> bool:
	return _u().visits.has(m)

## when he comes, as the clock reads ("09:30", or "tomorrow 08:30")
static func when(m: String) -> String:
	var v: Dictionary = _u().visits.get(m, {})
	if v.is_empty(): return ""
	return ("tomorrow " if int(v.day) > int(Game.s.day) else "") + Data.hhmm(int(v.at))

## °C the fridge runs over what its vents give it: a clogged coil, a stopped compressor
static func fridge_warm() -> float:
	if not has("fridge"): return 0.0
	return (BROKE_WARM if broken("fridge") else 0.0) + maxf(0.0, coil() - 1.0) * COIL_WARM + (SEAL_WARM if split_seal() == "fridge" else 0.0)

## what has gone on the oven: "top", "bottom" or "contactor" (an electric deck), "thermocouple" or "jets" (gas),
## "jets" or "motor" (a rotating hearth); "" when it is working
static func oven_fault() -> String:
	return String(fault("oven").get("id", ""))

## a split door seal: "fridge" or "freezer" ("" when they are whole)
static func split_seal() -> String:
	return String(fault("seals").get("id", ""))

## how fast the tables turn on the washing up: a dishwasher out of action leaves you at the sink
static func dish_turn() -> float:
	if broken("dish"): return float(Data.UPG.dish.tiers[1].turn)
	return float(Game.tier("dish").turn)

## the chance tonight that this machine gives out: none while it is looked after; past due, the fridge any night (one
## in a hundred at first, one in twenty a month later) and the mixer on a night it has been used
static func risk(m: String) -> float:
	if not has(m) or broken(m): return 0.0
	if m == "fridge":
		var over := coil() - 1.0                       # months past due
		return 0.0 if over <= 0.0 else minf(0.15, 0.01 + 0.04 * over)
	if m == "oven":                                    # (it runs every day)
		var om := (wear("oven") - 1.0) * OVEN_DAYS / 30.0
		return 0.0 if om <= 0.0 else minf(0.12, 0.01 + 0.04 * om)
	if m == "dish":                                    # nights since its filters were cleaned
		var n := wear("dish")
		return 0.0 if n < DISH_RISK else minf(0.3, 0.04 + 0.06 * (n - DISH_RISK))
	if m == "seals":                                   # weeks past the fortnight
		var wk := wear("seals") - 2.0
		return 0.0 if wk < 0.0 else minf(0.12, 0.02 + 0.02 * wk)
	if int(_u().get("mixed", -1)) != int(Game.s.day): return 0.0
	var months := (service() - 1.0) * MIX_DAYS / 30.0
	return 0.0 if months <= 0.0 else minf(0.12, 0.01 + 0.04 * months)

## the kind of machine, for what can give: the fridge, a planetary mixer or a spiral one, the oven's type, the
## dishwasher, the seals
static func kind(m: String) -> String:
	match m:
		"fridge", "dish", "seals": return m
		"oven": return String(Game.tier("oven").type)
	return "spiral" if String(Game.tier("mixer").n).to_lower().contains("spiral") else "planetary"

## the machine a part's price is a share of (a seal: the fridge's or the freezer's)
static func _priced(m: String, f: Dictionary) -> int:
	return int(Game.tier(String(f.id) if m == "seals" else m).c)

static func cost(m: String, f: Dictionary) -> int:
	return CALLOUT + maxi(int(f.get("min", 15)), int(round(float(_priced(m, f)) * float(f.part))))

## the engineer's service: the mixer's, the oven's (a gas oven's: its gas safety check)
static func service_cost(m: String = "mixer") -> int:
	return CALLOUT + maxi(15, int(round(float(Game.tier(m).c) * 0.04)))

## what the engineer's service is called
static func service_name(m: String) -> String:
	if m == "oven": return "the gas safety check" if kind("oven") != "electric" else "the oven's service"
	return "the mixer's service"

# ---------- what you do ----------
## clean the fridge's condenser coil (a quarter of an hour, which the caller spends)
static func clean_coil() -> void:
	_u().coil = int(Game.s.day)

## pull out, rinse and refit the dishwasher's filters and wash arms (DISH_MIN minutes, the night's job)
static func clean_dish() -> void:
	_u().dish = int(Game.s.day)

## wipe the fridge's and the freezer's door seals (SEAL_MIN minutes, weekly)
static func wipe_seals() -> void:
	_u().seal = int(Game.s.day)

## the mixer kneaded a batch today (it only risks breaking on a night it was used)
static func used_mixer() -> void:
	if has("mixer") and not broken("mixer"): _u().mixed = int(Game.s.day)

## a new machine bought: clean, serviced, nothing wrong with it (an engineer booked for the old one is cancelled and
## the money comes back)
static func new_machine(m: String) -> void:
	var u := _u()
	if CARE.has(m): u[CARE[m][0]] = int(Game.s.day)
	if m == "freezer": u.frost = int(Game.s.day)
	var gone := [m]
	if m in ["fridge", "freezer"] and split_seal() == m: gone.append("seals")     # (a new one comes with new seals)
	for g in gone:
		u.broken.erase(g)
		if u.visits.has(g):
			Game.s.cash += float(u.visits[g].cost)
			u.visits.erase(g)

## call the engineer out: to mend it if it is broken, else (the mixer) to service it. Pays now. {ok, text}
static func call_engineer(m: String) -> Dictionary:
	if not has(m): return {"ok": false, "text": "There is no %s for an engineer to look at" % m}
	if coming(m): return {"ok": false, "text": "The engineer is coming at %s" % when(m)}
	var f := fault(m)
	var mend := not f.is_empty()
	if not mend:
		match m:
			"fridge": return {"ok": false, "text": "The fridge is working: clean its coil yourself"}
			"dish": return {"ok": false, "text": "The dishwasher is working: clean its filters yourself, every night"}
			"seals": return {"ok": false, "text": "The seals are whole: wipe them yourself, every week"}
	var c: int = int(f.cost) if mend else service_cost(m)
	if float(Game.s.cash) < c: return {"ok": false, "text": "The engineer wants %s and you have %s" % [Kit.money(c), Kit.money(Game.s.cash)]}
	Game.s.cash -= c
	Game.s.book.repairs = float(Game.s.book.get("repairs", 0.0)) + c
	var now := int(Game.s.clock)
	var v := {"day": int(Game.s.day), "at": now + COMES, "mend": mend, "cost": c}
	if now + COMES > LATE: v = {"day": int(Game.s.day) + 1, "at": NEXT_AM, "mend": mend, "cost": c}
	_u().visits[m] = v
	var job: String = ("replace " + String(f.name)) if mend else ("do " + service_name(m) if m == "oven" else "service the mixer")
	return {"ok": true, "text": "The engineer comes at %s to %s (%s)" % [when(m), job, Kit.money(c)]}

## the engineer's visits that are due by now. Returns notes
static func tick() -> Array:
	var notes := []
	if not Game.s.has("upkeep"): return notes
	var u := _u()
	for m in u.visits.keys():
		var v: Dictionary = u.visits[m]
		if int(v.day) > int(Game.s.day) or (int(v.day) == int(Game.s.day) and int(Game.s.clock) < int(v.at)): continue
		u.visits.erase(m)
		u[CARE[m][0]] = int(Game.s.day)                 # (he does its care while he is here)
		if bool(v.mend) or u.broken.has(m):              # (broken since you booked the service: he mends it too)
			var f: Dictionary = u.broken.get(m, {})
			u.broken.erase(m)
			notes.append("The engineer has been and replaced %s: %s (and he %s while he was here)." % [f.get("name", "the part"), MENDED[m], CARE_DONE[m]])
		elif m == "oven":
			notes.append("The engineer has done %s: %s." % [service_name(m), CARE_DONE["oven"]])
		else:
			notes.append("The engineer has serviced the mixer: fresh oil in the gearbox, the belt and the guard switch checked.")
	return notes

const MENDED := {"fridge": "the fridge is working again", "mixer": "the mixer is working again", "oven": "the oven is working again",
	"dish": "the dishwasher is working again", "seals": "it seals again"}
const CARE_DONE := {"fridge": "cleaned the condenser coil", "mixer": "serviced it", "dish": "cleaned out the filters",
	"seals": "wiped the other seals", "oven": "serviced the oven: the burners and jets cleaned, the pilot's thermocouple checked, the elements and the thermostat tested"}

## the night: anything at risk may give out. Returns notes for the morning
static func night() -> Array:
	var notes := []
	for m in MACHINES:
		var p := risk(m)
		if p <= 0.0: continue
		var r: float = test_roll if test_roll >= 0.0 else randf()
		if r >= p: continue
		var worn: float = wear(m)
		var fs: Array = FAULTS[kind(m)].filter(func(x): return worn >= float(x.get("worn", 0.0)) and (m != "seals" or (has("fridge") if x.id == "fridge" else has_freezer())))
		if fs.is_empty(): continue
		var f: Dictionary = fs[mini(fs.size() - 1, int(r / p * fs.size()))]
		_u().broken[m] = {"id": f.id, "name": f.name, "cost": cost(m, f), "day": int(Game.s.day)}
		var call := "call the engineer, %s with the part (the Jobs page)." % Kit.money(cost(m, f))
		match m:
			"fridge":
				notes.append("In the night the fridge stopped cooling: %s has gone (the condenser coil was thick with dust). It is warming up: call the engineer, %s with the part (the Jobs page, or tap the fridge)." % [f.name, Kit.money(cost(m, f))])
			"mixer":
				notes.append("The mixer gave out at the end of last night's batch: %s. Until the engineer has been you knead by hand, a kilo at a time. Call him from the Jobs page: %s with the part." % [f.name, Kit.money(cost(m, f))])
			"oven":
				notes.append(String(OVEN_NOTES[f.id]) % f.name + " The oven is overdue its service: " + call)
			"dish":
				notes.append("Last night the dishwasher stopped: %s (its filters had not been cleaned). You wash up in the sink until it is mended, so the tables turn slower: %s" % [f.name, call])
			"seals":
				notes.append(("The fridge door's seal has split along the bottom, where the grime had dried in its folds: warm air gets in, and the fridge runs about %d °C warmer. A new seal: %s" % [roundi(SEAL_WARM), call]) if f.id == "fridge" else
					("The freezer's lid seal has split where the grime had dried in it: the damp gets in, so it runs warmer%s. A new seal: %s" % [" and the ice builds three times as fast" if frosts() else "", call]))
	return notes

## what you find in the morning, by what has gone on the oven (its name goes in the %s)
const OVEN_NOTES := {
	"top": "This morning the oven's elements under the ceiling stay dark: %s has burnt out. The stone still heats from below, slowly, but the tops bake pale and slow.",
	"bottom": "The oven is slow to come up and its heat lamp never goes out: %s under the stone has burnt out, so the stone only gets the heat from above (it stops at about 240 °C: pale, soft bases).",
	"contactor": "The oven's heat lamp stays lit and its thermometer climbs past the setting: %s, so the elements never switch off and it runs some 90 °C hot. Watch the pizzas.",
	"thermocouple": "The oven's pilot will not stay lit for long: %s is worn, and when it cools the safety valve shuts the gas. Hold the knob in and light it again when it goes out (the knob under the landing): it holds 20 to 40 minutes.",
	"jets": "The oven's flames burn lazy and yellow: %s. It heats slowly and runs some 45 °C cooler.",
	"motor": "The oven's hearth will not turn: %s has gone. Turn the pizzas yourself, like a deck oven's.",
}

## one line on how the machine stands, for the Jobs page
static func status(m: String) -> String:
	var eng := ("The engineer comes at %s." % when(m)) if coming(m) else ("Call the engineer: %s with the part." % Kit.money(fault(m).get("cost", 0)))
	match m:
		"oven":
			if broken(m): return "Oven: FAULTY (%s). %s" % [fault(m).name, eng]
			var od := int(Game.s.day) - int(_u().get("oven", Game.s.day))
			return "Oven: %s %s (once a year)%s%s" % ["gas safety check" if kind(m) != "electric" else "serviced", _ago(od), ": overdue" if wear(m) >= 1.0 else "",
				(". The engineer comes at %s." % when(m)) if coming(m) else ""]
		"dish":
			if broken(m): return "Dishwasher: OUT OF ACTION (%s): you wash up in the sink. %s" % [fault(m).name, eng]
			var dd := int(Game.s.day) - int(_u().get("dish", Game.s.day))
			return "Dishwasher: filters and wash arms cleaned %s (every night)%s" % [_ago(dd), ": the scraps are building up toward the pump" if wear(m) >= DISH_RISK - 1.0 else ""]
		"seals":
			if broken(m): return "Door seals: %s. %s" % [fault(m).name, eng]
			var sd := int(Game.s.day) - int(_u().get("seal", Game.s.day))
			return "Door seals: wiped %s (every week)%s" % [_ago(sd), ": grimy and hardening, they may split" if wear(m) >= 2.0 else ""]
	if m == "fridge":
		if broken(m): return "Fridge: NOT COOLING (%s), %.0f °C. %s" % [fault(m).name, Stock.fridge_temp(), ("The engineer comes at %s." % when(m)) if coming(m) else "Call the engineer: %s with the part." % Kit.money(fault(m).cost)]
		var days := int(Game.s.day) - int(_u().coil)
		return "Fridge: condenser coil cleaned %s (monthly)%s" % [_ago(days), (": clogged, it runs %.1f °C warm" % maxf(0.0, (coil() - 1.0) * COIL_WARM)) if coil() >= 1.0 else ""]
	if broken(m): return "Mixer: BROKEN (%s). You knead by hand until it is mended. %s" % [fault(m).name, ("The engineer comes at %s." % when(m)) if coming(m) else "Call the engineer: %s with the part." % Kit.money(fault(m).cost)]
	var dm := int(Game.s.day) - int(_u().mix)
	return "Mixer: serviced %s (every three months)%s%s" % [_ago(dm), ": overdue" if service() >= 1.0 else "", (". The engineer comes at %s." % when(m)) if coming(m) else ""]

## the freezer's frost, for the Jobs page
static func frost_status() -> String:
	var mm := frost()
	var d := int(Game.s.day) - int(_u().get("frost", Game.s.day))
	if mm >= FROST_DUE: return "Freezer: %d mm of ice on the walls (defrosted %s): it takes %d litres and holds the lid off its seal, so it runs at %d °C. Defrost it." % [roundi(mm), _ago(d), roundi(frost_litres()), roundi(Checks.temp_of("freezer"))]
	return "Freezer: %s of frost on the walls (defrosted %s; due at about %d mm)" % ["a film" if mm < 1.0 else "%d mm" % roundi(mm), _ago(d), int(FROST_DUE)]

static func _ago(days: int) -> String:
	if days <= 0: return "today"
	return "yesterday" if days == 1 else "%d days ago" % days
