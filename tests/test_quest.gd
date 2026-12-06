extends "res://tests/bot.gd"
## The Quest, with a stand-in headset (XRRig.test): your head (turning, walking), your two real hands. A fingertip on
## the dough presses it; with the cheese in the right hand, the right fingertip spreads it while the left keeps
## pressing; a pinch at a pan takes what is in it into that hand; B lets go; a pinch on a button on the panel clicks it;
## the thumbstick turns you to the next station, the menu button looks at your station again; the controllers buzz; in
## the menus your hands point at the panel; a fingertip pokes the panel (within reach); the sounds come from where they
## happen. The headset's camera is exactly the game's head.

var XR                                  # the XRRig script, loaded once the autoloads are up
var w

## a hand (all its parts) in the headset's space
func hand(tip: Vector3, aim: Transform3D, pinch: float = 0.0) -> Dictionary:
	return {"tracked": true, "tip": tip, "aim": aim, "palm": Transform3D(aim.basis, tip + aim.basis * Vector3(0, 0, 0.08)),
		"pinch": pinch, "grip": 0.0, "stick": Vector2.ZERO, "by": false, "ax": false, "menu": false}

## a kitchen point in the headset's space
func rig(p: Vector3) -> Vector3:
	return w.xr_origin().affine_inverse() * p

## a hand pointing from the kitchen point `from` at the kitchen point `at`, in the headset's space
func pointing(from: Vector3, at: Vector3) -> Transform3D:
	return w.xr_origin().affine_inverse() * Transform3D(Basis.looking_at(at - from, Vector3.UP), from)

## a hand resting low by your side (tracked, touching nothing, pointing at the floor)
func rest(side: float) -> Dictionary:
	var at: Vector3 = w.head.global_position + Vector3(0.25 * side, -0.7, 0.1)
	return hand(rig(at), pointing(at, at + Vector3(0, -1, 0)))

## the head turned to (yaw, pitch) degrees in the headset's space, standing at p (floor-level metres)
func head(yaw: float, pitch: float, p: Vector3 = Vector3(0, 1.6, 0)) -> void:
	XR.test.head = Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0)), p)

func set_hands(r: Dictionary, l: Dictionary) -> void:
	XR.test.hands = [r, l]

## a controller (no fingertip of its own: the game takes the hand model's) at the kitchen point `at`, its grip pose
## facing `fwd` (OpenXR's: -Z where the index finger points, +Y up)
func controller(at: Vector3, fwd: Vector3, trigger: float = 0.0, grip: float = 0.0) -> Dictionary:
	var g: Transform3D = w.xr_origin().affine_inverse() * Transform3D(Basis.looking_at(fwd, Vector3.UP), at)
	return {"tracked": true, "aim": g, "palm": g, "pinch": trigger, "grip": grip, "stick": Vector2.ZERO, "by": false, "ax": false, "menu": false}

## a tracked hand's 26 joints (headset space) for a palm at `palm` (kitchen), its fingers curled by c (0 open, 1 a fist)
func joints(palm: Transform3D, side: float, c: float) -> Array:
	var o: Transform3D = w.xr_origin().affine_inverse()
	var js := []
	js.resize(26)
	js[0] = o * palm
	js[1] = o * (palm * Transform3D(Basis(), Vector3(0, 0, 0.05)))
	var fx := [-0.03, -0.01, 0.01, 0.03]
	var lens := [[0.04, 0.025, 0.022], [0.044, 0.028, 0.023], [0.041, 0.026, 0.022], [0.033, 0.02, 0.018]]
	for f in 4:
		var p := Vector3(fx[f] * side, 0.0, -0.04)
		var j0 := 7 + f * 5
		js[j0 - 1] = o * (palm * Transform3D(Basis(), Vector3(fx[f] * side * 0.5, 0, 0.0)))
		js[j0] = o * (palm * Transform3D(Basis(), p))
		var ang := 0.0
		for k in 3:
			ang += c * [1.4, 1.6, 1.0][k]
			p += Vector3(0, -sin(ang), -cos(ang)) * lens[f][k]
			js[j0 + k + 1] = o * (palm * Transform3D(Basis(), p))
	var t := [Vector3(-0.025 * side, -0.01, 0.02), Vector3(-0.045 * side, -0.015, -0.005), Vector3(-0.055 * side, -0.018, -0.03), Vector3(-0.06 * side, -0.02, -0.05)]
	for k in 4: js[2 + k] = o * (palm * Transform3D(Basis(), t[k]))
	return js

