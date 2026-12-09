extends "res://tests/bot.gd"
## Draining the fresh mozzarella. Fior di latte and buffalo are high-moisture cheeses: torn and put straight on a pizza
## they weep whey into it as it bakes. Torn and left in the fridge in their tub they drain (most of the free whey gone in
## five hours, all of it overnight); a low-moisture block never weeps. The tub records when it was torn and the pan it
## fills carries that. A pizza takes the whey of the cheese it gets: past a few grams the middle goes soupy (the review
## says so, it tastes worse), the underside bakes slower and in 3D the middle stays pale.

var P
var Ord

## a pizza for a fresh Margherita ticket, its base round at the size it should be
func margherita() -> Variant:
	var tk := {"id": 0, "rec": Ord.build(D.REC.margherita, []), "p": {"type": "dine"}, "state": "new", "owner": "me", "gone": false, "age": 0.0}
	var pz = P.new(tk, {"q": 70, "cost": 0.5, "g": 2.0, "c": 0.3})
	for j in pz.base.NS:
		pz.base.r[j] = pz.base.R
		pz.base.rim[j] = pz.base.crust
	return pz

func run() -> void:
	P = load("res://scripts/pizza.gd")
	Ord = load("res://scripts/orders.gd")
	G.new_game()

	# ---------- the cheese ----------
	check(S.weeps("mozz", 1) == 0.0 and S.weeps("mozz", 2) == 0.0, "grated blend and a low-moisture block do not weep", [S.weeps("mozz", 1), S.weeps("mozz", 2)])
	check(S.weeps("mozz", 3) == 1.0 and S.weeps("mozz", 4) == 1.0 and S.weeps("mozz", 5) > 1.0 and S.weeps("tomato", 3) == 0.0, "fior di latte weeps, buffalo more (and not the tomato)", [S.weeps("mozz", 3), S.weeps("mozz", 5)])
	var t0: float = S.abs_min()
	check(S.wet_left(t0, t0) == 1.0 and S.wet_left(t0, t0 + 180.0) > 0.25 and S.wet_left(t0, t0 + 180.0) < 0.35 and S.wet_left(t0, t0 + 14 * 60.0) < 0.01,
		"torn, it drains: a third of its whey left after three hours, none overnight", [snappedf(S.wet_left(t0, t0 + 180.0), 0.01), snappedf(S.wet_left(t0, t0 + 840.0), 0.001)])

	# ---------- torn this morning ----------
	G.s.stock["mozz"] = []
	S.add("mozz", 3000, 3, 0.01)
	G.s.prepped["mozz"] = []
	var res: Dictionary = Dy.do_prep("mozz", 2000.0)
	var tub: Dictionary = G.s.prepped.mozz[0]
	check(res.made > 0.0 and tub.has("at") and absf(float(tub.at) - t0) < 1.0, "torn, its tub records when", [res.made, tub.get("at")])
	check(res.notes.any(func(n): return String(n).contains("drains in its tub")), "and you are told to give it a few hours", res.notes)
	Dy.set_up_counter()
	var slot: int = S.rail_slot("mozz")
	var pan: Dictionary = S.rail()[slot] if slot >= 0 else {}
	check(slot >= 0 and pan.has("at") and S.wetness("mozz", pan) > 0.7, "the pan filled from it is as wet as the tub", [slot, snappedf(S.wetness("mozz", pan), 0.01)])
	var c: Dictionary = G.calc()
	var wet = margherita()
	var got: float = wet.use("mozz", 100.0)
	check(got > 99.0 and wet.whey > P.SOUPY * 2.0, "a pizza dressed with it straight away takes its whey", snappedf(wet.whey, 0.1))
	check(wet.floor_k() < 0.7, "and its underside will bake slower (the water boils off first)", snappedf(wet.floor_k(), 0.01))
	var a: Dictionary = wet.assess(c)
	check(a.notes.has("Soupy in the middle: the mozzarella was not drained"), "the review says the middle is soupy", a.notes)
	var w0: float = wet.whey
	wet.whey = 0.0
	var b: Dictionary = wet.assess(c)
	wet.whey = w0
	check(b.taste - a.taste > 5.0, "and it tastes worse for it", snappedf(b.taste - a.taste, 0.1))

	# ---------- the same tub later ----------
	G.s.clock += 300
	var later = margherita()
	later.use("mozz", 100.0)
	check(later.whey < P.SOUPY and not later.assess(c).notes.has("Soupy in the middle: the mozzarella was not drained"), "five hours on it has drained: no soupy middle", snappedf(later.whey, 0.1))
	S.live_min = t0 + 20.0
	var live = margherita()
	live.use("mozz", 100.0)
	S.live_min = -1.0
	check(live.whey > P.SOUPY * 2.0, "in service the clock the stock sees is the service's own", snappedf(live.whey, 0.1))
	G.s.day += 1
	var next_day = margherita()
	next_day.use("mozz", 100.0)
	check(next_day.whey < 0.1, "torn the day before: drained", snappedf(next_day.whey, 0.01))
	G.s.day -= 1
	G.s.clock -= 300

	# ---------- a low-moisture block, and buffalo ----------
	pan.q = maxf(pan.q, 600.0)   # (the rail pan holds three hours' trade; the pizzas above have taken 400 g of it)
	pan.g = 2.0
	var block = margherita()
	block.use("mozz", 100.0)
	check(block.whey == 0.0, "a low-moisture block, torn this minute: no whey", block.whey)
	pan.g = 5.0
	var buff = margherita()
	buff.use("mozz", 100.0)
	check(buff.whey > w0 * 1.3, "buffalo torn this minute: wetter still", [snappedf(buff.whey, 0.1), snappedf(w0, 0.1)])
	pan.g = 3.0

	# ---------- in 3D: a soupy middle stays pale ----------
	await open_game()
	var pz3 = load("res://scripts/fp/pizza_3d.gd").new()
	m.add_child(pz3)
	wet.stage = "board"
	wet.bake = []
	for i in wet.NSEC: wet.bake.append(1.0)
	pz3.show_pizza(wet)
	var pale: float = float(pz3._mat.get_shader_parameter("mid_b"))
	later.stage = "board"
	later.bake = wet.bake.duplicate()
	pz3.show_pizza(later)
	var brown: float = float(pz3._mat.get_shader_parameter("mid_b"))
	check(pale < brown * 0.8, "baked, a soupy middle stays paler than a drained one", [snappedf(pale, 0.01), snappedf(brown, 0.01)])
	pz3.queue_free()
