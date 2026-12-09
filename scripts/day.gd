extends Node
## Autoload `Day`: the clock outside service, and what happens as it moves.
##
## You start at 07:00 (later if you worked past midnight). Every job in the morning and evening takes minutes:
## putting deliveries away, prep, cleaning, laying traps, rotating stock, making dough.
## Deliveries turn up at the back door at their time. Staff on shift handle some of it for you:
##   prep cook     checks in and rotates deliveries, then does the prep list (in their own time from 07:00)
##   kitchen porter puts deliveries away, cleans the kitchen and resets the traps at close
##   servers        clean the front of house at close
## Service runs from the venue's opening to closing time (see ServiceScreen).
##
## The pace (Settings) sets how long a service lasts and how fast the kitchen works. Service is an eight-hour shift
## up to closing time, on a clock that runs fast:
##   real   (the main one) cooking, the fire, the staff's hands and how long people wait all run in real time
##          (electric decks twice as quick); the clock runs 16 times as fast in the van (the shift lasts 30 minutes)
##          down to 12 times in the big rooms (40 minutes)
##   fast   all of it twice as fast: 15 to 20 minutes
##   shift  (secret: tap Pace five times) the clock runs 1:1 too and electric decks bake at their real speed: eight
##          real hours, as busy a minute as the real pace
##   test   the quick pace the bots play at (the venue's whole day in five minutes; everything in the kitchen 7.5
##          times as fast)
## The kitchen's timings in the code (bake seconds in upgrades.json, the fire, staff and patience) are written for
## the test pace; `slow()` is how many times longer each takes at this one (`oven_slow()` for an oven).

const START := 7 * 60
const PACES := {
	"real": {"name": "Real", "slow": 7.5, "electric": 2.0, "hours": 8.0, "clock": [16.0, 12.0]},
	"fast": {"name": "Fast", "slow": 3.75, "electric": 2.0, "hours": 8.0, "clock": [32.0, 24.0]},
	"shift": {"name": "Full shift", "slow": 7.5, "electric": 1.0, "hours": 8.0, "clock": [1.0, 1.0]},
	"test": {"name": "Test", "slow": 1.0, "electric": 1.0, "mins": 5.0},
}
var pace_override := ""          # the bots set "test"

func pace_id() -> String:
	if pace_override != "": return pace_override
	var p := String(Game.s.get("pace", "real"))
	return p if PACES.has(p) else "real"

func pace() -> Dictionary:
	return PACES[pace_id()]

## how many times longer the kitchen's work takes than at the test pace (bakes, the fire, staff, patience)
func slow() -> float:
	return float(pace().slow)

## the same for an oven of this type (electric decks are quicker at the real and fast paces)
func oven_slow(kind: String) -> float:
	return slow() / (float(pace().electric) if kind == "electric" else 1.0)

## how many minutes on the clock pass in a real minute, at this pace (or another) in the venue you have
func clock_x(id: String = "") -> float:
	var p: Dictionary = PACES[id if id != "" else pace_id()]
	if not p.has("clock"): return (close_time() - open_time()) / float(p.mins)
	return lerp(float(p.clock[0]), float(p.clock[1]), clamp((float(Game.venue().size) - 1.0) / 3.5, 0.0, 1.0))

## real seconds of trading at 1x
func trading_secs() -> float:
	return (close_time() - open_time()) * 60.0 / clock_x()

## the full shift runs as busy a minute as the real pace: that many more people come over the day
func covers_mult() -> float:
	return clock_x("real") / clock_x() if pace_id() == "shift" else 1.0

## the settings button
func pace_name() -> String:
	return "Pace: " + String(pace().name)

## a line under it: what the pace means at the venue you have
func pace_note() -> String:
	var mins := int(round(trading_secs() / 60.0))
	match pace_id():
		"fast": return "Everything twice as fast: an eight-hour shift in about %d minutes." % mins
		"shift": return "The full shift: eight real hours up to closing time, cooking in real time."
		"test": return "The test pace."
	return "Cooking in real time, the clock %d times as fast: an eight-hour shift in about %d minutes." % [int(round(clock_x())), mins]

