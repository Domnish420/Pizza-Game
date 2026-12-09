extends "res://tests/bot.gd"
## The artificial gravity in Delphinos Intergalactic (scripts/gravity.gd). Weightless, nothing is pushed off its
## surface: the fans' draft carries loose things, light flat things soon and a dough base slowly, and wet sauce holds
## what sits in it. Pull the lever and gravity comes back over three seconds, so things settle gently where they
## drifted; leave it and the backup slams it back at one and a half g and everything lands hard. A flame needs gravity
## to draw its air: weightless the oven's fire starves, and when gravity comes back its unburnt gas flares.

var Gr

func pizza(sauced: bool):
	var p = load("res://scripts/pizza.gd").new({"id": 1, "rec": D.REC.margherita, "gone": true, "state": "new"}, {"q": 80.0, "g": 3.0, "cost": 0.3})
	for j in p.base.NS:
		p.base.r[j] = p.base.R
		p.base.rim[j] = p.base.crust
	p.inside_n = -1
	if sauced:
		p.sauce = "tomato"
		for i in p.cells.size():
			if p.inside(p.cells[i]): p.sauce_amt[i] = 1.0
	for a in 4: p.tops.append({"t": "basil", "x": cos(a * 1.6) * 40.0, "y": sin(a * 1.6) * 40.0, "a": a * 0.8, "after": false})
	for a in 4: p.tops.append({"t": "pepperoni", "x": cos(a * 1.6 + 0.8) * 60.0, "y": sin(a * 1.6 + 0.8) * 60.0, "a": 0.0, "after": false})
	return p

## run the kitchen for `secs`, pulling the lever `pull_at` seconds into the failure (never, if negative)
func run_failure(gr, pull_at: float, secs: float) -> void:
	gr.fail()
	var tt := 0.0
	while tt < secs:
		if pull_at >= 0.0 and tt >= pull_at and gr.state in ["down", "off"]: gr.pull_lever()
		gr.step(1.0 / 60.0)
		tt += 1.0 / 60.0

