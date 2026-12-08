extends "res://tests/bot.gd"
## The wall telephone on a screen: it rings; a tap on it lifts the handset to your ear (you see it in the corner, its
## coiled cord running back to the phone) and you have answered; the caller's voice is on the line; once they have
## ordered the handset goes back on the hook by itself. A tap on the handset (or the phone) while they are still
## talking puts it back: hung up on, they go elsewhere. Lifted with nobody calling, it is the dial tone and it goes
## back. Tapped the way a finger does: at its spot on the screen.

var w
var svc

## a tap where the kitchen point `at` shows on screen (the same ray a finger's tap casts)
func tap_at(at: Vector3) -> void:
	var px: Vector2 = w.cam.unproject_position(at)
	w._press(0, px, true)
	w._press(0, px, false)

## turn to look straight at the kitchen point `at`
func look_at_point(at: Vector3) -> void:
	var d: Vector3 = at - w.cam.global_position
	w.t_yaw = rad_to_deg(atan2(-d.x, -d.z))
	w.t_pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	await frames(40)

func phone_parties() -> int:
	return svc.parties.filter(func(p): return p.get("phone", false)).size()

## the call heard out: the service's time run on until the caller has finished
func hear_out() -> void:
	for k in 200:
		if not svc.on_call(): break
		svc.step(0.1)
		await process_frame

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
	w = svc.fp.world
	var A = root.get_node("Art")
	var hs: Node3D = w.handset
	check(hs != null and w.hs_state == "cradle", "the wall phone has its handset in the cradle", w.hs_state)
	check(w.hs_cord != null and w.hs_cord.mesh != null, "and its coiled cord", w.hs_cord)
	await look_at_point(w.PHONE_AT)
	check(w.cam.is_position_in_frustum(hs.global_position), "turned to the wall phone, it is in view", hs.global_position)

	# it rings: a tap on it lifts the handset to your ear, and you have answered
	svc.phones.append({"n": 2, "until": svc.t + 60.0})
	var b0: int = A.buzzes
	tap_at(hs.global_position)
	await frames(30)
	check(w.hs_state == "ear" and svc.on_call() and svc.phones.is_empty(), "a tap on the ringing phone lifts the handset: you have answered", [w.hs_state, svc.on_call(), svc.phones.size()])
	check(A.buzzes > b0, "you feel it lift", [b0, A.buzzes])
	var px: Vector2 = w.cam.unproject_position(hs.global_position)
	var vs: Vector2 = w.get_viewport().get_visible_rect().size
	check(w.cam.is_position_in_frustum(hs.global_position) and px.x > vs.x * 0.5 and px.y > vs.y * 0.5 and hs.global_position.distance_to(w.cam.global_position) < 0.4,
		"it is at your ear: in the corner of your view", [px, vs])
	var cab: AABB = w.hs_cord.mesh.get_aabb().grow(0.03)
	var jack: Vector3 = w.wall_phone.global_transform.affine_inverse() * (hs.global_transform * w.HS_JACK)
	check(cab.has_point(w.HS_SOCKET) and cab.has_point(jack), "its cord runs from the phone to the handset", [cab, jack])
	check(svc.busy_stop.text == "Hang up", "the busy card's button hangs up", svc.busy_stop.text)
	for k in 20:
		await process_frame
	var vo = A._loops.get("voice")
	check(vo != null and vo.playing, "the caller's voice is on the line", vo)
	await shot("at-ear")

	# heard out, they order and the handset goes back by itself
	var p0: int = phone_parties()
	await hear_out()
	check(not svc.on_call() and phone_parties() == p0 + 1, "heard out, they have ordered", [svc.on_call(), p0, phone_parties()])
	await frames(40)
	check(w.hs_state == "cradle" and hs.transform.is_equal_approx(w.hs_rest), "and the handset goes back on the hook by itself", w.hs_state)
	check(svc.r.missed == 0, "nobody lost", svc.r.missed)

	# hung up on: a tap on the handset at your ear while they are still talking
	svc.phones.append({"n": 3, "until": svc.t + 60.0})
	tap_at(hs.global_position)
	await frames(30)
	check(svc.on_call(), "it rings again and you answer", svc.on_call())
	var lost0: int = svc.r.lost
	tap_at(hs.global_position)
	await frames(40)
	check(not svc.on_call() and w.hs_state == "cradle" and svc.r.missed == 1 and svc.r.lost == lost0 + 3,
		"a tap on the handset while they are talking puts it back: hung up on, they are gone", [svc.on_call(), w.hs_state, svc.r.missed, svc.r.lost - lost0])

	# nobody calling: the dial tone, and it goes back (checked as it reaches your ear: it goes back by itself 2 s later,
	# which a slow machine's frames can outrun)
	tap_at(hs.global_position)
	await until(func(): return w.hs_state == "ear", 1.5)
	await frames(2)                                 # (the line is heard from the next frame)
	var dt = A._loops.get("dialtone")
	check(w.hs_state == "ear" and not svc.on_call() and dt != null and dt.playing, "lifted with nobody calling: the dial tone", [w.hs_state, dt])
	await until(func(): return w.hs_state == "cradle", 8.0)       # (2.3 s of the game's time; a loaded machine's frames are slow)
	check(w.hs_state == "cradle", "and it goes back", w.hs_state)

	# busy with something else, you cannot answer
	svc.phones.append({"n": 1, "until": svc.t + 60.0})
	svc.start_busy("Folding a box", 2.0, func(_f): pass)
	tap_at(hs.global_position)
	await frames(5)
	check(w.hs_state == "cradle" and not svc.on_call() and svc.phones.size() == 1, "busy with something else, the handset stays put", [w.hs_state, svc.phones.size()])
	svc.stop_busy()
	# the busy card's button hangs up too: the caller is gone
	tap_at(hs.global_position)
	await frames(20)
	check(svc.on_call(), "answered", svc.on_call())
	svc.busy_stop.pressed.emit()
	await frames(40)
	check(not svc.on_call() and svc.r.missed == 2 and w.hs_state == "cradle", "Hang up on the card: they are gone and the handset goes back", [svc.r.missed, w.hs_state])