## the rigged hands: on a controller round its handle, the trigger curling the index finger and the grip making a fist;
## with hand tracking, following your own fingers
func hand_checks() -> void:
	var hp: Vector3 = w.head.global_position + w.cam.global_transform.basis * Vector3(0.12, -0.3, -0.32)
	var lp: Vector3 = w.head.global_position + w.cam.global_transform.basis * Vector3(-0.12, -0.3, -0.32)
	var fwd: Vector3 = (w.cam.global_transform.basis * Vector3(0, -0.4, -1)).normalized()
	set_hands(controller(hp, fwd), controller(lp, fwd))
	await frames(3)
	var rh = w.xr_hands[0]
	var lh = w.xr_hands[1]
	var g: Basis = Basis.looking_at(fwd, Vector3.UP)
	var tip0: Vector3 = rh.tip("Index")
	check((tip0 - hp).dot(fwd) > 0.05 and (rh.palm() - hp).dot(g.x) > 0.0 and (lh.palm() - lp).dot(g.x) < 0.0,
		"on the controllers: the index fingers point forward, the palms face in round the handles", [snappedf((tip0 - hp).dot(fwd), 0.01)])
	await shot("hands-controllers-open")
	var spread: float = rh.tip("Index").distance_to(rh.palm())
	set_hands(controller(hp, fwd, 1.0, 0.0), controller(lp, fwd))
	await frames(3)
	check(rh.tip("Index").distance_to(rh.palm()) < spread - 0.03 and rh.tip("Middle").distance_to(rh.palm()) > spread - 0.03, "the trigger curls the index finger", snappedf(rh.tip("Index").distance_to(rh.palm()), 0.01))
	set_hands(controller(hp, fwd, 1.0, 1.0), controller(lp, fwd, 0.0, 1.0))
	await frames(3)
	check(rh.tip("Middle").distance_to(rh.palm()) < spread - 0.03 and lh.tip("Little").distance_to(lh.palm()) < 0.07, "the grip makes a fist", snappedf(rh.tip("Middle").distance_to(rh.palm()), 0.01))
	await shot("hands-controllers-fist")
	# tracked hands: open, then a fist
	var palm_r := Transform3D(Basis.looking_at(fwd, Vector3.UP), hp)
	var palm_l := Transform3D(Basis.looking_at(fwd, Vector3.UP), lp)
	for c in [0.0, 1.0]:
		var hr := {"tracked": true, "hand": true, "palm": w.xr_origin().affine_inverse() * palm_r, "aim": w.xr_origin().affine_inverse() * palm_r, "joints": joints(palm_r, 1.0, c), "pinch": 0.0, "grip": c,
			"stick": Vector2.ZERO, "by": false, "ax": false, "menu": false}
		var hl := {"tracked": true, "hand": true, "palm": w.xr_origin().affine_inverse() * palm_l, "aim": w.xr_origin().affine_inverse() * palm_l, "joints": joints(palm_l, -1.0, c), "pinch": 0.0, "grip": c,
			"stick": Vector2.ZERO, "by": false, "ax": false, "menu": false}
		hr.tip = (hr.joints[10] as Transform3D).origin
		hl.tip = (hl.joints[10] as Transform3D).origin
		set_hands(hr, hl)
		await frames(3)
		var real_tip: Vector3 = w.xr_origin() * (hr.joints[10] as Transform3D).origin
		var real_d: float = real_tip.distance_to(palm_r.origin)
		var model_d: float = rh.tip("Index").distance_to(rh.palm())
		check(absf(model_d - real_d) < 0.035 and rh.palm().distance_to(palm_r.origin) < 0.01, "tracked hand %s: the model follows your fingers" % ("open" if c == 0.0 else "in a fist"), [snappedf(model_d, 0.01), snappedf(real_d, 0.01)])
		await shot("hands-tracked-" + ("open" if c == 0.0 else "fist"))
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)

