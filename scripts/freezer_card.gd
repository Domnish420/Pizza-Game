class_name FreezerCard
extends VBoxContainer
## The freezer: taking frozen meat and seafood out to thaw (the day before, onto a tray in the fridge), a bag into cold
## water in the prep sink when you forgot, and defrosting a chest freezer's ice. On the Jobs page, and in the kitchen
## when you lift the freezer's lid.

var after: Callable         # called once something is done (the page draws itself again)
var in_modal := false       # opened from the kitchen: a Close button, and it closes when a job is done

func _init(done: Callable = Callable(), modal: bool = false) -> void:
	after = done
	in_modal = modal
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)

func _spend(minutes: float, fn: Callable, text: String) -> void:
	if fn.is_valid(): fn.call()
	var notes := Day.spend(minutes)
	Game.save_game()
	if in_modal: Kit.main.close_modal()
	if notes.size() > 0: Kit.main.message("Meanwhile", "\n".join(notes), "OK")
	elif text != "": Kit.main.toast(text)
	if after.is_valid(): after.call()

## what is on the tray in the fridge (or in the sink): "1.6 kg king prawns, thawed (use today)"
static func tray_lines() -> Array:
	var out := []
	var now := Stock.abs_min()
	for id in Game.s.stock:
		if not Stock.needs_thaw(id): continue
		for l in Stock.lots(id):
			if not l.has("th"): continue
			var where := "in the sink" if l.get("w", false) else "on the tray"
			var state := ("thawing %s, ready at %s" % [where, Stock.thaw_when(float(l.th))]) if float(l.th) > now else "thawed"
			var use := "use today" if l.x <= Game.s.day + 1 else "use by tomorrow"
			out.append("%s %s: %s (%s)" % [Data.qty(id, l.q), Data.ING[id].name.to_lower(), state, use])
	return out

func _ready() -> void:
	var morning := Day.morning()
	var day: int = Game.s.day if morning else Game.s.day + 1
	var cl: Array = Stock.climate("freezer")
	add_child(Kit.label("The freezer · %s" % cl[0], 22 if in_modal else 18, Kit.TOMATO if cl[1] == "bad" else (Kit.CHEESE if cl[1] == "warn" else Kit.INK), true))
	if Upkeep.frosts():
		var due := Upkeep.frost() >= Upkeep.FROST_DUE
		add_child(Kit.label(Upkeep.frost_status(), 15, Kit.TOMATO if due else Kit.MUTED, true))
		var defrosted: bool = int(Game.s.upkeep.get("frost", -1)) == Game.s.day
		var db := Kit.button("Defrost the freezer · %d min" % Upkeep.defrost_minutes(), func():
			_spend(Upkeep.defrost_minutes(), func(): Upkeep.defrost_freezer(),
				"The freezer is defrosted: the ice is out, the seal is clean and it is cold again"), "primary" if due else "ghost", 15)
		db.disabled = defrosted or Upkeep.frost() < 1.0
		db.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_child(db)
	var rows := Day.thaw_list(day)
	var tray := tray_lines()
	if not tray.is_empty(): add_child(Kit.label("Out of the freezer: " + "; ".join(tray) + ".", 15, Kit.INK, true))
	if rows.is_empty():
		add_child(Kit.label("Nothing frozen on %s prep list." % ("today's" if morning else "tomorrow's"), 15, Kit.MUTED, true))
	else:
		add_child(Kit.label("Frozen meat and seafood cannot be prepped frozen solid. Take %s bags out onto a tray in the fridge: prawns and seafood thaw in about 6 hours, meat in 8, and keep a day or two once thawed. Forgot? A bag in cold running water in the prep sink thaws in under an hour, but must be used today." % ("today's" if morning else "tomorrow's"), 14, Kit.MUTED, true))
		var total := 0.0
		for row in rows:
			var it: Dictionary = Data.ING[row.id]
			var h := Kit.hbox(8)
			var v := Kit.vbox(0)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var ok: bool = row.ready >= row.want - 1.0
			v.add_child(Kit.label(it.name, 17, Kit.BASIL if ok else Kit.INK))
			v.add_child(Kit.label("%s needs %s raw; %s thawed or thawing in time; %s in the freezer" % [("Today" if morning else "Tomorrow"), Data.qty(row.id, row.want), Data.qty(row.id, row.ready), Data.qty(row.id, row.frozen)], 14, Kit.MUTED, true))
			h.add_child(v)
			if ok: h.add_child(Kit.label("Done", 15, Kit.BASIL))
			elif row.pull > 0.0:
				var mins: float = ceil(2.0 + row.pull / 1000.0 * 0.3)
				total += mins
				var bags := int(round(row.pull / it.smallest))
				h.add_child(Kit.button("Out to thaw · %d bag%s · ready %s" % [bags, "" if bags == 1 else "s", Stock.thaw_when(row.at)], func():
					var r := Stock.defrost(row.id, row.pull)
					_spend(r.minutes, Callable(), "%s of %s on a tray in the fridge, labelled: thawed at %s" % [Data.qty(row.id, r.q), it.name.to_lower(), Stock.thaw_when(r.at)]), "primary", 15))
				if morning:
					var wq: float = min(row.frozen, it.smallest)
					h.add_child(Kit.button("Cold water · 1 bag · %d min" % int(Stock.thaw_minutes(row.id, wq, true)), func():
						var r := Stock.defrost(row.id, wq, true)
						_spend(r.minutes, Callable(), "A bag of %s in the prep sink under cold running water: ready at %s. Use it today." % [it.name.to_lower(), Stock.thaw_when(r.at)]), "ghost", 15))
			else:
				h.add_child(Kit.label("None in the freezer: order some", 14, Kit.TOMATO, true))
			add_child(h)
		if total > 0.0 and rows.filter(func(r): return r.pull > 0.0).size() > 1:
			var ab := Kit.button("Take it all out · %d min" % ceil(total), func():
				var res := Day.thaw_all(day)
				_spend(res.minutes, Callable(), "Out to thaw in the fridge: " + ", ".join(res.names)), "ghost", 15)
			ab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			add_child(ab)
	if in_modal:
		add_child(Kit.button("Close the lid", func(): Kit.main.close_modal(), "ghost", 16))
