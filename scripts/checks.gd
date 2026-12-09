extends Node
## Autoload `Checks`: the opening and closing checklists, and the temperature log.
##
## Each item ticks itself off from the state of the kitchen: you do not tick a box, you do the job.
## Which items appear depends on who you are (Story.role()): a pizzaiolo only has prep, the counter and their
## station; a senior pizzaiolo or an owner has the full back-of-house list.
## Temperatures are recorded twice a day (morning and evening) per fridge and freezer. The inspector asks for them.

# ---------- the temperature log ----------
## "am" before service, "pm" after
func half() -> String:
	return "am" if Game.s.phase == "morning" else "pm"

func logged(store: String, day: int = -1, when: String = "") -> bool:
	var d: int = Game.s.day if day < 0 else day
	var w: String = half() if when == "" else when
	for e in Game.s.templog:
		if int(e.day) == d and e.when == w and e.store == store: return true
	return false

func stores_to_log() -> Array:
	return ["fridge", "freezer"] if Stock.store_cap("freezer") > 0 else ["fridge"]

func temp_of(store: String) -> float:
	if store == "fridge": return Stock.fridge_temp()
	return -18.0 + 0.9 * sin(float(Game.s.clock) * 0.05 + float(Game.s.day) * 1.3) + Upkeep.freezer_warm()

## what the log says about a reading: "" if it is in range, else ". OUT OF RANGE: " and what to do
func range_note(store: String, t: float) -> String:
	if store == "freezer":
		return "" if t <= -15.0 else ". OUT OF RANGE: the ice holds the lid off its seal, defrost the freezer"
	if t >= 1.0 and t <= 5.0: return ""
	return ". OUT OF RANGE: " + ("the fridge is not cooling" if Upkeep.broken("fridge") else "adjust the vents")

## write today's reading in the log (takes a minute). Returns the reading.
func record(store: String) -> float:
	if not Equip.thermo_for(store): return NAN
	var t: float = snapped(temp_of(store) + randf_range(-0.2, 0.2), 0.1)
	Game.s.templog.append({"day": Game.s.day, "when": half(), "store": store, "temp": t})
	while Game.s.templog.size() > 200: Game.s.templog.pop_front()
	return t

## share of the readings that should have been taken over the last `days` days that were
func log_rate(days: int = 7, since: int = 1) -> float:
	var want := 0
	var got := 0
	for d in range(max(since, Game.s.day - days), Game.s.day):
		for st in stores_to_log():
			for w in ["am", "pm"]:
				want += 1
				if logged(st, d, w): got += 1
	return float(got) / want if want > 0 else 1.0

# ---------- checklists ----------
## the items on today's opening ("open") or closing ("close") list: [{id, text, done, hint}]
## the first dough style on today's menu
func _style() -> String:
	var ds := Game.menu_doughs(Game.menu_now())
	return ds[0] if ds.size() > 0 else "neapolitan"

