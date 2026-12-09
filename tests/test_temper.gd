extends "res://tests/bot.gd"
## Tempering the dough. Cold-proved balls come out of the fridge onto the side a couple of hours before they are
## opened: a 250 g ball warms toward the kitchen's temperature (most of the way in about two hours, longer for a bigger
## ball, quicker in summer), then keeps proving and over-proves after five hours or so. Fridge-cold dough is tight and
## springs back (every stretch gains a third), over-proved dough is slack and tears; both bake worse. The crew keeps
## trays coming out; on your own you do it (the trays in 3D, the card, the Jobs page, the checklists), and what is
## left out goes back in the fridge at close or is binned overnight.

var Ck
var PB

## every label's and button's text under a node, one per line
func texts(n: Node) -> String:
	var s := ""
	if n is Label or n is Button: s += String(n.text) + "\n"
	for c in n.get_children(): s += texts(c)
	return s

func item(kind: String, id: String) -> Array:
	return Ck.items(kind).filter(func(it): return it.id == id)

func lot(n: int, d: int) -> Dictionary:
	return {"style": "neapolitan", "n": n, "q": 70, "d": d, "speed": 0, "g": 2.0, "c": 0.3}

## a base opened by the same hand: n two-finger stretches outward all round
func opened(temp: float, over: float, ripe: float = 0.0, n: int = 12) -> float:
	var b = PB.new(D.DOUGHS.neapolitan)
	b.temp = temp
	b.over = over
	b.ripe = ripe
	var r0: float = b.mean_r()
	for k in n:
		var a := k * TAU / 6.0
		b.stretch(Vector2.from_angle(a) * 40.0, Vector2.from_angle(a) * 52.0)
	return b.mean_r() - r0

