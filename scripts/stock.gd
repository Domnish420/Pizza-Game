extends Node
## Autoload `Stock`: everything physical you own, how it is stored, and the kitchen's books.
##
## Ingredients are held as lots: {q amount (g, ml or items), x day it goes out of date (can be fractional),
## g quality 1-5, c cost per unit, f true if it was stacked in front of older stock instead of being rotated}.
## Lots are used in shelf order: whatever is at the front first (f), then oldest date first. Rotating the
## stores clears the f flags so the oldest stock comes forward again.
##
## Prepped food (grated cheese, sliced mushrooms, the day's sauce) goes into 2 and 4 litre tubs, one lot per tub,
## each with a day-dot label (the day it was made) and a use-by (Game.s.prepped). The tubs live in the fridge.
## The pizza counter has a rail of gastronorm pans (Game.s.rail), filled from the tubs (or straight from stock for
## things that need no prep, like sliced pepperoni). Every topping on a pizza comes off the rail.
## Emptied tubs go to the wash-up (Game.s.washup) and are clean stock again once washed.
##
## Deliveries arrive at the back door (Game.s.dock) and are not usable until they are put away.
##
## Frozen meat and seafood (an ingredient with `thaw`) cannot be prepped frozen solid. The day before, its bags come out
## of the freezer onto a tray in the fridge and thaw overnight (`thaw.fridge_h` hours); forgot, and a bag thaws in the
## prep sink under cold running water (`thaw.water_min` minutes a kilo) but must be used that day. A lot that has come
## out carries `th`, the minute (counted from day 0) it is thawed; from then on it lives in the fridge and keeps
## `thaw.life` days. It never goes back in the freezer.
##
## Dough balls are cold-proved in the fridge for a day or more and are stiff and tight straight out of it. Before they
## are opened, a tray comes out onto the side to temper: a lot out of the fridge carries `out`, the minute it came out.
## A 250 g ball warms toward the kitchen's temperature (`dough_temp`, Newton's cooling: most of the way in about two
## hours), and from then on it keeps proving, faster in a warm kitchen (twice as fast for every 10 °C, `dough_over`):
## after five hours or so at 21 °C it is over-proved, slack and weak. Out of the fridge it takes no fridge room. Dough
## still out at close goes back in the fridge (a little the worse for it) or is binned overnight.
##
## The fridge and dry store each have a vent setting (0 closed .. 4 wide open). How much airflow they need
## depends on how full they are. Too little: the fridge runs warm and the dry store damp, and food spoils early.
## Too much: the fridge freezes delicate food, and the dry store lets bugs and mice in.

const VENT_NAME := ["Closed", "Low", "Medium", "High", "Wide open"]
const DOUGH_LITRES := 0.8      # a dough ball in its tray
const FRIDGE_C := 3.0          # dough in the fridge
const KITCHEN_C := [21.0, 24.0, 21.0, 18.0]      # the kitchen by season (spring, summer, autumn, winter)
const KITCHEN_WX := {"sun": 1.0, "heat": 5.0, "cold": -2.0, "snow": -3.0}   # and by the day's weather
const TEMPER_TAU := 90.0       # minutes a 250 g ball takes to come 63% of the way to the kitchen's temperature
const WORKS_C := 15.0          # at this and above a ball opens freely; colder, it fights back and springs back
const PROVE_MIN := 300.0       # minutes of proving out of the fridge (counted at 21 °C) before it starts to over-prove
const OVER_MIN := 180.0        # and how many more till it is well over (over = 1)

# ---------- ingredients ----------
func lots(id: String) -> Array:
	return Game.s.stock.get(id, [])

func _sort(ls: Array) -> void:
	ls.sort_custom(func(a, b):
		var fa: bool = a.get("f", false)
		var fb: bool = b.get("f", false)
		if fa != fb: return fa
		return a.x < b.x)

## how much is in stock; with on_day, only what will still be in date that day
func have(id: String, on_day: int = -1) -> float:
	var t := 0.0
	for l in lots(id):
		if on_day < 0 or l.x > on_day: t += l.q
	return t

## add a lot that goes out of date on day x (default: today + its shelf life)
func add(id: String, q: float, grade: int, unit_cost: float, x: float = -1.0, front: bool = false) -> void:
	if q <= 0: return
	var it: Dictionary = Data.ING[id]
	if x < 0: x = Game.s.day + (int(it.g[grade].life) if it.g.has(grade) else int(it.life))
	if not Game.s.stock.has(id): Game.s.stock[id] = []
	var ls: Array = Game.s.stock[id]
	var w: float = float(WOOD_W.get(grade, Oven.DRY_W)) if id == "wood" else -1.0      # (firewood: how wet it comes)
	for l in ls:
		if l.has("th") or l.has("been"): continue
		if abs(l.x - x) < 0.01 and int(l.g) == grade and abs(l.c - unit_cost) < 0.0000001 and l.get("f", false) == front:
			if w >= 0.0: l.w = (float(l.get("w", w)) * l.q + w * q) / (l.q + q)
			l.q += q
			return
	var lot := {"q": q, "x": x, "g": grade, "c": unit_cost, "f": front}
	if w >= 0.0: lot.w = w
	ls.append(lot)
	_sort(ls)

## take up to q in shelf order. Returns {got, g (average quality), cost, x (earliest date taken)}
func take(id: String, q: float) -> Dictionary:
	return _take_from(lots(id), q)

func _take_from(ls: Array, q: float) -> Dictionary:
	var out := {"got": 0.0, "g": 0.0, "cost": 0.0, "x": 99999.0, "been": 0.0}
	var gw := 0.0
	var ww := 0.0
	var wq := 0.0
	while q > 0.00001 and ls.size() > 0:
		var u: float = min(ls[0].q, q)
		out.been = maxf(out.been, float(ls[0].get("been", 0.0)))     # (food back from the counter: its time out so far)
		if ls[0].has("w"):                                          # (firewood: how wet)
			ww += u * float(ls[0].w)
			wq += u
		ls[0].q -= u
		q -= u
		out.got += u
		gw += u * ls[0].g
		out.cost += u * ls[0].c
		out.x = min(out.x, ls[0].x)
		if ls[0].q <= 0.00001: ls.pop_front()
	if out.got > 0: out.g = gw / out.got
	if wq > 0.0: out.w = ww / wq
	return out

func avg_grade(id: String) -> float:
	var t := 0.0
	var w := 0.0
	for l in lots(id):
		t += l.q
		w += l.q * l.g
	return w / t if t > 0 else 0.0

func avg_cost(id: String) -> float:
	var t := 0.0
	var w := 0.0
	for l in lots(id):
		t += l.q
		w += l.q * l.c
	return w / t if t > 0 else 0.0

## how much goes in the bin tonight
func expiring(id: String) -> float:
	var t := 0.0
	for l in lots(id):
		if l.x <= Game.s.day + 1: t += l.q
	return t

func value(id: String) -> float:
	var t := 0.0
	for l in lots(id): t += l.q * l.c
	return t

## throw an ingredient away (counts as waste)
func bin(id: String) -> void:
	for l in lots(id): log_waste(id, l.q, l.q * l.c, "binned by hand")
	Game.s.stock[id] = []

# ---------- rotation ----------
## stock stacked in front of older stock of the same thing: [{id, front, behind}] (amounts)
func rotation_problems() -> Array:
	var out := []
	for id in Game.s.stock:
		var newest_front := -1.0
		var front := 0.0
		for l in lots(id):
			if l.get("f", false):
				front += l.q
				newest_front = max(newest_front, l.x)
		if front <= 0: continue
		var behind := 0.0
		for l in lots(id):
			if not l.get("f", false) and l.x < newest_front: behind += l.q
		if behind > 0: out.append({"id": id, "front": front, "behind": behind})
	return out

## minutes it takes to rotate everything that needs it
func rotate_minutes() -> float:
	var kg := 0.0
	for p in rotation_problems(): kg += _kg(p.id, p.front + p.behind)
	return 0.0 if kg <= 0 else ceil(4.0 + kg * 0.4)

func rotate_all() -> void:
	for id in Game.s.stock:
		for l in lots(id): l.f = false
		_sort(lots(id))

