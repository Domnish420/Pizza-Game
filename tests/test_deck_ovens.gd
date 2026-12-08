extends "res://tests/bot.gd"
## The deck ovens are their real size (tools/models/fixtures.py builds them round DECKS in tools/models/common.py, and
## FPWorld.DECKS lays the deck map on them): the compact electric's deck is 680 x 385 mm and bakes two 30 cm pizzas side
## by side; the twin-deck's working deck is 680 x 705 (2 x 2); the gas deck's is 920 x 705 (3 x 2). Every slot lies on
## the deck, the deck map's mouth line is the oven's mouth, from the oven station you see every pizza through the low
## mouth, and the pizzas waiting sit on the landing in front of it. Each oven fits between the side counter and the
## freezer. Screenshots of each, full in service and shut between services.

## [venue, oven tier, model, deck width, deck depth, slots]
const OVENS := [[0, 0, "electric", 0.68, 0.385, 2], [1, 1, "electric2", 0.68, 0.705, 4], [2, 2, "gas", 0.92, 0.705, 6]]

func pizza(id: int):
	var p = load("res://scripts/pizza.gd").new({"id": id, "rec": D.REC.margherita, "gone": true, "state": "new"}, {"q": 80.0, "g": 3.0, "cost": 0.3})
	for j in p.base.NS:                 # (opened out, sauced, cheesed, with basil)
		p.base.r[j] = p.base.R
		p.base.rim[j] = p.base.crust
	p.inside_n = -1
	p.sauce = "tomato"
	p.cheese = "mozz"
	for i in p.cells.size():
		if p.inside(p.cells[i]):
			p.sauce_amt[i] = 1.0
			if i % 3 != 0: p.cheese_amt[i] = 1.0
	for a in 4: p.tops.append({"t": "basil", "x": cos(a * 1.6) * 40.0, "y": sin(a * 1.6) * 40.0, "a": a * 0.8, "after": false})
	p.bake.fill(0.55)
	p.floor = 0.5
	return p

## the deck ovens as the models build them (tools/models/common.py), to hold the game to them
func model_decks() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://tools/models/common.py")
	var re := RegEx.new()
	re.compile("\"(\\w+)\": dict\\(mx=([\\d.]+), zc=([\\d.]+), y=([\\d.]+), h=([\\d.]+), w=([\\d.]+), d=([\\d.]+)\\)")
	var out := {}
	for mt in re.search_all(src):
		out[mt.get_string(1)] = {"mx": float(mt.get_string(2)), "zc": float(mt.get_string(3)), "y": float(mt.get_string(4)),
			"h": float(mt.get_string(5)), "w": float(mt.get_string(6)), "d": float(mt.get_string(7))}
	return out

func run() -> void:
	var built := model_decks()
	check(built.size() == 3, "the models' deck ovens read from tools/models/common.py", built.keys())
	for spec in OVENS:
		await one(spec, built)

