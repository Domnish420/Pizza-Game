class_name Oven
extends RefCounted
## The oven: where each pizza sits on the deck, how the heat reaches it, and the fire.
##
## An electric deck is all ambient, so pizzas bake evenly. Gas has burners at the back. A rotating hearth turns the
## pizzas for you. Oven types and their numbers are in data/upgrades.json ("ovens").
##
## A wood oven is simulated (see the "wood fire" section): logs catch, flare and burn down to a bed of coals; the dome
## heats up and cools down slowly behind the fire; the deck is a grid of temperatures, hottest by the fire, cooler
## toward the mouth, and it cools under every pizza and recovers after. Each pizza bakes from where it actually sits:
## its underside from the deck under it, each edge from the dome plus the flames' radiant heat, which is strongest on
## the edge squarely facing the fire and falls off with distance. So pizzas by the fire bake fast and char on that
## side unless you turn them, pizzas by the mouth bake slower and more evenly, and the oven must be lit long before
## service (the morning job) and kept fed with logs.
##
## A deck oven (electric, gas, the rotating hearth) is switched on in the morning: its stone comes up from the room to
## its thermostat (see "a deck oven's heat"), and every cold pizza on it draws the stone down for a while. What has gone
## on it (Upkeep.oven_fault: an element, the contactor, the pilot's thermocouple, the jets, the hearth's motor) changes
## how it heats (`fault`).

const VW := 400.0          # the oven view is VW x VH units
const VH := 320.0
const SHELF := 2           # pizzas that can wait on the landing shelf
const SHELF_POS := [Vector2(140, 284), Vector2(260, 284)]
const MOUTH := 250.0       # the mouth line on the deck map (OvenView.MOUTH_Y)
## a dome oven's floor is an ellipse (its round deck, 1.2 m across: tools/models/common.py, DR/D_SX/D_SZ), and the
## entrance tunnel in front of it, between the mouth's sides
const FLOOR_C := Vector2(200.0, 124.5)
const FLOOR_R := Vector2(197.9, 121.3)
const TUNNEL := Vector3(114.2, 285.8, 233.8)      # its sides (x from, x to) and where it opens into the vault (y): the mouth, 520 mm wide

## a wood oven's deck is real size (its floor ellipse is a round deck 1.2 m across, 3 mm a unit across it): its pizzas
## are their real 30 cm, and five fit round the fire, as in a real 1.2 m oven; the large dome's eight are a little
## smaller to fit. Each: [radius, the slots], packed clear of the fire and of each other (spot_ok)
const WOOD_SLOTS := {
	5: [49.5, [Vector2(127, 65), Vector2(220, 65), Vector2(313, 71), Vector2(172, 146), Vector2(265, 149)]],
	8: [44.0, [Vector2(113, 58), Vector2(197, 58), Vector2(281, 58), Vector2(338, 118), Vector2(152, 130), Vector2(236, 130),
		Vector2(293, 190), Vector2(191, 202)]],
}

## a deck oven's deck is real size too (FPWorld.DECK_S metres a unit, the same 3.26 mm each way, so a pizza of radius 46
## is its real 30 cm): the compact electric bakes 2 side by side on a deck 680 x 385 mm, the twin-deck 2 x 2 on its
## 680 x 705 mm working deck, the gas deck 3 x 2 on 920 x 705 mm. Each: [the deck (its front edge on the mouth line),
## the slots, the front row first]
const DECK_SLOTS := {
	2: [Rect2(96, 132, 208, 118), [Vector2(150, 192), Vector2(250, 192)]],
	4: [Rect2(96, 34, 208, 216), [Vector2(150, 192), Vector2(250, 192), Vector2(150, 92), Vector2(250, 92)]],
	6: [Rect2(59, 34, 282, 216), [Vector2(106, 192), Vector2(200, 192), Vector2(294, 192), Vector2(106, 92), Vector2(200, 92),
		Vector2(294, 92)]],
}
const DECK_PRAD := 46.0

const HEAT_R := 37.8        # the edge a wood oven's flames are measured to (the radius its heat was tuned on)

var tier: Dictionary
var kind := "electric"
var def: Dictionary
var slots := 2
var bake_time := 22.0
var tempo := 1.0           # how many times longer everything in here takes than the bake and fire times below (Day.slow())
var pos := []              # centre of each deck spot
var prad := 40.0           # the radius a pizza is drawn at (a wood oven's: its real 15 cm, WOOD_SLOTS)
var area := Rect2()        # the part of the chamber pizzas sit in
var fire_pos := Vector2.ZERO
var far := 300.0
var fire := 1.0            # wood only: how hot the fire is. 1.0 is right, below 0.6 is dying, above 1.2 is fierce
var gfire := 1.0           # Operation Pizza: the flames' share of their heat in the station's gravity (Gravity.fire):
                           # weightless they starve, and flare when it comes back. An electric deck does not care
var wood_grade := 2.0
var items := []            # on the deck: {slot, at (where it sits on the deck), owner "me"/"staff", pz, tk, q, p, mult, auto}
var shelf := []            # your pizzas waiting to go in