## rough weight in kg, for working out how long handling takes
func _kg(id: String, q: float) -> float:
	var u: String = Data.ING[id].unit
	return q / 1000.0 if u == "g" or u == "ml" else q * 0.2

# ---------- prepped food in tubs ----------
const TUBS := [4, 2]                       # litres, biggest first
const DAY_DOT := ["Blue", "Yellow", "Red", "Green", "Brown", "Orange", "Black"]   # Monday .. Sunday
const DAY_DOT_COL := ["2f6fd0", "f2c81b", "d23a2a", "2e9a46", "7a4b2a", "f08a1c", "202020"]

func prepped_lots(id: String) -> Array:
	if not Game.s.prepped.has(id): Game.s.prepped[id] = []
	return Game.s.prepped[id]

## grams of prepped food in tubs; with on_day, only what is still in date that day
func prepped(id: String, on_day: int = -1) -> float:
	var t := 0.0
	for l in Game.s.prepped.get(id, []):
		if on_day < 0 or l.x > on_day: t += l.q
	return t

func tub_count(id: String) -> int:
	return Game.s.prepped.get(id, []).size()

## litres one kilo of this takes once it is prepped (or as it comes, for things that need no prep)
func line_vol(id: String) -> float:
	var p = Data.ING[id].prep
	return float(p.vol) if p != null else float(Data.ING[id].litres) * 0.9

func clean_tubs(size: int) -> int:
	return int(have("tub%d" % size))

func tub_litres() -> float:
	var t := 0.0
	for sz in TUBS: t += clean_tubs(sz) * sz
	return t

## the most raw stock that can be prepped into the clean tubs there are
func max_prep_raw(id: String) -> float:
	var p = Data.ING[id].prep
	return tub_litres() / float(p.vol) * 1000.0 / float(p.yield)

## minutes to prep raw_g of an ingredient. mult < 1 is faster (better kit, skilled cook)
func prep_minutes(id: String, raw_g: float, mult: float = 1.0) -> float:
	var p = Data.ING[id].prep
	if p == null: return 0.0
	return max(1.0, raw_g / 1000.0 * float(p.min_kg) * mult * Equip.prep_mult(id))

## prep raw_g of raw stock into tubs. quality 0..1 is how well it was done: it sets the yield and how good it looks.
## Returns {raw, made, tubs: [sizes used], short: true if there were not enough clean tubs}
func prep(id: String, raw_g: float, quality: float = 0.8) -> Dictionary:
	var p = Data.ING[id].prep
	var yld: float = float(p.yield) * (0.9 + 0.1 * clamp(quality, 0.0, 1.0))
	var cap_raw: float = tub_litres() / float(p.vol) * 1000.0 / yld
	var short: bool = raw_g > cap_raw + 1.0
	var block := Equip.prep_block(id)
	if block != "": return {"raw": 0.0, "made": 0.0, "tubs": [], "short": false, "block": block, "unlabelled": 0}
	var t := take_raw(id, min(raw_g, cap_raw))
	var out := {"raw": t.got, "made": 0.0, "tubs": [], "short": short, "block": "", "unlabelled": 0}
	if t.got <= 0: return out
	var made: float = t.got * yld
	out.made = made
	var litres: float = made / 1000.0 * float(p.vol)
	var x: float = min(t.x, float(Game.s.day + int(p.life)))
	var unit_c: float = t.cost / made
	var left := made
	while left > 0.5:
		var size := 4 if (litres > 2.0 and clean_tubs(4) > 0) or clean_tubs(2) == 0 else 2
		if clean_tubs(size) == 0: break
		take("tub%d" % size, 1)
		var fit: float = min(left, size / float(p.vol) * 1000.0)
		var lab := Equip.label_tub()
		if not lab: out.unlabelled += 1
		prepped_lots(id).append({"q": fit, "x": x, "g": t.g, "c": unit_c, "size": size, "made": Game.s.day, "pq": quality, "lab": lab, "at": now_min()})
		out.tubs.append(size)
		left -= fit
		litres -= fit / 1000.0 * float(p.vol)
	prepped_lots(id).sort_custom(func(a, b): return a.x < b.x)
	if t.got - made > 0.5: log_trim(id, t.got - made)
	return out

# ---------- the rail of gastro pans on the counter ----------
## the pans on the counter: as many as the counter holds and you own gastronorm pans for (Equip.rail_size())
func rail() -> Array:
	var n: int = Equip.rail_size()
	var r: Array = Game.s.rail
	while r.size() < n: r.append({"ing": "", "q": 0.0, "x": 0.0, "g": 2.0, "c": 0.0, "pq": 0.8})
	if r.size() > n: _shrink_rail(n)
	return r

## fewer pans than slots (a new counter that takes a different size of pan): what was in the extra pans goes back
func _shrink_rail(n: int) -> void:
	var r: Array = Game.s.rail
	while r.size() > n:
		var pan: Dictionary = r.pop_back()
		if pan.ing == "" or pan.q <= 0.5: continue
		_back_in(pan, 4, true)

func rail_chilled() -> bool:
	return bool(Game.tier("prep").chilled)

## how many grams of this one pan holds
func pan_cap(id: String) -> float:
	return float(Game.tier("prep").pan) / line_vol(id) * 1000.0

func rail_slot(id: String) -> int:
	var r := rail()
	for i in r.size():
		if r[i].ing == id: return i
	return -1

func rail_have(id: String) -> float:
	var t := 0.0
	for pan in rail():
		if pan.ing == id: t += pan.q
	return t

## what can go on a pizza right now: whatever is in the pans on the rail
func avail(id: String) -> float:
	return rail_have(id)

## how well the food in a pan was prepped (0..1), for how the pizza looks
func rail_quality(id: String) -> float:
	var s := rail_slot(id)
	return float(rail()[s].get("pq", 0.8)) if s >= 0 else 0.8

## take something off the rail to put on a pizza
func take_use(id: String, q: float) -> Dictionary:
	var out := {"got": 0.0, "g": 0.0, "cost": 0.0, "x": 99999.0, "w": 0.0}
	for pan in rail():
		if pan.ing != id or q <= 0.00001: continue
		var u: float = min(pan.q, q)
		pan.q -= u
		q -= u
		out.w = (out.w * out.got + wetness(id, pan) * u) / max(out.got + u, 0.0001)
		out.g = (out.g * out.got + pan.g * u) / max(out.got + u, 0.0001)
		out.got += u
		out.cost += u * pan.c
		out.x = min(out.x, pan.x)
	return out

## everything there is of it: on the rail, in tubs, and raw stock as what it would make once prepped
func potential(id: String) -> float:
	var y: float = float(Data.ING[id].prep.yield) if Data.needs_prep(id) else 1.0
	return rail_have(id) + prepped(id) + have(id) * y

## what could fill a pan right now (tubs for prepped food, the stores for the rest)
func refill_source(id: String) -> float:
	return prepped(id) if Data.needs_prep(id) else have(id)

## fill pan i from tubs or stock. Returns {grams, minutes, tubs_emptied}
func refill(i: int) -> Dictionary:
	var pan: Dictionary = rail()[i]
	var out := {"grams": 0.0, "minutes": 1.0, "tubs_emptied": 0}
	var id: String = pan.ing
	if id == "": return out
	var room: float = fill_to(id) - pan.q
	if room <= 0.5: return out
	var got := {}
	if Data.needs_prep(id):
		got = {"got": 0.0, "g": 0.0, "cost": 0.0, "x": 99999.0, "pq": 0.0, "at": -1e9, "been": 0.0}
		var ls := prepped_lots(id)
		while room > 0.5 and ls.size() > 0:
			var tub: Dictionary = ls[0]
			var u: float = min(tub.q, room)
			tub.q -= u
			room -= u
			got.g = (got.g * got.got + tub.g * u) / (got.got + u)
			got.pq = (got.pq * got.got + float(tub.get("pq", 0.8)) * u) / (got.got + u)
			got.at = (got.at * got.got + float(tub.get("at", -1e9)) * u) / (got.got + u) if got.got > 0.0 else float(tub.get("at", -1e9))
			got.got += u
			got.cost += u * tub.c
			got.x = min(got.x, tub.x)
			got.been = maxf(got.been, float(tub.get("been", 0.0)))
			if tub.q <= 0.5:
				ls.pop_front()
				wash_add(int(tub.get("size", 4)))
				out.tubs_emptied += 1
	else:
		got = take(id, room)
		got.pq = 0.85
	if got.got <= 0: return out
	_clock_in(pan, float(got.get("been", 0.0)))
	var total: float = pan.q + got.got
	pan.c = (pan.c * pan.q + got.cost) / total
	pan.g = (pan.g * pan.q + got.g * got.got) / total
	pan.pq = (float(pan.get("pq", 0.8)) * pan.q + got.pq * got.got) / total
	if got.has("at"): pan.at = got.at if pan.q <= 0.5 else (float(pan.get("at", -1e9)) * pan.q + got.at * got.got) / total
	pan.x = got.x if pan.q <= 0.5 else min(pan.x, got.x)
	pan.q = total
	out.grams = got.got
	out.minutes = 1.0 + out.tubs_emptied * 0.5
	return out