## an oven's bake (seconds at the test pace) in words at this pace: "About 2¾ minutes a pizza"
func bake_words(test_secs: float, kind: String) -> String:
	var secs := test_secs * oven_slow(kind)
	if secs < 100.0: return "About %d seconds a pizza at this pace." % int(round(secs / 5.0) * 5)
	var q := int(round(secs / 15.0))          # quarter minutes
	return "About %d%s minutes a pizza at this pace." % [q / 4, ["", "¼", "½", "¾"][q % 4]]

var _taps := []
## the pace button tapped: Real, Fast (and the full shift, once found). Five quick taps find the full shift:
## returns true then.
func tap_pace() -> bool:
	var now := Time.get_ticks_msec()
	_taps = _taps.filter(func(x): return now - x < 2500)
	_taps.append(now)
	if _taps.size() >= 5 and not Game.s.get("shift_found", false):
		_taps.clear()
		Game.s.shift_found = true
		Game.s.pace = "shift"
		return true
	var order := ["real", "fast"]
	if Game.s.get("shift_found", false): order.append("shift")
	Game.s.pace = order[(order.find(pace_id()) + 1) % order.size()]
	return false

const SHIFT_FOUND := "You found the full shift: the clock runs in real time, so a day's service is eight real hours up to closing time, as busy every minute as the Real pace, and the electric decks bake at their true speed. Tap Pace to go back."

func now() -> float:
	return float(Game.s.clock)

func open_time() -> float:
	var o := float(Game.venue().open) * 60.0
	if pace().has("hours"): o = max(o, close_time() - float(pace().hours) * 60.0)     # the shift: eight hours up to closing
	return o

func close_time() -> float:
	return float(Game.venue().close) * 60.0

func morning() -> bool:
	return Game.s.phase == "morning"

## minutes a staff member of this role has in the morning before opening
func _staff_minutes(role: String) -> float:
	var t := 0.0
	for x in Game.staff_of(role): t += (open_time() - START) * (0.75 + 0.1 * x.skill)
	return t

## how much faster prep goes with your kit (multiplies minutes)
func prep_mult() -> float:
	return 1.0 / (1.0 + float(Game.tier("prep").speed))

# ---------- the morning ----------
## called once when a new day starts
func start_morning() -> Array:
	var notes := []
	Game.s.clock = START + int(Game.s.get("late_start", 0))
	Game.s.late_start = 0
	if Game.s.clock > START: notes.append("You worked late, so you are not in until %s." % Data.hhmm(Game.s.clock))
	Game.s.staff_left = {"prep": _staff_minutes("prep"), "porter": _staff_minutes("porter")}
	Hygiene.roll_visit()
	if Story.role() == "pizzaiolo": thaw_all(-1, Stock.abs_min())     # the boss's crew took it out last night
	notes.append_array(Upkeep.tick())
	if Stock.crew_tempers():            # the crew takes the dough out two hours before opening
		var n := Stock.temper_for_service(float(Game.s.day) * 1440.0 + maxf(open_time() - 120.0, float(Game.s.clock)))
		if n > 0 and Story.role() != "pizzaiolo": notes.append("Your crew will take %d dough ball%s out to temper at %s." % [n, "" if n == 1 else "s", Data.hhmm(int(maxf(open_time() - 120.0, float(Game.s.clock))))])
	notes.append_array(arrivals())
	notes.append_array(staff_prep())
	notes.append_array(Story.morning())
	notes.append_array(staff_fold())
	return notes

## spend the player's time. Returns notes about anything that happened meanwhile
func spend(minutes: float) -> Array:
	Game.s.clock = int(round(Game.s.clock + minutes))
	var notes := Upkeep.tick()
	notes.append_array(arrivals())
	if morning(): notes.append_array(staff_prep())
	return notes

func wait_until(minute: float) -> Array:
	return spend(max(0.0, minute - now()))

## orders due today that have not arrived yet, soonest first
func pending() -> Array:
	var out: Array = Game.s.orders.filter(func(o): return int(o.due) == Game.s.day)
	out.sort_custom(func(a, b): return a.eta < b.eta)
	return out

func next_arrival() -> float:
	var p := pending()
	return p[0].eta if p.size() > 0 else -1.0