func _init(t: Dictionary) -> void:
	tier = t
	kind = t.type
	def = Data.OVENS[kind]
	slots = int(t.slots)
	bake_time = float(t.bake)
	if def.feeds or kind == "rotary":
		area = Rect2(112, 26, 258, 206)
		fire_pos = Vector2(58, 129)
	else:
		area = Rect2(40, 30, 320, 196)
	var cols := int(ceil(sqrt(slots * area.size.x / area.size.y)))
	var rows := int(ceil(float(slots) / cols))
	var cw := area.size.x / cols
	var ch := area.size.y / rows
	prad = min(min(cw, ch) * 0.44, 46.0)
	far = 1.0
	for i in slots:
		var p := area.position + Vector2(cw * (i % cols + 0.5), ch * (i / cols + 0.5))
		pos.append(p)
	if def.feeds and WOOD_SLOTS.has(slots):
		prad = WOOD_SLOTS[slots][0]
		pos.assign(WOOD_SLOTS[slots][1])
	elif not (def.feeds or kind == "rotary") and DECK_SLOTS.has(slots):
		area = DECK_SLOTS[slots][0]
		prad = DECK_PRAD
		pos.assign(DECK_SLOTS[slots][1])
	for p in pos: far = max(far, p.distance_to(fire_pos))

# ---------- the deck ----------
func free_slot() -> int:
	for i in slots:
		if item_in(i) == null: return i
	return -1

## the free spot nearest p (a pizza slid in there goes to it), or -1 when the deck is full
func free_slot_near(p: Vector2) -> int:
	var best := -1
	for i in slots:
		if item_in(i) == null and (best < 0 or p.distance_to(pos[i]) < p.distance_to(pos[best])): best = i
	return best

func item_in(slot: int):
	for o in items:
		if o.slot == slot: return o
	return null

func mine() -> Array:
	return items.filter(func(o): return o.owner == "me")

func load_pizza(pz: Pizza, slot: int, auto: bool, at: Vector2 = Vector2.INF) -> Dictionary:
	shelf.erase(pz)
	pz.stage = "oven"
	var o := {"slot": slot, "at": pos[slot] if at == Vector2.INF else at, "owner": "me", "pz": pz, "mult": float(pz.d.bake), "auto": auto, "p": 0.0}
	land(o)
	items.append(o)
	return o

func load_staff(tk: Dictionary, slot: int) -> void:
	var o := {"slot": slot, "at": pos[slot], "owner": "staff", "tk": tk, "p": 0.0, "mult": float(Data.DOUGHS[tk.rec.base].bake), "auto": true}
	land(o)
	items.append(o)

## where a pizza can sit, on a deck you can place pizzas on freely (a wood oven): inside the chamber, off the fire,
## not on top of another pizza
func free_place() -> bool:
	return def.feeds

func spot_ok(p: Vector2, except = null) -> bool:
	if not on_floor(p, prad): return false
	if def.fire > 0.0 and kind != "gas" and p.distance_to(fire_pos) < 52.0 + prad * 0.85: return false
	for o in items:
		if o != except and p.distance_to(o.at) < prad * 1.85: return false
	return true

## a circle of radius r at p lies on the deck: inside a dome oven's elliptical floor (or the tunnel in front of it),
## or on a deck oven's deck (its middle at least half its radius in from the edges); never past the mouth
func on_floor(p: Vector2, r: float) -> bool:
	if p.x < r + 8.0 or p.x > 383.0 - r or p.y < 14.0 + r or p.y > MOUTH - r * 0.5: return false
	if not (def.feeds or kind == "rotary"): return area.grow(-r * 0.5).has_point(p)
	if p.y >= TUNNEL.z and p.x >= TUNNEL.x + r and p.x <= TUNNEL.y - r: return true
	var q := (p - FLOOR_C) / (FLOOR_R - Vector2(r, r) * 0.85)
	return q.length_squared() <= 1.0

# ---------- what lies on the deck ----------
## Flour falls off every pizza as it is slid in: round the spot it lands on, most on the side the peel is pulled back
## out from. On a hot deck it chars (black in about half a minute at 430 °C, minutes on a cooler deck oven), and every
## log thrown on puffs a little ash out over the floor round the fire. The next pizza laid over it picks up what is under
## it, stuck to its bottom: black, bitter specks. So a pizzaiolo brushes the floor every few pizzas (the oven brush): a
## swipe over the bare deck sweeps it off. Kept on the heat grid's cells (GW x GH, GC units each), in grams.
const SPILL := 0.9         # g of flour a launch leaves round the pizza ...
const SPILL_F := 2.0       # ... and this much more for each unit of flour under the base (PizzaBase.flour)
const ASH_PUFF := 0.35     # g of ash a log puffs out over the floor round the fire
const CHAR_T := 230.0      # flour on the deck chars above this (°C) ...
const CHAR_S := 4.0        # ... going black in about this many oven seconds at 430 °C (half a minute, real), slower cooler
const PICK := 0.75         # the share of what is under it a pizza picks up as it lands
const BRUSH_R := 30.0      # half the brush head's width (a 20 cm head)
const BRUSH_L := 22.0      # sweeping this far over a spot takes most of what is on it (1 - 1/e)
var dust := PackedFloat32Array()    # g of loose flour on each cell
var soot := PackedFloat32Array()    # g of black on each cell: charred flour and ash

func _debris() -> void:
	if dust.is_empty():
		dust.resize(GW * GH)
		soot.resize(GW * GH)

## all the flour and black on the floor (g)
func debris(black_only: bool = false) -> float:
	var s := 0.0
	for i in soot.size(): s += soot[i] + (0.0 if black_only else dust[i])
	return s

