extends "res://tests/bot.gd"
## The people move: every customer, the rider and the crew are one skinned mesh on one skeleton (the Universal
## Animation Library's 65 bones and a mouth, each lying along that person's own limbs), and the shared moves play on all of them
## (PeopleAnim): standing, ordering, walking, impatient, paying, picking up their order, sitting down, at the table,
## eating, carrying a pizza box away, the rider on the phone, nodding and shaking the head. Each body keeps its own
## proportions: the hips' moves are scaled to its legs. Screenshots of the whole cast in each move, in a studio.

const CAST := ["customer.0", "customer.1", "customer.2", "customer.3", "customer.4", "customer.5", "rider",
	"staff.marco", "staff.luca"]
const MOVES := ["Idle", "Idle_Talking", "Walk", "Idle_FoldArms", "Interact", "PickUp_Table", "Sitting_Enter",
	"Sitting_Idle", "Sitting_Talking", "Sitting_Eat", "Sitting_Exit", "Walk_Carry", "Idle_TalkingPhone", "Yes",
	"Idle_No", "Consume"]

var figs := []

## a model's colours (its vertex colours, as the game shades it)
func colour(n: Node) -> void:
	if n is MeshInstance3D and n.mesh is ArrayMesh:
		for s in n.mesh.get_surface_count():
			var mt = n.get_active_material(s)
			if mt is BaseMaterial3D and n.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR: mt.vertex_color_use_as_albedo = true
	for c in n.get_children(): colour(c)

func pose(move: String, at: float) -> void:
	for e in figs:
		e.ap.play(move, 0.0)
		e.ap.seek(e.ap.current_animation_length * at, true)

func bone_at(e: Dictionary, bone: String) -> Vector3:
	var sk: Skeleton3D = e.sk
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin

func run() -> void:
	var PA = load("res://scripts/fp/people_anim.gd")
	var lib: AnimationLibrary = PA.library()
	check(lib != null, "the shared moves load", lib)
	if lib == null: return
	var have: Array = MOVES.filter(func(mv): return lib.has_animation(mv))
	check(have.size() == MOVES.size(), "with every move the people use", lib.get_animation_list())
	var a: Animation = lib.get_animation("Walk")
	var pos := 0
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D: pos += 1
	check(pos == 1 and a.loop_mode == Animation.LOOP_LINEAR, "only turns and the hips' height; walking loops", [pos, a.loop_mode])

	# the studio: the cast in a row, a warm light, a camera in front
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d8cbb4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff1dc")
	env.environment.ambient_light_energy = 0.7
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 25, 0)
	sun.light_energy = 1.1
	w.add_child(sun)
	var floor_m := MeshInstance3D.new()
	floor_m.mesh = PlaneMesh.new()
	floor_m.mesh.size = Vector2(12, 6)
	w.add_child(floor_m)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(0, 1.25, 6.3)
	cam.fov = 48
	cam.look_at(Vector3(0, 0.82, 0))
	cam.current = true
	var A = root.get_node("Art")
	for i in CAST.size():
		var f: Node3D = A.model("fp." + CAST[i])
		check(f != null, "%s has a model" % CAST[i])
		if f == null: continue
		w.add_child(f)
		colour(f)
		f.position = Vector3((i - (CAST.size() - 1) / 2.0) * 0.82, 0, 0)
		var sk: Skeleton3D = PA.skeleton(f)
		var mi: Array = f.find_children("*", "MeshInstance3D", true, false)
		check(sk != null and sk.get_bone_count() == 66 and sk.find_bone("mouth") >= 0 and mi.size() == 1 and mi[0].skin != null,
			"%s: one skinned mesh on the skeleton (the library's 65 bones and the mouth)" % CAST[i], [sk.get_bone_count() if sk else 0, mi.size()])
		if mi.size() > 0: check(mi[0].mesh.get_surface_count() <= 4, "  in a few draw calls", mi[0].mesh.get_surface_count())
		var ap: AnimationPlayer = PA.attach(f)
		check(ap != null, "  and the moves", ap)
		if ap != null: figs.append({"key": CAST[i], "f": f, "ap": ap, "sk": sk})
	if figs.size() != CAST.size(): return

	# standing: the feet on the floor, the head at their height
	pose("Idle", 0.3)
	await frames(3)
	for e in figs:
		var foot := bone_at(e, "foot_l")
		var head := bone_at(e, "Head")
		e.stand_hips = bone_at(e, "pelvis").y
		check(foot.y > 0.04 and foot.y < 0.2 and head.y > 0.8, "%s stands on its feet" % e.key, [snapped(foot.y, 0.01), snapped(head.y, 0.01)])
	await shot("Idle")
	# walking: the feet take turns in front
	for e in figs:
		e.ap.play("Walk", 0.0)
		e.ap.seek(0.0, true)
	await frames(2)
	var d0: Array = figs.map(func(e): return bone_at(e, "foot_l").z - bone_at(e, "foot_r").z)
	for e in figs: e.ap.seek(e.ap.current_animation_length * 0.5, true)
	await frames(2)
	for i in figs.size():
		var d1: float = bone_at(figs[i], "foot_l").z - bone_at(figs[i], "foot_r").z
		check(sign(d1) != sign(d0[i]) and absf(d1 - d0[i]) > 0.06, "%s walks: left foot, right foot" % figs[i].key, [snapped(d0[i], 0.01), snapped(d1, 0.01)])
	# sitting: the hips come down to a seat at the height of the knees
	pose("Sitting_Idle", 0.3)
	await frames(3)
	for e in figs:
		var hips := bone_at(e, "pelvis").y
		var knee := bone_at(e, "calf_l").y
		check(hips < e.stand_hips * 0.75 and absf(hips - knee) < e.stand_hips * 0.3, "%s sits down" % e.key, [snapped(e.stand_hips, 0.01), snapped(hips, 0.01), snapped(knee, 0.01)])
	# on the phone: a hand at the head
	pose("Idle_TalkingPhone", 0.4)
	await frames(3)
	for e in figs:
		var hd := bone_at(e, "Head")
		var near: float = min(bone_at(e, "hand_r").distance_to(hd), bone_at(e, "hand_l").distance_to(hd))
		check(near < 0.35, "%s on the phone: a hand at the head" % e.key, snapped(near, 0.01))
	for mv in MOVES:
		pose(mv, 0.45)
		await shot(mv)
	w.free()
	figs = []
	await in_game()

