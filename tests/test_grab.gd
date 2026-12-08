extends "res://tests/bot.gd"
## Grabbing with the whole hand in a headset (a stand-in): the grip on a controller (or a fist with tracked hands)
## takes hold of what is at your palm. At the cheese pan: a handful of cheese in your fist; opened over the pizza it
## drops there, opened anywhere else it goes back in the pan. A log from the stack, let go at the oven's mouth, goes on
## the fire. A handful of flour from the tub, let go over the bench, dusts it. The peel takes pizzas into the oven and
## out onto the board; the turning peel lifts a side to turn a pizza and holds it up to the dome; the pizza wheel rolled
## across the pizza on the board cuts it. A tracked hand's fist grabs too.

var XR
var w

## a controller at the kitchen point `at` (its grip pose upright, facing forward), trigger and grip as given
func controller(at: Vector3, grip: float = 0.0) -> Dictionary:
	var g: Transform3D = w.xr_origin().affine_inverse() * Transform3D(Basis.looking_at(Vector3(0, -0.3, -1), Vector3.UP), at)
	return {"tracked": true, "aim": g, "palm": g, "pinch": 0.0, "grip": grip, "stick": Vector2.ZERO, "by": false, "ax": false, "menu": false}

## the right hand with its palm (the model's palm, not the grip point) at `at`
func right_at(at: Vector3, grip: float) -> void:
	var off: Vector3 = Vector3.ZERO
	if w.xr_hands[0] is Node3D: off = w.xr_hands[0].palm() - w.xr_hands[0].global_position
	var rest_l: Vector3 = w.head.global_position + Vector3(-0.3, -0.7, 0.1)
	XR.test.hands = [controller(at - off, grip), controller(rest_l)]
	await frames(2)

## the held ladle's bowl moved to `at` (the hand moved by as much), grip held
func bowl_to(at: Vector3, grip: float, passes: int = 2) -> void:
	for k in passes:
		var d: Vector3 = at - w._ladle_bowl(0)
		await right_at(w.xr_hands[0].palm() + d, grip)

## the held peel's blade moved to `at` (the hand moved by as much), grip and trigger as given
func blade_to(at: Vector3, grip: float, passes: int = 2, trigger: float = 0.0) -> void:
	for k in passes:
		var d: Vector3 = at - w._peel_blade(0)
		var p: Vector3 = w.xr_hands[0].palm() + d
		var off: Vector3 = w.xr_hands[0].palm() - w.xr_hands[0].global_position
		var hd := controller(p - off, grip)
		hd.pinch = trigger
		XR.test.hands = [hd, controller(w.head.global_position + Vector3(-0.3, -0.7, 0.1))]
		await frames(2)

## the held pizza wheel's rim (where it touches) moved to `at` (the hand moved by as much), grip held
func wheel_to(at: Vector3, grip: float, passes: int = 2) -> void:
	for k in passes:
		var d: Vector3 = at - w._wheel_contact(0)
		await right_at(w.xr_hands[0].palm() + d, grip)

func body_at(kind: String, i: int = -1):
	for b in w.find_children("*", "StaticBody3D", true, false):
		var a = b.get_meta("act", {})
		if a is Dictionary and a.get("kind", "") == kind and (i < 0 or int(a.get("i", -1)) == i): return b
	return null