## the black on the floor under a circle of radius r at p (g)
func black_under(p: Vector2, r: float) -> float:
	var s := 0.0
	for i in soot.size():
		if soot[i] > 0.0: s += soot[i] * _under(cell_at(i).distance_to(p), r)
	return s

## how much of a cell whose centre is d from a pizza's middle lies under it (soft at the rim: the cells are coarse)
static func _under(d: float, r: float) -> float:
	return clampf((r - d) / GC + 0.5, 0.0, 1.0)

## a pizza going down on the deck at o.at: first it picks up what is under it (the black sticks to its bottom), then the
## flour that falls off it lands round it (`spill` false: only moved, nothing falls)
func land(o: Dictionary, spill: bool = true) -> void:
	_debris()
	var pz = o.get("pz")
	var r: float = prad * (pz.base.R / 106.0 if pz != null else 1.0)
	var at: Vector2 = o.at
	for i in soot.size():
		var w := _under(cell_at(i).distance_to(at), r)
		if w <= 0.0: continue
		var got := soot[i] * PICK * w
		soot[i] -= got
		dust[i] -= dust[i] * PICK * w                    # (loose flour too, baked into its bottom: harmless)
		if pz != null: pz.deck_black += got
	if not spill: return
	var g: float = SPILL + SPILL_F * clampf(pz.base.flour if pz != null else 0.4, 0.0, 2.2)
	var ws := PackedFloat32Array()
	ws.resize(soot.size())
	var tot := 0.0
	for i in soot.size():
		var c := cell_at(i)
		if not on_floor(c, 0.0): continue
		var v := c - at
		var d := v.length()
		var w := exp(-pow((d - r * 1.15) / (r * 0.2), 2))           # a ring just outside its rim ...
		if d > 0.0: w *= 1.0 + 1.5 * maxf(v.y / d, 0.0)          # ... thicker toward the mouth, where the peel came out
		ws[i] = w
		tot += w
	if tot <= 0.0: return
	for i in soot.size(): dust[i] += g * ws[i] / tot

## a log thrown on: a puff of ash settles over the floor round the fire
func _ash_puff() -> void:
	_debris()
	var ws := PackedFloat32Array()
	ws.resize(soot.size())
	var tot := 0.0
	for i in soot.size():
		var c := cell_at(i)
		if not on_floor(c, 0.0): continue
		ws[i] = exp(-pow(c.distance_to(fire_pos) / 85.0, 2))
		tot += ws[i]
	if tot <= 0.0: return
	for i in soot.size(): soot[i] += ASH_PUFF * ws[i] / tot

## the flour on the hot deck charring (dt oven seconds)
func _char(dt: float) -> void:
	if dust.is_empty(): return
	for i in dust.size():
		if dust[i] <= 0.0: continue
		var c := cell_at(i)
		var t: float = deck_at(c) if def.feeds else deck_t
		var k: float = maxf(t - CHAR_T, 0.0) / (430.0 - CHAR_T) / CHAR_S * dt
		if k <= 0.0: continue
		var b: float = dust[i] * minf(k, 1.0)
		dust[i] -= b
		soot[i] += b

## the brush swept over the deck from a to b: what lies within the head's reach goes (not from under a pizza). Returns
## the grams swept off
func brush(a: Vector2, b: Vector2) -> float:
	_debris()
	var ln := a.distance_to(b)
	if ln <= 0.0: return 0.0
	var f := 1.0 - exp(-ln / BRUSH_L)
	var got := 0.0
	for i in soot.size():
		if soot[i] + dust[i] <= 0.0: continue
		var c := cell_at(i)
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > BRUSH_R: continue
		if items.any(func(o): return c.distance_to(o.at) < prad * 0.9): continue
		got += (soot[i] + dust[i]) * f
		soot[i] *= 1.0 - f
		dust[i] *= 1.0 - f
	return got

## the whole floor brushed (between services, or by an oven tender): what is not under a pizza goes
func brush_all() -> void:
	_debris()
	for i in soot.size():
		var c := cell_at(i)
		if items.any(func(o): return c.distance_to(o.at) < prad * 0.9): continue
		soot[i] = 0.0
		dust[i] = 0.0

# ---------- heat ----------
func level() -> float:
	if def.feeds: return clamp((dome - 150.0) / 330.0, 0.1, 1.5)
	return clamp((deck_t - 100.0) / (set_t() - 100.0), 0.02, 1.45)

## the heat over the pizzas on a deck: the stone's, except that a dead top element leaves the tops only what the stone
## gives off, and a dead bottom one leaves the top elements running flat out (the thermostat is never satisfied)
func top_level() -> float:
	match fault:
		"top": return level() * 0.45
		"bottom": return minf(1.0, level() * 1.45) if on else level()
	return level()

## how fast the hearth turns the pizzas (none when its motor has gone)
func spin() -> float:
	return 0.0 if fault == "motor" else float(def.spin)

## heat reaching the edge of a pizza at `at` that faces world angle `ang` (deck ovens and the rotary hearth)
func heat(at: Vector2, ang: float) -> float:
	if def.fire <= 0.0: return def.ambient * top_level()
	var facing := -PI / 2.0
	var k := 1.0
	if kind != "gas":
		var v: Vector2 = fire_pos - at
		facing = v.angle()
		k = lerp(1.25, 0.8, clamp(v.length() / far, 0.0, 1.0))
	var fl := (0.6 if fault == "jets" else 1.0) * gfire         # (lazy yellow flames off choked jets)
	return (def.ambient + def.fire * fl * k * (1.0 + cos(ang - facing)) / 2.0) * top_level()

