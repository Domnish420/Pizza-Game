extends "res://tests/bot.gd"
## The back of house at real size: the kitchen's mop bucket (Mopmate, 570 x 340, its wringer and a mop on a 1.4 m
## handle) in the back-left corner under the 6 litre foam extinguisher (its lever at 1 m), the trade carton of snap
## traps on the floor by the back door's hinge, the day's delivery inside the door. Nothing stands in anything else or
## in the walls, a tap on each goes to its own job, and the game puts them where the model scripts do.

var svc
var fw

func look_at_point(p: Vector3, fov: float) -> void:
	var d: Vector3 = p - fw.cam.global_position
	fw.t_yaw = rad_to_deg(atan2(-d.x, -d.z))
	fw.t_pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	fw.t_fov = fov
	await frames(30)

## the box round everything drawn under a node, in the world
func box_of(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if c is Node3D and not (c as Node3D).visible: continue
		if c is MeshInstance3D or c is MultiMeshInstance3D:
			var b: AABB = (c as VisualInstance3D).global_transform * (c as VisualInstance3D).get_aabb()
			if c is MeshInstance3D and (c as MeshInstance3D).mesh != null: b = mesh_box(c)
			if b.size.length() > 0.0:
				out = b if first else out.merge(b)
				first = false
		stack.append_array(c.get_children())
	return out

## the box round a mesh's own points in the world (a box round its leaning box would be bigger)
func mesh_box(mi: MeshInstance3D) -> AABB:
	var out := AABB()
	var first := true
	for si in mi.mesh.get_surface_count():
		for v in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			var p: Vector3 = mi.global_transform * v
			if first: out = AABB(p, Vector3.ZERO)
			else: out = out.expand(p)
			first = false
	return out

func apart(a: AABB, b: AABB) -> bool:
	return not a.grow(-0.002).intersects(b.grow(-0.002))

## where the model scripts put a prop (PLACES in tools/models/common.py)
func place(key: String) -> Vector3:
	var src := FileAccess.get_file_as_string("res://tools/models/common.py")
	var re := RegEx.new()
	re.compile("\\(\"%s\", \\(([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\\)\\)" % key)
	var m1 := re.search(src)
	if m1 == null: return Vector3(INF, INF, INF)
	return Vector3(float(m1.get_string(1)), float(m1.get_string(2)), float(m1.get_string(3)))

## a number set in a model script, NAME = value
func model_num(file: String, name: String) -> float:
	var src := FileAccess.get_file_as_string("res://tools/models/" + file)
	var re := RegEx.new()
	re.compile("(?m)^%s = ([-0-9.]+)" % name)
	var m1 := re.search(src)
	return float(m1.get_string(1)) if m1 != null else NAN

## the tap boxes of the jobs, in the world: job -> AABB
func tap_boxes() -> Dictionary:
	var out := {}
	var stack: Array = [fw]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		stack.append_array(c.get_children())
		if not (c is StaticBody3D and c.has_meta("act")): continue
		var act: Dictionary = c.get_meta("act")
		if act.get("kind", "") != "job": continue
		for cs in c.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
				var sz: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size
				out[act.job] = (cs as CollisionShape3D).global_transform * AABB(-sz / 2.0, sz)
	return out

func run() -> void:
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
	svc.parties.clear()
	svc.queue.clear()
	svc.door.clear()
	svc.waiters.clear()
	await frames(10)

	# the game puts them where the model scripts do (the room's shadows are baked with them there)
	for k in [["mop", fw.MOP_AT], ["trapbox", fw.TRAPS_AT], ["crates", fw.CRATES_AT]]:
		check(place(k[0]).is_equal_approx(k[1]), "the %s where the model scripts have it" % k[0], [place(k[0]), k[1]])

	# real sizes
	var mop := box_of(fw.job_nodes.clean_boh)
	check(absf(mop.size.x - 0.57) < 0.02 and absf(mop.size.z - 0.34) < 0.02, "the mop bucket: 570 x 340 (the mop leans inside it)", mop.size)
	check(mop.end.y > 1.55 and mop.end.y < 1.75, "the mop's 1.4 m handle standing in the wringer", snappedf(mop.end.y, 0.01))
	var rim := model_num("props.py", "MOP_RIM")
	var top := model_num("props.py", "MOP_TOP")
	check(absf(rim - 0.43) < 0.03 and absf(top - 0.82) < 0.02, "its rim at 430 on castors, the wringer's lever at 820", [rim, top])
	var trap := box_of(fw.job_nodes.traps)
	check(absf(trap.size.x - 0.24) < 0.01 and trap.size.z < 0.14 and trap.size.y < 0.2, "a carton of twelve snap traps: 240 x 110 x 100 (its lid up)", trap.size)
	var ext_r := model_num("rooms.py", "EXT_R")
	var src := FileAccess.get_file_as_string("res://tools/models/rooms.py")
	var re := RegEx.new()
	re.compile("_extinguisher\\(\\(([-0-9.]+), ([0-9.]+),")
	var em := re.search(src)
	var ext := Vector2(float(em.get_string(1)), float(em.get_string(2))) if em != null else Vector2(INF, INF)
	check(absf(ext_r - 0.08) < 0.005, "the extinguisher 160 across (6 litre foam)", ext_r)
	check(ext.y > rim + 0.04 and absf(ext.y + 0.52 - 1.0) < 0.05, "on the wall over the bucket, its lever at about 1 m", [ext, rim])
	check(ext.x - ext_r > -1.62 and ext.x + ext_r < mop.end.x, "over the bucket, clear of the side wall", [ext.x, mop.end.x])

	# nothing stands in anything else, or in the walls
	fw.crates.visible = true
	# (the bucket up to its rim; the wringer and the mop above it at its +X end)
	var bucket := mop.intersection(AABB(Vector3(-9, -1, -9), Vector3(18, 1.0 + rim + 0.006, 18)))
	var wringer := AABB(Vector3(mop.end.x - 0.3, rim, mop.position.z), Vector3(0.3, mop.end.y - rim, mop.size.z))
	var things := {"bucket": bucket, "wringer and mop": wringer, "traps": trap, "crates": box_of(fw.crates), "fridge": box_of(fw.job_nodes.stores),
		"dry": box_of(fw.job_nodes.dry), "bundle": box_of(fw.job_nodes.boxes_flat),
		"prep counter": AABB(Vector3(-1.63, 0.0, -1.1), Vector3(0.6, 0.92, 1.3)),
		"door frame (hinge)": AABB(Vector3(-1.63, 0.0, 0.33), Vector3(0.03, 2.02, 0.03)),
		"door frame (latch)": AABB(Vector3(-1.63, 0.0, 1.14), Vector3(0.03, 2.02, 0.03)),
		"extinguisher": AABB(Vector3(ext.x - ext_r, ext.y, 1.28 - 0.025 - 2.0 * ext_r), Vector3(2.0 * ext_r + 0.1, 0.52, 2.0 * ext_r + 0.025))}
	var keys: Array = things.keys()
	var clash: Array = []
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			if keys[i] == "bucket" and keys[j] == "wringer and mop": continue      # (one clamped on the other)
			if not apart(things[keys[i]], things[keys[j]]): clash.append([keys[i], keys[j]])
	check(clash.is_empty(), "nothing in anything else in the back of house", clash)
	var inside := AABB(Vector3(-1.621, -0.01, -1.13), Vector3(3.242, 2.27, 2.411))
	var out: Array = []
	for k in ["bucket", "wringer and mop", "traps", "crates"]:
		if not inside.encloses(things[k]): out.append(k)
	check(out.is_empty(), "all of it inside the walls", out)
	check(mop.position.y > -0.001 and mop.position.y < 0.005 and trap.position.y > -0.001 and trap.position.y < 0.005, "the bucket and the carton on the floor", [mop.position.y, trap.position.y])
	fw._sync_jobs()

	# a tap on each goes to its own job
	var taps := tap_boxes()
	var mixed: Array = []
	for a in ["clean_boh", "traps", "crates"]:
		check(taps.has(a), "the %s has a tap box" % a, taps.keys())
		for b in taps:
			if b != a and taps.has(a) and not apart(taps[a], taps[b]): mixed.append([a, b])
	check(mixed.is_empty(), "no tap box over another job's", mixed)

	# screenshots
	fw.goto("prep")              # (from the stores the fridge is in the way)
	await frames(40)
	await look_at_point(Vector3(-1.3, 0.6, 1.1), 64.0)
	await shot("mop_corner")
	fw.goto("stores")
	await frames(40)
	await look_at_point(Vector3(-1.4, 0.1, 0.35), 50.0)
	await shot("traps_door")
