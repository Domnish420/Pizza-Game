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
}
const MACHINES := ["fridge", "mixer"]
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
	return {"coil": day, "mix": day, "mixed": -1, "broken": {}, "visits": {}, "frost": day}

## the machines you look after: the fridge if it has a compressor, the mixer if it is a machine
static func has(m: String) -> bool:
	return not Story.employed() and int(Game.s.upg.get(m, 0)) > 0

## the condenser coil's dust in months (1 = due)
static func coil() -> float:
	return (float(Game.s.day) - float(_u().coil)) / COIL_DAYS

## a chest freezer you look after: one that frosts up
static func frosts() -> bool:
	return not Story.employed() and float(Game.tier("freezer").cap) > 0.0 and bool(Game.tier("freezer").get("frost", false))

## mm of ice on the freezer's walls
static func frost() -> float:
	if not frosts(): return 0.0
	var u := _u()
	if not u.has("frost"): u.frost = int(Game.s.day)
	return (float(Game.s.day) - float(u.frost)) * FROST_MM * float(FROST_SEASON[Game.season()])

## litres of room the ice takes
static func frost_litres() -> float:
	return frost() * FROST_L

## °C the freezer runs warm: the ice holds the lid off its seal
static func freezer_warm() -> float:
	return maxf(0.0, frost() - FROST_DUE) * FROST_WARM

## minutes to defrost it with this much food to box up and put back
static func defrost_minutes() -> int:
	return DEFROST_MIN + int(ceil(Stock.store_used("freezer") / 10.0))

static func defrost_freezer() -> void:
	_u().frost = int(Game.s.day)

## how far into its service interval the mixer is (1 = due)
static func service() -> float:
	return (float(Game.s.day) - float(_u().mix)) / MIX_DAYS

static func due(m: String) -> bool:
	return has(m) and not broken(m) and (coil() if m == "fridge" else service()) >= 1.0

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
	return (BROKE_WARM if broken("fridge") else 0.0) + maxf(0.0, coil() - 1.0) * COIL_WARM

## the chance tonight that this machine gives out: none while it is looked after; past due, the fridge any night (one
## in a hundred at first, one in twenty a month later) and the mixer on a night it has been used
static func risk(m: String) -> float:
	if not has(m) or broken(m): return 0.0
	if m == "fridge":
		var over := coil() - 1.0                       # months past due
		return 0.0 if over <= 0.0 else minf(0.15, 0.01 + 0.04 * over)
	if int(_u().get("mixed", -1)) != int(Game.s.day): return 0.0
	var months := (service() - 1.0) * MIX_DAYS / 30.0
	return 0.0 if months <= 0.0 else minf(0.12, 0.01 + 0.04 * months)

## the kind of machine, for what can give: the fridge, a planetary mixer or a spiral one
static func kind(m: String) -> String:
	if m == "fridge": return "fridge"
	return "spiral" if String(Game.tier("mixer").n).to_lower().contains("spiral") else "planetary"

static func cost(m: String, f: Dictionary) -> int:
	return CALLOUT + maxi(15, int(round(float(Game.tier(m).c) * float(f.part))))

static func service_cost() -> int:
	return CALLOUT + maxi(15, int(round(float(Game.tier("mixer").c) * 0.04)))

# ---------- what you do ----------
## clean the fridge's condenser coil (a quarter of an hour, which the caller spends)
static func clean_coil() -> void:
	_u().coil = int(Game.s.day)

## the mixer kneaded a batch today (it only risks breaking on a night it was used)
static func used_mixer() -> void:
	if has("mixer") and not broken("mixer"): _u().mixed = int(Game.s.day)

## a new machine bought: clean, serviced, nothing wrong with it (an engineer booked for the old one is cancelled and
## the money comes back)
static func new_machine(m: String) -> void:
	var u := _u()
	if m == "fridge": u.coil = int(Game.s.day)
	if m == "mixer": u.mix = int(Game.s.day)
	if m == "freezer": u.frost = int(Game.s.day)
	u.broken.erase(m)
	if u.visits.has(m):
		Game.s.cash += float(u.visits[m].cost)
		u.visits.erase(m)