func add_log(grade: float, w: float = DRY_W) -> void:
	wood_grade = grade
	if not def.feeds:
		fire = min(1.5, fire + 0.4)
		return
	logs.append({"age": 0.0, "m": 1.0, "g": grade, "w": w})
	fire = power()
	_ash_puff()

## move everything on by dt seconds. speed scales bake time (below 1 = faster). Returns staff pizzas that are done.
## The times in here (bake seconds, logs, coals, the dome and the deck) are the test pace's: `tempo` stretches them.
func step(dt: float, speed: float) -> Array:
	var done := []
	dt /= tempo
	if def.feeds: _burn(dt)
	else: _heat_deck(dt)
	_char(dt)
	if fault == "thermocouple" and on:           # a worn thermocouple: the pilot holds a while, then the valve shuts
		pilot -= dt
		if pilot <= 0.0:
			on = false
			went_out = true
	for o in items.duplicate():
		var t: float = bake_time * speed * o.mult
		if o.owner == "staff":
			o.p += level() * dt / t
			if o.p >= 1.0:
				items.erase(o)
				done.append(o)
			continue
		var pz: Pizza = o.pz
		pz.oven_min += dt / MIN_S
		if spin() > 0.0: pz.turn += spin() * dt
		elif o.auto and def.fire > 0.0: pz.turn += 1.3 * dt
		if def.feeds:
			_bake_wood(o, pz, dt, t)
		else:
			var domed: bool = o.get("domed", false)           # (held up near the top: more heat on the top, none from the deck)
			for j in Pizza.NSEC:
				var h := heat(o.at, j * TAU / Pizza.NSEC + pz.turn) * (1.6 if domed else 1.0)
				pz.bake[j] += h * dt / t * (def.soft if pz.bake[j] > 1.0 else 1.0)
				_spot(pz, j, (h - def.ambient * level()) * 0.8, dt, t)          # (gas flames spot it a little; elements barely)
			if not domed: pz.floor += (def.ambient + def.fire * 0.5) * level() * dt / t * (def.soft if pz.floor > 1.0 else 1.0) * pz.floor_k()
		o.p = pz.bake_avg()
	return done

# ---------- a deck oven's heat ----------
## A deck oven's stone heats from the room toward its thermostat ("set" in upgrades.json) with a time constant of "warm"
## minutes: 95% of the way in three of them (an electric deck about 45 minutes, a gas deck half an hour, the big
## rotating hearth an hour), the way a real one comes up. Everything bakes at (heat - 100) / (set - 100) of its proper
## speed, so a cold oven barely colours a pizza. A pizza put in cold draws heat out of the stone under it, most while
## its base is still raw, so a busy deck runs some 30 °C under its setting and climbs back as it empties.
const ROOM := 20.0
const DECK_DRAW := 0.004       # how fast a raw base draws the stone down (a share of its heat over 120 °C, per second)
const MIN_S := 8.0             # the oven's seconds in a minute of real heating (the test pace's: 60 / Day's 7.5)
var deck_t := 330.0            # a deck oven's stone, °C
var on := true
var fault := ""                # what has gone on it (Upkeep.oven_fault), set by the service
var pilot := INF               # a worn thermocouple: oven seconds until its pilot goes out again
var went_out := false          # its pilot has just gone out (the service tells you and clears it)
const PILOT := [20.0, 40.0]    # minutes a worn thermocouple holds the pilot once it is lit

## its thermostat
func set_t() -> float:
	return float(def.get("set", 330.0))

## the heat of a deck oven of this kind `minutes` (clock minutes, between services) after it was switched on (-1: never),
## with what has gone on yours
static func warm_deck(k: String, minutes: float) -> float:
	if minutes < 0.0: return ROOM
	var f := Upkeep.oven_fault() if String(Game.tier("oven").type) == k else ""
	return ROOM + (fault_to(k, f) - ROOM) * (1.0 - exp(-minutes / fault_tau(k, f)))

## where a deck oven's stone settles with the fault `f`: a dead bottom element leaves it the heat from above (about 70%
## of the way), a stuck contactor never switches the elements off, choked jets burn lazy
static func fault_to(k: String, f: String) -> float:
	var st := float(Data.OVENS[k].get("set", 330.0))
	match f:
		"bottom": return ROOM + (st - ROOM) * 0.7
		"contactor": return st + 90.0
		"jets": return st - 45.0
	return st

## its heating time constant (minutes) with the fault `f`: half its elements, or lazy flames, heat it slower
static func fault_tau(k: String, f: String) -> float:
	var w := float(Data.OVENS[k].get("warm", 15.0))
	match f:
		"top", "bottom": return w * 1.6
		"jets": return w * 1.8
	return w

## minutes from switching on until it is within 15 °C of its setting (ready)
static func warm_minutes(k: String) -> float:
	var d: Dictionary = Data.OVENS[k]
	return float(d.get("warm", 15.0)) * log((float(d.get("set", 330.0)) - ROOM) / 15.0)

func _heat_deck(dt: float) -> void:
	var tau: float = fault_tau(kind, fault) * MIN_S
	var to: float = fault_to(kind, fault) if on else ROOM
	deck_t += (to - deck_t) * (1.0 - exp(-dt / (tau if on else tau * 4.0)))
	var raw := 0.0
	for o in items:
		raw += maxf(0.0, 1.0 - (float(o.pz.floor) if o.owner == "me" else float(o.p)))
	deck_t -= DECK_DRAW * raw / float(slots) * maxf(0.0, deck_t - 120.0) * dt

