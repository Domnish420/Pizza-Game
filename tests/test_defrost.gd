extends "res://tests/bot.gd"
## Frozen food and the freezer. Frozen prawns cannot be peeled frozen solid: the night before, their bags go onto a
## tray in the fridge and are thawed by the morning (prawns 6 hours, meat 8), then keep a day (meat two) and never go
## back; forgot, and a bag thaws under cold water in the prep sink in a quarter of an hour or so, to be used that day.
## Thawed food not used in time is binned. A chest freezer grows ice on its walls (about 6 mm in six weeks, faster in
## summer): past that it takes room and holds the lid off its seal, so it runs warm and the frozen food loses its life;
## defrosting clears it. The closing checklist, the Jobs page and the freezer in the kitchen (its display, the ice in
## the seal, the lid you lift, a bag in the sink) show it all.

var U

## every label's and button's text under a node, one per line
func texts(n: Node) -> String:
	var s := ""
	if n is Label or n is Button: s += String(n.text) + "\n"
	for c in n.get_children(): s += texts(c)
	return s

func close_item(id: String) -> Array:
	return root.get_node("Checks").items("close").filter(func(it): return it.id == id)

func prawn_row() -> Dictionary:
	for r in Dy.prep_list():
		if r.id == "prawn": return r
	return {}