## anything due by now arrives at the back door; staff on shift put it away. Returns notes.
func arrivals(until: float = -1.0) -> Array:
	var t: float = now() if until < 0 else until
	var notes := Equip.arrivals(t)
	for o in pending():
		if o.eta > t: continue
		Game.s.orders.erase(o)
		var sup: Dictionary = Data.SUP[o.sup]
		var entry := {"sup": o.sup, "arrived": o.eta, "lines": o.lines, "total": o.total}
		Game.s.dock.append(entry)
		if not o.paid:
			Game.s.payables.append({"sup": o.sup, "amount": o.total, "due": Game.s.day + int(sup.terms)})
		var who := _free_handler(Stock.dock_minutes(entry, true))
		if who != "" and morning():
			var res := Stock.put_away(entry, true, o.eta)
			notes.append("%s %s at %s. Your %s checked it in and rotated it.%s" % [sup.name, "was collected" if sup.get("collect", false) else "delivered", Data.hhmm(o.eta), "prep cook" if who == "prep" else "kitchen porter", _waste_text(res)])
		else:
			notes.append("%s %s at %s. It is waiting at the back door to be put away." % [sup.name, "order is in" if sup.get("collect", false) else "delivered", Data.hhmm(o.eta)])
	return notes

func _waste_text(res: Dictionary) -> String:
	var t := ""
	if res.wasted.size() > 0: t += " No room for " + ", ".join(res.wasted.map(func(w): return "%s %s" % [Data.qty(w.id, w.q), Data.ING[w.id].name.to_lower()])) + ": wasted."
	if res.spoiled.size() > 0: t += " Left out too long and binned: " + ", ".join(res.spoiled.map(func(w): return Data.ING[w.id].name.to_lower())) + "."
	return t

## the kitchen porter (or a prep cook with time left) folds today's boxes. Returns notes.
func staff_fold() -> Array:
	var left: Dictionary = Game.s.get("staff_left", {})
	var want: int = Stock.boxes_needed() - Stock.folded()
	if want <= 0: return []
	var made := 0
	for role in ["porter", "prep"]:
		if Game.staff_of(role).is_empty(): continue
		var n: int = int(min(want - made, floor(float(left.get(role, 0.0)) / Stock.FOLD_MIN)))
		if n <= 0: continue
		n = Stock.fold(n)
		left[role] -= n * Stock.FOLD_MIN
		made += n
	return ["%d pizza boxes were folded and stacked by the pass." % made] if made > 0 else []

## a staff member with the time to handle a job in the morning, or ""
func _free_handler(minutes: float) -> String:
	var left: Dictionary = Game.s.get("staff_left", {})
	for role in ["porter", "prep"]:
		if left.get(role, 0.0) >= minutes:
			left[role] -= minutes
			return role
	return ""

## the player puts a delivery away
func put_away(entry: Dictionary, rotate: bool) -> Dictionary:
	var res := Stock.put_away(entry, rotate, now())
	res.notes = spend(res.minutes)
	res.text = _waste_text(res)
	return res

# ---------- prep ----------
## what today's service needs prepped: [{id, need, have, todo (prepped g), raw (g to prep), raw_have, minutes}]
func prep_list(day: int = -1) -> Array:
	var d: int = Game.s.day if day < 0 else day
	var recs := Game.recipes_on(d)
	var rows := []
	if recs.is_empty(): return rows
	var cov: float = Game.covers(d) * 1.1 + 2.0
	var need := {}
	for r in recs:
		for id in r.spec:
			if Data.needs_prep(id): need[id] = need.get(id, 0.0) + r.spec[id] * cov / recs.size()
	for x in Game.extras_on():
		for id in x.spec:
			if Data.needs_prep(id): need[id] = need.get(id, 0.0) + float(x.spec[id]) * Game.covers(d) * Game.extra_rate(x)
	for id in need:
		var p = Data.ING[id].prep
		var have := Stock.prepped(id, d) + (Stock.rail_have(id) if d == Game.s.day else 0.0)
		var todo: float = max(0.0, need[id] - have)
		var raw: float = min(todo / float(p.yield), Stock.raw_ready(id))
		var tub_cap: float = Stock.max_prep_raw(id)
		rows.append({"id": id, "need": need[id], "have": have, "todo": todo, "raw": min(raw, tub_cap), "raw_have": Stock.have(id), "tub_short": raw > tub_cap + 1.0, "block": Equip.prep_block(id),
			"minutes": Stock.prep_minutes(id, min(raw, tub_cap), prep_mult()) if raw > 0 else 0.0,
			"frozen": Stock.frozen(id) if Stock.needs_thaw(id) else 0.0, "thawing": Stock.thawing(id), "thaw_at": Stock.thaw_at(id)})
	rows.sort_custom(func(a, b): return Data.ING[a.id].name < Data.ING[b.id].name)
	return rows