# ---------- the wood fire ----------
const GW := 20             # the deck as a grid of temperatures: 20 x 13 cells of 20 units (the map's 400 x 260)
const GH := 13
const GC := 20.0
const DOME_HOT := 480.0    # the dome with a good fire: two logs burning on a bed of coals
const FIRE_REACH := 90.0   # how far the flames' heat carries (deck units, about 21 cm)

var logs := []             # burning: {age (s), m (what is left, 1 to 0), g (grade)}
var coals := 0.0           # the bed of embers (1 = a good bed)
var dome := 480.0          # degrees C under the dome
var deck := PackedFloat32Array()
var lit := true            # false: a cold oven that has to be lit
var ash := 0.0             # kg of ash on the hearth under the fire (Game.s.oven_ash between days)

## Every log burns down to about 15 g of ash (1% of a 1.5 kg split log): a day's fire leaves 0.3-0.4 kg on the hearth
## round it. Up to ASH_OK it does no harm; deeper, the bed chokes the air the fire draws from under it and the flames
## burn lower (by up to a third, four days' ash), the oven heats slower in the morning, and the bed only grows: it is
## raked out cold, first thing, into the metal bin (the morning job, before lighting).
const ASH_LOG := 0.015
const ASH_OK := 0.4

## how freely a fire draws over this much ash (1 clean, down to 0.65 choked)
static func draught_of(kg: float) -> float:
	return 1.0 - clampf((kg - ASH_OK) / 3.0, 0.0, 0.35)

func draught() -> float:
	return draught_of(ash)

## the flames: each log catches (slowly on a cold hearth, slower still wet), burns, and fades to nothing as it burns down
func flame() -> float:
	var f := 0.0
	for l in logs:
		var w: float = float(l.get("w", DRY_W))
		var catch: float = min(1.0, l.age / ((12.0 if coals > 0.25 else 30.0) * wet_catch(w)))
		f += catch * 0.5 * (0.85 + 0.075 * l.g) * wet_heat(w) * (0.4 + 0.6 * min(1.0, l.m / 0.25))
	return f * draught() * gfire

## all the heat the fire gives: flames and coals
func power() -> float:
	return flame() + 0.45 * coals

## the heat the fire will give once every log on it has caught: whoever tends it goes by this, so they do not keep
## throwing logs on while the last one takes
func power_soon() -> float:
	var f := 0.0
	for l in logs: f += 0.5 * (0.85 + 0.075 * l.g) * wet_heat(float(l.get("w", DRY_W))) * (0.4 + 0.6 * min(1.0, l.m / 0.25))
	return f + 0.45 * coals

## logs that have not caught properly yet
func catching() -> int:
	return logs.filter(func(l): return l.age < (12.0 if coals > 0.25 else 30.0) * wet_catch(float(l.get("w", DRY_W)))).size()

func dome_target() -> float:
	var p := power()
	return 20.0 + (DOME_HOT - 20.0) * p / (0.3 + 0.7 * p) if p > 0.0 else 20.0

## the deck centre of cell i on the map
func cell_at(i: int) -> Vector2:
	return Vector2((i % GW + 0.5) * GC, (i / GW + 0.5) * GC)

## what a spot on the deck heads for under this dome: hotter near the fire and over the coals, cooler by the mouth
func deck_target(c: Vector2, d_dome: float) -> float:
	var d := c.distance_to(fire_pos)
	var near := exp(-pow(d / 150.0, 2))
	var mouth := 1.0 - 0.12 * pow(clamp(c.y / MOUTH, 0.0, 1.0), 2)
	return 20.0 + (d_dome - 20.0) * (0.9 + 0.24 * near) * mouth + coals * 90.0 * exp(-pow(d / 80.0, 2))

func deck_at(p: Vector2) -> float:
	if deck.is_empty(): return dome
	var gx := clampi(int(p.x / GC), 0, GW - 1)
	var gy := clampi(int(p.y / GC), 0, GH - 1)
	return deck[gy * GW + gx]

## the logs burn down, the coals build and fade, the dome follows the fire, the deck follows the dome and cools
## under every pizza on it
func _burn(dt: float) -> void:
	if deck.is_empty(): _fill_deck(dome)
	for l in logs:
		l.age += dt
		var w: float = float(l.get("w", DRY_W))
		var life: float = 70.0 * (1.0 + 0.15 * (l.g - 2.0)) * (1.0 + maxf(0.0, w - DRY_W) * 1.5)
		var b: float = min(1.0, l.age / (12.0 * wet_catch(w))) * dt / life
		l.m -= b
		coals += b * 0.35
		ash += b * ASH_LOG
	logs = logs.filter(func(l): return l.m > 0.0)
	coals = clamp(coals - dt * coals / 110.0, 0.0, 1.6)
	dome += (dome_target() - dome) * (1.0 - exp(-dt / 40.0))
	var k := 1.0 - exp(-dt / 28.0)
	for i in GW * GH:
		var c := cell_at(i)
		var tv: float = deck[i]
		tv += (deck_target(c, dome) - tv) * k
		for o in items:
			if c.distance_to(o.at) < prad: tv -= 0.035 * max(0.0, tv - 150.0) * dt
		deck[i] = tv
	fire = power()
	lit = power() > 0.02 or dome > 150.0
	# the fire's smoke lays soot on a cool dome; a hot one burns it off
	var smoke: float = clampf(flame(), 0.0, 1.0) * clampf((SOOT_DIRTY - dome) / 150.0, 0.0, 1.0)
	var burn: float = clampf((dome - SOOT_CLEAN) / 60.0, 0.0, 1.0)
	var s: float = dome_soot + smoke * dt / (SOOT_LAY * MIN_S) - burn * dt / (SOOT_BURN * MIN_S)
	# damp logs keep smoking: they hold even a hot dome grey (black, soaking wet), laying it back up as fast as it smokes
	var lw := logs_w()
	var keep: float = wet_black(lw) * clampf(flame() / 0.3, 0.0, 1.0)
	s = maxf(s, minf(keep, dome_soot + wet_smoke(lw) * dt / (SOOT_LAY * MIN_S)))
	dome_soot = clampf(s, 0.0, 1.0)

