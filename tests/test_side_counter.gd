extends "res://tests/bot.gd"
## The side counter at real size: a 500 x 500 board, the 18-inch heated pass (a 450 x 300 shelf under a 457 strip warmer)
## along the right wall, three 400 x 300 x 100 dough boxes proving at the counter's end and one open on the bench with
## the balls ready in it, the folded 12-inch boxes (318 x 318 x 44) stacked one on another on the shelf above (as many
## as are folded), the flat ones in a bundle on edge by the dry store (3 mm a box). Nothing stands in anything else:
## the ladles hang clear of the pass and of each other, the tablet and the phone clear of the pass and the dough.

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
			if b.size.length() > 0.0:
				out = b if first else out.merge(b)
				first = false
		stack.append_array(c.get_children())
	return out

func apart(a: AABB, b: AABB) -> bool:
	return not a.grow(-0.002).intersects(b.grow(-0.002))

## the side counter's numbers in the model scripts (tools/models/common.py), which the game has to follow
func model_consts() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://tools/models/common.py")
	var out := {}
	var re := RegEx.new()
	re.compile("BOARD = \\(([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\\)")
	var m1 := re.search(src)
	if m1 != null: out.board = Vector3(float(m1.get_string(1)), float(m1.get_string(2)), float(m1.get_string(3)))
	re.compile("LADLE_X = \\{([^}]*)\\}")
	var m2 := re.search(src)
	if m2 != null:
		var d := {}
		for kv in m2.get_string(1).split(","):
			var p := kv.split(":")
			d[int(p[0])] = float(p[1])
		out.ladles = d
	return out