func run() -> void:
	Ck = root.get_node("Checks")
	PB = load("res://scripts/pizza_base.gd")
	G.new_game()
	var day: int = G.s.day
	var room: float = S.kitchen_c()
	check(room >= 18.0 and room <= 29.0, "the kitchen is at a kitchen's temperature", room)

	# ---------- how a ball warms and proves ----------
	G.s.dough = [lot(20, day - 1)]
	var t0: float = day * 1440.0 + 9 * 60
	check(S.dough_temp(G.s.dough[0], t0) == S.FRIDGE_C, "in the fridge the dough is fridge-cold", S.dough_temp(G.s.dough[0], t0))
	var f0: float = S.store_used("fridge")
	check(S.temper("neapolitan", 6, t0) == 6 and S.dough_out() == 6 and S.dough_in_fridge() == 14, "six balls come out onto the side, fourteen stay in", [S.dough_out(), S.dough_in_fridge()])
	check(absf(f0 - S.store_used("fridge") - 6 * S.DOUGH_LITRES) < 0.01, "and they no longer take fridge room", snappedf(f0 - S.store_used("fridge"), 0.01))
	var out: Dictionary = G.s.dough.filter(func(l): return l.has("out"))[0]
	check(S.dough_status(out)[1].begins_with("On the side:") and S.dough_status(out)[0] == "proof", "the dough page and the stores say it is out on the side, warming", S.dough_status(out))
	var t90: float = S.dough_temp(out, t0 + 90.0)
	var want90: float = room - (room - S.FRIDGE_C) * exp(-90.0 / S.temper_tau("neapolitan"))
	check(absf(t90 - want90) < 0.05 and t90 > 12.0 and t90 < room, "an hour and a half out, a 260 g ball has come most of the way up (Newton's cooling)", [snappedf(t90, 0.1), room])
	var tm: float = S.temper_minutes("neapolitan")
	check(tm > 60.0 and tm < 160.0 and absf(S.dough_temp(out, t0 + tm) - S.WORKS_C) < 0.1, "it is ready to open (%d °C) after about %d minutes" % [S.WORKS_C, tm], snappedf(tm, 1))
	check(S.temper_tau("pan") > S.temper_tau("neapolitan") and S.temper_tau("roman") < S.temper_tau("neapolitan"), "a big deep-pan ball warms slower, a small Roman one quicker",
		[snappedf(S.temper_tau("roman"), 1), snappedf(S.temper_tau("neapolitan"), 1), snappedf(S.temper_tau("pan"), 1)])
	check(S.dough_over(out, t0 + 240.0) == 0.0, "four hours out it is still fine", S.dough_over(out, t0 + 240.0))
	var o9: float = S.dough_over(out, t0 + 540.0)
	check(o9 > 0.3, "nine hours out it is over-proving", snappedf(o9, 0.01))
	var hot := lot(1, 39)
	hot.out = 40 * 1440.0 + 600.0
	var cold := lot(1, 99)
	cold.out = 100 * 1440.0 + 600.0
	check(S.kitchen_c(40) > S.kitchen_c(100) and S.dough_over(hot, hot.out + 420.0) > S.dough_over(cold, cold.out + 420.0),
		"in a summer kitchen it over-proves sooner than in winter (the yeast twice as quick for every 10 °C)",
		[S.kitchen_c(40), S.kitchen_c(100), snappedf(S.dough_over(hot, hot.out + 420.0), 0.01), snappedf(S.dough_over(cold, cold.out + 420.0), 0.01)])

	# ---------- taking a ball ----------
	var warm: Dictionary = S.take_dough("neapolitan", t0 + 150.0)
	check(warm.t > S.WORKS_C and S.dough_out() == 5, "the ball taken comes off the tray on the side, tempered", [snappedf(warm.t, 0.1), S.dough_out()])
	check(warm.ripe == 0.0, "(made yesterday: young dough)", warm.ripe)
	G.s.dough = [lot(4, day - 1)]
	var raw: Dictionary = S.take_dough("neapolitan", t0)
	check(raw.t == S.FRIDGE_C and raw.q < warm.q - 6.0, "with none out, a fridge-cold ball: it bakes up dense and pale (worse)", [raw.q, warm.q])
	S.temper("neapolitan", 2, t0 - 600.0)
	var tired: Dictionary = S.take_dough("neapolitan", t0)
	check(tired.over > 0.5 and tired.q < warm.q - 6.0, "one left out ten hours is over-proved: flat and weak (worse)", [snappedf(tired.over, 0.01), tired.q])

	# ---------- how it handles ----------
	var g_cold: float = opened(S.FRIDGE_C, 0.0)
	var g_warm: float = opened(18.0, 0.0)
	var g_over: float = opened(18.0, 1.5)
	check(g_cold < g_warm * 0.45, "fridge-cold dough springs back: the same stretches open it a third as far", [snappedf(g_cold, 0.1), snappedf(g_warm, 0.1)])
	check(g_over > g_warm * 1.2, "over-proved dough is slack: it gives too easily", [snappedf(g_over, 0.1), snappedf(g_warm, 0.1)])
	var g_ripe: float = opened(18.0, 0.0, 1.0)
	check(g_ripe > g_warm * 1.08 and g_ripe < g_over, "a ball on its last day in the fridge gives a little more than a young one", [snappedf(g_ripe, 0.1), snappedf(g_warm, 0.1)])
	var bo = PB.new(D.DOUGHS.neapolitan)
	var th0: float = bo.through()
	bo.over = 1.5
	check(bo.through() > th0 and bo.feel().begins_with("over-proved"), "and weak: a fingertip goes through it sooner", [th0, bo.through()])
	var pz = load("res://scripts/pizza.gd").new({"id": 1, "rec": D.REC.margherita}, raw)
	check(pz.base.temp == S.FRIDGE_C and pz.base.feel().begins_with("fridge-cold"), "the pizza's base is the ball it was made from", pz.base.feel())

	# ---------- the checklists, the close and the night ----------
	G.s.dough = [lot(30, day - 1)]
	check(item("open", "temper").size() == 1 and not item("open", "temper")[0].done, "the opening checklist: take the dough out to temper", item("open", "temper"))
	var n: int = S.temper_for_service(day * 1440.0 + Dy.open_time() - 120.0)
	check(n >= 4 and n == S.dough_out() and item("open", "temper")[0].done, "the first three hours' dough comes out two hours before opening: ticked", n)
	check(item("close", "dough_back").size() == 1 and not item("close", "dough_back")[0].done, "at close, what is left on the side is on the closing checklist", item("close", "dough_back"))
	var q0: int = G.s.dough.filter(func(l): return l.has("out"))[0].q
	var db: Array = S.dough_back()
	check(db[0] == n and S.dough_out() == 0 and G.s.dough.all(func(l): return not l.has("out")) and item("close", "dough_back")[0].done,
		"put back in the fridge: ticked", db)
	check(G.s.dough.any(func(l): return l.q == q0 - 5), "(a little the worse for it)", q0)
	S.temper("neapolitan", 3, day * 1440.0 + 600.0)
	var lost: int = S.dough_night()
	check(lost == 3 and S.dough_out() == 0, "left out overnight, it is binned", lost)
	check(float(G.s.book.get("why", {}).get("left out of the fridge overnight", 0.0)) > 0.0, "(the waste log says why)", G.s.book.get("why", {}))
	# a kitchen porter puts it back at close
	S.temper("neapolitan", 3, day * 1440.0 + Dy.close_time() - 60.0)
	G.s.staff.append({"role": "porter", "name": "Sam", "skill": 1, "wage": 10})
	G.s.phase = "evening"
	var notes: Array = Dy.start_evening()
	check(S.dough_out() == 0 and "\n".join(notes).contains("went back in the fridge"), "a kitchen porter puts it back at close", notes)
	G.s.staff = G.s.staff.filter(func(x): return x.role != "porter")

	# ---------- service on your own: the 3D kitchen ----------
	G.s.phase = "morning"
	G.s.clock = 9 * 60
	G.s.dough = [lot(40, day - 1)]
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	k.open_phone("jobs")
	await frames(4)
	var page := texts(k)
	check(page.contains("Take the dough out to temper · 2 min") and page.contains("[ ] Take the dough out to temper"), "the Jobs page: the button and the checklist line", page.substr(page.find("Opening"), 300))
	k.close_phone()
	await frames(2)
	k.job("dough_trays", {})
	await frames(2)
	check(S.dough_out() > 0 and G.s.clock == 9 * 60 + 2, "tapping the dough trays in the morning takes them out (two minutes)", [S.dough_out(), G.s.clock])
	for l in G.s.dough:
		if l.has("out"): l.out = day * 1440.0 + Dy.open_time() - 150.0
	G.s.oven_lit = {"day": G.s.day, "at": G.s.clock - 120, "g": 2.0}
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	var fw = svc.fp.world
	fw._sync_jobs()
	var bm: MultiMesh = fw.job_nodes.dough_balls.multimesh
	check(bm.visible_instance_count == mini(S.dough_out(), bm.instance_count) and bm.visible_instance_count > 0, "the open box on the bench holds the balls out on the side", bm.visible_instance_count)
	var y0: float = (fw.job_nodes.dough_ball_xf[0] as Transform3D).basis.get_scale().y
	var y1: float = bm.get_instance_transform(0).basis.get_scale().y
	check(y1 < y0 * 0.9 and bm.get_instance_transform(0).basis.get_scale().x > y1, "tempered, the balls have relaxed: spread and settled lower than out of the fridge", [snappedf(y0, 0.001), snappedf(y1, 0.001)])
	var low0 := Camera3D.new()
	fw.add_child(low0)
	low0.global_position = Vector3(1.0, 1.45, 0.2)
	low0.look_at(fw.job_nodes.dough_tray.global_position + Vector3(0, 0.05, 0))
	low0.current = true
	await shot("dough_relaxed", 8)
	low0.queue_free()
	fw.cam.current = true
	svc.training_order("margherita")
	svc.claim(svc.tickets[-1])
	check(svc.bench != null and svc.bench.base.temp >= 14.0 and svc.cold_balls == 0, "the first ball is tempered", snappedf(svc.bench.base.temp, 0.1) if svc.bench != null else null)
	svc.bin()
	await frames(2)
	# none left out: a fridge-cold ball, and you are told
	for l in G.s.dough: l.erase("out")
	svc.dough_told = {}
	svc.training_order("margherita")
	svc.claim(svc.tickets[-1])
	check(svc.bench != null and absf(svc.bench.base.temp - S.fridge_dough_c()) < 0.01 and svc.cold_balls == 1 and String(m.toast_label.text).contains("fridge-cold"),
		"with none out, the ball is fridge-cold: you are told", m.toast_label.text)
	svc.bin()
	svc.set_view("bench")
	await frames(3)
	var pal := texts(svc.palette) + texts(svc.info)
	check(pal.contains("No dough out on the side") and pal.contains("Take a tray of dough out"), "the card says so and offers a tray out", pal)
	# the trays in the room: a tray out
	var trays = fw.job_nodes.get("dough_trays")
	var tap = null
	for c in (trays.find_children("*", "StaticBody3D", true, false) if trays != null else []):
		if c.has_meta("act"): tap = c.get_meta("act")
	check(tap != null, "the dough trays are there to tap", trays)
	if tap != null: fw._tap(tap)
	await frames(3)
	check(S.dough_out() >= 3 and String(m.toast_label.text).contains("onto the side to temper"), "tap them in service: a tray comes out", [S.dough_out(), m.toast_label.text])
	fw._sync_jobs()
	var low := Camera3D.new()
	fw.add_child(low)
	low.global_position = Vector3(1.0, 1.45, 0.2)
	low.look_at(fw.job_nodes.dough_tray.global_position + Vector3(0, 0.05, 0))
	low.current = true
	await shot("dough_out", 8)
	low.queue_free()
	fw.cam.current = true
	# a crew keeps it coming
	G.s.staff.append({"role": "pizzaiolo", "name": "Gio", "skill": 2, "wage": 12})
	for l in G.s.dough: l.erase("out")
	svc.temper_at = -INF
	svc.step(0.05)
	check(S.dough_out() > 0, "a pizzaiolo on your staff keeps trays coming out", S.dough_out())
	await shot("card")