func one(spec: Array, built: Dictionary) -> void:
	var key: String = spec[2]
	note("--- ", key)
	if m != null:
		m.queue_free()
		await frames(3)
	G.new_game()
	G.s.venue = spec[0]
	G.s.upg.oven = spec[1]
	await open_game()
	m.show_hub("home")
	await frames(10)

	# between services: the oven shut, its own door over the mouth
	var k = m.screen()
	var fw = k.world
	check(fw.oven_key == key and not fw.dome_oven, "the oven is the %s deck" % key, fw.oven_key)
	var dk: Dictionary = fw.DECKS[key]
	var same := true
	for f in dk: same = same and absf(float(dk[f]) - float(built.get(key, {}).get(f, -1.0))) < 0.001
	check(same, "the game lays its deck where the model builds it", [dk, built.get(key)])
	check(fw.oven_door != null and fw.oven_door.visible and root.get_node("Art").model("fp.oven_door." + key) != null, "its own door shuts it", fw.oven_door)
	var side: float = 0.03 if key == "gas" else 0.05                 # (its walls; an electric's controls on the right, 180 mm)
	check(dk.zc - dk.w / 2.0 - side >= -0.275 and dk.zc + dk.w / 2.0 + side + (0.0 if key == "gas" else 0.18) <= 0.715,
		"it fits between the side counter and the freezer", [dk.zc - dk.w / 2.0, dk.zc + dk.w / 2.0])
	fw.goto("oven")
	await wait(1.2)
	await shot(key + "-shut")

	# in service: the deck, real size
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	oven_on()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	fw = svc.fp.world
	svc.parties.clear()
	svc.queue.clear()
	svc.door.clear()
	var ov = svc.oven
	check(ov.slots == spec[5] and ov.prad == ov.DECK_PRAD, "%d slots, every pizza its real size" % spec[5], [ov.slots, ov.prad])
	var pz_cm: float = ov.prad * fw.ov_sz * 200.0
	check(absf(pz_cm - 30.0) < 0.2, "a pizza in it is 30 cm across", snappedf(pz_cm, 0.1))
	var a: Rect2 = ov.area
	var wide: float = fw._deck3d(a.position).distance_to(fw._deck3d(a.position + Vector2(a.size.x, 0)))
	var deep: float = fw._deck3d(a.position).distance_to(fw._deck3d(a.position + Vector2(0, a.size.y)))
	check(absf(wide - spec[3]) < 0.005 and absf(deep - spec[4]) < 0.005, "the deck is %d x %d mm" % [spec[3] * 1000, spec[4] * 1000],
		[snappedf(wide, 0.001), snappedf(deep, 0.001)])
	var mouth: Vector3 = fw._deck3d(Vector2(200, ov.MOUTH))
	check(mouth.distance_to(Vector3(dk.mx, dk.y, dk.zc)) < 0.002 and absf(a.end.y - ov.MOUTH) < 0.5, "its front edge is the mouth", mouth)
	var on := true
	for i in ov.slots:
		var p: Vector2 = ov.pos[i]
		on = on and a.grow(0.5).encloses(Rect2(p - Vector2(ov.prad, ov.prad), Vector2(ov.prad, ov.prad) * 2.0))
		for j in i: on = on and p.distance_to(ov.pos[j]) >= ov.prad * 2.0 - 0.5
	check(on, "every pizza lies on the deck, none overlapping", ov.pos)
	var near: int = ov.free_slot_near(ov.pos[ov.slots - 1] + Vector2(5, -5))
	check(near == ov.slots - 1, "a pizza slid in goes to the spot nearest where you let it go", near)

	# from the oven station you see every pizza through the mouth: the line to the back of each passes under the top
	# of the mouth and over its bottom
	var cam: Vector3 = Vector3(0, fw.EYE, 0) + fw.station_lean.oven
	var seen := true
	var worst := 1.0
	for i in ov.slots:
		var back: Vector3 = fw._deck3d(ov.pos[i] + Vector2(0, -ov.prad))
		var xf: float = dk.mx - 0.02
		var t: float = (xf - cam.x) / (back.x - cam.x)
		var hy: float = lerpf(cam.y, back.y, t)
		seen = seen and hy < dk.y + dk.h and hy > dk.y
		worst = minf(worst, dk.y + dk.h - hy)
	check(seen and cam.y < fw.EYE, "from the oven station (bending to the mouth) you see the back of every pizza", [snappedf(cam.y, 0.01), snappedf(worst, 0.001)])

	# fill it, two waiting on the landing, and look
	for i in ov.slots: ov.load_pizza(pizza(900 + i), i, false)
	for i in 2:
		var w = pizza(950 + i)
		w.stage = "shelf"
		ov.shelf.append(w)
	var shelf: Vector3 = fw._deck3d(fw.shelf3d[0], fw.shelf_y)
	check(shelf.x < dk.mx - 0.1 and shelf.x > dk.mx - 0.3 and absf(fw.shelf_y - (dk.y - 0.022)) < 0.001, "the pizzas waiting sit on the landing", shelf)
	svc.set_view("oven")
	await wait(1.5)
	check(fw.oven_nodes.size() >= ov.slots, "every pizza in the oven in 3D", fw.oven_nodes.size())
	await shot(key + "-oven")