## the frozen food a day's prep needs, and what to take out of the freezer for it:
## [{id, want (raw), ready (thawed or thawing in time for opening that day, and still in date), frozen, pull (whole
## bags, as much as there is), at (when what you take out now is thawed)}]
func thaw_list(day: int = -1) -> Array:
	var d: int = Game.s.day if day < 0 else day
	var by: float = float(d) * 1440.0 + open_time()
	var out := []
	for row in prep_list(d):
		if not Stock.needs_thaw(row.id): continue
		var want: float = row.todo / float(Data.ING[row.id].prep.yield)
		var ready := 0.0
		for l in Stock.lots(row.id):
			if l.has("th") and float(l.th) <= max(by, Stock.abs_min()) and l.x > d: ready += l.q
		var fz := Stock.frozen(row.id)
		var bag: float = Data.ING[row.id].smallest
		var pull: float = 0.0
		if want > ready + 1.0 and fz > 0.0: pull = min(fz, ceil((want - ready) / bag) * bag)
		out.append({"id": row.id, "want": want, "ready": ready, "frozen": fz, "pull": pull,
			"at": Stock.abs_min() + Stock.thaw_minutes(row.id, pull, false)})
	return out

## take out everything a day needs to thaw in the fridge. Returns {minutes, names}
func thaw_all(day: int = -1, ready: float = -1.0) -> Dictionary:
	var out := {"minutes": 0.0, "names": []}
	for row in thaw_list(day):
		if row.pull <= 0.0: continue
		var r := Stock.defrost(row.id, row.pull, false, ready)
		if r.q <= 0.0: continue
		out.minutes += r.minutes
		out.names.append("%s %s" % [Data.qty(row.id, r.q), Data.ING[row.id].name.to_lower()])
	out.minutes = ceil(out.minutes)
	return out

## the player preps raw_g of something
func do_prep(id: String, raw_g: float) -> Dictionary:
	var mins := Stock.prep_minutes(id, raw_g, prep_mult())
	var res := Stock.prep(id, raw_g)
	res.minutes = mins
	res.notes = spend(mins)
	var newest = null                                       # (the tub just made)
	for l in Stock.prepped_lots(id):
		if newest == null or float(l.get("at", -1e9)) > float(newest.get("at", -1e9)): newest = l
	if res.made > 0.0 and newest != null and Stock.wetness(id, newest) > 0.0:
		res.notes.append("Fresh mozzarella torn: it drains in its tub in the fridge. Give it a few hours before it goes on a pizza (tear it first thing, or the night before), or it weeps whey into the middle.")
	return res

## prep cooks work through the prep list with the time they have left this morning. Returns notes.
func staff_prep() -> Array:
	var left: Dictionary = Game.s.get("staff_left", {})
	if left.get("prep", 0.0) <= 0.0 or Game.staff_of("prep").is_empty(): return []
	var sk: float = Game.skill_of("prep") / Game.staff_of("prep").size()
	var mult: float = prep_mult() * (1.25 - 0.08 * sk)
	var done := []
	var cant := []
	for row in prep_list():
		if row.raw <= 0.0: continue
		if row.block != "":
			cant.append(Data.ING[row.id].name.to_lower())
			continue
		var raw: float = row.raw
		var mins := Stock.prep_minutes(row.id, raw, mult)
		if mins > left.prep:
			raw *= left.prep / mins
			mins = left.prep
		if raw < 20.0: continue
		Stock.prep(row.id, raw, 0.6 + 0.1 * sk)
		left.prep -= mins
		done.append(Data.ING[row.id].name.to_lower())
		if left.prep <= 0.0: break
	var notes := []
	if done.size() > 0: notes.append("Your prep cook prepped the " + ", ".join(done) + ".")
	if cant.size() > 0: notes.append("Your prep cook could not prep the %s: the kit for it is missing (see %s)." % [", ".join(cant), Equip.SHOP.name])
	if left.prep > 10.0:
		var set_up := set_up_counter()
		left.prep -= set_up.minutes
		if set_up.filled > 0: notes.append("Your prep cook set up the counter: %d pans filled." % set_up.filled)
	return notes