func _fill_deck(d_dome: float) -> void:
	deck.resize(GW * GH)
	for i in GW * GH: deck[i] = deck_target(cell_at(i), d_dome)

## the day starts: the oven was lit `minutes` (game minutes) before opening and kept going, or (-1) never lit. A wood
## oven starts from `t0`: what its masonry kept of last night's heat (residual()), when it was lit or, not lit, now
func start_day(minutes: float, grade: float = 2.0, t0: float = ROOM, w: float = DRY_W) -> void:
	if not def.feeds:
		deck_t = ROOM + (fault_to(kind, fault) - ROOM) * (1.0 - exp(-minutes / fault_tau(kind, fault))) if minutes >= 0.0 else ROOM
		on = true                                  # (never switched on: it is, the moment you open)
		if fault == "thermocouple": pilot = randf_range(10.0, PILOT[1]) * MIN_S
		return
	wood_grade = grade
	logs = []
	t0 = clampf(t0, ROOM, DOME_HOT)
	if minutes < 0.0:
		dome_soot = 0.0                            # (last night's fire left it clean)
		dome = t0
		coals = 0.0
		deck.resize(GW * GH)
		deck.fill(t0)
		lit = false
		fire = 0.0
		return
	dome = warm_dome(minutes, ash, t0, w)
	dome_soot = soot_at(minutes, ash, t0, w)
	coals = min(1.0, minutes / 60.0)
	deck.resize(GW * GH)
	for i in GW * GH:
		var full := deck_target(cell_at(i), DOME_HOT)
		deck[i] = full - (full - minf(t0, full)) * exp(-minutes * wet_heat(w) / 55.0)
	for k in 2: logs.append({"age": 20.0 * wet_catch(w), "m": 0.8, "g": grade, "w": w})          # kept fed: two logs going at opening
	lit = true
	fire = power()

## light a gas deck's pilot again (the knob held in till the thermocouple warms): a worn one holds a while
func relight() -> void:
	on = true
	went_out = false
	if fault == "thermocouple": pilot = randf_range(PILOT[0], PILOT[1]) * MIN_S

## the dome's heat for a morning oven lit `minutes` ago (for the kitchen between services), over this much ash, lit
## at t0 °C (a cold oven at the room's)
static func warm_dome(minutes: float, ash_kg: float = 0.0, t0: float = ROOM, w: float = DRY_W) -> float:
	return DOME_HOT - (DOME_HOT - clampf(t0, ROOM, DOME_HOT)) * exp(-max(0.0, minutes) * draught_of(ash_kg) * wet_heat(w) / 45.0)

## minutes from lighting till the dome is at READY, lit at t0 °C over this much ash
const READY := 430.0
static func ready_minutes(t0: float = ROOM, ash_kg: float = 0.0, w: float = DRY_W) -> float:
	if t0 >= READY: return 0.0
	return 45.0 / draught_of(ash_kg) / wet_heat(w) * log((DOME_HOT - maxf(t0, ROOM)) / (DOME_HOT - READY))

# ---------- wet wood ----------
## A log is part water: kiln-dried about 14% of its weight, the best beech and olive 12, air-dried logs off a yard about
## 25 (`Stock.WOOD_W`; stacked in the dry store they drift toward what its air holds). Burning, the water has to boil
## off first: a wet log gives less heat (`lhv`: 18.5 MJ a kg of dry wood, less the water's share and what boiling it
## takes) and its flame is cooler, so it radiates less again (`wet_heat`, to the power 1.5). It is slow to catch
## (`wet_catch`) and burns longer, and it smokes: over about 20% it lays soot on the dome even when the dome is hot, and
## from about 25% it keeps it grey or black all service (`wet_smoke`).
const DRY_W := 0.14

## the heat a kilo of wood at this moisture (a fraction of its weight) gives, MJ
static func lhv(w: float) -> float:
	return 18.5 * (1.0 - w) - 2.44 * w

## its fire's heat against a kiln-dried log's
static func wet_heat(w: float) -> float:
	return pow(maxf(lhv(w), 1.0) / lhv(DRY_W), 1.5)

## how much longer it takes to catch
static func wet_catch(w: float) -> float:
	return 1.0 + maxf(0.0, w - DRY_W) * 8.0

## how fast a burning log of this moisture smokes a hot dome back up (0 dry .. 0.5 soaking; a cold fire's smoke is 1)
static func wet_smoke(w: float) -> float:
	return clampf((w - 0.2) / 0.1, 0.0, 1.0) * 0.5