func run() -> void:
	U = load("res://scripts/upkeep.gd")
	G.new_game()
	G.s.venue = 2
	G.s.upg.freezer = 2                       # an upright: frost-free, for the thawing part
	G.s.upg.fridge = 1
	G.s.menu_id = "fuoco"                      # the Gamberi Piccanti: prawns
	G.s.next_menu = "fuoco"
	G.s.cycle_start = G.s.day
	G.s.stock.erase("prawn")
	G.s.prepped.erase("prawn")
	S.add("prawn", 4000.0, 2, 0.017)
	var ck = root.get_node("Checks")

	# frozen solid in the morning
	G.s.clock = 8 * 60
	var row := prawn_row()
	check(S.needs_thaw("prawn") and not S.needs_thaw("gelato") and not S.needs_thaw("mozz"), "prawns, sausage and the like thaw before prep; ice cream and cheese do not")
	check(S.frozen("prawn") == 4000.0 and S.raw_ready("prawn") == 0.0 and not row.is_empty() and row.raw == 0.0 and row.frozen == 4000.0,
		"4 kg of prawns in the freezer: frozen solid, nothing on the prep list to peel", [row.get("raw"), row.get("frozen")])
	var tried: Dictionary = S.prep("prawn", 1000.0)
	check(tried.made == 0.0 and S.frozen("prawn") == 4000.0, "trying to peel them frozen gets nothing", tried)

	# taken out the night before
	G.s.phase = "evening"
	G.s.clock = 22 * 60
	var fr0: float = S.store_used("fridge")
	var fz0: float = S.store_used("freezer")
	var tl: Array = Dy.thaw_list(G.s.day + 1)
	check(tl.size() == 1 and tl[0].id == "prawn" and tl[0].pull > 0.0 and fmod(tl[0].pull, 800.0) < 0.01 and tl[0].pull >= tl[0].want,
		"tomorrow's list: enough whole 800 g bags for tomorrow's prawns", tl)
	var item := close_item("thaw")
	check(item.size() == 1 and not item[0].done, "taking it out is on the closing checklist", item)
	var res: Dictionary = Dy.thaw_all(G.s.day + 1)
	var out_q: float = S.out_of_freezer("prawn")
	check(out_q == tl[0].pull and S.thawing("prawn") == out_q and S.thawed("prawn") == 0.0 and res.minutes >= 2.0 and res.minutes < 6.0,
		"%s of whole bags out onto a tray in the fridge in a few minutes: thawing" % D.qty("prawn", out_q), [out_q, res])
	check(absf(S.store_used("fridge") - fr0 - out_q * D.ING.prawn.space) < 0.01 and absf(fz0 - S.store_used("freezer") - out_q * D.ING.prawn.space) < 0.01,
		"they take room in the fridge now, not the freezer", [S.store_used("fridge") - fr0, fz0 - S.store_used("freezer")])
	check(S.thaw_when(S.thaw_at("prawn")) == "tomorrow 04:00", "thawed at four in the morning (six hours)", S.thaw_when(S.thaw_at("prawn")))
	check(close_item("thaw")[0].done, "ticked off the closing list", close_item("thaw"))
	check(S.raw_ready("prawn") == 0.0 and S.prep("prawn", 500.0).made == 0.0, "(still frozen tonight: nothing to peel yet)", S.raw_ready("prawn"))

	# the morning: thawed
	G.nightfall()
	row = prawn_row()
	check(S.thawed("prawn") == out_q and S.raw_ready("prawn") == out_q and row.raw > 0.0, "in the morning they are thawed: on the prep list to peel", [S.thawed("prawn"), row.get("raw")])
	var made: Dictionary = S.prep("prawn", 400.0)
	var tub: Dictionary = S.prepped_lots("prawn")[0]
	check(made.made > 300.0 and tub.x <= G.s.day + 1 and S.out_of_freezer("prawn") == out_q - 400.0, "peeled into a tub, to use today", [made, tub.x, G.s.day])
	var left: float = S.thawed("prawn")
	var waste0: float = float(G.s.book.get("why", {}).get("thawed, not used in time", 0.0))
	var night: Dictionary = G.nightfall()
	var binned: Array = night.binned.filter(func(b): return b.id == "prawn" and b.get("thawed", false))
	check(binned.size() == 1 and absf(binned[0].q - left) < 0.01 and S.out_of_freezer("prawn") == 0.0 and float(G.s.books[-1].get("why", {}).get("thawed, not used in time", 0.0)) > waste0,
		"thawed prawns not used by the next night are binned (thawed, not used in time)", [binned, left])
	check(S.frozen("prawn") == 4000.0 - out_q, "(the rest stayed frozen)", S.frozen("prawn"))

	# forgot: a bag under cold water
	G.s.clock = 9 * 60
	var cw: Dictionary = S.defrost("prawn", 800.0, true)
	check(cw.q == 800.0 and hhmm_of(cw.at) == "09:16" and S.thawing("prawn") == 800.0, "forgot: a bag in the sink under cold water, ready in 16 minutes", [cw, hhmm_of(cw.at)])
	Dy.spend(17)
	check(S.thawed("prawn") == 800.0 and S.lots("prawn").filter(func(l): return l.has("th"))[0].x == G.s.day + 1, "thawed in the sink: to use today", S.lots("prawn"))

	# meat keeps two days once thawed in the fridge
	G.s.stock.erase("chicken")
	S.add("chicken", 1000.0, 2, 0.0105)
	G.s.clock = 21 * 60
	S.defrost("chicken", 1000.0)
	var ch: Dictionary = S.lots("chicken")[0]
	check(S.thaw_when(float(ch.th)) == "tomorrow 05:00" and ch.x == G.s.day + 3, "chicken out at nine: thawed by five, and keeps through the day after", [S.thaw_when(float(ch.th)), ch.x - G.s.day])

	# a chest freezer's frost
	G.s.upg.freezer = 1
	G.s.upkeep.frost = G.s.day - 21
	check(U.frosts() and U.frost() > 2.5 and U.frost() < 3.5 and U.freezer_warm() == 0.0, "a chest freezer three weeks after defrosting: 3 mm of frost, cold as it should be", snappedf(U.frost(), 0.1))
	check(absf(S.store_cap("freezer") - (200.0 - U.frost() * U.FROST_L)) < 0.01, "the ice takes a few litres of room", S.store_cap("freezer"))
	check(close_item("defrost").is_empty(), "nothing on the checklist yet")
	G.s.upkeep.frost = G.s.day - 90
	var zt: float = ck.temp_of("freezer")
	check(U.frost() > 12.0 and zt > -15.0 and ck.range_note("freezer", zt) != "" and S.climate("freezer")[1] == "bad",
		"three months on: %d mm of ice holds the lid off its seal, it runs at %d °C, out of range in the log" % [roundi(U.frost()), roundi(zt)], [U.frost(), zt])
	item = close_item("defrost")
	check(item.size() == 1 and not item[0].done, "defrosting it is on the closing checklist", item)
	var fl: Dictionary = S.lots("prawn").filter(func(l): return not l.has("th"))[0]
	var x0: float = fl.x
	night = G.nightfall()
	check(float(fl.x) < x0 - 1.0 and "\n".join(night.notes).contains("freezer ran at"), "a night like that and the frozen food loses days of life", [x0, fl.x, night.notes])
	G.s.upg.freezer = 2
	check(not U.frosts() and U.frost() == 0.0 and S.store_cap("freezer") == 450.0, "an upright freezer is frost-free", U.frost())
	G.s.upg.freezer = 1

	# the kitchen: the freezer's display, the ice in its seal, the lid
	G.s.phase = "morning"
	G.s.clock = 8 * 60
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	var fw = k.world
	var hi := [false, false]
	for i in 4:
		fw.time += 0.4
		fw._sync_jobs()
		hi[0] = hi[0] or fw.freezer_led.text == "HI"
		hi[1] = hi[1] or fw.freezer_led.text == "%d" % roundi(ck.temp_of("freezer"))
	check(fw.freezer_led != null and hi[0] and hi[1], "the freezer's display blinks HI between the readings", hi)
	check(fw.freezer_frost != null and fw.freezer_frost.visible and fw.freezer_frost.scale.y > 1.8, "ice bulges out of the lid seal", fw.freezer_frost.scale if fw.freezer_frost != null else null)
	fw.goto("stores")
	await wait(1.2)
	var fd: Vector3 = fw.freezer_frost.global_position - fw.cam.global_position      # look at the lid's seal
	fw.t_yaw = rad_to_deg(atan2(-fd.x, -fd.z))
	fw.t_pitch = rad_to_deg(atan2(fd.y, Vector2(fd.x, fd.z).length()))
	fw.t_fov = 24.0
	await wait(1.2)
	await shot("freezer_ice")
	fw.t_fov = 74.0
	check(fw.job_nodes.has("temp_freezer") and fw.job_nodes.temp_freezer != fw.job_nodes.freezer, "the controller on the front logs the temperature; the lid is its own")

	# lift the lid: what to take out, and defrosting
	G.s.stock.erase("prawn")
	S.add("prawn", 4000.0, 2, 0.017)
	G.s.prepped.erase("prawn")
	k.job("freezer", {})
	await frames(4)
	var card := texts(m.modal_center)
	check(card.contains("The freezer") and card.contains("Out to thaw") and card.contains("Cold water") and card.contains("Defrost the freezer"),
		"lifting the freezer's lid: today's prawns to take out, cold water, and the defrost", card.substr(0, 400))
	await shot("freezer_card")
	var clock0: int = G.s.clock
	check(press_modal("Cold water"), "a bag into the sink")
	await frames(2)
	fw._sync_jobs()
	check(S.thawing("prawn") == 800.0 and G.s.clock > clock0 and fw.thaw_bag.visible, "it is in the sink under the cold tap", [S.thawing("prawn"), fw.thaw_bag.visible])
	fw.goto("prep")
	await wait(1.2)
	var sd: Vector3 = fw.thaw_bag.global_position - fw.cam.global_position          # look down into the sink
	fw.t_yaw = rad_to_deg(atan2(-sd.x, -sd.z))
	fw.t_pitch = rad_to_deg(atan2(sd.y, Vector2(sd.x, sd.z).length()))
	fw.t_fov = 40.0
	await wait(1.2)
	await shot("sink_bag")
	fw.t_fov = 74.0
	k.job("freezer", {})
	await frames(4)
	check(press_modal("Defrost the freezer"), "defrost the freezer")
	await frames(2)
	fw._sync_jobs()
	check(U.frost() == 0.0 and G.s.clock >= clock0 + U.DEFROST_MIN and not fw.freezer_frost.visible and ck.temp_of("freezer") < -16.5,
		"defrosted in half an hour and more: no ice, cold again", [U.frost(), G.s.clock - clock0, ck.temp_of("freezer")])

	# the Jobs page
	k.open_phone("jobs")
	await frames(4)
	var page := texts(k)
	check(page.contains("The freezer") and page.contains("King prawns"), "the Jobs page has the freezer card", page.substr(page.find("The freezer"), 300))
	k.close_phone()

func hhmm_of(at: float) -> String:
	return D.hhmm(fmod(at, 1440.0))