func items(kind: String) -> Array:
	var role: String = Story.role()
	var out := []
	var boh: bool = role != "pizzaiolo"
	if kind == "open":
		if boh:
			for st in stores_to_log():
				out.append(_item("temp_" + st, "Record the %s temperature" % Data.STORE_NAME[st].to_lower(), logged(st, -1, "am"), "Jobs: temperature log"))
			out.append(_item("deliveries", "Check in today's deliveries before opening", Game.s.dock.is_empty() and not Day.pending().any(func(o): return o.eta < Day.open_time()), "Jobs: back door"))
			var cleaned: bool = Upkeep.has("fridge") and int(Game.s.upkeep.coil) == Game.s.day
			if cleaned or Upkeep.due("fridge"):
				out.append(_item("coil", "Clean the fridge's condenser coil (a month of flour dust)", cleaned, "The fridge"))
			out.append(_item("traps", "Check and reset the traps", Hygiene.sprung() == 0 and Hygiene.laid() >= Hygiene.traps_wanted(), "Jobs: pest control"))
			var lit: Dictionary = Game.s.get("oven_lit", {})
			if Data.OVENS[Game.tier("oven").type].feeds:
				var raked: bool = int(Game.s.get("ash_day", -1)) == Game.s.day
				if raked or float(Game.s.get("oven_ash", 0.0)) >= Oven.ASH_OK:
					out.append(_item("ash", "Rake yesterday's ash out of the oven before lighting it", raked, "The oven"))
				out.append(_item("oven", "Light the wood oven, %s before opening" % ("two hours" if Oven.left_at() < 150.0 else "an hour and a half"), int(lit.get("day", -1)) == Game.s.day, "The oven"))
			else:
				out.append(_item("oven", "Switch the oven on, %d minutes before opening" % int(Oven.warm_minutes(Game.tier("oven").type)),
					int(lit.get("day", -1)) == Game.s.day, "The oven"))
			if Stock.dough_out() > 0 or Stock.dough_count() > 0:
				out.append(_item("temper", "Take the dough out to temper, about %d minutes before opening" % (roundi(Stock.temper_minutes(_style()) / 15.0) * 15),
					Stock.dough_out() > 0, "The dough trays"))
		var prep_done := true
		for row in Day.prep_list():
			if row.todo > row.need * 0.15 and row.raw > 0: prep_done = false
		out.append(_item("prep", "Do the prep list", prep_done, "Jobs: prep list"))
		var counter_done := true
		for id in Day.line_ids():
			var sl := Stock.rail_slot(id)
			if sl < 0 or Stock.rail()[sl].q < Stock.fill_to(id) * 0.5:
				if Stock.refill_source(id) > 0.5 or sl < 0: counter_done = false
		out.append(_item("counter", "Set up the counter", counter_done, "Jobs: the counter"))
		out.append(_item("boxes", "Fold the pizza boxes", Stock.folded() >= min(Stock.boxes_needed(), Stock.fold_cap()) or Stock.have("box") < 1, "Jobs: pizza boxes"))
		if boh and Game.venue().tables > 0: out.append(_item("front", "Wipe down the dining room", Hygiene.level("foh") >= 80.0, "Jobs: cleaning"))
	else:
		if boh:
			for st in stores_to_log():
				out.append(_item("temp_" + st, "Record the %s temperature" % Data.STORE_NAME[st].to_lower(), logged(st, -1, "pm"), "Jobs: temperature log"))
		out.append(_item("kitchen", "Clean down the kitchen" if boh else "Clean your station", Hygiene.level("boh") >= (85.0 if boh else 70.0), "Jobs: cleaning"))
		out.append(_item("washup", "Wash up the tubs", Stock.dirty_tubs() == 0, "Jobs: prep list"))
		if boh:
			var thaw := Day.thaw_list(Game.s.day + 1)
			if not thaw.is_empty():
				out.append(_item("thaw", "Take tomorrow's frozen food out to thaw in the fridge", thaw.all(func(r): return r.pull <= 0.0), "The freezer"))
			var defrosted: bool = Upkeep.frosts() and int(Game.s.upkeep.get("frost", -1)) == Game.s.day
			if defrosted or Upkeep.frost() >= Upkeep.FROST_DUE:
				out.append(_item("defrost", "Defrost the freezer (%d mm of ice)" % roundi(Upkeep.frost()) if not defrosted else "Defrost the freezer", defrosted, "The freezer"))
			if Data.OVENS[Game.tier("oven").type].feeds and int(Game.s.get("oven_night", {}).get("day", -1)) == Game.s.day:
				out.append(_item("oven_door", "Shut the oven door on the embers (it keeps its heat for the morning)", Oven.shut_tonight(), "The oven"))
			if Upkeep.has("dish") and not Upkeep.broken("dish"):
				out.append(_item("dish", "Clean the dishwasher's filters and wash arms", int(Game.s.upkeep.get("dish", -1)) == Game.s.day, "Jobs: the kit"))
			var wiped: bool = Upkeep.has("seals") and int(Game.s.upkeep.get("seal", -1)) == Game.s.day
			if wiped or Upkeep.due("seals"):
				out.append(_item("seals", "Wipe the fridge and freezer door seals", wiped, "Jobs: the kit"))
			if Stock.dough_out() > 0 or int(Game.s.get("dough_back", -1)) == Game.s.day:
				out.append(_item("dough_back", "Put the dough left on the side back in the fridge", Stock.dough_out() == 0, "The dough trays"))
			if Game.venue().tables > 0 or Game.s.venue > 0: out.append(_item("front", "Clean the front of house", Hygiene.level("foh") >= 85.0, "Jobs: cleaning"))
			out.append(_item("rotate", "Rotate the stores", Stock.rotation_problems().is_empty(), "Jobs: the stores"))
			var plan := Game.dough_plan()
			var short := 0
			for k in plan: short += plan[k]
			out.append(_item("dough", "Make tomorrow's dough", short == 0, "Dough"))
			var orders_ok := true
			for row in Market.par():
				if row.short_tomorrow > 0: orders_ok = false
			out.append(_item("orders", "Order tomorrow's stock", orders_ok, "Suppliers"))
		if role == "senior":
			out.append(_item("sheet", "Set tomorrow's prep list for the morning crew", int(Game.s.story.get("sheet_day", -1)) == Game.s.day + 1, "Jobs: tomorrow's prep list"))
	return out

func _item(id: String, text: String, done: bool, hint: String) -> Dictionary:
	return {"id": id, "text": text, "done": done, "hint": hint}

func rate(kind: String) -> float:
	var it := items(kind)
	if it.is_empty(): return 1.0
	var n := 0
	for x in it:
		if x.done: n += 1
	return float(n) / it.size()

## remember how much of the list got done today
func note(kind: String) -> void:
	var day: int = Game.s.day
	var rec: Dictionary = {}
	for e in Game.s.checklog:
		if int(e.day) == day: rec = e
	if rec.is_empty():
		rec = {"day": day, "open": -1.0, "close": -1.0}
		Game.s.checklog.append(rec)
		while Game.s.checklog.size() > 30: Game.s.checklog.pop_front()
	rec[kind] = rate(kind)

## average completion over the last few days
func recent(days: int = 7) -> float:
	var t := 0.0
	var n := 0
	for e in Game.s.checklog:
		if int(e.day) < Game.s.day - days: continue
		for k in ["open", "close"]:
			if e[k] >= 0:
				t += e[k]
				n += 1
	return t / n if n > 0 else 1.0