## how black wet logs keep a hot dome, steady (against the soot burning off: SOOT_LAY and SOOT_BURN)
static func wet_black(w: float) -> float:
	return clampf((w - 0.22) / 0.06, 0.0, 1.0)

## the moisture of the wood burning now, by what is left of each log
func logs_w() -> float:
	var t := 0.0
	var m := 0.0
	for l in logs:
		t += float(l.get("w", DRY_W)) * l.m
		m += l.m
	return t / m if m > 0.0 else DRY_W

# ---------- the dome's soot ----------
## A fire burning in a cool chamber burns dirty: its smoke lays soot on the dome, and a few minutes after lighting a cold
## oven the dome is black. Once the dome's face passes about 370 °C the soot burns off and the dome turns white, from
## the crown over the fire outward: the pizzaiolo's sign that the oven is hot through (about an hour after lighting it
## cold). It stays clean while the oven is kept hot; let it fall under 300 °C and the fire smokes black again until
## the dome is back up. (In 3D the chamber's lining darkens with it.)
const SOOT_DIRTY := 300.0    # a fire smokes on a dome cooler than this (fully at 150 °C)
const SOOT_CLEAN := 370.0    # the soot burns off over this (fully from 430 °C)
const SOOT_LAY := 2.0        # minutes a fire in a cold chamber takes to blacken the dome
const SOOT_BURN := 8.0       # minutes a hot dome takes to burn clean
var dome_soot := 0.0         # 0 clean (white), 1 black

## how black the dome is `minutes` after the oven was lit at t0 °C (over this much ash): blackening for its first few
## minutes (less the warmer it was lit), till the dome passes SOOT_CLEAN, then burning clean
static func soot_at(minutes: float, ash_kg: float = 0.0, t0: float = ROOM, w: float = DRY_W) -> float:
	if minutes < 0.0: return 0.0
	var black: float = clampf((SOOT_DIRTY - t0) / 150.0, 0.0, 1.0) * clampf(minutes / SOOT_LAY, 0.0, 1.0)
	var m_clean: float = 45.0 / draught_of(ash_kg) / wet_heat(w) * log((DOME_HOT - minf(t0, SOOT_CLEAN)) / (DOME_HOT - SOOT_CLEAN))
	var left: float = black * (1.0 - clampf((minutes - m_clean) / SOOT_BURN, 0.0, 1.0))
	return maxf(left, clampf(minutes / SOOT_LAY, 0.0, 1.0) * wet_black(w))     # (wet logs keep smoking it)

## the dome by eye
func dome_word() -> String:
	if dome_soot > 0.6: return "black with soot"
	if dome_soot > 0.15: return "grey with smoke" if wet_black(logs_w()) > 0.15 else "clearing"
	return "white"

## the dome's soot between services this morning
static func morning_soot() -> float:
	var L: Dictionary = Game.s.get("oven_lit", {})
	var ash_kg := float(Game.s.get("oven_ash", 0.0))
	if Story.role() == "pizzaiolo": return soot_at(150.0, ash_kg)
	if int(L.get("day", -1)) == Game.s.day: return soot_at(float(Game.s.clock) - float(L.at), ash_kg, lit_from(L), float(L.get("w", DRY_W)))
	return 0.0

# ---------- the night ----------
## A wood oven's masonry holds its heat: some 20 cm of refractory, then insulation, round the chamber. Left open at
## night, the mouth and the flue draw the room's air through it and it is barely warm by morning; with the iron door
## shut it loses heat through its insulation only, and is still at 200-270 °C at seven the next morning. Lit then,
## it comes up to heat in about an hour instead of an hour and a half or more, on the same logs.
## (Newton's cooling, from the chamber's heat at close: the dome's and the floor's.)
const NIGHT_OPEN := 4.0      # hours to cool to within a third (1/e) of the room, the mouth open
const NIGHT_SHUT := 14.0     # ... and with the door shut

## the masonry's heat now: the dome's and the floor's, together
func held() -> float:
	if deck.is_empty(): return dome
	var s := 0.0
	for t in deck: s += t
	return 0.5 * dome + 0.5 * s / deck.size()

## what it is at, at `abs_min` (Stock.abs_min()), from a night's record: {at (abs minute it closed), t (held() then),
## shut (the abs minute its door was shut, or -1)}. An empty record: the room's
static func residual(night: Dictionary, abs_min: float) -> float:
	if night.is_empty(): return ROOM
	var at := float(night.at)
	var shut := float(night.get("shut", -1.0))
	var open_end: float = minf(abs_min, shut) if shut >= 0.0 else abs_min
	var t: float = ROOM + (float(night.t) - ROOM) * exp(-maxf(open_end - at, 0.0) / 60.0 / NIGHT_OPEN)
	if shut >= 0.0: t = ROOM + (t - ROOM) * exp(-maxf(abs_min - maxf(shut, at), 0.0) / 60.0 / NIGHT_SHUT)
	return t

## the oven's heat left from last night at this abs minute (now if -1)
static func left_at(abs_min: float = -1.0) -> float:
	if Story.role() == "pizzaiolo": return ROOM                          # (the boss's oven is the boss's)
	return residual(Game.s.get("oven_night", {}), Stock.abs_min() if abs_min < 0.0 else abs_min)

## what last night left it at when it was lit this morning (lit: the oven_lit record)
static func lit_from(lit: Dictionary) -> float:
	return left_at(float(lit.get("day", Game.s.day)) * 1440.0 + float(lit.get("at", Game.s.clock)))