## put today's toppings into pans, most used first. Pans holding something no longer needed are emptied back.
## Returns the ids that did not get a pan.
func assign_rail(ids: Array) -> Array:
	var r := rail()
	var missing := []
	for id in ids:
		if rail_slot(id) >= 0: continue
		var free := -1
		for i in r.size():
			if r[i].ing == "" or (not ids.has(r[i].ing) and r[i].q <= 0.5):
				free = i
				break
		if free < 0:
			missing.append(id)
			continue
		r[free] = {"ing": id, "q": 0.0, "x": 0.0, "g": 2.0, "c": 0.0, "pq": 0.8}
	return missing

## the counter at close: an unchilled rail has to go back into tubs (or the stores) in the fridge overnight. Whatever has
## had its four hours out of the fridge cannot go back: it is binned.
func close_rail() -> Array:
	var notes := []
	if rail_chilled(): return notes
	for pan in rail():
		if pan.ing == "" or pan.q <= 0.5: continue
		var id: String = pan.ing
		if out_mins(pan) >= OUT_LIMIT:
			notes.append(_bin_pan(pan) + " at close.")
			continue
		if Data.needs_prep(id):
			var size := 2 if pan.q / 1000.0 * line_vol(id) <= 2.0 else 4
			if clean_tubs(size) == 0: size = 6 - size
			if clean_tubs(size) == 0:
				log_waste(id, pan.q, pan.q * pan.c, "no clean tub")
				notes.append("No clean tub for the %s left on the counter: binned." % Data.ING[id].name.to_lower())
			else:
				take("tub%d" % size, 1)
				_back_in(pan, size, Equip.label_tub())
		else:
			_back_in(pan, 0, false)
		pan.q = 0.0
		pan.erase("out")
		pan.erase("been")
	return notes

## a pan's food back into the fridge: a tub of this size for prepped food (labelled or not), the stores for the rest.
## It takes its time out of the fridge so far with it.
func _back_in(pan: Dictionary, size: int, lab: bool) -> void:
	var id: String = pan.ing
	var been := out_mins(pan)
	if Data.needs_prep(id):
		var tub := {"q": pan.q, "x": pan.x, "g": pan.g, "c": pan.c, "size": size, "made": Game.s.day, "pq": pan.get("pq", 0.8), "lab": lab, "at": float(pan.get("at", -1e9))}
		if been > 0.0: tub.been = been
		prepped_lots(id).append(tub)
		prepped_lots(id).sort_custom(func(a, b): return a.x < b.x)
	elif been > 0.0:
		if not Game.s.stock.has(id): Game.s.stock[id] = []
		var ls: Array = Game.s.stock[id]
		ls.append({"q": pan.q, "x": pan.x, "g": int(round(pan.g)), "c": pan.c, "f": false, "been": been})      # (a lot of its own: not merged)
		_sort(ls)
	else:
		add(id, pan.q, int(round(pan.g)), pan.c, pan.x)

# ---------- toppings out of the fridge ----------
## On a counter with no chilled rail the pans sit at the kitchen's temperature. Cold food may be out of the fridge for
## four hours, all told (the time adds up when it goes back in the fridge and out again); then what is left is binned.
## The oldest food in a pan sets its clock, so a pan topped up before it ran out keeps the old food's time: let a pan
## run down and fill it fresh. On such a counter a pan gets what about three hours' trade will take, not a full pan.
## Filled before service, the pans wait in the cool box: their clock starts when they go out on the counter at opening.
## Hard cheese, dry-cured sausage, olives, capers and the like keep at room temperature (`"ambient": true` in the data).
## A chilled rail keeps it all cold and none of this applies.
const OUT_LIMIT := 240.0      # minutes out of the fridge, all told
const OUT_FILL := 180.0       # an unchilled pan gets what this many minutes of trade will use
const PAN_TAU := 75.0         # minutes a pan of cold food takes to come 63% of the way to the kitchen's temperature

func keeps_out(id: String) -> bool:
	return bool(Data.ING[id].get("ambient", false))

## does this pan count its time out of the fridge
func timed(pan: Dictionary) -> bool:
	return pan.ing != "" and pan.q > 0.5 and not rail_chilled() and not keeps_out(pan.ing)

## minutes the food in this pan has been out of the fridge, all told
func out_mins(pan: Dictionary, now: float = -1.0) -> float:
	if not timed(pan): return 0.0
	var been: float = float(pan.get("been", 0.0))
	var o: float = float(pan.get("out", -1.0))
	if o < 0.0: return been            # (in the cool box till opening)
	return been + maxf(0.0, (now if now >= 0.0 else now_min()) - o)

## food going into a pan that has already been out this long: the pan keeps the oldest food's time. Out on the counter
## in a service; before one it waits in the cool box.
func _clock_in(pan: Dictionary, been: float) -> void:
	if rail_chilled() or keeps_out(pan.ing): return
	var age: float = maxf(out_mins(pan), been) if pan.q > 0.5 else been
	pan.been = age
	pan.out = live_min if live_min >= 0.0 else -1.0

## the service opens: the pans come out of the cool box onto the counter
func rail_out() -> void:
	for pan in rail():
		if timed(pan) and float(pan.get("out", -1.0)) < 0.0: pan.out = now_min()

## how much a pan of this is filled to
func fill_to(id: String) -> float:
	var cap := pan_cap(id)
	if rail_chilled() or keeps_out(id): return cap
	return minf(cap, out_need(id))

## grams of this the next OUT_FILL minutes of trade will use: its share of the menu times the day's covers, spread
## over the opening hours (and never less than four pizzas' worth)
func out_need(id: String) -> float:
	var g := 0.0
	var all: Array = Game.active_recipes()
	for rc in all:
		if rc.spec.has(id): g += float(rc.spec[id])
	if g <= 0.0: return pan_cap(id)
	var each: float = g / float(max(1, all.size()))
	var hours: float = maxf(60.0, Day.close_time() - Day.open_time())
	var per_min: float = float(Game.covers()) * each / hours
	var most: float = 0.0
	for rc in all: most = maxf(most, float(rc.spec.get(id, 0.0)))
	return maxf(per_min * OUT_FILL * 1.2, most * 4.0)

## the food's temperature in a pan (°C): cold from the fridge, warming toward the kitchen's on the counter
func pan_temp(pan: Dictionary) -> float:
	if rail_chilled(): return FRIDGE_C + 1.0
	if pan.ing == "" or pan.q <= 0.5 or keeps_out(pan.ing): return kitchen_at(now_min())
	var o: float = float(pan.get("out", -1.0))
	if o < 0.0: return FRIDGE_C + 2.0
	return warm_to(FRIDGE_C, o, now_min(), PAN_TAU)

## pans that have had their four hours: what is left goes in the bin. Returns a line for each.
func rail_expire() -> Array:
	var notes := []
	if rail_chilled(): return notes
	for pan in rail():
		if timed(pan) and out_mins(pan) >= OUT_LIMIT: notes.append(_bin_pan(pan))
	return notes

## a prep cook filling a pan that has been out a couple of hours bins the last spoonfuls rather than top them up (the
## fresh food would only inherit their clock)
func dregs(id: String) -> void:
	var sl := rail_slot(id)
	if sl < 0: return
	var pan: Dictionary = rail()[sl]
	if not timed(pan) or out_mins(pan) < 120.0 or pan.q > fill_to(id) * 0.25: return
	log_waste(id, pan.q, pan.q * pan.c, "old pan")
	pan.q = 0.0
	pan.erase("out")
	pan.erase("been")

