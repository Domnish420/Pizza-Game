extends "res://tests/bot.gd"
## A slow bake dries a pizza out. Water leaves it the whole time it bakes, but it colours only as fast as the heat lets
## it, so the same colour got slowly in a cool oven costs it more of its water: a Neapolitan over about three minutes in
## the oven comes out with a hard, crackery crust and oily cheese (the review says so, and it tastes worse). In a hot
## oven it is done well inside that; a deck oven not up to heat, or a wood oven whose fire has died down, takes it past.
## Styles made to bake longer (New York, Roman, deep pan) have longer.

var Ov
var P

## a Margherita opened out, sauced and cheesed, raw
func pizza(id: int, base: String = "neapolitan"):
	var rec: Dictionary = D.REC.margherita.duplicate(true)
	rec.base = base
	var p = P.new({"id": id, "rec": rec, "gone": true, "state": "new"}, {"q": 80.0, "g": 3.0, "cost": 0.3})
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

## bake it in this oven until it is done (or `cap` minutes): the minutes it took
func bake(ov, pz) -> float:
	ov.load_pizza(pz, 0, false)
	var n := 0
	while pz.bake_avg() < 1.0 and n < 20000:
		ov.step(0.05, 1.0)
		n += 1
	ov.items.clear()
	return pz.oven_min

func run() -> void:
	Ov = load("res://scripts/oven.gd")
	P = load("res://scripts/pizza.gd")
	G.new_game()
	var c: Dictionary = G.calc()

	# the rule
	var pz = pizza(1)
	check(pz.oven_min == 0.0 and pz.dried() == 0.0, "raw, it has had no time in the oven", pz.oven_min)
	pz.oven_min = 3.0
	check(pz.dried() == 0.0, "three minutes: a Neapolitan is not dried", pz.dried())
	pz.oven_min = 4.8
	check(pz.dried() > 0.4 and pz.dried() < 0.6, "four and three-quarter minutes: half dried out", snappedf(pz.dried(), 0.01))
	pz.oven_min = 7.0
	check(pz.dried() == 1.0, "seven minutes: badly", pz.dried())
	var ny = pizza(2, "ny")
	ny.oven_min = 4.4
	var rm = pizza(3, "roman")
	rm.oven_min = 5.8
	check(ny.dried() == 0.0 and rm.dried() == 0.0, "a New York pizza takes four and a half minutes, a Roman thin six, without drying", [ny.dried(), rm.dried()])

	# the review
	var quick = pizza(4)
	quick.bake.fill(1.0)
	quick.floor = 1.0
	quick.oven_min = 1.5
	var slow = pizza(5)
	slow.bake.fill(1.0)
	slow.floor = 1.0
	slow.oven_min = 6.0
	var aq: Dictionary = quick.assess(c)
	var aslow: Dictionary = slow.assess(c)
	check(not aq.notes.any(func(t): return String(t).begins_with("Dried out")), "baked in a minute and a half, the same colour: no complaint", aq.notes)
	check(aslow.notes.has("Dried out: 6 minutes in a cool oven, the crust hard and the cheese oily"), "baked six minutes to the same colour: dried out, the review says", aslow.notes)
	check(aslow.taste < aq.taste - 10.0, "and it tastes worse for it", [snappedf(aq.taste, 0.1), snappedf(aslow.taste, 0.1)])

	# in a hot oven, and a cool one
	var hot = Ov.new(D.UPG.oven.tiers[0])
	hot.tempo = 1.0
	hot.start_day(120.0)
	var m_hot := bake(hot, pizza(6))
	check(m_hot > 2.0 and m_hot < 3.2, "the compact electric deck up to heat: done in under three minutes, not dried", snappedf(m_hot, 0.01))
	var cool = Ov.new(D.UPG.oven.tiers[0])
	cool.tempo = 1.0
	cool.start_day(12.0)
	var p_cool = pizza(7)
	var m_cool := bake(cool, p_cool)
	check(m_cool > 4.5 and p_cool.dried() > 0.4 and p_cool.assess(c).notes.any(func(t): return String(t).begins_with("Dried out")),
		"switched on only twelve minutes before: it takes %s minutes and comes out dried" % P._mins(m_cool), [snappedf(cool.deck_t, 1.0), snappedf(m_cool, 0.01), snappedf(p_cool.dried(), 0.01)])
	var wood = Ov.new(D.UPG.oven.tiers[3])
	wood.tempo = 1.0
	wood.start_day(120.0)
	var p_wood = pizza(8)
	var m_wood := bake(wood, p_wood)
	check(m_wood < 2.0 and p_wood.dried() == 0.0, "a hot wood oven: done in under two minutes", snappedf(m_wood, 0.01))
