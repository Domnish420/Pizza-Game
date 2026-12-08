extends "res://tests/bot.gd"
## A pizza sticking to the peel. Once the sauce is on, it soaks into the raw base underneath; a pizza launched straight
## away slides off the peel, one left sitting (on the bench or the shelf by the oven) goes wet underneath and sticks.
## The flour under it buys time (a bare base sticks in about a minute, a well-floured one after three or four), and
## flour thrown under the lifted edge saves one that has started. Launched stuck, you jerk the peel back: the base
## drags out long toward you and narrows across, the toppings slide back, and stuck fast it tears. The review says so.
## Not on a training day, and not when somebody else launches it.

var svc
var P

## a fresh sauced pizza for the same ticket, its base round at the size it should be, with `flour` under it
func sauced(flour: float) -> Variant:
	var pz = P.new(svc.tickets[-1], {"q": 70, "cost": 0.5, "g": 2.0, "c": 0.3})
	for j in pz.base.NS:
		pz.base.r[j] = pz.base.R
		pz.base.rim[j] = pz.base.crust
	pz.base.flour = flour
	pz.drop_sauce(pz.rec.sauce, 80.0, Vector2.ZERO)
	return pz

## how long (real seconds of sauce on it) before it starts to stick
func lasts(pz) -> float:
	for i in 4000:
		if pz.stick() > 0.0: break
		pz.soak(0.1)
	return pz.wet

## the radius of the base toward angle a (on the bench, where 90° is toward you)
func r_at(b, a: float) -> float:
	var best := 0
	for i in b.NS:
		if absf(angle_difference(b._ang(i), a)) < absf(angle_difference(b._ang(best), a)): best = i
	return float(b.r[best])

func run() -> void:
	P = load("res://scripts/pizza.gd")
	G.new_game()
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
	svc.claim(svc.tickets[-1])

	# ---------- the sauce soaking in ----------
	var bare = P.new(svc.tickets[-1], {"q": 70, "cost": 0.5, "g": 2.0, "c": 0.3})
	bare.soak(600.0)
	check(bare.wet == 0.0 and bare.stick() == 0.0, "a base with no sauce on it does not soak", bare.wet)
	var fresh = sauced(0.6)
	check(fresh.stick() == 0.0, "sauced and launched straight away, it slides off the peel", fresh.stick())
	var t_none: float = lasts(sauced(0.0))
	var t_ball: float = lasts(sauced(0.6))
	var t_dust: float = lasts(sauced(1.2))
	check(t_none > 50.0 and t_none < 80.0, "with no flour under it, it starts to stick after about a minute", snappedf(t_none, 1))
	check(t_ball > t_none * 1.8 and t_dust > t_ball * 1.2 and t_dust < 300.0, "the flour under it buys time: a dusted base slides for three or four minutes", [snappedf(t_ball, 1), snappedf(t_dust, 1)])
	var soaked = sauced(0.6)
	soaked.wet = t_ball + 240.0
	check(soaked.stick() == 1.0, "left sitting long enough, it is stuck fast", soaked.stick())
	soaked.stage = "oven"
	var w0: float = soaked.wet
	soaked.soak(30.0)
	check(soaked.wet == w0, "in the oven it bakes, it does not soak", soaked.wet - w0)

	# ---------- launched stuck ----------
	var slid = sauced(0.6)
	slid.tops.append({"t": "basil", "x": 0.0, "y": 0.0, "a": 0.0, "after": false})
	slid.wet = 200.0
	var kk: float = slid.stick()
	check(kk > 0.3 and kk < 0.7, "a pizza left a few minutes sticks (not fast)", snappedf(kk, 0.01))
	var along0: float = r_at(slid.base, PI * 0.5)
	var across0: float = r_at(slid.base, 0.0)
	svc._launch(slid)
	var along: float = r_at(slid.base, PI * 0.5)
	var across: float = r_at(slid.base, 0.0)
	check(along > along0 * 1.08 and across < across0 * 0.97, "jerked off the peel it drags out long toward you and narrows across", [snappedf(along / along0, 0.01), snappedf(across / across0, 0.01)])
	check(slid.tops[0].y > 3.0, "the toppings slide back toward you", snappedf(slid.tops[0].y, 0.1))
	check(slid.base.tears.is_empty(), "stuck only a little, it does not tear", slid.base.tears.size())
	check(String(m.toast_label.text).contains("stuck to the peel"), "you are told it stuck", m.toast_label.text)
	check(slid.assess(svc.c).notes.has("Stuck to the peel going in: dragged out of shape"), "the review says so", slid.assess(svc.c).notes)
	var fast = sauced(0.6)
	fast.wet = 600.0
	svc._launch(fast)
	check(fast.base.tears.size() == 1 and String(m.toast_label.text).contains("tore"), "stuck fast, it tears where it held", [fast.base.tears.size(), m.toast_label.text])
	var clean = sauced(0.6)
	var r_clean: Array = clean.base.r.duplicate()
	svc._launch(clean)
	check(clean.base.r == r_clean and clean.stuck == 0.0, "launched fresh, it goes in as it was", clean.stuck)

	# ---------- in service: it sits, you are told, flour under the edge saves it ----------
	var pz = svc.bench
	for j in pz.base.NS:
		pz.base.r[j] = pz.base.R
		pz.base.rim[j] = pz.base.crust
	svc._marco_tops(pz)
	svc.set_view("bench")
	m.toast_label.text = ""
	var secs := 0.0
	while pz.stick() <= 0.0 and secs < 120.0:
		svc.step(0.25)
		secs += 0.25
	check(pz.stick() > 0.0 and pz.wet > 60.0, "left on the bench with its sauce on, it starts to stick", [snappedf(pz.wet, 1), snappedf(secs, 0.1)])
	check(String(m.toast_label.text).contains("stick to the peel") and String(m.toast_label.text).contains("flour under it"), "you are told, with how to save it", m.toast_label.text)
	svc._build_side()
	await frames(2)
	check(svc.flour_btn.visible, "the flour is to hand for it", svc.flour_btn.visible)
	svc.dust()
	check(pz.stick() == 0.0 and String(m.toast_label.text).contains("slides on the peel again"), "flour thrown under the edge: it slides again", [pz.stick(), m.toast_label.text])

	# it waits on the shelf by the oven, the sauce still soaking, then goes in stuck
	svc.next()
	check(svc.oven.shelf.has(pz), "it goes on the shelf by the oven", pz.stage)
	var w1: float = pz.wet
	for i in 40: svc.step(0.25)
	check(pz.wet > w1, "on the shelf the sauce keeps soaking in", snappedf(pz.wet - w1, 1))
	pz.wet = 250.0 + 150.0 * minf(pz.base.flour, 1.0)
	svc.oven.shelf.erase(pz)
	svc.oven_load(pz, svc.oven.free_slot())
	check(pz.stuck >= 0.3, "launched after sitting, it went in stuck", snappedf(pz.stuck, 0.01))
	svc.set_view("oven")
	await wait(1.0)
	await shot("stuck_in_oven")

	# ---------- not on a training day, and not when somebody else launches it ----------
	var tr = sauced(0.0)
	svc.bench = tr
	svc.training = true
	for i in 40: svc.step(0.25)
	check(tr.wet == 0.0, "on a training day Marco talks you through it: it does not soak while he does", tr.wet)
	svc.training = false
	svc.helps.append("oven")
	for i in 40: svc.step(0.25)
	check(tr.wet == 0.0, "when Marco launches it for you, it goes straight in and never sits", tr.wet)
	svc.helps.erase("oven")
	svc.bench = null