func run() -> void:
	Gr = load("res://scripts/gravity.gd")
	G.new_game()

	# ---------- the physics ----------
	var leaf_a: float = Gr.piece_area(0.001, 0.0003)
	var pep_a: float = Gr.piece_area(0.005)
	var t_leaf: float = Gr.tau(0.001, leaf_a, 0.09)
	var t_pep: float = Gr.tau(0.005, pep_a, 0.09)
	var t_base: float = Gr.tau(0.27, PI * 0.15 * 0.15, 0.09)
	check(t_leaf > 1.0 and t_leaf < 8.0 and t_pep > 25.0 and t_base > 45.0 and t_base < 90.0,
		"in the fans' draft a basil leaf comes up to the air's speed in seconds, a slice of pepperoni in most of a minute, a dough base in about a minute", [snappedf(t_leaf, 0.1), snappedf(t_pep, 0.1), snappedf(t_base, 0.1)])
	var d_leaf: float = Gr.drift(10.0, 0.09, t_leaf)
	var d_base: float = Gr.drift(10.0, 0.09, t_base)
	check(d_leaf > 0.3 and d_base < 0.12, "ten seconds weightless, a loose leaf has drifted off the pizza and the base itself a few centimetres", [snappedf(d_leaf, 0.01), snappedf(d_base, 0.01)])
	check(Gr.held(pep_a, 0.09) and Gr.held(leaf_a, 0.09) and Gr.held(pep_a, 2.0),
		"a piece sat in wet sauce is held by its surface tension, far more than any draft in a kitchen pulls on it")
	var soft: float = Gr.land_speed(0.05, Gr.SOFT_UP)
	var hard: float = Gr.land_speed(0.05, Gr.SLAM_UP, Gr.SLAM_PEAK)
	check(soft > 0.25 and soft < 0.45 and hard > 1.0 and hard < 1.3, "from 5 cm up, the lever's three-second ramp lands it at a third of a metre a second, the backup's slam at over a metre", [snappedf(soft, 0.01), snappedf(hard, 0.01)])
	check(absf(Gr.land_speed(0.05, 0.0) - sqrt(2.0 * 9.81 * 0.05)) < 1e-4, "with no ramp at all, the ordinary fall: sqrt(2 g h)")

	# ---------- the generator and the lever ----------
	var gr = Gr.new(7)
	gr.mean_gap = 0.0
	check(gr.g == 1.0 and gr.state == "on" and not gr.pull_lever(), "with gravity on the lever does nothing")
	gr.fail()
	for i in 30: gr.step(1.0 / 60.0)
	check(gr.state == "down" and gr.g > 0.4 and gr.g < 0.6, "it runs down over a second", [gr.state, snappedf(gr.g, 0.01)])
	for i in 60: gr.step(1.0 / 60.0)
	check(gr.state == "off" and gr.g == 0.0 and gr.weightless(), "then the kitchen is weightless", gr.state)
	check(gr.pull_lever() and gr.state == "soft", "the lever brings it back")
	var gs := []
	var jumps := 0.0
	var last: float = gr.g
	for i in 200:
		gr.step(1.0 / 60.0)
		gs.append(snappedf(gr.g, 0.01))
		jumps = maxf(jumps, absf(gr.g - last))
		last = gr.g
	check(gr.state == "on" and gr.g == 1.0 and jumps < 0.04 and gs.max() <= 1.0, "gently, over three seconds, never past 1 g", [gs[30], gs[90], gs[150], snappedf(jumps, 0.001)])
	var gr2 = Gr.new(7)
	gr2.mean_gap = 0.0
	gr2.fail()
	var peak := 0.0
	var tt := 0.0
	var at := -1.0
	while tt < 14.0:
		gr2.step(1.0 / 60.0)
		tt += 1.0 / 60.0
		if gr2.state == "slam" and at < 0.0: at = tt
		peak = maxf(peak, gr2.g)
	check(at > 10.5 and at < 11.5 and peak > 1.4 and gr2.state == "on" and gr2.slams == 1, "left alone, ten seconds weightless and the backup slams it back, overshooting to one and a half g", [snappedf(at, 0.1), snappedf(peak, 0.01)])
	var gr3 = Gr.new(11)
	gr3.mean_gap = 60.0
	var fails := 0
	var was := "on"
	for i in 60 * 600:
		gr3.step(1.0 / 60.0)
		if gr3.state == "down" and was != "down": fails += 1
		was = gr3.state
		if gr3.state == "off" and gr3.t > 2.0: gr3.pull_lever()
	check(fails >= 5 and fails <= 16, "failing about once a minute on average, ten minutes see about ten failures", fails)

	# ---------- loose things ----------
	var gk = Gr.new(3)
	gk.mean_gap = 0.0
	var leaf: Dictionary = gk.add("leaf", 0.001, leaf_a)
	var held_leaf: Dictionary = gk.add("held", 0.001, leaf_a, Vector3.ZERO, true)
	var dough: Dictionary = gk.add("dough", 0.27, PI * 0.15 * 0.15)
	var near: Dictionary = gk.add("near edge", 0.27, PI * 0.15 * 0.15, Vector3.ZERO, false, 0.02, Gr.FLOOR_H)
	for i in 60: gk.step(1.0 / 60.0)
	check(leaf.p.length() < 1e-3, "with gravity on, the draft does not move a leaf on the bench (friction holds it)", leaf.p)
	run_failure(gk, -1.0, 9.0)
	check(leaf.up and leaf.p.length() > 0.2 and held_leaf.p.length() < 1e-6 and dough.p.length() < 0.1,
		"weightless, the loose leaf drifts off up toward the hood, the one in sauce stays, the dough base has barely moved", [snappedf(leaf.p.length(), 0.01), snappedf(dough.p.length(), 0.001)])
	check(near.off, "a base that was near the bench's edge has drifted past it", near.p)
	for i in 60 * 4: gk.step(1.0 / 60.0)
	check(gk.settled() and leaf.landed and near.hit > 3.5, "the backup slams gravity back: everything comes down, the one past the edge onto the floor, hard", [snappedf(near.hit, 0.01), snappedf(leaf.hit, 0.01)])

	# ---------- a pizza through it ----------
	for sauced in [true, false]:
		for pull in [1.5, -1.0]:
			var gp = Gr.new(5)
			gp.mean_gap = 0.0
			var pz = pizza(sauced)
			gp.add_pizza(pz, 0.3)
			run_failure(gp, pull, 16.0)
			var f: Dictionary = gp.pizza_fate(pz)
			var basils := 0
			for i in f.lost: basils += 1 if pz.tops[i].t == "basil" else 0
			var what := "sauced" if sauced else "dry"
			var lever := "the lever pulled at once" if pull >= 0.0 else "left to the backup"
			if sauced:
				check(f.lost.is_empty() and not f.floor, "%s, %s: every piece held in the sauce, the pizza back down on the bench" % [what, lever], f)
			elif pull >= 0.0:
				check(f.lost.size() <= 2 and not f.floor, "%s, %s: little lost, the leaves had barely lifted" % [what, lever], f)
			else:
				check(basils == 4 and not f.floor, "%s, %s: every basil leaf drifted off and came down on the bench" % [what, lever], f)
			if not sauced and pull < 0.0:
				check(f.hit > 0.5, "and the base landed hard", snappedf(f.hit, 0.01))

	# ---------- the fire ----------
	var gf = Gr.new(9)
	gf.mean_gap = 0.0
	gf.fail()
	for i in 60 * 9: gf.step(1.0 / 60.0)
	check(gf.fire() < 0.25 and gf.unburnt > 1.0, "weightless, the oven's fire starves to a blue ball of flame and its gas goes unburnt", [snappedf(gf.fire(), 0.01), snappedf(gf.unburnt, 0.01)])
	var top := 0.0
	var flare := 0.0
	for i in 60 * 8:
		gf.step(1.0 / 60.0)
		top = maxf(top, gf.fire())
		flare = maxf(flare, gf.flare)
	check(top > 1.8 and absf(gf.fire() - 1.0) < 0.1, "the air rushes back in with gravity and the gas flares, then the fire burns as it did", [snappedf(top, 0.01), snappedf(gf.fire(), 0.01)])
	var gq = Gr.new(9)
	gq.mean_gap = 0.0
	run_failure(gq, 1.2, 0.0)
	var flare_q := 0.0
	for i in 60 * 8:
		gq.step(1.0 / 60.0)
		if gq.state in ["down", "off"]: gq.pull_lever()
		flare_q = maxf(flare_q, gq.flare)
	check(flare_q < flare * 0.3, "lever pulled at once, there is little gas to flare", [snappedf(flare_q, 0.01), snappedf(flare, 0.01)])