# ---------- in the game: a service in the dining room ----------
var svc
var fw

func party(type: String, n: int, look: int) -> Dictionary:
	svc.pid += 1
	var p := {"id": svc.pid, "type": type, "n": n, "pos": svc.L.spawn, "target": svc.L.spawn, "state": "", "pat": 50.0, "max": 55.0,
		"tks": [], "got": 0, "items": [], "waits": [], "table": -1, "timer": 0.0, "gone": false, "look": look, "hue": 0.3,
		"nobox": false, "want_x": 0, "got_x": 0, "xitems": [], "drinks": []}
	svc.parties.append(p)
	return p

## the service's people moved on for `sec` (its own clock stopped, so nothing else happens), the room keeping up
func walk(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	var last := t0
	while last - t0 < sec * 1000.0:
		await process_frame
		var now := Time.get_ticks_msec()
		for p in svc.parties: p.pos = p.pos.move_toward(p.target, 170 * (now - last) / 1000.0)
		last = now

func who(p: Dictionary, i: int = 0) -> Dictionary:
	return fw.people[p.id].who[i] if fw.people.has(p.id) else {}

func fig(p: Dictionary, i: int = 0) -> Node3D:
	return fw.people[p.id].figs[i]

func move_of(p: Dictionary, i: int = 0) -> String:
	var mm := who(p, i)
	return String(mm.ap.current_animation) if mm.has("ap") else ""

func at(mm: Dictionary, bone: String) -> Vector3:
	var sk: Skeleton3D = mm.sk
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin

## a bone as the figure is drawn: after the head's turn toward you and the arm's reach to the mouth (the modifiers'
## poses only hold while the skeleton updates, so they are caught then)
func drawn(mm: Dictionary, bone: String) -> Transform3D:
	var sk: Skeleton3D = mm.sk
	if not mm.has("drawn"):
		mm.drawn = {}
		sk.skeleton_updated.connect(func():
			for b in ["Head", "hand_l", "mouth"]: mm.drawn[b] = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)))
	return mm.drawn.get(bone, sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)))

## how far the face turns from you (degrees), as drawn
func off_you(mm: Dictionary) -> float:
	var hd := drawn(mm, "Head")
	var to_you: Vector3 = fw._head_at() - hd.origin
	return absf(rad_to_deg(Vector2(hd.basis.z.x, hd.basis.z.z).angle_to(Vector2(to_you.x, to_you.z))))