func run() -> void:
	G.new_game()
	XR = load("res://scripts/fp/xr_rig.gd")
	XR.test = {"head": Transform3D(Basis(), Vector3(0, 1.6, 0)), "hands": [{"tracked": false}, {"tracked": false}]}
	await open_game()
	m.show_hub("home")
	await frames(10)
	var k = m.screen()
	w = k.world
	check(m.vr != null and m.vr.rig != null and XR.active and w.immersive, "a headset starts the game in VR, the headset tracking your head", [m.vr, XR.active])
	var cam0: Vector3 = w.cam.global_position
	check(m.vr.rig.head_global().origin.distance_to(w.cam.global_position) < 0.01 and m.vr.rig.head_global().basis.z.dot(w.cam.global_transform.basis.z) > 0.999,
		"the headset's camera is exactly the game's head", m.vr.rig.head_global().origin - w.cam.global_position)

	# walk half a metre forward, turn round to the oven
	head(0.0, 0.0, Vector3(0, 1.6, -0.5))
	await frames(2)
	check(w.cam.global_position.z < cam0.z - 0.45, "walk forward half a metre and you walk half a metre into the van", w.cam.global_position - cam0)
	head(0.0, 0.0)
	await frames(2)
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)
	var vh = w.xr_hands[0]
	check(vh != null and vh.ok() and vh.visible and not w.hands[0].node.visible and vh.global_position.distance_to(w.xr_origin() * (XR.test.hands[0].palm as Transform3D).origin) < 0.01,
		"your hands are the rigged hands, where your real hands are", vh.global_position if vh != null else null)
	await hand_checks()
	var r: Dictionary = rest(1.0)
	r.stick = Vector2(1, 0)
	set_hands(r, rest(-1.0))
	await frames(2)
	var after: String = w.cur_view()
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)
	check(after == "bench", "the right thumbstick turns you to the next station (the counter)", after)

	# into service
	for row in Dy.prep_list(): Dy.do_prep(row.id, row.raw)
	Dy.set_up_counter()
	k._go_open()
	await frames(5)
	m.close_modal()
	await frames(5)
	var svc = m.screen()
	svc.speed = 0
	w = svc.fp.world
	set_hands(rest(1.0), rest(-1.0))
	svc.training_order("margherita")
	svc.claim(svc.tickets[-1])
	var bn: Vector2 = w.STATIONS.bench
	head(bn.x - w.t_yaw, bn.y)
	await until(func(): return svc.view == "bench", 2.0)
	check(svc.view == "bench", "look down at the bench and you are at the bench", svc.view)
	var pz = svc.bench
	var s = w.surfaces.bench

	# standing (the setting's default): the headset's floor is the kitchen's floor, so the bench is at its real height in
	# your room, whoever you are; seated, the kitchen comes down so the bench is at a desk's height
	head(bn.x - w.t_yaw, bn.y, Vector3(0, 1.78, 0))
	await frames(2)
	check(absf(rig(s.global_position).y - s.global_position.y) < 0.02 and absf(w.cam.global_position.y - 1.78) < 0.03,
		"standing, a tall player: the bench is at its real height in the room and the head is theirs", [snappedf(rig(s.global_position).y, 0.01), snappedf(w.cam.global_position.y, 0.01)])
	G.s.xr_height = "seated"
	head(bn.x - w.t_yaw, bn.y, Vector3(0, 1.2, 0))
	var rm: Dictionary = rest(1.0)
	rm.menu = true
	set_hands(rm, rest(-1.0))
	await frames(2)
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)
	var desk: float = 1.2 - (w.SEAT_EYE - s.global_position.y)
	check(absf(rig(s.global_position).y - desk) < 0.03 and desk > 0.65 and desk < 0.85, "seated: the kitchen comes down, the bench at a desk's height under your eyes",
		[snappedf(rig(s.global_position).y, 0.01), snappedf(desk, 0.01)])
	G.s.xr_height = "standing"
	head(bn.x - w.t_yaw, bn.y)
	await frames(2)
	await until(func(): return svc.view == "bench", 2.0)

	# a fingertip on the dough presses it
	var r0: float = pz.base.mean_r()
	var at: Vector3 = s.global_transform * Vector3(-0.035, 0.0, 0.004)
	set_hands(hand(rig(at), pointing(at + Vector3(0, 0.1, 0.1), at)), rest(-1.0))
	await frames(2)
	check(w.ptr.has(w.XRP) and w.ptr[w.XRP].kind == "surface" and w.xr_touch[0] == s, "your right fingertip touching the marble is a finger on the dough", w.ptr.get(w.XRP, {}).get("kind", ""))
	for i in 10:
		var p: Vector3 = s.global_transform * Vector3(-0.035 - 0.003 * i, 0.003 * i, 0.004)
		set_hands(hand(rig(p), pointing(p + Vector3(0, 0.1, 0.1), p)), rest(-1.0))
		await process_frame
	check(pz.base.mean_r() > r0, "and moving it presses the dough out", [snappedf(r0, 0.1), snappedf(pz.base.mean_r(), 0.1)])
	var up: Vector3 = s.global_transform * Vector3(-0.06, 0.03, 0.06)
	set_hands(hand(rig(up), pointing(up + Vector3(0, 0.1, 0.1), up)), rest(-1.0))
	await frames(2)
	check(not w.ptr.has(w.XRP) and w.xr_touch[0] == null, "lift it off and it lets go", w.ptr.keys())

	# pinch at the cheese pan: the right hand takes it
	var pan_at = null
	for b in w.find_children("*", "StaticBody3D", true, false):
		var act = b.get_meta("act", {})
		if act is Dictionary and act.get("kind", "") == "pan" and int(act.i) == S.rail_slot("mozz"): pan_at = b.global_position
	var hp: Vector3 = w.cam.global_position + w.cam.global_transform.basis * Vector3(0.15, -0.25, -0.25)
	set_hands(hand(rig(hp), pointing(hp, pan_at), 1.0), rest(-1.0))
	await frames(2)
	check(w.xr_lasers.size() > 0 and w.xr_lasers[0].visible, "pointing at the pan, a beam shows what the hand points at", w.xr_lasers.size())
	set_hands(hand(rig(hp), pointing(hp, pan_at), 0.0), rest(-1.0))
	await frames(2)
	check(svc.tool == "mozz" and svc.tool_hand == 0, "a pinch at the cheese pan: the cheese is in your right hand", [svc.tool, svc.tool_hand])

	# both hands at once: the right fingertip spreads the cheese, the left keeps pressing
	for a in 36:
		for rr in [12.0, 26.0, 38.0]: pz.base.press(Vector2.from_angle(a * TAU / 36.0) * rr)
	var c0: float = pz.grams.get("mozz", 0.0)
	for i in 10:
		var pr: Vector3 = s.global_transform * Vector3(0.02 + 0.003 * i, -0.01, 0.004)
		var pl: Vector3 = s.global_transform * Vector3(-0.03 - 0.002 * i, 0.01, 0.004)
		set_hands(hand(rig(pr), pointing(pr + Vector3(0, 0.1, 0.1), pr)), hand(rig(pl), pointing(pl + Vector3(0, 0.1, 0.1), pl)))
		await process_frame
	var bench_ctl = s.control
	check(pz.grams.get("mozz", 0.0) > c0 and bench_ctl.roles.get(0, "") == "tool" and bench_ctl.roles.get(1, "") == "dough",
		"both hands on the dough: the right spreads the cheese while the left works the dough", [snappedf(pz.grams.get("mozz", 0.0), 0.1), bench_ctl.roles])
	await shot("two-hands-quest")
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)
	var rb: Dictionary = rest(1.0)
	rb.by = true
	set_hands(rb, rest(-1.0))
	await frames(2)
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)
	check(svc.tool == "", "B on the right controller: the right hand puts the cheese down", svc.tool)

	# both fingertips held still on the dough: it comes up onto your fingers; lift it, turn your hands round each other
	# and throw it up, and it flies spinning
	var db = pz.base
	bench_ctl.test_dt = 1.0 / 60.0
	var dl: Vector3 = s.global_transform * Vector3(-0.03, 0.0, 0.004)
	var dr: Vector3 = s.global_transform * Vector3(0.03, 0.0, 0.004)
	set_hands(hand(rig(dr), pointing(dr + Vector3(0, 0.1, 0.1), dr)), hand(rig(dl), pointing(dl + Vector3(0, 0.1, 0.1), dl)))
	await until(func(): return db.lifted, 30.0)
	await frames(2)
	check(db.lifted and bench_ctl.xr_hold, "both fingertips held still on the dough: it comes up onto your fingers", [db.lifted, bench_ctl.xr_hold])
	var rb0: float = db.mean_r()
	for i in 24:
		var a := 0.12 * i
		var z := minf(0.004 + 0.004 * i, 0.05)
		var pr: Vector3 = s.global_transform * Vector3(0.03 * cos(a), 0.03 * sin(a), z)
		var pl: Vector3 = s.global_transform * Vector3(-0.03 * cos(a), -0.03 * sin(a), z)
		set_hands(hand(rig(pr), pointing(pr + Vector3(0, 0.1, 0.1), pr)), hand(rig(pl), pointing(pl + Vector3(0, 0.1, 0.1), pl)))
		await process_frame
	check(db.lifted and db.mean_r() > rb0 + 2.0, "turning your hands round under it stretches it", snappedf(db.mean_r() - rb0, 0.1))
	var hy: float = (s.global_transform * Vector3(0, 0, 0.05)).y
	check(absf(w.pizza3d.bench.global_position.y - hy - 0.01) < 0.02, "the dough is up where your hands hold it", snappedf(w.pizza3d.bench.global_position.y - hy, 0.01))
	for i in 4:
		var a := 0.12 * (24 + i)
		var z := 0.05 + 0.03 * (i + 1)
		var pr: Vector3 = s.global_transform * Vector3(0.03 * cos(a), 0.03 * sin(a), z)
		var pl: Vector3 = s.global_transform * Vector3(-0.03 * cos(a), -0.03 * sin(a), z)
		set_hands(hand(rig(pr), pointing(pr + Vector3(0, 0.1, 0.1), pr)), hand(rig(pl), pointing(pl + Vector3(0, 0.1, 0.1), pl)))
		await process_frame
	check(db.last == "stretched" and db.air > 0.0 and absf(db.spin) > 0.6, "throw it up as you turn it: it flies, spinning", [db.last, snappedf(db.spin, 0.01)])
	await until(func(): return db.air <= 0.0, 30.0)                 # (your hands stay up, under it)
	await frames(2)
	check(db.lifted and m.toast_label.text.begins_with("Caught it on your knuckles"), "your hands under it as it comes down catch it", [db.lifted, m.toast_label.text])
	var ac: float = 0.12 * 27
	for i in 12:                                                    # brought down to the marble: set down
		var z := maxf(0.17 - 0.015 * (i + 1), 0.004)
		var pr: Vector3 = s.global_transform * Vector3(0.03 * cos(ac), 0.03 * sin(ac), z)
		var pl: Vector3 = s.global_transform * Vector3(-0.03 * cos(ac), -0.03 * sin(ac), z)
		set_hands(hand(rig(pr), pointing(pr + Vector3(0, 0.1, 0.1), pr)), hand(rig(pl), pointing(pl + Vector3(0, 0.1, 0.1), pl)))
		await process_frame
	check(not db.lifted and not bench_ctl.xr_hold, "lower it to the marble and it is set down", db.lifted)
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)
	bench_ctl.test_dt = 0.0

	# a pinch on a button on the panel: the Oven button
	head(0.0, 0.0)
	await until(func(): return svc.view == "front", 2.0)
	await wait(0.6)
	var ob: Rect2 = svc.tab_btns.oven.get_global_rect()
	var pq: Vector2 = m.vr.panel.mesh.size
	var puv: Vector2 = ob.get_center() / Vector2(m.vr.ui_vp.size)
	var spot: Vector3 = m.vr.panel.global_transform * Vector3((puv.x - 0.5) * pq.x, (0.5 - puv.y) * pq.y, 0.0)
	hp = w.cam.global_position + w.cam.global_transform.basis * Vector3(0.15, -0.3, -0.2)
	set_hands(hand(rig(hp), pointing(hp, spot), 0.0), rest(-1.0))
	await frames(2)
	check(m.pad_ui.rings[0].visible and ob.has_point(m.pad_ui.rings[0].position), "pointing at the panel: a ring on the Oven button", m.pad_ui.rings[0].position)
	set_hands(hand(rig(hp), pointing(hp, spot), 1.0), rest(-1.0))
	await frames(2)
	set_hands(hand(rig(hp), pointing(hp, spot), 0.0), rest(-1.0))
	await frames(3)
	check(svc.view == "oven", "and a pinch clicks it: you are at the oven", svc.view)
	check(int(XR.test.get("pulses", 0)) > 0, "the controllers buzz when your hands touch and pinch", XR.test.get("pulses", 0))
	await shot("quest-panel")

	# the panel is within reach in a headset: a fingertip pushed into a button on it presses it, drawn back it lets go
	await wait(1.2)
	var fb: Rect2 = svc.tab_btns.front.get_global_rect()
	var pn: Vector3 = m.vr.panel.global_transform.basis.z
	var fspot: Vector3 = m.vr.panel.global_transform * Vector3((fb.get_center().x / m.vr.ui_vp.size.x - 0.5) * pq.x, (0.5 - fb.get_center().y / m.vr.ui_vp.size.y) * pq.y, 0.0)
	check(w.cam.global_position.distance_to(fspot) < 0.75, "in a headset the panel is within reach", snappedf(w.cam.global_position.distance_to(fspot), 0.01))
	for dz in [0.08, 0.03, -0.005, -0.005]:
		var tp: Vector3 = fspot + pn * dz
		set_hands(hand(rig(tp), pointing(tp + pn * 0.1, tp)), rest(-1.0))
		await frames(2)
		if dz == 0.03: check(m.pad_ui.rings[0].visible and fb.has_point(m.pad_ui.rings[0].position), "a fingertip near it: a ring where it would press", m.pad_ui.rings[0].position)
	check(m.vr.poke_at[0] != null, "pushed into the Front button: it presses", m.vr.poke_d[0])
	var tq: Vector3 = fspot + pn * 0.06
	set_hands(hand(rig(tq), pointing(tq + pn * 0.1, tq)), rest(-1.0))
	await frames(3)
	check(svc.view == "front" and m.vr.poke_at[0] == null, "drawn back out it lets go: a poke clicks it, you are at the front", svc.view)

	# sounds come from where they happen: the bell at the pass, the fire at the oven, a tap at your hand
	var A = root.get_node("Art")
	check(A.spatial, "in VR the sounds are placed in the room", A.spatial)
	A.sfx("bell")
	var bell = A._players3.get("bell")
	check(bell is AudioStreamPlayer3D and bell.playing and bell.global_position.distance_to(w.job_nodes.pass.global_position) < 0.3,
		"the bell rings at the pass", bell.global_position if bell is Node3D else null)
	for fk in 20:
		A.loop("fire", 0.8)
		await process_frame
	var fl3 = A._loops3.get("fire")
	check(fl3 is AudioStreamPlayer3D and fl3.playing and fl3.volume_db > -30.0 and fl3.global_position.distance_to(w.oven_light.global_position) < 0.5,
		"the fire crackles from the oven", fl3.global_position if fl3 is Node3D else null)
	var tp0: Vector3 = w.cam.global_position + w.cam.global_transform.basis * Vector3(0.2, -0.25, -0.3)
	set_hands(hand(rig(tp0), pointing(tp0, tp0 + Vector3(0, -1, 0))), rest(-1.0))
	await frames(2)
	w.tap_hand = 0
	await frames(1)
	A.sfx("tap")
	var tap = A._players3.get("tap")
	check(tap is AudioStreamPlayer3D and tap.global_position.distance_to(w._vr_hand(0).tip()) < 0.05, "a tap sounds at your hand", tap.global_position if tap is Node3D else null)
	set_hands(rest(1.0), rest(-1.0))
	await frames(2)

	# the kitchen in your room: the headset's passthrough behind the counters, the van's walls gone
	G.s.ar = "camera"
	await frames(3)
	check(XR.test.get("passthrough", false) and w.env.background_color.a == 0.0 and w.shell.all(func(n): return not n.visible) and m.ar == null,
		"AR's 'kitchen in your room' on the headset: its passthrough shows your room, the walls are gone", [XR.test.get("passthrough", false), w.env.background_color])
	G.s.ar = "off"
	await frames(3)
	check(not XR.test.get("passthrough", true) and w.shell.all(func(n): return n.visible), "and off again: the van round you", XR.test.get("passthrough", true))

	# the menus: your hands point at the panel
	XR.test.hands = [{"tracked": false}, {"tracked": false}]
	await frames(2)
	m.show_start()
	await wait(1.0)
	var ng = null
	for b in m.content.find_children("*", "Button", true, false):
		if b.text.begins_with("New game"): ng = b
	var vr = m.vr
	var nq: Vector2 = vr.panel.mesh.size
	var nuv: Vector2 = ng.get_global_rect().get_center() / Vector2(vr.ui_vp.size)
	var nspot: Vector3 = vr.panel.global_transform * Vector3((nuv.x - 0.5) * nq.x, (0.5 - nuv.y) * nq.y, 0.0)
	var o: Transform3D = vr.rig.origin.global_transform
	var hn: Vector3 = vr.base_t.origin + Vector3(0.15, -0.3, -0.2)
	var aim := o.affine_inverse() * Transform3D(Basis.looking_at(nspot - hn, Vector3.UP), hn)
	XR.test.hands = [hand(o.affine_inverse() * hn, aim, 1.0), {"tracked": false}]
	await frames(2)
	XR.test.hands = [hand(o.affine_inverse() * hn, aim, 0.0), {"tracked": false}]
	await frames(8)
	var story := false
	for b in m.content.find_children("*", "Button", true, false):
		if b.text.begins_with("Story"): story = true
	check(story, "on the title, point at New game and pinch: it opens", story)
	await shot("quest-title")
	m.set_vr(false)
	await frames(3)
	XR.test = null