func _bin_pan(pan: Dictionary) -> String:
	var id: String = pan.ing
	var txt := "%s of %s had four hours out of the fridge: binned" % [Data.qty(id, pan.q), Data.ING[id].name.to_lower()]
	log_waste(id, pan.q, pan.q * pan.c, "four hours out")
	pan.q = 0.0
	pan.erase("out")
	pan.erase("been")
	return txt

# ---------- pizza boxes ----------
## Boxes come flat in sleeves. Before service someone folds a stack of them; a takeaway pizza goes into a folded
## box at the pass. With none folded, a box is folded on the spot, which keeps the customer waiting.
const FOLD_MIN := 0.25        # minutes to fold one box by hand

func folded() -> int:
	return int(Game.s.get("folded", 0))

## room by the pass for folded boxes
func fold_cap() -> int:
	return int(round(30.0 * float(Game.venue().size)))

## fold up to n flat boxes. Returns how many were folded.
func fold(n: int) -> int:
	n = int(min(n, min(floor(have("box")), fold_cap() - folded())))
	if n <= 0: return 0
	var t := take("box", n)
	var c0: float = float(Game.s.get("folded_c", 0.0))
	Game.s.folded_c = (c0 * folded() + t.cost) / (folded() + n)
	Game.s.folded = folded() + n
	return n

## take a folded box for a takeaway. {ok, cost, folded_now: true if it had to be folded on the spot}
func box_one() -> Dictionary:
	var now := folded() <= 0
	if now and fold(1) <= 0: return {"ok": false, "cost": 0.0, "folded_now": false}
	Game.s.folded = folded() - 1
	return {"ok": true, "cost": float(Game.s.get("folded_c", 0.0)), "folded_now": now}

## folded boxes a day like today will need
func boxes_needed(day: int = -1) -> int:
	var take_share := 1.0 if Game.calc().tables == 0 else 0.5
	return int(ceil(Game.covers(Game.s.day if day < 0 else day) * take_share))

# ---------- the wash-up ----------
func wash_add(size: int, n: int = 1) -> void:
	var k := str(size)
	Game.s.washup[k] = int(Game.s.washup.get(k, 0)) + n

func dirty_tubs() -> int:
	var t := 0
	for k in Game.s.washup: t += int(Game.s.washup[k])
	return t

func wash_minutes() -> float:
	return ceil(dirty_tubs() * 0.6)

func wash_all() -> int:
	var n := dirty_tubs()
	for k in Game.s.washup:
		var c: int = int(Game.s.washup[k])
		if c > 0: add("tub" + k, c, 2, Data.ING["tub" + k].g[2].price)
		Game.s.washup[k] = 0
	return n

# ---------- frozen stock ----------
## the minute it is now, counted from day 0 (thawing runs across the night)
func abs_min() -> float:
	return float(Game.s.day) * 1440.0 + float(Game.s.clock)

# ---------- draining fresh mozzarella ----------
## Fior di latte and buffalo mozzarella are high-moisture cheeses: torn and put straight on a pizza they weep whey into
## it. Torn and left in the fridge (in their tub, in a colander) they drain: most of the free whey is gone in five hours,
## all of it overnight. A low-moisture block does not weep.
const DRAIN_TAU := 150.0     # minutes
var live_min := -1.0         # the clock as a service has it (a service does not move Game.s.clock); -1 out of service

func now_min() -> float:
	return live_min if live_min >= 0.0 else abs_min()

## how much free whey this grade weeps torn fresh: 0 for a low-moisture block, 1 fior di latte, more for buffalo
func weeps(id: String, g: float) -> float:
	var w = Data.ING[id].get("weeps", null)
	if w == null: return 0.0
	return float(w.get(str(clampi(int(round(g)), 1, 5)), 0.0))

## how wet it still is, torn at minute `at`: 1 just torn .. about 0 drained overnight
func wet_left(at: float, now: float = -1.0) -> float:
	return exp(-maxf(0.0, (now_min() if now < 0.0 else now) - at) / DRAIN_TAU)

## how wet a pan or a tub of it is now (weeps by grade times what is left to drain); 0 if it was never torn here
func wetness(id: String, lot: Dictionary) -> float:
	if not lot.has("at"): return 0.0
	return weeps(id, float(lot.g)) * wet_left(float(lot.at))

func needs_thaw(id: String) -> bool:
	return Data.ING[id].has("thaw") and Data.ING[id].store == "freezer"

## still frozen, in the freezer
func frozen(id: String) -> float:
	var t := 0.0
	for l in lots(id):
		if not l.has("th"): t += l.q
	return t

## out of the freezer: thawing or thawed, in the fridge
func out_of_freezer(id: String) -> float:
	if Data.ING[id].store != "freezer": return 0.0
	var t := 0.0
	for l in lots(id):
		if l.has("th"): t += l.q
	return t

## out on the tray but not thawed yet (at minute `at`, default now)
func thawing(id: String, at: float = -1.0) -> float:
	var now := abs_min() if at < 0.0 else at
	var t := 0.0
	for l in lots(id):
		if l.has("th") and float(l.th) > now: t += l.q
	return t

## thawed and ready to prep (at minute `at`, default now), and still in date that day
func thawed(id: String, at: float = -1.0) -> float:
	var now := abs_min() if at < 0.0 else at
	var day := int(now / 1440.0)
	var t := 0.0
	for l in lots(id):
		if l.has("th") and float(l.th) <= now and l.x > day: t += l.q
	return t

## when the next of it on the tray is thawed (a minute counted from day 0), or -1
func thaw_at(id: String) -> float:
	var now := abs_min()
	var at := -1.0
	for l in lots(id):
		if l.has("th") and float(l.th) > now and (at < 0.0 or float(l.th) < at): at = float(l.th)
	return at

## the clock time it is thawed, as the clock reads ("06:15", "tomorrow 06:15")
func thaw_when(at: float) -> String:
	var d := int(at / 1440.0)
	return ("tomorrow " if d > int(Game.s.day) else "") + Data.hhmm(fmod(at, 1440.0))

## raw stock that can go into prep right now: for frozen food, only what has thawed
func raw_ready(id: String) -> float:
	return thawed(id) if needs_thaw(id) else have(id)

## take raw stock for prep, oldest first: frozen food only from what has thawed
func take_raw(id: String, q: float) -> Dictionary:
	if not needs_thaw(id): return take(id, q)
	var now := abs_min()
	var ok: Array = lots(id).filter(func(l): return l.has("th") and float(l.th) <= now and l.x > Game.s.day)
	var out := _take_from(ok, q)
	Game.s.stock[id] = lots(id).filter(func(l): return l.q > 0.00001)
	return out

## how long it takes to thaw q of it: in the fridge (hours, whatever the amount: the bags lie flat on a tray) or
## under cold running water in the prep sink (minutes a kilo)
func thaw_minutes(id: String, q: float, water: bool) -> float:
	var th: Dictionary = Data.ING[id].thaw
	if water: return ceil(max(15.0, float(th.water_min) * _kg(id, q)))
	return float(th.fridge_h) * 60.0

## take q of it out of the freezer, oldest first, to thaw in the fridge or in the sink. Returns {q, at (the minute it
## is thawed), minutes (your time: to the freezer and back, a tray and a day-dot; setting the sink running)}
## (`ready` >= 0: thawed at that minute: the boss's crew took it out last night)
func defrost(id: String, q: float, water: bool = false, ready: float = -1.0) -> Dictionary:
	var out := {"q": 0.0, "at": -1.0, "minutes": 0.0}
	if not needs_thaw(id) or q <= 0.0: return out
	var th: Dictionary = Data.ING[id].thaw
	var at: float = ready if ready >= 0.0 else abs_min() + thaw_minutes(id, min(q, frozen(id)), water)
	var keep_to: float = floor(at / 1440.0) + (1.0 if water else float(th.life))   # cold-water thawed: use it today
	var ls := lots(id)
	var moved := []
	for l in ls:
		if q <= 0.00001: break
		if l.has("th"): continue
		var u: float = min(l.q, q)
		l.q -= u
		q -= u
		out.q += u
		moved.append({"q": u, "x": min(float(l.x), keep_to), "g": l.g, "c": l.c, "f": false, "th": at, "w": water})
	if out.q <= 0.0: return out
	ls.append_array(moved)
	Game.s.stock[id] = ls.filter(func(l): return l.q > 0.00001)
	_sort(lots(id))
	out.at = at
	out.minutes = (3.0 if water else 2.0) + _kg(id, out.q) * 0.3
	return out