## the toppings tonight's menu needs, most used first
func line_ids(day: int = -1) -> Array:
	var use := {}
	for r in Game.recipes_on(Game.s.day if day < 0 else day):
		for id in r.spec: use[id] = use.get(id, 0.0) + 1.0
	var v := Galaxy.visiting() if day < 0 or day == Game.s.day else {}
	if not v.is_empty():      # a ship is down: the envoy's pizza gets its pans first
		for id in Data.REC[v.pizza].spec: use[id] = use.get(id, 0.0) + 100.0
	for x in Game.extras_on():      # garlic butter, salad leaves... (desserts and drinks come from the fridge)
		if x.make != "oven" and x.make != "cold": continue
		for id in x.spec:
			if ["sauce", "cheese", "top"].has(Data.ING[id].kind): use[id] = use.get(id, 0.0) + 0.5
	var ids := use.keys()
	ids.sort_custom(func(a, b): return use[a] > use[b])
	return ids

## give every topping on the menu a pan on the rail and fill them. Returns {filled, minutes, missing}
func set_up_counter() -> Dictionary:
	var out := {"filled": 0, "minutes": 0.0, "missing": Stock.assign_rail(line_ids())}
	for i in Stock.rail().size():
		var res := Stock.refill(i)
		if res.grams > 0:
			out.filled += 1
			out.minutes += res.minutes
	return out

# ---------- the evening ----------
## after service: the clock moves to closing and the staff do the close-down. Returns notes.
func start_evening() -> Array:
	var notes := []
	Game.s.clock = int(close_time()) + 15
	notes.append_array(Upkeep.tick())
	# whoever minds the oven lets the fire burn down and shuts the door on the embers, so it keeps its heat overnight
	if Story.role() != "pizzaiolo" and (Game.staff_of("fornaio").size() > 0 or Game.staff_of("pizzaiolo").size() > 0) and Oven.shut_door():
		notes.append("%s shut the oven door on the embers at close: it will still be about %d °C in the morning." % [
			"Your fornaio" if Game.staff_of("fornaio").size() > 0 else "Your pizzaiolo", roundi(Oven.by_morning())])
	for e in Game.s.dock.duplicate():      # anything still at the back door gets shoved in at close
		var res := Stock.put_away(e, false, now())
		notes.append("%s's delivery was still at the back door at close. It was stacked in front of the old stock.%s" % [Data.SUP[e.sup].name, _waste_text(res)])
	notes.append_array(Stock.close_rail())
	if Stock.dough_out() > 0 and (Stock.crew_tempers() or Game.staff_of("porter").size() > 0):
		var db := Stock.dough_back()
		if db[0] + db[1] > 0 and Story.role() != "pizzaiolo":
			notes.append("The dough left on the side went back in the fridge (%d ball%s)%s." % [db[0], "" if db[0] == 1 else "s", (", and %d over-proved ball%s went in the bin" % [db[1], "" if db[1] == 1 else "s"]) if db[1] > 0 else ""])
	var porters := Game.staff_of("porter")
	if porters.size() > 0:
		var washed := Stock.wash_all()
		if washed > 0: notes.append("Your kitchen porter washed %d tubs." % washed)
		var msg := Hygiene.clean("boh")
		var n := Hygiene.reset_traps()
		notes.append("Your kitchen porter deep-cleaned the kitchen%s.%s" % [(" and reset %d trap%s" % [n, "" if n == 1 else "s"]) if n > 0 else "", (" " + msg) if msg != "" else ""])
		var th := thaw_all(Game.s.day + 1)
		if th.names.size() > 0: notes.append("Your kitchen porter took tomorrow's frozen food out to thaw in the fridge: %s." % ", ".join(th.names))
	if Game.staff_of("server").size() > 0 and Game.venue().tables > 0:
		var msg := Hygiene.clean("foh")
		notes.append("Your servers cleaned the dining room." + ((" " + msg) if msg != "" else ""))
	return notes

## going to bed: past midnight means a late start tomorrow
func sleep() -> void:
	Game.s.late_start = int(max(0.0, now() - 24.0 * 60.0))
