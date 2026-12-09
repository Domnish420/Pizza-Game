extends "res://tests/bot.gd"
## What lies on the oven floor. Flour falls off every pizza as it is slid in, round where it lands (more on the side the
## peel came out); on a hot deck it chars black in about half a minute, slower on a cooler deck oven, not at all on a
## cold one; every log thrown on puffs a little ash out round the fire. The next pizza laid over it picks it up on its
## bottom: a few specks nobody minds, but a spot used again and again without brushing goes black and bitter, and the
## review says so. A swipe over the bare deck with the oven brush sweeps it off (not from under a pizza); without a
## brush you are told. An oven tender (or Marco) keeps the floor brushed for you. Drawn on the deck in 3D, the brush
## in your hand as you sweep.

var svc
var Ov
var P

## a pizza for the ticket on the bench, its base round, with `flour` under it
func pizza(flour: float = 0.6) -> Variant:
	var pz = P.new(svc.tickets[-1], {"q": 70, "cost": 0.5, "g": 2.0, "c": 0.3})
	for j in pz.base.NS:
		pz.base.r[j] = pz.base.R
		pz.base.rim[j] = pz.base.crust
	pz.base.flour = flour
	return pz

func oven(tier: int, lit: float = 120.0):
	var ov = Ov.new(D.UPG.oven.tiers[tier])
	ov.tempo = 1.0
	ov.start_day(lit)
	return ov

## a pizza slid in at p, baked, and taken out again (it leaves its flour behind); returns it
func bake_at(ov, p: Vector2, secs: float = 10.0) -> Variant:
	var pz = pizza()
	var o = ov.load_pizza(pz, 0, false, p)
	for i in int(secs / 0.1): ov.step(0.1, 1.0)
	ov.items.erase(o)
	return pz