## the dome between services this morning: lit (and coming up from what the night left) or not
static func morning_dome() -> float:
	var L: Dictionary = Game.s.get("oven_lit", {})
	var ash_kg := float(Game.s.get("oven_ash", 0.0))
	if Story.role() == "pizzaiolo": return warm_dome(150.0, ash_kg)
	if int(L.get("day", -1)) == Game.s.day: return warm_dome(float(Game.s.clock) - float(L.at), ash_kg, lit_from(L), float(L.get("w", DRY_W)))
	return left_at()

## the door is shut tonight (the record of today's close)
static func shut_tonight() -> bool:
	var n: Dictionary = Game.s.get("oven_night", {})
	return not n.is_empty() and int(n.get("day", -1)) == Game.s.day and float(n.get("shut", -1.0)) >= 0.0

## shut the door on tonight's embers (now): false if there is no fire of today's to shut it on, or it is shut
static func shut_door() -> bool:
	var n: Dictionary = Game.s.get("oven_night", {})
	if n.is_empty() or int(n.get("day", -1)) != Game.s.day or float(n.get("shut", -1.0)) >= 0.0: return false
	n.shut = Stock.abs_min()
	return true

## what it will be at when you are in tomorrow (Day.START), as things stand, or with the door shut now
static func by_morning(shut_now: bool = false) -> float:
	var n: Dictionary = Game.s.get("oven_night", {}).duplicate()
	if shut_now and float(n.get("shut", -1.0)) < 0.0: n.shut = Stock.abs_min()
	return residual(n, float(Game.s.day + 1) * 1440.0 + float(Day.START))

## one pizza in the wood oven: the floor from the deck under it; each edge from the dome plus the flames, by how
## squarely it faces the fire and how far it is from it
func _bake_wood(o: Dictionary, pz: Pizza, dt: float, t: float) -> void:
	var r: float = minf(prad, HEAT_R) * pz.base.R / 106.0     # (its edge as the fire's heat was tuned to)
	var dr: float = clamp((dome - 200.0) / 280.0, 0.0, 1.8)
	var under: float = (deck_at(o.at) * 2.0 + deck_at(o.at + Vector2(r * 0.5, 0)) + deck_at(o.at - Vector2(r * 0.5, 0)) + deck_at(o.at + Vector2(0, r * 0.5)) + deck_at(o.at - Vector2(0, r * 0.5))) / 6.0
	var fr: float = clamp((under - 150.0) / 250.0, 0.0, 2.2)
	var fl := flame() + 0.3 * coals
	var domed: bool = o.get("domed", false)               # held up to the dome: its heat on the top, the deck's on nothing
	for j in Pizza.NSEC:
		var a: float = j * TAU / Pizza.NSEC + pz.turn
		var e: Vector2 = o.at + Vector2.from_angle(a) * r
		var v: Vector2 = fire_pos - e
		var facing: float = max(0.0, cos(v.angle() - a))
		var flames: float = 0.95 * fl * facing * min(3.0, pow(FIRE_REACH / max(v.length(), 40.0), 2)) * (1.2 if domed else 1.0)
		var h: float = 0.75 * dr * (DOMED if domed else 1.0) + flames
		pz.bake[j] += h * dt / t * (def.soft if pz.bake[j] > 1.0 else 1.0)
		_spot(pz, j, flames, dt, t)
	if domed: return
	pz.floor += fr * dt / t * (def.soft if pz.floor > 1.0 else 1.0) * (0.35 if o.get("lifted", false) else 1.0) * pz.floor_k()

const DOMED := 2.4         # held up to the dome, the top gets this much more of the dome's heat

## leopard spots: once the crust has set, the flames' radiant heat blisters it in dark spots, more where it hits harder
## (a good spotting all round comes from turning the pizza so each side meets the fire in turn; left facing the fire, one
## side scorches)
const SPOT_HEAT := 0.4
func _spot(pz: Pizza, j: int, flames: float, dt: float, t: float) -> void:
	if pz.bake[j] < 0.4 or flames <= SPOT_HEAT: return
	pz.spots[j] += (flames - SPOT_HEAT) * dt / t * 4.0

## a word on the fire, as you would judge it by eye
func fire_word() -> String:
	var p := power()
	if p < 0.05: return "out" if dome < 150.0 else "out, just coals cooling"
	if p < 0.6: return "dying"
	if p < 0.95: return "low"
	if p <= 1.75: return "just right"
	return "fierce"

## the hottest and coolest spots pizzas can sit on
func deck_range() -> Array:
	var mn := 9999.0
	var mx := -9999.0
	for i in GW * GH:
		var c := cell_at(i)
		if not on_floor(c, prad) or c.distance_to(fire_pos) < 52.0 + prad * 0.85: continue
		mn = min(mn, deck[i])
		mx = max(mx, deck[i])
	return [mn, mx] if mx > -9000.0 else [dome, dome]

## a short word on how one of your pizzas is doing
func status(o: Dictionary) -> String:
	var pz: Pizza = o.pz
	var rng := pz.bake_range()
	var avg := pz.bake_avg()
	if rng[1] > 1.4: return "BURNING"
	var tg: float = pz.bake_target
	if avg >= 0.95 * tg and rng[0] >= 0.85 * tg: return "READY"
	if def.fire > 0.0 and spin() <= 0.0 and not o.auto and rng[1] - rng[0] > 0.22: return "TURN"
	if avg >= 1.12 * tg: return "OVERDONE"
	return "baking"