# ---------- storage ----------
func space_of(id: String, q: float) -> float:
	return q * Data.ING[id].space

func store_used(store: String) -> float:
	var u := 0.0
	for id in Game.s.stock:
		var it: Dictionary = Data.ING[id]
		if it.store == store: u += (have(id) - out_of_freezer(id)) * it.space
		elif store == "fridge" and it.store == "freezer": u += out_of_freezer(id) * it.space
	if store == "fridge":
		u += dough_in_fridge() * DOUGH_LITRES
		for id in Game.s.prepped:
			for l in Game.s.prepped[id]: u += float(l.get("size", 4))
	return u

func store_cap(store: String) -> float:
	var c := float(Game.tier(store).cap)
	return maxf(c * 0.3, c - Upkeep.frost_litres()) if store == "freezer" and c > 0.0 else c

func store_free(store: String) -> float:
	return store_cap(store) - store_used(store)

func fill(store: String) -> float:
	var cap := store_cap(store)
	return store_used(store) / cap if cap > 0 else 0.0

func vent(store: String) -> int:
	return int(Game.s.vent.get(store, 2))

## the vent setting this store needs right now (0..4), given how full it is
func vent_need(store: String) -> float:
	return 1.0 + (2.5 if store == "fridge" else 2.0) * min(fill(store), 1.0)

## fridge temperature in degrees C
func fridge_temp() -> float:
	var f := fill("fridge")
	return 3.5 + (vent_need("fridge") - vent("fridge")) * 2.0 + max(0.0, f - 0.9) * 30.0 + Upkeep.fridge_warm()

## dry store relative humidity in %
func dry_humidity() -> float:
	var wet: float = [2.0, 0.0, 5.0, 7.0][Game.season()]
	return clamp(55.0 + (vent_need("dry") - vent("dry")) * 9.0 + wet, 25.0, 95.0)

## how much the dry store's vents are letting in (0 = nothing): feeds the pest model
func dry_draught() -> float:
	return max(0.0, vent("dry") - vent_need("dry") - 0.75)

## [text, state] for the fridge or dry store, state is ok / warn / bad
func climate(store: String) -> Array:
	if store == "fridge":
		var t := fridge_temp()
		if t < 0.5: return ["%.1f °C: freezing delicate food" % t, "bad"]
		if t < 1.0: return ["%.1f °C: close to freezing" % t, "warn"]
		if t > 8.0: return ["%.1f °C: far too warm, food is spoiling" % t, "bad"]
		if t > 5.0: return ["%.1f °C: too warm, food spoils early" % t, "warn"]
		return ["%.1f °C" % t, "ok"]
	if store == "dry":
		var h := dry_humidity()
		var d := dry_draught()
		if h > 76.0: return ["%d%% humidity: damp, things are going mouldy" % h, "bad"]
		if h > 68.0: return ["%d%% humidity: too damp" % h, "warn"]
		if d > 0.0: return ["%d%% humidity: vents wide enough to let pests in" % h, "warn" if d < 1.0 else "bad"]
		return ["%d%% humidity" % h, "ok"]
	var ft := Checks.temp_of("freezer")
	if ft > -15.0: return ["%d °C: the ice holds the lid open, defrost it" % roundi(ft), "bad"]
	if Upkeep.frost() >= Upkeep.FROST_DUE * 0.8: return ["%d °C, %d mm of frost: defrost it soon" % [roundi(ft), roundi(Upkeep.frost())], "warn"]
	return ["%d °C" % roundi(ft), "ok"]

# ---------- the back door ----------
## put away a delivery that is waiting at the back door, at minute `now`.
## rotate = new stock behind the old (slower, correct); otherwise it is stacked in front.
## Returns {minutes, wasted [{id, q}], spoiled [{id, q}]}
func put_away(entry: Dictionary, rotate: bool, now: float) -> Dictionary:
	var each := []
	for ln in entry.lines: each.append(rotate)
	return put_away_each(entry, each, now)

## the same, choosing for each line whether it goes behind the old stock (true) or in front (false)
func put_away_each(entry: Dictionary, each: Array, now: float) -> Dictionary:
	var out := {"minutes": 2.0, "wasted": [], "spoiled": []}
	var waited: float = max(0.0, now - entry.arrived)
	for li in entry.lines.size():
		var ln: Dictionary = entry.lines[li]
		var rotate: bool = each[li]
		var it: Dictionary = Data.ING[ln.ing]
		var x: float = float(Game.s.day + int(ln.life))
		var chilled: bool = it.store != "dry"
		if chilled and waited > 30.0:
			if waited > 180.0:
				out.spoiled.append({"id": ln.ing, "q": ln.q})
				log_waste(ln.ing, ln.q, ln.q * ln.c, "left out too long")
				continue
			x -= (waited - 30.0) / 60.0 * (0.5 if it.store == "fridge" else 0.8)
		var fits: float = min(ln.q, max(0.0, store_free(it.store)) / it.space)
		if it.unit != "g" and it.unit != "ml": fits = floor(fits)
		add(ln.ing, fits, int(ln.g), ln.c, x, not rotate)
		if ln.q - fits > ln.q * 0.005:
			out.wasted.append({"id": ln.ing, "q": ln.q - fits})
			log_waste(ln.ing, ln.q - fits, (ln.q - fits) * ln.c, "no room in the stores")
		out.minutes += 1.5 + _kg(ln.ing, ln.q) * (0.45 if rotate else 0.12)
	out.minutes = ceil(out.minutes)
	Game.s.dock.erase(entry)
	return out

func dock_minutes(entry: Dictionary, rotate: bool) -> float:
	var m := 2.0
	for ln in entry.lines: m += 1.5 + _kg(ln.ing, ln.q) * (0.45 if rotate else 0.12)
	return ceil(m)

# ---------- dough ----------
func dough_count() -> int:
	var t := 0
	for l in Game.s.dough: t += int(l.n)
	return t

## balls in the fridge (not out tempering)
func dough_in_fridge() -> int:
	var t := 0
	for l in Game.s.dough:
		if not l.has("out"): t += int(l.n)
	return t

func dough_age(l: Dictionary, day: int = -1) -> int:
	return (Game.s.day if day < 0 else day) - int(l.d) + int(floor(float(l.get("fx", 0.0)) + 0.000001))

# ---------- dough in a warm fridge ----------
## Dough proves in the fridge at about 3 °C (FRIDGE_C), slowly, and its days are counted at that. A fridge running
## warm (over 5 °C: vents shut, packed too full, a clogged coil, a split seal, the compressor gone) warms the dough in
## it, and the yeast works about twice as fast for every 10 °C (as in `dough_over`): each day it gains `fx`, the days'
## worth it has proved beyond its age, and when that passes a whole day it is a day further on (a day's proof gone,
## or over-proved and binned). A ball out of a warm fridge also starts warmer and tempers sooner.
const FRIDGE_OK := 5.0         # the dough is at FRIDGE_C while the fridge reads at most this

## the dough's temperature in the fridge (°C)
func fridge_dough_c() -> float:
	return FRIDGE_C + maxf(0.0, fridge_temp() - FRIDGE_OK)

## how fast the dough in the fridge proves against a fridge running as it should
func fridge_proof() -> float:
	return pow(2.0, (fridge_dough_c() - FRIDGE_C) / 10.0)

## a day in the fridge: the dough proves its extra. Returns how many balls went a day further on.
func fridge_dough_day() -> int:
	var k := fridge_proof() - 1.0
	if k <= 0.0: return 0
	var n := 0
	for l in Game.s.dough:
		if l.has("out") or l.n <= 0: continue
		var was := floorf(float(l.get("fx", 0.0)) + 0.000001)
		l.fx = snappedf(float(l.get("fx", 0.0)) + k, 0.0001)
		if floorf(float(l.fx) + 0.000001) > was: n += int(l.n)
	return n