func run() -> void:
	G.new_game()
	G.s.venue = 3
	G.s.tables = 4
	for oz in [1, 2, 3, 4, 6, 8]:
		if E.ladles(oz) == 0: E.add("ladle_%d" % oz, 1)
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

	# the game follows the model scripts
	var mc := model_consts()
	check(mc.has("board") and (mc.board as Vector3).is_equal_approx(fw.BOARD_AT), "the board where the model has it", [mc.get("board"), fw.BOARD_AT])
	check(mc.has("ladles") and mc.ladles == fw.LADLE_X, "each ladle on its hook", mc.get("ladles"))

	# real sizes
	var pb := box_of(fw.job_nodes.pass)
	check(absf(pb.size.z - 0.457) < 0.01 and absf(pb.size.x - 0.3) < 0.015, "the pass: an 18-inch warmer over a shelf 300 deep", pb.size)
	check(pb.size.y > 0.45 and pb.size.y < 0.52, "its strip warmer 350 over the shelf", snappedf(pb.size.y, 0.01))
	var st := box_of(fw.job_nodes.dough_trays)
	check(absf(st.size.x - 0.3) < 0.02 and absf(st.size.z - 0.4) < 0.02 and absf(st.size.y - 0.31) < 0.02, "three 400 x 300 x 100 dough boxes stacked", st.size)
	var tr := box_of(fw.job_nodes.dough_tray)
	check(absf(tr.size.x - 0.4) < 0.025 and absf(tr.size.z - 0.3) < 0.02 and tr.size.y < 0.12, "the open dough box on the bench: 400 x 300", tr.size)
	var one: MultiMesh = fw.job_nodes.boxes_folded.multimesh
	var bxa: AABB = one.mesh.get_aabb()
	check(absf(bxa.size.x - 0.318) < 0.006 and absf(bxa.size.z - 0.318) < 0.006 and absf(bxa.size.y - 0.044) < 0.004, "a folded 12-inch box: 318 x 318 x 44", bxa.size)
	var bb := box_of(fw.job_nodes.boxes_flat)
	check(absf(bb.size.z - 0.8) < 0.02 and absf(bb.size.y - 0.5) < 0.02, "the flat boxes: 800 x 500 blanks, on edge", bb.size)

	# how many there are, as you see them
	G.s.folded = 7
	if S.have("box") < 50: S.add("box", 50 - S.have("box"), 2, 1.0)
	fw._sync_jobs()
	await frames(2)
	check(one.visible_instance_count == 7, "seven folded boxes, seven on the shelf", one.visible_instance_count)
	var shelf_top: float = fw.BOXES_AT.y
	var col := box_of(fw.job_nodes.boxes_folded)
	check(absf(col.end.y - (shelf_top + 7 * fw.BOX_H)) < 0.004, "stacked one on another: 7 x 44 mm", snappedf(col.end.y - shelf_top, 0.001))
	G.s.folded = 40
	fw._sync_jobs()
	check(one.visible_instance_count == 2 * fw.BOX_COL, "two full columns at most (under the ceiling)", one.visible_instance_count)
	col = box_of(fw.job_nodes.boxes_folded)
	check(col.end.y < 2.25, "under the ceiling", snappedf(col.end.y, 0.01))
	var flat: float = S.have("box")
	bb = box_of(fw.job_nodes.boxes_flat)
	check(absf(bb.size.x - flat * fw.BLANK_T) < 0.01, "the bundle 3 mm a flat box (and its straps)", [flat, snappedf(bb.size.x, 0.001)])
	var ready := 0
	for sty in G.menu_doughs(G.menu_now()): ready += S.dough_ready(sty)
	var balls: MultiMesh = fw.job_nodes.dough_balls.multimesh
	check(balls.visible_instance_count == mini(ready, 6), "the balls ready in the open box", [ready, balls.visible_instance_count])

	# nothing stands in anything else
	var board := AABB(fw.BOARD_AT - Vector3(0.25, 0.015, 0.25), Vector3(0.5, 0.03, 0.5))
	# (the pass's shelf stands on the counter; its warmer reaches over the dough boxes, 10 cm above their lid)
	var pshelf := AABB(Vector3(pb.position.x, 0.92, fw.PASS_AT.z - 0.2), Vector3(pb.size.x, 0.07, 0.4))
	var pwarm := AABB(Vector3(pb.position.x, pb.end.y - 0.085, pb.position.z), Vector3(pb.size.x, 0.085, pb.size.z))
	check(pwarm.position.y - st.end.y > 0.08, "the warmer clear over the dough", snappedf(pwarm.position.y - st.end.y, 0.01))
	var things := {"board": board, "pass": pshelf, "warmer": pwarm, "trays": st, "tray": tr, "shelf": box_of(fw.job_nodes.boxes).intersection(AABB(Vector3(-9, fw.BOXES_AT.y - 0.025, -9), Vector3(18, 9, 18))),
		"tablet": box_of(fw.app_tablet), "phone": box_of(fw.wall_phone)}
	var lad: Array = fw.ladle_root.get_children()
	check(lad.size() == 6, "all six ladles hanging", lad.size())
	for l in lad: things["ladle%d" % lad.find(l)] = box_of(l)
	var keys: Array = things.keys()
	var clash: Array = []
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			if not apart(things[keys[i]], things[keys[j]]): clash.append([keys[i], keys[j]])
	check(clash.is_empty(), "nothing in anything else on the side counter", clash)
	var counter_top := AABB(Vector3(0.8, 0.9, -1.13), Vector3(0.84, 0.02, 0.86))
	check(counter_top.encloses(AABB(st.position * Vector3(1, 0, 1) + Vector3(0, 0.905, 0), Vector3(st.size.x, 0.001, st.size.z))) and counter_top.encloses(AABB(pshelf.position * Vector3(1, 0, 1) + Vector3(0, 0.905, 0), Vector3(pshelf.size.x, 0.001, pshelf.size.z))),
		"the pass and the dough on the side counter, not over its edge", [st, pshelf])
	check(pb.position.z > -1.09 and box_of(fw.job_nodes.boxes).position.z > -1.095, "the pass and the shelf in front of the wall", [pb.position.z])
	check(tr.position.z > -0.87 and tr.end.z < -0.32 and tr.end.x < 0.815 and tr.position.x > 0.3, "the open box on the bench, in front of the rail", tr)

	# screenshots
	fw.goto("board")
	await frames(40)
	await shot("board")
	await look_at_point(Vector3(1.25, 1.25, -0.75), 70.0)
	await shot("side_counter")
	await look_at_point(Vector3(-0.2, 0.4, 0.86), 60.0)
	await shot("flat_boxes")
