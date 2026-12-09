extends "res://tests/bot.gd"
## A Delphinos Intergalactic shift played in the real service (Operation Pizza): the hub's page of levels, a level
## started from it on a kitchen stocked for its menu, orders over the comms with its pizzas only, a pizza served at the
## pass scoring points, the gravity failing with a raw pizza on the bench (the lever brings it back gently; left to the
## backup, the loose basil blows away and the fire starves), the lever on the wall in 3D, the clock running out, the
## results and the stars kept, and the restaurant's own day left exactly as it was.

func run() -> void:
	var Gx = load("res://scripts/galaxy.gd")
	var Sr = load("res://scripts/stars.gd")
	G.new_game()
	G.s.venue = 5                                     # the Flagship Trattoria (the swarm comes after it opens)
	G.s.tables = 48
	G.s.upg.oven = 3                                  # a wood-fired oven: its fire needs gravity
	for r in Gx.races(): Gx.st().visited.append(r.id)
	var cash: float = G.s.cash
	var day: int = G.s.day
	var mozz: float = S.have("mozz")
	await open_game()
	m.show_hub("home")
	await frames(5)
	for h in m.screen().find_children("*", "", true, false).filter(func(n): return n.has_method("_page_galaxy")): h.go("home")
	await frames(3)
	var chart: Array = m.screen().find_children("*", "Button", true, false).filter(func(b): return b.text == "The star chart")
	check(chart.size() == 1, "the diary has the way to the station's levels (a headset has no phone)",
		[G.s.phase, m.screen().get_class(), m.screen().find_children("*", "Button", true, false).map(func(b): return b.text).slice(0, 12)])
	if chart.size() == 1:
		chart[0].pressed.emit()
		await frames(3)
		var hubs: Array = m.screen().find_children("*", "", true, false).filter(func(n): return n.has_method("_page_galaxy"))      # (the hub: not named, so it is not compiled before the game)
		check(hubs.size() == 1 and hubs[0].tab == "galaxy", "and it opens the star chart", hubs.map(func(h): return h.tab))
	m.show_hub("galaxy")
	await frames(5)
	var hub = m.screen()
	var texts: Array = hub.find_children("*", "Button", true, false).map(func(b): return b.text)
	var labels: Array = hub.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(texts.has("Play") and labels.has("Docking Bay 1") and labels.any(func(t): return t.begins_with("Needs 1 star")), "the Intergalactic page: the first level to play, the next needing a star", texts)
	await shot("a-levels")

	check(G.play_level("dock1", 1), "Docking Bay 1 starts")
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	var lv = G.level
	check(lv != null and svc.get("day_s") == lv.secs and G.s.has("level_snap"), "a level-long service, with the restaurant's own day put aside", [svc.get("day_s"), lv.secs if lv != null else null])
	check(G.active_recipes().map(func(rc): return rc.id) == ["margherita", "pepperoni", "swamp_royale"], "on the level's menu", G.active_recipes().map(func(rc): return rc.id))
	var stocked := true
	for rc in G.active_recipes():
		if not G.can_make(rc): stocked = false
	check(stocked, "the station's kitchen is stocked for every pizza on it")
	for i in 30: svc.step(0.1)
	check(svc.tickets.size() >= 1 and svc.tickets.all(func(tk): return tk.p.get("ship", false)), "an order comes in over the comms", svc.tickets.size())
	check(svc.waiters.size() == svc.tickets.size() and svc.queue.is_empty(), "nobody queues at a counter: each ship's courier waits for its pizza")

	# a pizza made and sent out scores
	var tk: Dictionary = svc.tickets[0]
	tk.owner = "me"
	tk.state = "make"
	tk.made = svc.staff_make({"skill": 4}, tk.rec)
	svc.to_pass(tk, svc.staff_result(tk))
	svc.step(0.1)
	await frames(2)
	check(lv.n_served == 1 and lv.score > 0, "on the pass, it goes up to its ship and scores", [lv.n_served, lv.score])
	check(svc.top_lbl.cash.text == "%d points" % lv.score and svc.top_lbl.time.text.begins_with("Docking Bay 1"), "the level's clock and score are on the top bar",
		[svc.top_lbl.time.text, svc.top_lbl.cash.text])

	# the gravity fails with a raw pizza on the bench: pulled in time, it all comes down where it was
	var nxt = null
	for k in svc.tickets:
		if k.state == "new": nxt = k
	if nxt == null:
		for i in 200:
			svc.step(0.1)
			for k in svc.tickets:
				if k.state == "new": nxt = k
			if nxt != null: break
	svc.claim(nxt)
	var pz = svc.bench
	check(pz != null, "a pizza started on the bench")
	if pz == null: return
	for a in 36:                                      # pressed out into a base
		for rr in [12.0, 26.0, 38.0]: pz.base.press(Vector2.from_angle(a * TAU / 36.0) * rr)
	var why := []
	for at in [Vector2(10, 0), Vector2(-10, 0), Vector2(0, 12), Vector2(0, -12)]: why.append(pz.add_top("basil", at, false))
	var n0: int = pz.tops.size()
	check(n0 >= 2, "basil laid on the bare base", [n0, why, pz.rec.id])
	lv.gravity.fail()
	for i in 40:                                      # (it runs down in about a second)
		svc.step(0.1)
		if lv.gravity.weightless(): break
	svc.step(0.3)
	await frames(2)
	check(lv.gravity.weightless() and svc.floating.has(pz), "the gravity fails: the pizza on the bench floats", lv.gravity.state)
	check(svc.top_lbl.lever.visible, "and the top bar says to pull the lever", svc.top_lbl.lever.text)
	var g0: float = pz.grams.get("basil", 0.0)
	svc.tool = "basil"
	svc.apply_tool(Vector2(0, 0), null)
	check(pz.grams.get("basil", 0.0) == g0, "weightless, nothing more stays on it")
	svc.tool = ""
	var w3d = svc.fp.world if svc.fp != null else null
	check(w3d != null and w3d.lever != null and w3d.lever_down() , "the lever on the wall has dropped", w3d != null and w3d.lever != null)
	await shot("b-weightless")
	# look round at the lever on the wall: the handle down at OFF, the beacon flashing
	var cam: Camera3D = w3d.get_viewport().get_camera_3d()
	var d: Vector3 = w3d.lever.global_position - cam.global_position
	w3d.t_yaw = rad_to_deg(atan2(-d.x, -d.z)) - w3d.gyro.x
	w3d.t_pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	for i in 120:
		if w3d.lever_handle.rotation_degrees.x > 150.0 and i > 30: break
		await frames(1)
	check(w3d.lever_handle.rotation_degrees.x > 120.0, "its handle has swung down to OFF", w3d.lever_handle.rotation_degrees.x)
	await shot("b2-lever")
	w3d._tap({"kind": "lever"})
	check(lv.gravity.state == "soft" and lv.gravity.pulled == 1, "pulling it brings gravity back gently", lv.gravity.state)
	for i in 60:
		if w3d.lever_handle.rotation_degrees.x < 5.0: break
		await frames(1)
	check(w3d.lever_handle.rotation_degrees.x < 10.0, "and the handle is back up at ON", w3d.lever_handle.rotation_degrees.x)
	w3d.face("bench")
	for i in 120: svc.step(0.1)
	check(svc.floating.is_empty() and svc.bench == pz and pz.tops.size() == n0, "pulled within a second or two, everything came down where it was", [pz.tops.size(), n0])

	# left to the backup: the fire starves weightless, the loose basil drifts off in the draft, and it slams back
	lv.gravity.fail()
	var low := 9.9
	for i in 150:
		svc.step(0.1)
		low = minf(low, svc.oven.gfire)
	check(low < 0.4, "weightless, the oven's flames starve", low)
	check(lv.gravity.slams == 1, "nobody pulled the lever: the backup slammed it on", lv.gravity.slams)
	for i in 100: svc.step(0.1)
	check(svc.bench == pz and pz.tops.size() < n0, "the basil blew off the base in the draft; the base stayed on the bench", [pz.tops.size(), n0])
	check(svc.r.notes.any(func(n): return n.contains("blew off")), "and the shift's notes say so", svc.r.notes)
	check(not svc.r.notes.any(func(n): return n.contains("No room on the rail")), "the station's rail had room for the whole menu", svc.r.notes)

	# the clock runs out
	lv.t = lv.secs - 0.5
	svc.t = svc.day_s - 0.5
	for i in 10:
		if is_instance_valid(svc) and not svc.done: svc.step(0.1)
	await frames(5)
	check(G.level == null, "the shift ends on its clock")
	var said: Array = m.modal_center.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(said.any(func(t): return t.contains("Docking Bay 1:")), "the results card", said)
	check(not m.get_node("/root/Tutor").panel.visible, "no tip from the shift left over it")
	await shot("c-results")
	check(Sr.best("dock1") == lv.stars and G.s.cash == cash and G.s.day == day and S.have("mozz") == mozz and not G.s.has("level_snap"),
		"its stars are kept; the restaurant's money, day and stock are as they were", [Sr.best("dock1"), G.s.cash - cash, G.s.day, S.have("mozz") - mozz])
	m.close_modal()
	await frames(3)

	# closing the game in the middle of a level loses only the level
	G.play_level("dock1", 1)
	await frames(3)
	G.s.cash += 999.0
	G.save_game()
	G.level = null
	G.load_game()
	check(G.s.cash == cash and not G.s.has("level_snap"), "a game closed mid-level opens on the restaurant's day", G.s.cash - cash)
	m.show_hub("home")
	await frames(3)