## [first usable age, last usable age] in days
func dough_window(l: Dictionary) -> Array:
	var to := 3 + int(Game.tier("proofer").days)
	if l.speed > 0: return [1, to - 1]
	if l.speed < 0: return [2, to + 1]
	return [1, to]

func dough_usable(l: Dictionary, day: int = -1) -> bool:
	var a := dough_age(l, day)
	var w := dough_window(l)
	return a >= w[0] and a <= w[1]

func dough_ready(style: String, day: int = -1) -> int:
	var t := 0
	for l in Game.s.dough:
		if l.style == style and dough_usable(l, day): t += int(l.n)
	return t

## [state, text]: state is proof / ok / peak / last
func dough_status(l: Dictionary) -> Array:
	if l.has("out"):
		var t := dough_temp(l)
		if dough_over(l) >= 0.5: return ["last", "On the side: %d °C, over-proving" % roundi(t)]
		return ["ok", "On the side: %d °C, ready to open" % roundi(t)] if t >= WORKS_C else ["proof", "On the side: %d °C, warming" % roundi(t)]
	var a := dough_age(l)
	var w := dough_window(l)
	if a < w[0]:
		return ["proof", "Proofing: ready tomorrow" if a + 1 >= w[0] else "Slow proof: ready in %d days" % (w[0] - a)]
	if a >= w[1]: return ["last", "Use today: overproofs tonight"]
	return ["ok", "Ready"] if a == w[0] else ["peak", "At its best"]

## take one ball: from a tray out on the side if there is one (the one out longest), else the oldest in the fridge.
## `at` is the minute it is now (counted from day 0; a service passes its own clock). Returns {} if there is none, else
## {q, g, cost, t (its temperature, °C), over (how over-proved, 0 none), ripe (0 its first usable day .. 1 its last)}. A fridge-cold ball bakes up dense and pale
## and an over-proved one flat: both cost it.
func take_dough(style: String, at: float = -1.0) -> Dictionary:
	var now := abs_min() if at < 0.0 else at
	var best = null
	for l in Game.s.dough:
		if l.style != style or l.n <= 0 or not dough_usable(l): continue
		if best == null: best = l
		elif l.has("out") != best.has("out"):
			if l.has("out"): best = l
		elif l.has("out") and float(l.out) != float(best.out):
			if float(l.out) < float(best.out): best = l
		elif l.d < best.d: best = l
	if best == null: return {}
	best.n -= 1
	var a := dough_age(best)
	var w := dough_window(best)
	var adj := -6.0 if a >= w[1] else (4.0 if a > w[0] else 0.0)
	var t := dough_temp(best, now)
	var over := dough_over(best, now)
	adj -= maxf(0.0, WORKS_C - 2.0 - t) * 0.9 + minf(over, 3.0) * 8.0
	var o := {"q": clamp(best.q + adj, 0.0, 100.0), "g": float(best.get("g", 2.0)), "cost": float(best.get("c", 0.0)), "t": t, "over": over,
		"ripe": clampf(float(a - int(w[0])) / maxf(1.0, float(int(w[1]) - int(w[0]))), 0.0, 1.0)}
	if best.n <= 0 and best.has("out"): Game.s.dough.erase(best)
	return o

## the kitchen's temperature on a day (°C): the season and the weather (in the morning, before the oven is working)
func kitchen_c(day: int = -1) -> float:
	return float(KITCHEN_C[Game.season(day)]) + float(KITCHEN_WX.get(Weather.kind(day), 0.0))

# ---------- the kitchen warms through service ----------
## A working oven heats the kitchen. From opening the room climbs from its morning temperature toward that plus the
## oven's share (`kitchen_heat` in upgrades.json's ovens: a wood oven or a rotating hearth about 6 °C, a gas deck 4, an
## electric deck 3), 63% of the way in 45 minutes, and after close it falls back (an hour). The dough out on the side
## and the food in pans on an unchilled counter warm toward the kitchen as it is (`warm_to`), so on a summer evening by
## a wood oven a tray tempers sooner and over-proves sooner.
const KITCHEN_TAU := 45.0
const KITCHEN_COOL := 60.0

## how much warmer this oven makes the kitchen through a service (°C)
func oven_warms() -> float:
	return float(Data.OVENS.get(String(Game.tier("oven").type), {}).get("kitchen_heat", 3.0))

## the kitchen's temperature at an absolute minute (°C)
func kitchen_at(m: float) -> float:
	var day := int(floor(m / 1440.0))
	var base := kitchen_c(day)
	var t := m - float(day) * 1440.0
	var o := Day.open_time()
	var c := Day.close_time()
	if t <= o: return base
	var up := oven_warms() * (1.0 - exp(-(minf(t, c) - o) / KITCHEN_TAU))
	if t > c: up *= exp(-(t - c) / KITCHEN_COOL)
	return base + up

## something at t0 °C at minute `from`, warming (or cooling) toward the kitchen as it changes, at minute `to`: Newton's
## law with a time constant of `tau` minutes, stepped (exact while the kitchen holds steady)
func warm_to(t0: float, from: float, to: float, tau: float) -> float:
	var span := maxf(0.0, to - from)
	if span <= 0.0: return t0
	var n := clampi(int(ceil(span / 5.0)), 1, 288)
	var dt := span / n
	var t := t0
	for i in n:
		var room := kitchen_at(from + (i + 0.5) * dt)
		t = room - (room - t) * exp(-dt / tau)
	return t

## how long a ball of this style takes to warm (minutes): a bigger ball, longer (by its surface against its weight)
static func temper_tau(style: String) -> float:
	return TEMPER_TAU * pow(float(Data.DOUGHS[style].ball) / 250.0, 2.0 / 3.0)

## minutes a ball of this style out of the fridge takes to come up to WORKS_C in today's kitchen
func temper_minutes(style: String) -> float:
	var room := kitchen_at(now_min())
	var fc := fridge_dough_c()
	if fc >= WORKS_C: return 0.0
	if room <= WORKS_C + 0.5: return 600.0
	return -temper_tau(style) * log((room - WORKS_C) / (room - fc))

## a lot's dough temperature at a minute (°C): fridge-cold in the fridge, warming toward the kitchen once out
func dough_temp(l: Dictionary, at: float = -1.0) -> float:
	if not l.has("out"): return fridge_dough_c()
	var now := abs_min() if at < 0.0 else at
	return warm_to(float(l.get("fc", FRIDGE_C)), float(l.out), now, temper_tau(l.style))

## how over-proved a lot out of the fridge is at a minute: 0 fine, 1 well over (slack, weak, flat in the oven). The
## yeast works twice as fast for every 10 °C, at the dough's own temperature as it warms.
func dough_over(l: Dictionary, at: float = -1.0) -> float:
	if not l.has("out"): return 0.0
	var now := abs_min() if at < 0.0 else at
	var mins := maxf(0.0, now - float(l.out))
	if mins <= 0.0: return 0.0
	var tau := temper_tau(l.style)
	var n := clampi(int(ceil(mins / 10.0)), 4, 144)
	var dt := mins / n
	var eff := 0.0
	var t := float(l.get("fc", FRIDGE_C))         # (its temperature at the start of each step)
	for i in n:
		var room := kitchen_at(float(l.out) + (i + 0.5) * dt)
		var mid := room - (room - t) * exp(-0.5 * dt / tau)
		eff += dt * pow(2.0, (mid - 21.0) / 10.0)
		t = room - (room - t) * exp(-dt / tau)
	return maxf(0.0, (eff - PROVE_MIN) / OVER_MIN)

## take n balls of a style out of the fridge to temper, from the oldest usable dough, at a minute. Returns how many.
func temper(style: String, n: int, at: float = -1.0) -> int:
	var now := abs_min() if at < 0.0 else at
	var got := 0
	var lots: Array = Game.s.dough.filter(func(l): return l.style == style and not l.has("out") and l.n > 0 and dough_usable(l))
	lots.sort_custom(func(a, b): return a.d < b.d)
	for l in lots:
		if got >= n: break
		var k := mini(int(l.n), n - got)
		l.n -= k
		got += k
		var out: Dictionary = l.duplicate()
		out.n = k
		out.out = now
		var fc := fridge_dough_c()
		if fc > FRIDGE_C: out.fc = snappedf(fc, 0.1)       # (out of a warm fridge: it starts warmer)
		Game.s.dough.append(out)
	Game.s.dough = Game.s.dough.filter(func(l): return l.n > 0)
	return got