## call the engineer out: to mend it if it is broken, else (the mixer) to service it. Pays now. {ok, text}
static func call_engineer(m: String) -> Dictionary:
	if not has(m): return {"ok": false, "text": "There is no %s for an engineer to look at" % m}
	if coming(m): return {"ok": false, "text": "The engineer is coming at %s" % when(m)}
	var f := fault(m)
	var mend := not f.is_empty()
	if not mend and m == "fridge": return {"ok": false, "text": "The fridge is working: clean its coil yourself"}
	var c: int = int(f.cost) if mend else service_cost()
	if float(Game.s.cash) < c: return {"ok": false, "text": "The engineer wants %s and you have %s" % [Kit.money(c), Kit.money(Game.s.cash)]}
	Game.s.cash -= c
	Game.s.book.repairs = float(Game.s.book.get("repairs", 0.0)) + c
	var now := int(Game.s.clock)
	var v := {"day": int(Game.s.day), "at": now + COMES, "mend": mend, "cost": c}
	if now + COMES > LATE: v = {"day": int(Game.s.day) + 1, "at": NEXT_AM, "mend": mend, "cost": c}
	_u().visits[m] = v
	return {"ok": true, "text": "The engineer comes at %s to %s (%s)" % [when(m), ("replace " + String(f.name)) if mend else "service the mixer", Kit.money(c)]}

## the engineer's visits that are due by now. Returns notes
static func tick() -> Array:
	var notes := []
	if not Game.s.has("upkeep"): return notes
	var u := _u()
	for m in u.visits.keys():
		var v: Dictionary = u.visits[m]
		if int(v.day) > int(Game.s.day) or (int(v.day) == int(Game.s.day) and int(Game.s.clock) < int(v.at)): continue
		u.visits.erase(m)
		if m == "fridge": u.coil = int(Game.s.day)
		else: u.mix = int(Game.s.day)
		if bool(v.mend) or u.broken.has(m):              # (broken since you booked the service: he mends it too)
			var f: Dictionary = u.broken.get(m, {})
			u.broken.erase(m)
			notes.append("The engineer has been and replaced %s: the %s is working again (and he %s while he was here)." % [f.get("name", "the part"), m,
				"cleaned the condenser coil" if m == "fridge" else "serviced it"])
		else:
			notes.append("The engineer has serviced the mixer: fresh oil in the gearbox, the belt and the guard switch checked.")
	return notes

## the night: anything at risk may give out. Returns notes for the morning
static func night() -> Array:
	var notes := []
	for m in MACHINES:
		var p := risk(m)
		if p <= 0.0: continue
		var r: float = test_roll if test_roll >= 0.0 else randf()
		if r >= p: continue
		var worn: float = coil() if m == "fridge" else service()
		var fs: Array = FAULTS[kind(m)].filter(func(x): return worn >= float(x.get("worn", 0.0)))
		var f: Dictionary = fs[mini(fs.size() - 1, int(r / p * fs.size()))]
		_u().broken[m] = {"id": f.id, "name": f.name, "cost": cost(m, f), "day": int(Game.s.day)}
		if m == "fridge":
			notes.append("In the night the fridge stopped cooling: %s has gone (the condenser coil was thick with dust). It is warming up: call the engineer, %s with the part (the Jobs page, or tap the fridge)." % [f.name, Kit.money(cost(m, f))])
		else:
			notes.append("The mixer gave out at the end of last night's batch: %s. Until the engineer has been you knead by hand, a kilo at a time. Call him from the Jobs page: %s with the part." % [f.name, Kit.money(cost(m, f))])
	return notes

## one line on how the machine stands, for the Jobs page
static func status(m: String) -> String:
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