## the flour and black on the floor within `rad` of p (g)
func near(ov, p: Vector2, rad: float) -> float:
	var g := 0.0
	for i in ov.dust.size():
		if ov.cell_at(i).distance_to(p) < rad: g += ov.dust[i] + ov.soot[i]
	return g

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	P = load("res://scripts/pizza.gd")
	G.new_game()
	G.s.upg.oven = 3
	S.add("wood", 40, 2, 0.9)
	await open_game()
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	oven_on()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	svc = m.screen()
	svc.speed = 0
	svc.training_order("margherita")

	# ---------- flour falls round it ----------
	var ov = oven(3)
	var spot: Vector2 = ov.pos[3]
	var r: float = ov.prad
	var pz = pizza(0.6)
	var o = ov.load_pizza(pz, 0, false, spot)
	var spilt: float = ov.debris()
	check(absf(spilt - (Ov.SPILL + Ov.SPILL_F * 0.6)) < 0.05, "a launch leaves a couple of grams of flour on the deck", snappedf(spilt, 0.01))
	var mid := 0.0
	var ring := 0.0
	var near := 0.0
	var far := 0.0
	for i in ov.dust.size():
		var c: Vector2 = ov.cell_at(i)
		var d: float = c.distance_to(spot)
		if d < r * 0.6: mid += ov.dust[i]
		elif d < r * 1.5:
			ring += ov.dust[i]
			if c.y > spot.y + r * 0.5: near += ov.dust[i]
			elif c.y < spot.y - r * 0.5: far += ov.dust[i]
	check(ring > spilt * 0.8 and mid < spilt * 0.05, "round its rim, not under it", [snappedf(ring, 0.01), snappedf(mid, 0.01)])
	check(near > far * 1.3, "more on the side the peel came out (toward the mouth)", [snappedf(near, 0.01), snappedf(far, 0.01)])
	check(pz.deck_black == 0.0, "on a clean deck it picks nothing up", pz.deck_black)

	# ---------- it chars ----------
	ov.items.erase(o)
	for i in 40: ov.step(0.1, 1.0)
	var black: float = ov.debris(true)
	check(black > spilt * 0.5, "on a hot wood-oven deck it is mostly black in half a minute (4 oven seconds)", [snappedf(black, 0.01), roundi(ov.deck_at(spot))])
	for i in 100: ov.step(0.1, 1.0)
	check(ov.debris(true) > spilt * 0.95, "and all black soon after", snappedf(ov.debris(true), 0.01))
	var dk = oven(0)
	dk.load_pizza(pizza(0.6), 0, false)
	dk.items.clear()
	for i in 40: dk.step(0.1, 1.0)
	var dk_frac: float = dk.debris(true) / dk.debris()
	check(dk_frac > 0.05 and dk_frac < black / spilt * 0.8, "a cooler deck oven chars it slower", [snappedf(dk_frac, 0.01), roundi(dk.deck_t)])
	var cold = oven(0, -1.0)
	cold.on = false
	cold.load_pizza(pizza(0.6), 0, false)
	cold.items.clear()
	for i in 40: cold.step(0.1, 1.0)
	check(cold.debris(true) == 0.0, "a cold deck does not char it", cold.debris(true))

	# ---------- the next pizza picks it up ----------
	var p2 = bake_at(ov, spot)
	check(p2.deck_black > 0.0 and p2.deck_black < P.BLACK_OK, "the next pizza on that spot picks up a few specks (nobody minds)", snappedf(p2.deck_black, 0.01))
	var p3 = bake_at(ov, spot)
	var p4 = bake_at(ov, spot)
	var p5 = bake_at(ov, spot)
	check(p5.deck_black > p2.deck_black * 1.8 and p5.deck_black > P.BLACK_OK, "the same spot used again and again unbrushed, more each time", [snappedf(p2.deck_black, 0.01), snappedf(p3.deck_black, 0.01), snappedf(p4.deck_black, 0.01), snappedf(p5.deck_black, 0.01)])
	var a5: Dictionary = p5.assess(svc.c)
	var black5: float = p5.deck_black
	p5.deck_black = 0.0
	var a0: Dictionary = p5.assess(svc.c)
	check(a5.notes.any(func(n): return String(n).begins_with("Black specks of burnt flour")) and a5.taste < a0.taste - 2.0,
		"black and bitter on the bottom: the review says so", [snappedf(a5.taste - a0.taste, 0.1), a5.notes])
	var p6 = pizza()
	var o6 = ov.load_pizza(p6, 0, false, ov.pos[2])
	ov.items.erase(o6)
	check(p6.deck_black < black5 * 0.3, "a clean part of the floor gives a clean bottom", snappedf(p6.deck_black, 0.01))

	# ---------- ash from the logs ----------
	var lg = oven(3)
	lg.add_log(2.0)
	var by_fire: float = lg.black_under(lg.fire_pos + Vector2(60, 0), 30.0)
	var by_mouth: float = lg.black_under(Vector2(200, 220), 30.0)
	check(absf(lg.debris(true) - Ov.ASH_PUFF) < 0.01 and by_fire > by_mouth * 4.0, "a log thrown on puffs a little ash over the floor round the fire", [snappedf(by_fire, 0.001), snappedf(by_mouth, 0.001)])

	# ---------- the brush ----------
	var oh = ov.load_pizza(pizza(), 0, false, spot)
	for i in 40: ov.step(0.1, 1.0)
	var under: float = ov.black_under(spot, r * 0.5)
	var before: float = near(ov, spot, r * 1.8)
	for y in range(-80, 90, 20): ov.brush(spot + Vector2(-90, y), spot + Vector2(90, y))
	check(near(ov, spot, r * 1.8) < before * 0.3 and under > 0.0 and absf(ov.black_under(spot, r * 0.5) - under) < 0.001,
		"swept round a pizza on the deck: the floor round it is clean, not under it", [snappedf(before, 0.01), snappedf(near(ov, spot, r * 1.8), 0.01), snappedf(under, 0.001)])
	ov.items.erase(oh)
	for y in range(-80, 90, 20): ov.brush(spot + Vector2(-90, y), spot + Vector2(90, y))
	check(near(ov, spot, r * 1.8) < before * 0.05, "the spot swept once it is clear", snappedf(near(ov, spot, r * 1.8), 0.01))
	var p7 = bake_at(ov, spot)
	check(p7.deck_black < P.BLACK_OK * 0.5, "the next pizza there comes out clean", snappedf(p7.deck_black, 0.01))

	# ---------- in service ----------
	var sov = svc.oven
	var w = svc.fp.world
	var ovv = w.ctrls.oven
	svc.set_view("oven")
	await wait(1.0)
	for i in 3:
		sov.load_pizza(pizza(1.2), 0, false, sov.pos[3])
		sov.items.clear()
	sov.add_log(2.0)
	for i in 3000:
		sov.step(0.1, 1.0)
		if sov.debris(true) > sov.debris() * 0.8: break
	svc.step(0.01)
	await wait(1.2)
	await shot("deck_black")
	check(sov.debris(true) > 2.0, "three launches and a log, unbrushed: the floor is speckled black", snappedf(sov.debris(true), 0.01))
	check(ovv.dirt_tex != null, "drawn on the deck", ovv.dirt_tex != null)
	# no brush: you are told
	var nb: int = E.count("oven_brush")
	E.use("oven_brush", nb)
	m.toast_label.text = ""
	var swipe_at: Vector2 = sov.pos[3] + Vector2(-60, 0)
	ovv._down(swipe_at)
	ovv._move(swipe_at + Vector2(40, 0))
	ovv._up(swipe_at + Vector2(40, 0))
	check(String(m.toast_label.text).contains("oven brush"), "without an oven brush you are told", m.toast_label.text)
	E.add("oven_brush", maxi(nb, 1))
	# a pizza laid on the black: you are told to brush (once)
	var pb = pizza()
	sov.shelf.append(pb)
	pb.stage = "shelf"
	svc.oven_load(pb, 0, sov.pos[3])
	check(pb.deck_black > P.BLACK_OK and String(m.toast_label.text).contains("Brush the deck"), "a pizza laid on the black: you are told to brush the deck", [snappedf(pb.deck_black, 0.01), m.toast_label.text])
	sov.items.clear()
	# swiping over the bare deck sweeps it, the brush in your hand in 3D
	var b0: float = sov.debris()
	var c0: Vector2 = sov.pos[3]
	ovv._down(c0 + Vector2(-90, -80))
	check(ovv.drag != null and ovv.drag.mode == "brush", "a touch on the bare deck takes up the brush", ovv.drag.mode if ovv.drag != null else null)
	for y in range(-80, 90, 10):
		ovv._move(c0 + Vector2(-90 if (y / 10) % 2 == 0 else 90, y))
		ovv._move(c0 + Vector2(90 if (y / 10) % 2 == 0 else -90, y))
		if y == 0:
			await frames(3)
			check(w.brush3d.visible and w.brush3d.global_position.distance_to(w._deck3d(ovv.drag.pos)) < 0.02, "the brush on the deck where you sweep", w.brush3d.global_position)
			await shot("deck_sweep")
	ovv._up(c0)
	await frames(3)
	check(sov.debris() < b0 * 0.3 and svc.swept > b0 * 0.5, "swept side to side over it: the floor is clean", [snappedf(b0, 0.01), snappedf(sov.debris(), 0.01), snappedf(svc.swept, 0.01)])
	check(not w.brush3d.visible, "let go, the brush is put down", w.brush3d.visible)
	await wait(0.6)
	await shot("deck_swept")
	# an oven tender keeps it brushed
	for i in 3:
		sov.load_pizza(pizza(1.2), 0, false, sov.pos[1])
		sov.items.clear()
	svc.helps.append("oven")
	svc.step(0.01)
	svc.helps.erase("oven")
	check(sov.debris() == 0.0, "with Marco on the oven the floor is kept brushed", snappedf(sov.debris(), 0.01))
	# your pizzas are judged on what they picked up, not on owning the brush
	var a: Dictionary = pizza().assess(svc.c)
	E.adjust(a, svc.tickets[-1].rec, false)
	check(not a.notes.has("Burnt flour and ash on the bottom"), "your own pizzas: only what they picked up counts", a.notes)
	E.use("oven_brush", E.count("oven_brush"))
	var sa: Dictionary = pizza().assess(svc.c)
	E.adjust(sa, svc.tickets[-1].rec, true)
	check(sa.notes.has("Burnt flour and ash on the bottom"), "the crew's, with no brush in the kitchen: black bottoms", sa.notes)
	E.add("oven_brush", 1)
	check(E.need("oven_brush") == 1 and int(E.starter("van").get("oven_brush", 0)) == 1, "every oven needs a brush (the van starts with one)", E.need("oven_brush"))