## balls of a style out tempering (usable, not yet over-proved past saving)
func dough_out(style: String = "") -> int:
	var t := 0
	for l in Game.s.dough:
		if l.has("out") and (style == "" or l.style == style) and dough_usable(l): t += int(l.n)
	return t

## the dough out on the side as [balls, coolest temperature, most over-proved] for a style ("" every style), at a minute
func out_state(style: String = "", at: float = -1.0) -> Array:
	var n := 0
	var lo := INF
	var hi := 0.0
	for l in Game.s.dough:
		if not l.has("out") or (style != "" and l.style != style) or l.n <= 0: continue
		n += int(l.n)
		lo = minf(lo, dough_temp(l, at))
		hi = maxf(hi, dough_over(l, at))
	return [n, lo if n > 0 else FRIDGE_C, hi]

## balls of a style a service gets through in `mins` minutes of trading (today's covers spread over the day)
func dough_rate(style: String, mins: float) -> int:
	var recs := Game.recipes_on(Game.s.day)
	if recs.is_empty(): return 0
	var share := 0.0
	for r in recs:
		if r.base == style: share += 1.0 / recs.size()
	var day_min := maxf(60.0, Day.close_time() - Day.open_time())
	return int(ceil(float(Game.covers(Game.s.day)) * share * mins / day_min))

## someone else keeps the dough coming out: the boss's crew (your first stage in the story), a pizzaiolo, a head chef
## or a prep cook on your staff. On your own it is your job.
func crew_tempers() -> bool:
	if Story.role() == "pizzaiolo": return true
	for role in ["pizzaiolo", "headchef", "prep"]:
		if Game.staff_of(role).size() > 0: return true
	return false

## the morning job: take out what the first three hours of service need, two hours before opening (or now, if that
## is past). `at` < 0: now. Returns the balls taken out.
func temper_for_service(at: float = -1.0) -> int:
	var now := abs_min() if at < 0.0 else at
	var got := 0
	for st in Game.menu_doughs(Game.menu_now()):
		var want := maxi(4, dough_rate(st, 180.0)) - dough_out(st)
		if want > 0: got += temper(st, want, now)
	return got

## keeping dough coming out through a service (the crew does it; you do it yourself on your own): a tray more of any
## style whose dough out on the side will not last the next `ahead` minutes. Returns the balls taken out.
func temper_top_up(at: float, ahead: float = 150.0) -> int:
	var got := 0
	for st in Game.menu_doughs(Game.menu_now()):
		var need := maxi(3, dough_rate(st, ahead))
		if dough_out(st) < ceili(need * 0.5): got += temper(st, need - dough_out(st), at)
	return got

## dough still out on the side at close goes back in the fridge, a little the worse for it (it has proved; tomorrow
## it must temper again). Too far gone to save and it is binned. Returns [put back, binned].
func dough_back() -> Array:
	var back := 0
	var lost := 0
	var keep := []
	for l in Game.s.dough:
		if not l.has("out"):
			keep.append(l)
			continue
		if l.n <= 0: continue
		if dough_over(l) >= 1.0:
			lost += int(l.n)
			log_waste("dough:" + l.style, l.n, l.n * float(l.get("c", 0.0)), "over-proved on the side")
			continue
		l.erase("out")
		l.q = int(round(maxf(0.0, float(l.q) - 5.0)))
		keep.append(l)
		back += int(l.n)
	Game.s.dough = keep
	if back + lost > 0: Game.s.dough_back = Game.s.day
	return [back, lost]

## put a tray in the fridge; returns how many balls fitted
func add_dough(style: String, n: int, q: float, speed: int, grade: float, ball_cost: float, mt: float = DDT) -> int:
	n = int(min(n, floor(max(0.0, store_free("fridge")) / DOUGH_LITRES)))
	n = min(n, Equip.dough_room())
	if n > 0:
		Game.s.dough.append({"style": style, "n": n, "q": int(round(q)), "d": Game.s.day, "speed": speed, "g": grade, "c": ball_cost, "mt": snappedf(mt, 0.1)})
	return n

# ---------- the dough's temperature off the mixer ----------
## Yeast works by its temperature (about twice as fast for every 10 °C, as in `dough_over`). For a dough that proves
## overnight in the fridge a baker aims it at about 23 °C coming off the mixer (the desired dough temperature), and gets
## it there with the water: the flour is at the room's temperature, the mixer's friction warms the dough, and it ends
## up at a third of room + flour + water + friction. So the water it wants is 3 x 23 - room - flour - friction: iced on
## a hot day with a mixer that heats it, warm on a winter morning kneading by hand. Off the mixer over 27 °C the dough
## races before the fridge cools it (ready tomorrow and over a day early, slack and sticky over 30); under 19 it is
## slow (it needs a second night).
const DDT := 23.0              # the desired dough temperature
const MIX_HOT := 27.0
const MIX_COLD := 19.0
const FRICTION := [4.0, 14.0, 12.0, 12.0, 13.0]     # °C on the sum, by mixer: hands, planetary, the spirals
const TAP_C := [11.0, 17.0, 13.0, 7.0]               # the cold tap (mains water) by season
const ICED_C := 2.0

func tap_c(day: int = -1) -> float:
	return float(TAP_C[Game.season(day)])

## the mixer's friction (kneading by hand while it is broken)
func friction() -> float:
	return float(FRICTION[0]) if Upkeep.broken("mixer") else float(FRICTION[clampi(int(Game.s.upg.mixer), 0, FRICTION.size() - 1)])

## what a dough mixed with water at this temperature comes off the mixer at (°C)
func mix_temp(water_c: float) -> float:
	return (2.0 * kitchen_c() + water_c + friction()) / 3.0

## the water that brings a dough out at the desired temperature
func water_for(target: float = DDT) -> float:
	return 3.0 * target - 2.0 * kitchen_c() - friction()

## +1 it races (as heavy yeast does), -1 it is slow, 0 right
static func mix_speed(t: float) -> int:
	return 1 if t > MIX_HOT else (-1 if t < MIX_COLD else 0)

# ---------- the firewood's moisture ----------
## Logs come as wet as their grade (kiln-dried ash 14% of their weight, beech and olive 12, air-dried logs off a yard
## 25) and, stacked in the dry store, drift toward what its air holds (the equilibrium moisture: about 9% at 50%
## humidity, 15% at 75, 25% when it is saturated), slowly: split logs take weeks (`WOOD_TAU` days). What a wet log
## does to the fire is in `Oven.wet_heat`.
const WOOD_W := {1: 0.25, 2: 0.14, 3: 0.13, 4: 0.12, 5: 0.11}
const WOOD_TAU := 40.0
const EMC := [[30.0, 0.06], [50.0, 0.09], [65.0, 0.12], [75.0, 0.15], [85.0, 0.19], [95.0, 0.25]]

## the moisture wood settles at in air this humid (%)
static func emc(h: float) -> float:
	if h <= EMC[0][0]: return EMC[0][1]
	for i in range(1, EMC.size()):
		if h <= EMC[i][0]:
			var a: Array = EMC[i - 1]
			var b: Array = EMC[i]
			return lerpf(a[1], b[1], (h - a[0]) / (b[0] - a[0]))
	return EMC[EMC.size() - 1][1]

## a night in the dry store: the logs take up or give off water toward its air
func dry_wood(hum: float, days: float = 1.0) -> void:
	var e := emc(hum)
	for l in lots("wood"):
		var w: float = float(l.get("w", WOOD_W.get(int(l.g), Oven.DRY_W)))
		l.w = w + (e - w) * (1.0 - exp(-days / WOOD_TAU))

## the logs' moisture, all told (the next one taken is the first lot's)
func wood_w() -> float:
	var ls := lots("wood")
	if ls.is_empty(): return Oven.DRY_W
	return float(ls[0].get("w", WOOD_W.get(int(ls[0].g), Oven.DRY_W)))

