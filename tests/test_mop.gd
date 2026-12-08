extends "res://tests/bot.gd"
## Mopping the real floor, in a headset (a stand-in): the kitchen's dirt is on the floor where you walk, a patch for
## each 5% it is under clean (the same places all day). The grip at the mop's handle takes it out of its bucket (a
## clean's worth of detergent goes in the water); its head goes on the floor out in front of your hand, the handle up
## through your fist; pushed back and forth over the patches it lifts them (you feel it). Let go and it is back in its
## bucket, and the kitchen is as clean as the dirt you got up says.

var XR
var w

## a controller at the kitchen point `at`, pointing forward and down (toward the counter, -Z), its grip as given
func controller(at: Vector3, grip: float = 0.0) -> Dictionary:
	var g: Transform3D = w.xr_origin().affine_inverse() * Transform3D(Basis.looking_at(Vector3(0, -0.6, -1), Vector3.UP), at)
	return {"tracked": true, "aim": g, "palm": g, "pinch": 0.0, "grip": grip, "stick": Vector2.ZERO, "by": false, "ax": false, "menu": false}

## the right hand with its palm (the model's palm) at `at`
func right_at(at: Vector3, grip: float) -> void:
	var off: Vector3 = Vector3.ZERO
	if w.xr_hands[0] is Node3D: off = w.xr_hands[0].palm() - w.xr_hands[0].global_position
	XR.test.hands = [controller(at - off, grip), {"tracked": false}]
	await frames(2)

## the stand-in head at the kitchen point `eye`, looking at `at`
func look(eye: Vector3, at: Vector3) -> void:
	XR.test.head = w.xr_origin().affine_inverse() * Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)

## the mop lifted off the floor, carried and put down with its head at the floor point `at`
func lift_to(at: Vector3) -> void:
	var reach: Vector3 = w.xr_hands[0].palm() - w._mop_head(0)       # (its head on the floor)
	await right_at(w.xr_hands[0].palm() + Vector3(0, 0.35, 0), 1.0)
	await right_at(at + reach + Vector3(0, 0.35, 0), 1.0)
	await right_at(at + reach, 1.0)

## the mop's head moved to the floor point `at` (the hand moved by as much), the grip held
func head_to(at: Vector3) -> void:
	for k in 2:
		var hd = w._mop_head(0)
		if hd == null: return
		await right_at(w.xr_hands[0].palm() + (at - hd) * Vector3(1, 0, 1), 1.0)

func run() -> void:
	G.new_game()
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
	svc.parties.clear()
	svc.queue.clear()

	# the dirt on the floor: as dirty as the kitchen is
	G.s.clean.boh = 40.0
	w._sync_jobs()
	await frames(2)
	var fd = w.floor_dirt
	check(fd != null and fd.showing() == 12, "a dirty kitchen (40%) has twelve patches of dirt on the floor", fd.showing() if fd != null else -1)
	var off: Array = []
	for sp in fd.spots:
		var p: Vector2 = sp.pos
		var inside: bool = p.x - sp.r > -1.0 and p.x + sp.r < 0.82 and p.y - sp.r > -0.4 and p.y + sp.r < 0.47
		if not inside: off.append(p)
	check(off.is_empty(), "the patches on the floor you walk on, clear of the counters", off)
	look(Vector3(0.1, 1.6, 0.75), Vector3(-0.1, 0.0, -0.05))
	await frames(4)
	await shot("dirty_floor")
	var where: Array = fd.spots.map(func(sp): return sp.pos)
	G.s.clean.boh = 30.0
	w._sync_jobs()
	check(fd.showing() == 14 and fd.spots.slice(0, 12).map(func(sp): return sp.pos) == where, "dirtier: more patches, the first where they were", fd.showing())
	G.s.clean.boh = 40.0
	w._sync_jobs()

	# the mop out of its bucket
	var rest_parent: Node = w.mop_rest.parent
	var mop: Node3D = w.mop_rest.node
	var soap0: float = S.have("sanitiser")
	var handle: Vector3 = mop.global_transform * Vector3(0, 0.9, 0)
	look(Vector3(0, 1.6, 0), handle)
	await right_at(handle, 0.0)
	await right_at(handle, 1.0)
	await frames(2)
	check(w.xr_held[0] != null and w.xr_held[0].kind == "mop" and mop.get_parent() != rest_parent, "the grip at the handle takes the mop out of its bucket", w.xr_held[0])
	check(S.have("sanitiser") < soap0, "the detergent goes in the water", [soap0, S.have("sanitiser")])

	# its head on the floor in front of your hand, the handle up through your fist
	await right_at(Vector3(0.0, 0.95, 0.5), 1.0)
	await frames(2)
	var hd: Vector3 = w._mop_head(0)
	var palm: Vector3 = w.xr_hands[0].palm()
	check(absf(hd.y) < 0.01 and hd.z < palm.z - 0.2, "its head on the floor out in front of your hand", [hd, palm])
	var up: Vector3 = mop.global_transform.basis.y.normalized()
	var to_hand: Vector3 = (palm - hd).normalized()
	check(up.dot(to_hand) > 0.99, "the handle up through your fist", up.dot(to_hand))

	# back and forth over each patch
	var dirt0: float = fd.total()
	var sp0 = fd.spots[0]
	var pulses0: int = int(XR.test.get("pulses", 0))
	var order: Array = range(fd.spots.size())
	var front: int = 0                     # the patch nearest the counter (room to stand behind it): mopped halfway through
	var lifted: Array = []
	for n in order:
		var c := Vector3(fd.spots[n].pos.x, 0.0, fd.spots[n].pos.y)
		var t0: float = fd.total()
		await lift_to(c + Vector3(-0.18, 0, 0))
		lifted.append(fd.total() - t0)
		for k in 3:
			await head_to(c + Vector3(0.18, 0, 0))
			if n == front and k == 0:          # what you see: one pass over a patch, the others still to do
				look(Vector3(c.x + 0.1, 1.62, minf(c.z + 0.8, 0.3)), c + Vector3(0, 0.2, 0.1))
				await frames(4)
				await shot("mopping")
				check(absf(float(fd.spots[n].hp) - 0.5) < 0.2, "one pass over a patch lifts about half of it", fd.spots[n].hp)
			await head_to(c + Vector3(-0.18, 0, 0))
	check(lifted.all(func(d): return absf(d) < 0.001), "lifted from one patch to the next, it leaves the floor alone", lifted)
	check(fd.total() < dirt0 * 0.25, "mopped over, the dirt comes up", [snappedf(dirt0, 0.01), snappedf(fd.total(), 0.01)])
	check(float(sp0.hp) < 0.5, "a patch it went over has faded", sp0.hp)
	check(int(XR.test.get("pulses", 0)) > pulses0 + 10, "you feel the mop on the dirt", [pulses0, XR.test.get("pulses", 0)])

	# let go: back in its bucket, and the kitchen as clean as you got it
	await right_at(w.xr_hands[0].palm(), 0.0)
	await frames(2)
	check(w.xr_held[0] == null and mop.get_parent() == rest_parent and mop.transform.is_equal_approx(w.mop_rest.xform), "let go, the mop is back in its bucket", mop.get_parent())
	check(H.level("boh") > 85.0, "the kitchen clean again (from 40%)", H.level("boh"))
	check(fd.showing() <= 2, "and its floor", fd.showing())
	XR.test = {}
