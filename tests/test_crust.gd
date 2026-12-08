extends "res://tests/bot.gd"
## The crust, made learnable. On the bench a band round the dough's edge shows the crust as it is (green right, amber
## pressed thin, red pressed flat, blue too thick) and a dotted line inside the edge shows where the crust starts. A
## press near the edge flattens the crust only a little at a time. A finger run along the edge (round it, not across)
## works the dough back up into the crust, without pressing. Marco's coaching lines say what is still to get right.
## The first time you open a new dough style, Marco says what its base should be like.

var bench
var svc

func px(p: Vector2) -> Vector2:
	return (p + bench.C) * bench._k() + bench._off()

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = px(p)
	e.pressed = down
	bench._gui_input(e)

func drag(i: int, p0: Vector2, p1: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = px(p1)
	e.relative = px(p1) - px(p0)
	bench._gui_input(e)

func run() -> void:
	G.new_game()
	await open_game()
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	m.show_hub("home")
	await frames(10)
	oven_on()
	m.screen()._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	svc = m.screen()
	svc.speed = 0
	var w = svc.fp.world
	svc.training_order("margherita")
	svc.claim(svc.tickets[-1])
	svc.set_view("bench")
	await wait(1.0)
	bench = w.surfaces.bench.control
	bench.test_dt = 1.0 / 60.0
	var pz = svc.bench
	var b = pz.base
	check(T.panel.visible and T.text_l.text.begins_with("Neapolitan: 30 cm across, a 2.0 cm crust"), "the first Neapolitan you open: Marco says what its base should be like", T.text_l.text.substr(0, 60))

	# an opened base with its crust just right all round
	for j in b.NS:
		b.r[j] = b.R * 0.75
		b.rim[j] = b.crust
	check(b.crust_count("ok") == b.NS, "a crust the width the recipe wants is right all round (green)", b.crust_count("ok"))
	await frames(3)
	await shot("crust-right")

	# a press near the edge flattens the crust only a little
	var a0: float = 0.0
	var e0: Vector2 = Vector2.from_angle(a0 + b.rot) * (b.rad_at(a0 + b.rot) - b.crust * 0.6)
	var w0: float = b.rim_at(a0 + b.rot)
	b.press(e0, 16.0, 4.0)
	var w1: float = b.rim_at(a0 + b.rot)
	check(w1 < w0 and w1 > w0 * 0.5, "one press on the crust flattens it a little, not all at once", [snappedf(w0, 0.1), snappedf(w1, 0.1)])
	for k in 12: b.press(e0, 16.0, 4.0)
	check(b.crust_count("flat") + b.crust_count("thin") > 0, "keep pressing there and it goes amber, then red", [b.crust_count("thin"), b.crust_count("flat")])
	var line: String = T._crust_line()
	check(line.begins_with("Crust:") and (line.contains("red") or line.contains("amber")), "Marco's line says where the crust is wrong", line)
	await frames(3)
	await shot("crust-pressed")

	# a finger run round the edge there works the crust back up, without pressing
	var bad0: int = b.crust_count("flat") + b.crust_count("thin")
	var thk0: Array = b.thk.duplicate()
	var rr: float = b.rad_at(a0 + b.rot) - b.crust * 0.5
	var p := Vector2.from_angle(a0 + b.rot - 0.5) * rr
	touch(0, p, true)
	for k in 3:
		for st in 20:
			var p2 := Vector2.from_angle(a0 + b.rot - 0.5 + (st + 1) * 0.05 * (1 if k % 2 == 0 else -1) + (0.0 if k % 2 == 0 else 1.0)) * rr
			drag(0, p, p2)
			p = p2
			await process_frame
	touch(0, p, false)
	check(b.used.has("edge") and b.crust_count("flat") + b.crust_count("thin") < bad0, "a finger run along the edge works the dough back up into the crust", [bad0, b.crust_count("flat") + b.crust_count("thin")])
	check(b.thk == thk0, "and it is not pressing the base", b.thk == thk0)
	await shot("crust-mended")

	# Marco's check line
	for j in b.NS:
		b.r[j] = b.R
		b.rim[j] = b.crust
	check(T._check_line() == "That is right.", "a base the right size, round, even, the crust all round: Marco says it is right", T._check_line())
	for j in b.NS: b.rim[j] = 1.0
	check(T._check_line().contains("the crust"), "with the crust pressed flat he says to fix the crust", T._check_line())

	# a new style's tip, once
	T.panel.visible = false
	T.tip_t = 0.0
	svc.training_order("margherita")
	svc.claim(svc.tickets[-1])
	await frames(3)
	check(not T.panel.visible, "the same style again: no tip", T.panel.visible)