## how a log feels in the hand
static func wood_word(w: float) -> String:
	if w >= 0.22: return "damp"
	if w >= 0.18: return "a little damp"
	return "dry"

## the weight of every part for a given weight of flour: {ingredient id or "water": grams}
func dough_parts(style: String, flour_g: float) -> Dictionary:
	var o := {}
	for p in Data.DOUGHS[style].parts: o[p.ing] = flour_g * p.pct / 100.0
	return o

func flour_per_ball(style: String) -> float:
	var total := 0.0
	for p in Data.DOUGHS[style].parts: total += p.pct
	return Data.DOUGHS[style].ball * 100.0 / total

# ---------- night ----------
## What the night does to the stores: the fridge and dry store climate, then everything out of date is binned.
## Returns {binned: [{id, q, cost}], notes: [text]}
func night() -> Dictionary:
	var out := {"binned": [], "notes": []}
	var temp := fridge_temp()
	var hum := dry_humidity()
	dry_wood(hum)
	# the fridge
	if temp > 5.0:
		var lost: float = (temp - 5.0) * 0.35
		for id in Game.s.stock:
			var st: String = Data.ING[id].store
			for l in lots(id):
				if st == "fridge" or (st == "freezer" and l.has("th")): l.x -= lost
		for id in Game.s.prepped:
			for l in prepped_lots(id): l.x -= lost
		if rail_chilled():
			for pan in rail(): pan.x -= lost * 0.5
		out.notes.append("The fridge ran at %.1f °C overnight: chilled food lost %.1f days of life. %s" % [temp, lost, "Get the engineer in." if Upkeep.broken("fridge") else "Open the vents or take stock out."])
		var ahead := fridge_dough_day()
		if ahead > 0: out.notes.append("The dough in it was at %d °C and proved faster: %d ball%s %s a day further on than %s age. Check the Dough tab." % [
			roundi(fridge_dough_c()), ahead, "" if ahead == 1 else "s", "is" if ahead == 1 else "are", "its" if ahead == 1 else "their"])
	elif temp < 0.5:
		var hit := []
		for id in Game.s.stock:
			var it: Dictionary = Data.ING[id]
			if it.store != "fridge" or it.frost == "": continue
			for l in lots(id).duplicate():
				if it.frost == "bin":
					log_waste(id, l.q, l.q * l.c, "frozen")
					lots(id).erase(l)
				else:
					l.g = max(1, int(l.g) - 1)
					l.x -= 1.0
				if not hit.has(it.name.to_lower()): hit.append(it.name.to_lower())
		for id in Game.s.prepped:
			if Data.ING[id].frost == "bin":
				for l in prepped_lots(id):
					log_waste(id, l.q, l.q * l.c, "frozen")
					wash_add(int(l.get("size", 4)))
				Game.s.prepped[id] = []
		if hit.size() > 0:
			out.notes.append("The fridge dropped to %.1f °C and froze the %s. Leaves went black; cheese and veg lost quality. Close the vents a notch." % [temp, ", ".join(hit)])
	# the freezer: frost in the lid seal lets it run warm, and frozen food loses its life
	var ft := Checks.temp_of("freezer") if store_cap("freezer") > 0 else -18.0
	if ft > -15.0:
		var flost: float = (ft + 15.0) * 0.6
		var n := 0.0
		for id in Game.s.stock:
			if Data.ING[id].store != "freezer": continue
			for l in lots(id):
				if l.has("th"): continue
				l.x -= flost
				n += l.q
		if n > 0.0: out.notes.append("The freezer ran at %d °C overnight (the frost has the lid off its seal): frozen food lost %.1f days of life. Defrost it." % [roundi(ft), flost])
	# the dry store
	if hum > 68.0:
		var lost: float = (hum - 68.0) * 0.12
		var mould := []
		for id in Game.s.stock:
			var it: Dictionary = Data.ING[id]
			if it.store != "dry" or not it.damp: continue
			for l in lots(id).duplicate():
				l.x -= lost
				if hum > 76.0 and randf() < (hum - 76.0) * 0.04:
					log_waste(id, l.q, l.q * l.c, "damp")
					lots(id).erase(l)
					mould.append("%s %s" % [Data.qty(id, l.q), it.name.to_lower()])
		out.notes.append("The dry store was damp (%d%% humidity)." % hum + ((" Gone mouldy and binned: " + ", ".join(mould) + ".") if mould.size() > 0 else " Flour, onions and potatoes will not keep as long. Open the vents."))
	# out of date
	for id in Game.s.stock:
		var keep := []
		for l in Game.s.stock[id]:
			if l.x <= Game.s.day + 1:
				out.binned.append({"id": id, "q": l.q, "cost": l.q * l.c, "thawed": l.has("th")})
				log_waste(id, l.q, l.q * l.c, "thawed, not used in time" if l.has("th") else "out of date")
			else:
				keep.append(l)
		Game.s.stock[id] = keep
	for id in Game.s.prepped:
		var keep := []
		for l in Game.s.prepped[id]:
			if l.x <= Game.s.day + 1:
				out.binned.append({"id": id, "q": l.q, "cost": l.q * l.c, "prepped": true})
				log_waste(id, l.q, l.q * l.c, "out of date")
				wash_add(int(l.get("size", 4)))
			else:
				keep.append(l)
		Game.s.prepped[id] = keep
	for pan in rail():
		if pan.ing != "" and pan.q > 0.5 and pan.x <= Game.s.day + 1:
			out.binned.append({"id": pan.ing, "q": pan.q, "cost": pan.q * pan.c, "prepped": true})
			log_waste(pan.ing, pan.q, pan.q * pan.c, "out of date")
			pan.q = 0.0
	return out

## bin dough that will have overproofed by tomorrow. Returns balls lost.
func dough_night() -> int:
	var lost := 0
	var keep := []
	for l in Game.s.dough:
		if l.n <= 0: continue
		if l.has("out"):
			lost += int(l.n)
			log_waste("dough:" + l.style, l.n, l.n * float(l.get("c", 0.0)), "left out of the fridge overnight")
		elif dough_age(l, Game.s.day + 1) > dough_window(l)[1]:
			lost += int(l.n)
			log_waste("dough:" + l.style, l.n, l.n * float(l.get("c", 0.0)), "overproofed dough")
		else:
			keep.append(l)
	Game.s.dough = keep
	return lost

# ---------- the books ----------
## a pizza was sold: what it used, and what the recipe card says it should have
func log_sale(use: Dictionary, spec: Dictionary, cost: float, spec_cost: float) -> void:
	var b: Dictionary = Game.s.book
	for id in use: b.used[id] = b.used.get(id, 0.0) + use[id]
	for id in spec: b.spec[id] = b.spec.get(id, 0.0) + spec[id]
	b.cost_used += cost
	b.cost_spec += spec_cost
	b.sold += 1

## something went in the bin: what, how much, what it cost, and why (the waste log on the Stores page sorts by why)
func log_waste(id: String, q: float, cost: float, why: String = "other") -> void:
	var b: Dictionary = Game.s.book
	b.waste[id] = b.waste.get(id, 0.0) + q
	b.cost_waste += cost
	if not b.has("why"): b.why = {}
	b.why[why] = b.why.get(why, 0.0) + cost

## peelings, stalks and drained liquid from prep: not waste you could have avoided, but you paid for it
func log_trim(id: String, q: float) -> void:
	var b: Dictionary = Game.s.book
	b.trim[id] = b.trim.get(id, 0.0) + q

## a made (or part-made) pizza went in the bin
func log_binned(use: Dictionary, cost: float) -> void:
	var b: Dictionary = Game.s.book
	for id in use: b.waste[id] = b.waste.get(id, 0.0) + use[id]
	b.cost_waste += cost
	b.binned += 1
	if not b.has("why"): b.why = {}
	b.why["pizzas binned"] = b.why.get("pizzas binned", 0.0) + cost

func label(id: String) -> String:
	if id.begins_with("dough:"): return Data.DOUGHS[id.substr(6)].name + " dough"
	return Data.ING[id].name

func amount(id: String, q: float) -> String:
	if id.begins_with("dough:"): return "%d ball%s" % [int(round(q)), "" if int(round(q)) == 1 else "s"]
	return Data.qty(id, q)