func run() -> void:
	G.new_game()
	G.s.upg.oven = 3
	E.add("turner", 1)
	S.add("wood", 40, 2, 0.9)
	G.s.oven_lit = {"day": G.s.day, "at": G.s.clock - 120, "g": 2}
	XR = load("res://scripts/fp/xr_rig.gd")
	XR.test = {"head": Transform3D(Basis(), Vector3(0, 1.6, 0)), "hands": [{"tracked": false}, {"tracked": false}]}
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
	var svc = m.screen()
	svc.speed = 0
	w = svc.fp.world
	svc.training_order("margherita")
	svc.claim(svc.tickets[-1])
	var bn: Vector2 = w.STATIONS.bench
	XR.test.head = Transform3D(Basis.from_euler(Vector3(deg_to_rad(bn.y), deg_to_rad(bn.x - w.t_yaw), 0.0)), Vector3(0, 1.6, 0))
	await until(func(): return svc.view == "bench", 3.0)
	var pz = svc.bench
	for j in pz.base.NS:                                  # (a base opened out to the ring, its crust left)
		pz.base.r[j] = pz.base.R
		pz.base.rim[j] = pz.base.crust
	pz.inside_n = -1
	var s = w.surfaces.bench
	var over: Vector3 = s.global_transform * Vector3(0.0, 0.0, 0.12)      # a hand's width above the middle of the dough
	await right_at(over, 0.0)

	# the ladle itself: taken from its hook, dipped in the sauce pan it scoops, touched to the pizza it pours, circled
	# round it spreads the sauce; let go and it hangs back up
	var hook = body_at("ladle")
	await right_at(hook.global_position, 0.0)
	await right_at(hook.global_position, 1.0)
	await frames(2)
	var empty: int = w.ladle_root.get_children().filter(func(c): return not c.visible).size()
	check(svc.tool == "tomato" and w.xr_held[0] != null and w.xr_held[0].kind == "ladle" and empty == 1,
		"the grip at a ladle's hook: the ladle in your fist", [svc.tool, w.xr_held[0] != null])
	var span = body_at("pan", S.rail_slot("tomato"))
	await bowl_to(span.global_position + Vector3(0, 0.01, 0), 1.0)
	check(svc.ladle_g > 0.0, "dipped in the sauce pan, it scoops", snappedf(svc.ladle_g, 0.1))
	await bowl_to(s.global_transform * Vector3(0.0, 0.0, 0.004), 1.0)
	await frames(2)
	check(pz.grams.get("tomato", 0.0) > 0.0 and svc.ladle_g <= 0.0, "touched to the pizza, it pours", snappedf(pz.grams.get("tomato", 0.0), 0.1))
	var cov0: float = pz.cov(pz.sauce_amt)
	for k in 24:
		var a := k * TAU / 8.0
		var rr := 0.03 + 0.08 * k / 24.0                    # (round and round, out toward the crust)
		await bowl_to(s.global_transform * Vector3(rr * cos(a), rr * sin(a), 0.004), 1.0, 1)
	check(pz.cov(pz.sauce_amt) > cov0, "circled round with the bowl, it spreads", [snappedf(cov0, 0.01), snappedf(pz.cov(pz.sauce_amt), 0.01)])
	await shot("ladle")
	await right_at(over, 0.0)
	await frames(2)
	check(svc.tool == "" and w.xr_held[0] == null, "let go and it hangs back on its hook", svc.tool)

	# the cheese pan: grip, carry, open over the pizza
	var pan = body_at("pan", S.rail_slot("mozz"))
	await right_at(pan.global_position, 0.0)
	await right_at(pan.global_position, 1.0)
	check(svc.tool == "mozz" and svc.tool_hand == 0 and w.xr_held[0] != null and w.xr_held[0].kind == "pan", "the grip at the cheese pan: a handful of cheese in your fist", [svc.tool, w.xr_held[0] != null])
	check(w.xr_hands[0].curls[1] > 0.9, "and the hand is a fist round it", w.xr_hands[0].curls)
	var c0: float = pz.grams.get("mozz", 0.0)
	await right_at(over, 1.0)
	await shot("handful")
	await right_at(over, 0.0)
	check(pz.grams.get("mozz", 0.0) > c0 and svc.tool == "" and w.xr_held[0] == null, "open your hand over the pizza: the cheese drops there", [snappedf(c0, 0.1), snappedf(pz.grams.get("mozz", 0.0), 0.1)])
	# again, but let go away from the bench: it goes back in the pan
	await right_at(pan.global_position, 0.0)
	await right_at(pan.global_position, 1.0)
	var c1: float = pz.grams.get("mozz", 0.0)
	await right_at(w.head.global_position + Vector3(0.3, -0.3, 0.4), 1.0)
	await right_at(w.head.global_position + Vector3(0.3, -0.3, 0.4), 0.0)
	check(is_equal_approx(pz.grams.get("mozz", 0.0), c1) and svc.tool == "", "opened anywhere else, it goes back in the pan", [snappedf(pz.grams.get("mozz", 0.0), 0.1), svc.tool])

	# the flour tub: a handful thrown on the bench
	var f0: float = pz.base.flour
	var tub = body_at("flour")
	await right_at(tub.global_position + Vector3(0, 0.03, 0), 0.0)
	await right_at(tub.global_position + Vector3(0, 0.03, 0), 1.0)
	check(w.xr_held[0] != null and w.xr_held[0].kind == "flour", "the grip at the flour tub: a handful of flour", w.xr_held[0] != null)
	await right_at(over, 1.0)
	await right_at(over, 0.0)
	check(pz.base.flour > f0 + 0.3, "opened over the bench, it dusts it", [snappedf(f0, 0.01), snappedf(pz.base.flour, 0.01)])

	# a log from the stack, let go at the oven's mouth
	var logs0: int = svc.oven.logs.size()
	var stack = body_at("log")
	await right_at(stack.global_position + Vector3(0, 0.15, 0), 0.0)
	await right_at(stack.global_position + Vector3(0, 0.15, 0), 1.0)
	check(w.xr_held[0] != null and w.xr_held[0].kind == "log", "the grip at the log stack: a log in your hand", w.xr_held[0] != null)
	var mouth: Vector3 = w._oven_mouth()
	await right_at(mouth, 1.0)
	await right_at(mouth, 0.0)
	check(svc.oven.logs.size() > logs0, "let go at the oven's mouth: it goes on the fire", [logs0, svc.oven.logs.size()])

	# the peel: taken from its stand; its blade slid under the pizza waiting by the oven takes it on; over the deck, the
	# trigger (or a sharp pull back) slides it off there; slid under it again, out it comes; over the cutting board it
	# slides off onto it; let go and the peel stands back up
	svc._carry_to_oven(false)
	await frames(3)
	check(svc.oven.shelf.size() == 1, "the pizza is on the landing by the oven", svc.oven.shelf.size())
	var stand = body_at("peel")
	check(stand != null, "in a headset a peel stands by the oven", stand != null)
	await right_at(stand.global_position, 0.0)
	await right_at(stand.global_position, 1.0)
	check(w.xr_held[0] != null and w.xr_held[0].kind == "peel" and not w.peel_stand.visible, "the grip at its handle: the peel in your hand", w.xr_held[0] != null)
	var shelf_at: Vector3 = w._deck3d(w.shelf3d[0], w.shelf_y)
	await blade_to(shelf_at + Vector3(0, -0.005, 0), 1.0)
	check(w.peel_carry != null and w.peel_carry.pz == pz, "its blade slid under the pizza on the landing: the pizza is on the peel", w.peel_carry != null)
	var spot: Vector2 = svc.oven.pos[svc.oven.free_slot()]
	await blade_to(w._deck3d(spot) + Vector3(0, 0.01, 0), 1.0)
	var ovs: Vector2 = w.STATIONS.oven
	XR.test.head = Transform3D(Basis.from_euler(Vector3(deg_to_rad(ovs.y), deg_to_rad(ovs.x - w.t_yaw), 0.0)), Vector3(0, 1.6, 0))
	await frames(3)
	await shot("peel-in")
	await blade_to(w._deck3d(spot) + Vector3(0, 0.01, 0), 1.0, 1, 1.0)          # (the trigger: off it slides)
	await blade_to(w._deck3d(spot) + Vector3(0, 0.06, 0), 1.0, 1, 0.0)
	var in_oven = null
	for it in svc.oven.mine():
		if it.pz == pz: in_oven = it
	check(in_oven != null and in_oven.at.distance_to(spot) < 25.0 and w.peel_carry == null, "over the deck it slides off, there", [in_oven != null, snappedf(in_oven.at.distance_to(spot), 0.1) if in_oven != null else -1])
	await blade_to(w._deck3d(spot) + Vector3(0, 0.08, -0.2), 1.0, 1)              # (away, and back under it)
	await blade_to(w._deck3d(in_oven.at) + Vector3(0, -0.005, 0), 1.0)
	check(w.peel_carry != null and pz.stage == "board" and not svc.oven.items.has(in_oven), "slid under it again, out it comes on the peel", [w.peel_carry != null, pz.stage])
	var bs = w.surfaces.board
	await blade_to(bs.global_transform * Vector3(0, 0, 0.02), 1.0)
	await blade_to(bs.global_transform * Vector3(0, 0, 0.02), 1.0, 1, 1.0)
	check(w.peel_carry == null and svc.board.has(pz), "over the cutting board it slides off onto it", [w.peel_carry == null, svc.board.size()])
	await right_at(w.head.global_position + Vector3(0.3, -0.3, 0.2), 0.0)
	check(w.xr_held[0] == null and w.peel_stand.visible, "let go and the peel stands back up", w.peel_stand.visible)

	# the turning peel: it stands beside the peel; its blade slid under a pizza's edge on the deck lifts that side, and
	# pushed forward the pizza turns to the right, pulled back to the left; lifted away it is set down. Slid on in under
	# the middle and raised, the pizza goes up to the dome; lowered, it is set back down
	svc.board.erase(pz)
	svc.oven_load(pz, svc.oven.free_slot())
	await frames(3)
	var io = null
	for it in svc.oven.mine():
		if it.pz == pz: io = it
	var tstand = body_at("turner")
	check(tstand != null and io != null, "with a turning peel, it stands beside the peel", [tstand != null, io != null])
	await shot("stands")
	await right_at(tstand.global_position, 0.0)
	await right_at(tstand.global_position, 1.0)
	check(w.xr_held[0] != null and w.xr_held[0].kind == "turner" and not w.turner_stand.visible, "the grip at its handle: the turning peel in your hand", w.xr_held[0] != null)
	var ovv = w.ctrls.oven
	var pr: float = ovv._pizza_r(pz)
	var edge: Vector2 = io.at + Vector2(-pr * 0.85, 0)                      # (its left side, from the mouth)
	await blade_to(w._deck3d(edge, w.ov_y + 0.08), 1.0)
	await blade_to(w._deck3d(edge, w.ov_y + 0.004), 1.0)
	check(io.lifted and ovv.drag != null and ovv.drag.mode == "lift", "its blade under the left side: that side lifts", [io.lifted, ovv.drag != null])
	var t0: float = pz.turn
	for k in 6: await blade_to(w._deck3d(edge + Vector2(0, -6.0 * (k + 1)), w.ov_y + 0.004), 1.0, 1)
	check(pz.turn > t0 + 0.2, "pushed forward, it turns to the right", [snappedf(t0, 0.01), snappedf(pz.turn, 0.01)])
	await shot("turner")
	var t1: float = pz.turn
	for k in 6: await blade_to(w._deck3d(edge + Vector2(0, -36.0 + 6.0 * (k + 1)), w.ov_y + 0.004), 1.0, 1)
	check(pz.turn < t1 - 0.2, "pulled back, it turns to the left", [snappedf(t1, 0.01), snappedf(pz.turn, 0.01)])
	await blade_to(w._deck3d(edge, w.ov_y + 0.1), 1.0)
	check(not io.lifted and ovv.drag == null, "lifted away, it is set down", [io.lifted, ovv.drag != null])
	var near: Vector2 = io.at + Vector2(0, pr * 0.9)                         # (its near side, toward the mouth)
	await blade_to(w._deck3d(near, w.ov_y + 0.004), 1.0)
	for k in 4: await blade_to(w._deck3d(near.lerp(io.at, (k + 1) / 4.0), w.ov_y + 0.004), 1.0, 1)
	await blade_to(w._deck3d(io.at, w.ov_y + 0.12), 1.0)
	check(io.domed and ovv.drag != null and ovv.drag.mode == "dome", "slid on in under the middle and raised: up to the dome", [io.domed, ovv.drag.mode if ovv.drag != null else ""])
	await shot("turner-dome")
	await blade_to(w._deck3d(io.at, w.ov_y + 0.01), 1.0)
	check(not io.domed and ovv.drag == null, "lowered, it is set back down", io.domed)
	await right_at(w.head.global_position + Vector3(0.3, -0.3, 0.2), 0.0)
	check(w.xr_held[0] == null and w.turner_stand.visible, "let go and it stands back up", w.turner_stand.visible)

	# the pizza wheel: it lies behind the board; the grip at its handle takes it; rolled across the pizza on the board
	# (the wheel turning as it goes) and lifted, it has cut it; let go and it lies back down
	svc.oven_pull(io)
	var bds: Vector2 = w.STATIONS.board
	XR.test.head = Transform3D(Basis.from_euler(Vector3(deg_to_rad(bds.y), deg_to_rad(bds.x - w.t_yaw), 0.0)), Vector3(0, 1.6, 0))
	await until(func(): return svc.view == "board", 3.0)
	await until(func(): return w.job_labels.has("wheel") and w.job_labels.wheel.visible, 3.0)
	var rest = body_at("wheel")
	check(rest != null and svc.board.has(pz) and w.job_labels.wheel.visible, "a pizza wheel lies by the board", [rest != null, svc.board.size(), svc.board.has(pz), w.job_labels.has("wheel") and w.job_labels.wheel.visible])
	var grip_pt: Vector3 = w.wheel_rest.global_transform * Vector3(-0.13, 0.0, 0.09)
	await right_at(grip_pt, 0.0)
	await right_at(grip_pt, 1.0)
	check(w.xr_held[0] != null and w.xr_held[0].kind == "wheel" and not w.wheel_rest.visible, "the grip at its handle: the wheel in your hand", w.xr_held[0] != null)
	var bc: Vector3 = w.surfaces.board.global_transform * Vector3(0, 0, 0.002)
	var fw: Vector3 = w.xr_held[0].node.global_transform.basis.x
	fw = Vector3(fw.x, 0.0, fw.z).normalized()
	await wheel_to(bc - fw * 0.17 + Vector3(0, 0.04, 0), 1.0)
	var cuts0: int = pz.cuts.size()
	for k in 10:
		await wheel_to(bc - fw * 0.17 + fw * 0.034 * k, 1.0, 1)
		if k == 6: await shot("wheel")
	check(float(w.xr_held[0].get("rolled", 0.0)) > 3.0, "rolled along the board, the wheel turns", snappedf(float(w.xr_held[0].get("rolled", 0.0)), 0.1))
	await wheel_to(bc + fw * 0.17 + Vector3(0, 0.06, 0), 1.0)
	check(pz.cuts.size() == cuts0 + 1, "rolled across the pizza and lifted: a cut through it", [cuts0, pz.cuts.size()])
	await right_at(w.head.global_position + Vector3(-0.2, -0.3, 0.2), 0.0)
	check(w.xr_held[0] == null and w.wheel_rest.visible, "let go and it lies back down", w.wheel_rest.visible)

	# the wall telephone: it rings; the grip at its handset takes it off the hook and you have answered; the caller talks
	# only while it is at your ear (away from it, the call waits); let go away from the phone it drops onto the trays
	# below, off the hook; put back on the hook before they have finished, they are gone; heard out, they have ordered
	var hs: Node3D = w.handset
	check(hs != null and w.hs_state == "cradle" and w.hs_cord.mesh != null, "the wall phone's handset sits in its cradle, its cord hanging", w.hs_state)
	var cradle: Vector3 = hs.global_position
	var ear: Vector3 = w._head_at() + w.cam.global_transform.basis.x * 0.1
	var lost0: int = svc.r.lost
	svc.phones.append({"n": 2, "until": svc.t + 60.0})
	await right_at(cradle, 0.0)
	await right_at(cradle, 1.0)
	await frames(10)
	check(w.hs_state == "hand" and w.xr_held[0] != null and w.xr_held[0].kind == "handset" and svc.on_call() and svc.phones.is_empty(),
		"the grip at the ringing phone's handset: it is in your hand and you have answered", [w.hs_state, svc.on_call(), svc.phones.size()])
	check(hs.global_position.distance_to(w._hs_in_hand(0).origin) < 0.01, "it is in your fist", hs.global_position.distance_to(w._hs_in_hand(0).origin))
	check(svc.ear_away and svc.room_text().contains("to your ear"), "held away from your head, the caller waits for you to listen", svc.room_text())
	var left0: float = svc.busy.left
	svc.step(0.5)
	check(is_equal_approx(svc.busy.left, left0), "and the call does not go on", [left0, svc.busy.left])
	await right_at(ear, 1.0)
	await frames(20)
	check(not svc.ear_away and hs.global_position.distance_to(w._head_at()) < w.HS_EAR, "held to your ear, you are listening", hs.global_position.distance_to(w._head_at()))
	svc.step(0.5)
	check(svc.busy.left < left0, "and the call goes on", [left0, svc.busy.left])
	var A = root.get_node("Art")
	var vo = A._loops3.get("voice")
	check(vo is AudioStreamPlayer3D and vo.playing and vo.global_position.distance_to(hs.global_position) < 0.05, "the caller's voice comes from the handset", vo)
	var cab: AABB = w.hs_cord.mesh.get_aabb().grow(0.03)
	check(cab.has_point(w.HS_SOCKET) and cab.has_point(w.wall_phone.global_transform.affine_inverse() * (hs.global_transform * w.HS_JACK)),
		"its coiled cord runs from the phone to your hand", cab)
	await right_at(ear, 0.0)
	await frames(40)
	var trays: Node3D = w.job_nodes.dough_trays
	var lid_y := -1.0
	for mi in trays.find_children("*", "MeshInstance3D", true, false):
		lid_y = maxf(lid_y, ((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()).end.y)
	var on_trays: bool = absf(hs.global_position.y - lid_y - 0.017) < 0.02 and absf(hs.global_position.x - trays.global_position.x) < 0.15
	check(w.hs_state == "down" and w.xr_held[0] == null and svc.on_call() and svc.ear_away and on_trays,
		"let go away from the phone, it drops onto the trays below it, off the hook, the caller waiting", [w.hs_state, svc.on_call(), hs.global_position, lid_y])
	var head0: Transform3D = XR.test.head
	await right_at(w.head.global_position + Vector3(-0.3, -0.7, 0.1), 0.0)
	for k in 12:                                          # (stepped up to the phone, looking at it)
		var eye: Vector3 = w.PHONE_AT + Vector3(-0.55, 0.05, 0.1)
		var o_inv: Transform3D = w.xr_origin().affine_inverse()
		XR.test.head = Transform3D(Basis.looking_at(o_inv.basis * (w.PHONE_AT + Vector3(0, -0.18, 0) - eye), Vector3.UP), o_inv * eye)
		await process_frame
	await shot("phone-dropped")
	XR.test.head = head0
	await frames(4)
	var dg: Vector3 = hs.global_position
	await right_at(dg, 0.0)
	await right_at(dg, 1.0)
	await frames(10)
	check(w.hs_state == "hand" and svc.on_call(), "the grip at it where it lies: back in your hand, still on the call", w.hs_state)
	await right_at(cradle, 1.0)
	await frames(10)
	await right_at(cradle, 0.0)
	await frames(30)
	check(w.hs_state == "cradle" and not svc.on_call() and svc.r.missed == 1 and svc.r.lost == lost0 + 2 and hs.transform.is_equal_approx(w.hs_rest),
		"put back on the hook before they had finished: hung up on, they are gone", [w.hs_state, svc.r.missed, svc.r.lost - lost0])
	svc.phones.append({"n": 1, "until": svc.t + 60.0})
	var p0: int = svc.parties.filter(func(p): return p.get("phone", false)).size()
	await right_at(cradle, 1.0)
	await frames(4)
	await right_at(ear, 1.0)
	await frames(10)
	for k in 200:
		if not svc.on_call(): break
		svc.step(0.1)
		await process_frame
	await frames(20)
	var dtl = A._loops3.get("dialtone")
	check(not svc.on_call() and svc.parties.filter(func(p): return p.get("phone", false)).size() == p0 + 1 and dtl is AudioStreamPlayer3D and dtl.playing,
		"held to your ear until they have finished: they have ordered, and then it is the dial tone", [svc.on_call(), p0, dtl])
	await right_at(cradle, 1.0)
	await frames(10)
	await right_at(cradle, 0.0)
	await frames(30)
	check(w.hs_state == "cradle" and svc.r.missed == 1, "put back after, it is just hung up", [w.hs_state, svc.r.missed])

	# a tracked hand's fist grabs too
	var palm := Transform3D(Basis.looking_at(Vector3(0, -0.3, -1), Vector3.UP), pan.global_position)
	var o: Transform3D = w.xr_origin().affine_inverse()
	for g in [0.0, 1.0]:
		var hd := {"tracked": true, "hand": true, "palm": o * palm, "aim": o * palm, "tip": o * (pan.global_position + Vector3(0, 0, -0.08)), "pinch": 0.0, "grip": g,
			"stick": Vector2.ZERO, "by": false, "ax": false, "menu": false}
		XR.test.hands = [hd, controller(w.head.global_position + Vector3(-0.3, -0.7, 0.1))]
		await frames(2)
	check(svc.tool == "mozz" and w.xr_held[0] != null, "a tracked hand making a fist at the pan takes a handful", [svc.tool, w.xr_held[0] != null])
