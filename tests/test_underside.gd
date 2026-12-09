extends "res://tests/bot.gd"
## The underside. A pizza's base bakes from the floor under it and its top from the dome and the flames: in a balanced
## oven they are done together. A floor far hotter than the dome (the fire raked over it, a deck left soaking up heat)
## chars the base before the top is done, and the review says it was burnt underneath and it tastes bitter; lifting the
## pizza off the floor on the peel (or doming it) lets the top catch up. A floor too cool for the dome (a fire lit late,
## the deck not yet soaked through) leaves it pale and soft underneath.

var Ov
var P

## a Margherita opened out, sauced and cheesed, raw
func pizza(id: int):
	var p = P.new({"id": id, "rec": D.REC.margherita, "gone": true, "state": "new"}, {"q": 80.0, "g": 3.0, "cost": 0.3})
	for j in p.base.NS:
		p.base.r[j] = p.base.R
		p.base.rim[j] = p.base.crust
	p.inside_n = -1
	p.sauce = "tomato"
	p.cheese = "mozz"
	for i in p.cells.size():
		if p.inside(p.cells[i]):
			p.sauce_amt[i] = 1.0
			if i % 3 != 0: p.cheese_amt[i] = 1.0
	return p

func wood():
	var ov = Ov.new(D.UPG.oven.tiers[3])
	ov.tempo = 1.0
	ov.start_day(120.0)
	return ov

## bake it until its top is done, turning it now and then; `floor_c` and `dome_c` held (°C) when not -1, lifted off
## the floor on the peel when `lift`
func bake(ov, pz, floor_c: float = -1.0, dome_c: float = -1.0, lift: bool = false) -> void:
	var o: Dictionary = ov.load_pizza(pz, 0, false)
	o.lifted = lift
	var n := 0
	while pz.bake_avg() < 1.0 and n < 20000:
		if floor_c > 0.0: ov.deck.fill(floor_c)
		if dome_c > 0.0: ov.dome = dome_c
		ov.step(0.05, 1.0)
		if n % 40 == 0: pz.turn += PI / 3.0
		n += 1
	ov.items.clear()

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	P = load("res://scripts/pizza.gd")
	G.new_game()
	var c: Dictionary = G.calc()

	# the rule
	var even = pizza(1)
	even.bake.fill(1.0)
	even.floor = 1.0
	var burnt = pizza(2)
	burnt.bake.fill(1.0)
	burnt.floor = 1.7
	var pale = pizza(3)
	pale.bake.fill(1.0)
	pale.floor = 0.5
	var ae: Dictionary = even.assess(c)
	var ab: Dictionary = burnt.assess(c)
	var ap: Dictionary = pale.assess(c)
	check(not ae.notes.any(func(t): return String(t).contains("underneath")), "top and bottom done together: nothing said about the underside", ae.notes)
	check(ab.notes.has("Burnt underneath: the floor was far hotter than the top") and ab.taste < ae.taste - 12.0, "the base charred: burnt underneath, and bitter", [ab.notes, snappedf(ab.taste, 0.1), snappedf(ae.taste, 0.1)])
	check(ap.notes.has("Pale and soft underneath: the floor was not hot enough") and ap.taste < ae.taste - 3.0, "the base pale: soft underneath, and worse", [ap.notes, snappedf(ap.taste, 0.1)])
	var dark = pizza(4)
	dark.bake.fill(1.0)
	dark.floor = 1.3
	check(dark.assess(c).notes.has("Dark underneath"), "a little over: dark underneath", dark.assess(c).notes)

	# a wood oven fired properly: the floor and the dome together
	var ov = wood()
	var p1 = pizza(10)
	bake(ov, p1)
	check(p1.floor > P.UNDER_PALE and p1.floor < P.UNDER_DARK, "in a wood oven fired properly the base is done with the top (%.2f)" % p1.floor, [snappedf(ov.dome, 1.0), snappedf(ov.deck_at(Vector2(200, 124)), 1.0), snappedf(p1.floor, 0.01)])

	# the floor far hotter than the dome
	ov = wood()
	var p2 = pizza(11)
	bake(ov, p2, 560.0, 400.0)
	check(p2.floor > P.UNDER_BURNT and p2.assess(c).notes.has("Burnt underneath: the floor was far hotter than the top"), "a 560 °C floor under a 400 °C dome: burnt underneath before the top is done", snappedf(p2.floor, 0.01))
	ov = wood()
	var p3 = pizza(12)
	bake(ov, p3, 560.0, 400.0, true)
	check(p3.floor < p2.floor - 0.5 and p3.floor < P.UNDER_BURNT, "lifted off that floor on the peel, the top catches up", [snappedf(p3.floor, 0.01), snappedf(p2.floor, 0.01)])

	# the floor too cool for the dome
	ov = wood()
	var p4 = pizza(13)
	bake(ov, p4, 260.0, 480.0)
	check(p4.floor < P.UNDER_PALE and p4.assess(c).notes.has("Pale and soft underneath: the floor was not hot enough"), "a 260 °C floor under a 480 °C dome: pale and soft underneath", snappedf(p4.floor, 0.01))

	# a deck oven up to heat bakes top and bottom together
	var el = Ov.new(D.UPG.oven.tiers[0])
	el.tempo = 1.0
	el.start_day(120.0)
	var p5 = pizza(14)
	bake(el, p5)
	check(p5.floor > P.UNDER_PALE and p5.floor < P.UNDER_DARK, "the electric deck up to heat: top and bottom together", snappedf(p5.floor, 0.01))