## how far a body faces from you (degrees)
func body_off(f: Node3D) -> float:
	var to_you: Vector3 = fw._head_at() - f.global_position
	return absf(rad_to_deg(Vector2(f.global_basis.z.x, f.global_basis.z.z).angle_to(Vector2(to_you.x, to_you.z))))

## turn to look at a point in the room, zoomed in
func look_at_point(p: Vector3, fov: float) -> void:
	var d: Vector3 = p - fw.cam.global_position
	fw.t_yaw = rad_to_deg(atan2(-d.x, -d.z))
	fw.t_pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	fw.t_fov = fov
	await frames(30)

func in_game() -> void:
	G.new_game()
	G.s.venue = 3
	G.s.tables = 4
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
	fw = svc.fp.world
	check(fw.dine, "a dining room", fw.dine)
	svc.parties.clear()
	svc.queue.clear()
	svc.door.clear()
	svc.waiters.clear()
	fw.goto("front")

	# a takeaway customer walks in, faces the way they go, and comes to the counter to order
	var tk := party("take", 1, 3)
	svc.queue.append(tk)
	tk.state = "queue"
	tk.target = svc.q_pos(0)
	await walk(0.6)
	var mm := who(tk)
	check(not mm.is_empty() and mm.has("ap"), "a customer comes in with the moves", mm.keys())
	if not mm.has("ap"): return
	drawn(mm, "Head")
	var mv := move_of(tk)
	check(mv == "Walk" and mm.ap.speed_scale > 0.5, "walking in", [mv, snapped(mm.ap.speed_scale, 0.01), snapped(mm.speed, 0.01)])
	var heading: Vector3 = fw._to3d(tk.target) - fig(tk).global_position
	var fwd: Vector3 = fig(tk).global_basis.z
	check(rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(heading.x, heading.z))) < 30.0, "facing the way they walk", [fwd, heading])
	await walk(4.0)
	await until(func(): return fw._to3d(tk.pos).distance_to(fig(tk).global_position) < 0.2 and mm.speed < 0.1, 15.0)
	await wait(1.2)
	mv = move_of(tk)
	check(mv == "Idle_Talking", "at the counter, ordering: talking", mv)
	check(off_you(mm) < 20.0 and mm.look.influence > 0.9, "and looking at you", [snapped(off_you(mm), 1), snapped(mm.look.influence, 0.01)])
	await shot("game_order")
	tk.pat = tk.max * 0.3
	svc.queue.erase(tk)
	svc.waiters.append(tk)
	tk.state = "wait"
	await wait(0.8)
	check(move_of(tk) in ["Yes", "Idle_FoldArms"], "their order taken they nod; waiting too long, arms folded", move_of(tk))
	await until(func(): return move_of(tk) == "Idle_FoldArms", 4.0)
	check(move_of(tk) == "Idle_FoldArms", "impatient: arms folded", move_of(tk))

	# a party of three comes in and is shown to a table: each walks to a chair, sits down, the hips on the seat
	var dn := party("dine", 3, 1)
	svc.door.append(dn)
	dn.state = "door"
	dn.target = svc.d_pos(0)
	await walk(4.0)
	var tbl: Dictionary = svc.tables[0]
	svc.door.erase(dn)
	tbl.party = dn
	dn.table = 0
	dn.state = "sit"
	dn.timer = 99.0
	dn.target = tbl.pos
	await walk(3.0)
	await until(func(): return [0, 1, 2].all(func(i): return who(dn, i).sat), 15.0)
	await wait(2.5)
	var tb_at: Vector3 = fw._to3d(svc.tables[dn.table].pos)
	for i in 3:
		var w2 := who(dn, i)
		var hips := at(w2, "pelvis")
		var seat := Vector2(fw.SEAT_OUT, 0).rotated(i * PI / 2.0)
		var chair := tb_at + Vector3(seat.x, 0, seat.y)
		check(w2.sat and move_of(dn, i).begins_with("Sitting") and absf(hips.y - 0.53) < 0.08 and Vector2(hips.x - chair.x, hips.z - chair.z).length() < 0.12,
			"guest %d sits on a chair, facing the table" % i, [w2.sat, move_of(dn, i), snapped(hips, Vector3.ONE * 0.01), snapped(chair, Vector3.ONE * 0.01)])
	await look_at_point(tb_at + Vector3(0, 0.6, 0), 30.0)
	await shot("game_seated")
	# ready to order: they look round at you (the one sitting most your way: a head turns so far)
	var best := 0
	for i in 3:
		if body_off(fig(dn, i)) < body_off(fig(dn, best)): best = i
	var gb := who(dn, best)
	var off0 := off_you(gb)
	dn.state = "ask"
	await wait(2.0)
	check(move_of(dn, best) == "Sitting_Talking" and gb.look.influence > 0.9 and (off_you(gb) < 15.0 or off0 - off_you(gb) > 45.0),
		"ready to order: talking, the head turned to you", [move_of(dn, best), snapped(gb.look.influence, 0.01), snapped(body_off(fig(dn, best)), 1), snapped(off0, 1), snapped(off_you(gb), 1)])
	# eating: a bite now and then, the hand to the mouth
	dn.state = "eat"
	var bit := 0.0
	var near := 9.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await process_frame
		for i in 3:
			var w2 := who(dn, i)
			if w2.bite == null: continue
			bit = maxf(bit, w2.bite.influence)
			drawn(w2, "mouth")
			if w2.bite.influence > 0.95 and w2.drawn.has("mouth"):
				near = minf(near, drawn(w2, "hand_l").origin.distance_to(drawn(w2, "mouth").origin))
				if near < 0.12 and out != "" and not FileAccess.file_exists(out.path_join("game_eat.png")): await shot("game_eat", 1)
	check(bit > 0.95 and near < 0.12, "eating: they take bites, the hand comes up to the mouth", [snapped(bit, 0.01), snapped(near, 0.01)])
	fw.goto("front")
	fw.t_fov = 74.0
	# they go: up from the chairs, then out of the door
	svc.leave(dn)
	dn.target = svc.L.spawn
	await wait(0.4)
	check(move_of(dn) == "Sitting_Exit", "getting up to go", move_of(dn))
	await walk(3.0)
	check(move_of(dn) == "Walk", "and walking out", move_of(dn))
	svc.parties.erase(dn)
	await until(func(): return not fw.people.has(dn.id), 20.0)
	check(not fw.people.has(dn.id), "out of the door, gone", fw.people.has(dn.id))

	# the takeaway handed over: they take it, and carry it out in both hands
	tk.got = 1
	svc.leave(tk)
	tk.target = svc.L.spawn
	await wait(0.5)
	check(move_of(tk) == "Interact", "taking their pizza", move_of(tk))
	# (walking on until the hand-over has played out: on a loaded machine its frames come slowly)
	var t_end := Time.get_ticks_msec() + 8000
	await walk(1.0)
	while move_of(tk) != "Walk_Carry" and Time.get_ticks_msec() < t_end: await walk(0.2)
	var e: Dictionary = fw.people[tk.id]
	var box_ok: bool = e.has("box") and e.box.visible
	var gap := -1.0
	if box_ok:
		var mid: Vector3 = (at(mm, "hand_l") + at(mm, "hand_r")) * 0.5
		gap = e.box.global_position.distance_to(mid)
		box_ok = gap < 0.1
	check(move_of(tk) == "Walk_Carry" and box_ok, "carrying the box out in both hands", [move_of(tk), e.has("box"), snapped(gap, 0.01)])
	await shot("game_carry")

	# the delivery rider waits at the counter on the phone
	var rd := party("deliv", 1, 0)
	rd.app = true
	rd.state = "rider"
	rd.pos = svc.L.win + Vector2(60, 10)
	rd.target = rd.pos
	await wait(1.5)
	check(move_of(rd) == "Idle_TalkingPhone", "the rider waits on the phone", move_of(rd))
	await shot("game_rider")

	# the crew: Marco by the pass follows you with his eyes; Luca works, reaching for things and picking them up
	fw._staff_member("staff.marco", Vector3(2.15, 0.0, -1.95), "marco")
	fw._staff_member("staff.luca", Vector3(-1.02, 0.0, 0.38), "luca")
	var mc: Dictionary = fw.staff[-2].m
	var lc: Dictionary = fw.staff[-1].m
	check(mc.has("ap") and lc.has("ap"), "the crew have the moves", [mc.keys().size(), lc.keys().size()])
	if not mc.has("ap") or not lc.has("ap"): return
	drawn(mc, "Head")
	var worked := {}
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 7000:
		await process_frame
		worked[String(lc.ap.current_animation)] = true
	check(String(mc.ap.current_animation) in ["Idle", "Idle_FoldArms", "Idle_Talking"] and mc.look.influence > 0.8 and off_you(mc) < 25.0,
		"Marco stands by, his eyes on you", [mc.ap.current_animation, snapped(mc.look.influence, 0.01), snapped(off_you(mc), 1)])
	check(worked.has("Interact") or worked.has("PickUp_Table"), "Luca works", worked.keys())
