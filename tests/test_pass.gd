extends "res://tests/bot.gd"
## The heated pass. A pizza sent out stands on the pass (in 3D on the shelf under the strip warmer, steaming) until it is
## run to the table or collected. The shelf and the lamp keep it hot but dry it: after three minutes the cheese skins
## over and the rim goes leathery, a little worse every minute, and the bell goes again once so somebody runs it; it
## stops steaming. A boxed takeaway keeps its heat but steams itself soft after four. What it is when it is handed over
## is what they eat, and the review says so.

var svc
var fw

func look_at_point(p: Vector3, fov: float) -> void:
	var d: Vector3 = p - fw.cam.global_position
	fw.t_yaw = rad_to_deg(atan2(-d.x, -d.z))
	fw.t_pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	fw.t_fov = fov
	await frames(30)

## a pizza for a fresh order, made to the card and baked, sent to the pass (a takeaway if `take`)
func sent(take: bool = false) -> Variant:
	svc.training_order("margherita")
	var tk: Dictionary = svc.tickets[-1]
	if take: tk.p.type = "take"
	svc.claim(tk)
	var pz = svc.bench
	for j in pz.base.NS:
		pz.base.r[j] = pz.base.R
		pz.base.rim[j] = pz.base.crust
	svc._marco_tops(pz)
	svc.bench = null
	pz.stage = "board"
	pz.bake = []
	for i in pz.NSEC: pz.bake.append(1.0)
	svc.board.append(pz)
	svc.serve()
	return pz

## it has stood there `secs` real seconds
func stood(pz, secs: float) -> void:
	pz.tk.pass_t = svc.t - secs * Dy.slow() / 7.5

func run() -> void:
	G.new_game()
	G.s.venue = 3
	G.s.tables = 4
	await open_game()
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	S.fold(int(minf(6.0, S.have("box"))))           # (boxes folded in the morning)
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
	fw = svc.fp.world
	svc.parties.clear()
	svc.queue.clear()
	svc.door.clear()
	svc.waiters.clear()
	await frames(10)

	# ---------- fresh off the board ----------
	var a = sent()
	check(a.tk.state == "pass" and svc.on_pass.has(a), "sent out, it stands on the pass", a.tk.state)
	await frames(3)
	check(fw.pizza3d.pass.visible and fw.pizza3d.pass.pz == a and fw.pizza3d.pass._steam.emitting, "in 3D it is on the pass under the lamp, steaming", [fw.pizza3d.pass.visible, fw.pizza3d.pass._steam.emitting])
	await look_at_point(fw.PASS_AT + Vector3(0, 0.1, 0), 40.0)
	await shot("pass_fresh")
	var t0: float = a.tk.res.taste
	var l0: float = a.tk.res.look
	svc.act_handover(a.tk.p, true)
	check(a.tk.state == "done" and a.tk.res.held < 10.0 and a.tk.res.taste == t0 and a.tk.res.look == l0, "run straight away, they eat it as it left the oven", [snappedf(a.tk.res.held, 0.1), a.tk.res.taste])
	svc.step(0.01)
	await frames(3)
	check(not fw.pizza3d.pass.visible and svc.on_pass.is_empty(), "and the pass is clear", svc.on_pass.size())

	# ---------- left standing under the lamp ----------
	var b = sent()
	stood(b, 170.0)
	m.toast_label.text = ""
	svc.step(0.01)
	check(not String(m.toast_label.text).contains("stood on the pass"), "under three minutes nobody is told", m.toast_label.text)
	stood(b, 400.0)
	svc.step(0.01)
	check(String(m.toast_label.text).contains("stood on the pass three minutes"), "after three minutes the bell goes again: run it before it dries", m.toast_label.text)
	m.toast_label.text = ""
	svc.step(0.01)
	check(m.toast_label.text == "", "(once)", m.toast_label.text)
	await frames(3)
	check(fw.pizza3d.pass.visible and not fw.pizza3d.pass._steam.emitting, "it has stopped steaming", fw.pizza3d.pass._steam.emitting)
	await shot("pass_stood")
	t0 = b.tk.res.taste
	l0 = b.tk.res.look
	svc.act_handover(b.tk.p, true)
	var lost: float = t0 - b.tk.res.taste
	check(lost > 6.0 and lost < 9.0 and b.tk.res.look < l0, "nearly seven minutes under the lamp: drier, and it shows", [snappedf(lost, 0.1), snappedf(l0 - b.tk.res.look, 0.1)])
	check(b.tk.res.notes.has("Dried out under the lamp: it stood on the pass"), "and the review says so", b.tk.res.notes)
	var c = sent()
	stood(c, 3600.0)
	t0 = c.tk.res.taste
	svc.act_handover(c.tk.p, true)
	check(absf(t0 - c.tk.res.taste - 20.0) < 0.01, "an hour on, it can get no worse than dried out (it is still hot)", snappedf(t0 - c.tk.res.taste, 0.1))

	# ---------- a takeaway in its box ----------
	var d = sent(true)
	check(d.tk.res.use.has("box"), "a takeaway goes into a box at the pass", d.tk.res.use.keys())
	await frames(3)
	check(fw.pass_box != null and fw.pass_box.visible and not fw.pizza3d.pass.visible, "in 3D a closed box stands on the pass", [fw.pass_box != null and fw.pass_box.visible, fw.pizza3d.pass.visible])
	await shot("pass_box")
	stood(d, 200.0)
	t0 = d.tk.res.taste
	var e = sent(true)
	stood(e, 420.0)
	svc.act_handover(d.tk.p, true)
	check(d.tk.res.taste == t0 and not d.tk.res.notes.has("Gone soft in the box: it stood on the pass"), "boxed, three minutes is fine: the box keeps it hot", d.tk.res.taste - t0)
	t0 = e.tk.res.taste
	svc.act_handover(e.tk.p, true)
	check(t0 - e.tk.res.taste > 3.0 and e.tk.res.notes.has("Gone soft in the box: it stood on the pass"), "seven minutes and it has steamed itself soft in the box", [snappedf(t0 - e.tk.res.taste, 0.1), e.tk.res.notes])
