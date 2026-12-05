class_name VRHand
extends Node3D
## One of your hands in a headset: the rigged hand model (tools/models/people.py, "hand.rig.right" / ".left": a skeleton
## whose bones are named as OpenXR's hand joints, a skinned mesh on it).
##
## Placed on a controller, it holds the controller the way your hand does: the model's origin is where the handle sits
## in a closed fist, which is where OpenXR's grip pose is, turned palm-in (on_grip). Its fingers then follow the
## buttons: the trigger curls the index finger, the grip the other three, and the thumb comes in as you squeeze
## (curl). With hand tracking it sits on your real palm (on_palm) and every finger bone turns toward your real joints
## (track): the same model either way, so it is your hand whatever you use.
##
## All the bending is done with rotations in the skeleton's own space, worked out from its rest pose, so it does not
## depend on how the bones' axes were exported.

const PALM := Vector3(0.0, 0.032, 0.038)    # the palm's centre in the model (the grip point is the origin)
const FINGERS := ["Index", "Middle", "Ring", "Little"]
const PARTS := ["Proximal", "Intermediate", "Distal", "Tip"]
const FIST := [1.35, 1.6, 1.0]              # how far each joint of a finger bends in a fist (radians)
# OpenXR's hand joints (XRHandTracker.HAND_JOINT_*): the first joint of each finger's proximal bone, and the thumb's
const JOINT0 := {"Thumb": 2, "Index": 7, "Middle": 12, "Ring": 17, "Little": 22}

var side := 1                                # 1 the right hand, -1 the left
var pre := "Right"
var model: Node3D
var skel: Skeleton3D
var bone := {}                               # bone name -> index
var rest_g := {}                             # bone name -> its rest transform in the skeleton's space
var order: Array = []                        # bone names, parents before children
var curls := [0.0, 0.0, 0.0, 0.0]            # how curled each finger is now (for the tests and the poses)
var thumb := 0.0

func _init(right: bool) -> void:
	side = 1 if right else -1
	pre = "Right" if right else "Left"
	name = pre + "VRHand"

func _ready() -> void:
	model = Art.model("fp.hand.rig." + ("right" if side == 1 else "left"))
	if model == null: return
	add_child(model)
	# its colours are in the vertex colours (the importer leaves them off on a skinned mesh)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt = mi.get_active_material(i)
			if mt is BaseMaterial3D and not mt.vertex_color_use_as_albedo:
				mt = mt.duplicate()
				mt.vertex_color_use_as_albedo = true
				mi.set_surface_override_material(i, mt)
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty(): return
	skel = found[0]
	for i in skel.get_bone_count():
		bone[skel.get_bone_name(i)] = i
		rest_g[skel.get_bone_name(i)] = skel.get_bone_global_rest(i)
	var idx: Array = bone.values()
	idx.sort_custom(func(a, b): return _depth(a) < _depth(b))
	for i in idx: order.append(skel.get_bone_name(i))
	curl([0.15, 0.15, 0.15, 0.15], 0.1)                   # (a hand at rest is a little curled)

func _depth(i: int) -> int:
	var d := 0
	var p := skel.get_bone_parent(i)
	while p >= 0:
		d += 1
		p = skel.get_bone_parent(p)
	return d

func ok() -> bool:
	return skel != null

## on a controller's grip pose (in the kitchen): palm in, fingers forward, round the handle
func on_grip(grip: Transform3D) -> void:
	global_transform = grip * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(90.0 if side == -1 else -90.0)), Vector3.ZERO)

## on a tracked palm (OpenXR's palm joint, in the kitchen): its axes are the model's own
func on_palm(palm: Transform3D) -> void:
	global_transform = palm * Transform3D(Basis(), -PALM)

## the way the palm faces, in the skeleton's space (the model's -Y)
func _palm_dir() -> Vector3:
	var rel := global_transform.affine_inverse() * skel.global_transform
	return (rel.basis.inverse() * Vector3.DOWN).normalized()

## the fingers curled, 0 straight to 1 a fist (index, middle, ring, little), and the thumb, 0 out to 1 across the palm
func curl(amounts: Array, th: float) -> void:
	if skel == null: return
	curls = amounts.duplicate()
	thumb = th
	var g := {}
	var down := _palm_dir()
	for k in 4:
		var f: String = FINGERS[k]
		var a: float = clampf(float(amounts[k]), 0.0, 1.0)
		var p0: String = pre + f + "Proximal"
		var tipn: String = pre + f + "Tip"
		if not bone.has(p0) or not bone.has(tipn): continue
		var d: Vector3 = (rest_g[tipn].origin - rest_g[p0].origin).normalized()
		var axis := d.cross(down).normalized()
		var cum := 0.0
		for j in 4:
			if j < 3: cum += a * FIST[j]
			var bn: String = pre + f + PARTS[j]
			if bone.has(bn): g[bn] = Basis(axis, cum) * rest_g[bn].basis
	# the thumb comes in across the palm, toward the little finger's side
	var t0: String = pre + "ThumbMetacarpal"
	var tt: String = pre + "ThumbTip"
	if bone.has(t0) and bone.has(tt):
		var d: Vector3 = (rest_g[tt].origin - rest_g[t0].origin).normalized()
		var across := Vector3(float(side), 0.0, 0.0)
		var rel := global_transform.affine_inverse() * skel.global_transform
		across = (rel.basis.inverse() * across).normalized()
		var axis := d.cross((across + down * 0.6).normalized()).normalized()
		var cum := 0.0
		var steps := [0.35, 0.55, 0.6]
		var names := ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal", "ThumbTip"]
		for j in 4:
			if j < 3: cum += clampf(th, 0.0, 1.0) * float(steps[j])
			if bone.has(pre + names[j]): g[pre + names[j]] = Basis(axis, cum) * rest_g[pre + names[j]].basis
	_apply(g)

## posed by your tracked hand: the world positions of OpenXR's 26 hand joints (XRHandTracker's order). Each finger
## bone turns from where it points at rest to where your real bone points (its length stays the model's).
func track(joints: Array) -> void:
	if skel == null or joints.size() < 26: return
	var inv := skel.global_transform.affine_inverse()
	var g := {}
	var chains := {"Thumb": ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal", "ThumbTip"]}
	for f in FINGERS: chains[f] = [f + "Proximal", f + "Intermediate", f + "Distal", f + "Tip"]
	var sum := 0.0
	for f in chains:
		var names: Array = chains[f]
		var j0: int = JOINT0[f]
		var swing := Basis()
		for j in 3:
			var bn: String = pre + names[j]
			var cn: String = pre + names[j + 1]
			if not bone.has(bn) or not bone.has(cn): continue
			var a: Vector3 = inv * (joints[j0 + j] as Vector3)
			var b: Vector3 = inv * (joints[j0 + j + 1] as Vector3)
			if (b - a).length() < 0.001: continue
			var rest_dir: Vector3 = (rest_g[cn].origin - rest_g[bn].origin).normalized()
			var q := Quaternion(rest_dir, (b - a).normalized())
			swing = Basis(q)
			g[bn] = swing * rest_g[bn].basis
		if bone.has(pre + names[3]): g[pre + names[3]] = swing * rest_g[pre + names[3]].basis
	_apply(g)
	# how curled the fingers are, for the poses and the tests
	for k in 4:
		var f: String = FINGERS[k]
		var p0: Vector3 = joints[JOINT0[f]]
		var tp: Vector3 = joints[JOINT0[f] + 3]
		sum = (tp - p0).length()
		curls[k] = clampf(1.0 - sum / 0.08, 0.0, 1.0)

## set the bones: g holds the rotations wanted in the skeleton's space (bones left out keep their rest one)
func _apply(g: Dictionary) -> void:
	var glob := {}
	for bn in order:
		var i: int = bone[bn]
		var want: Basis = g.get(bn, Basis())
		var p := skel.get_bone_parent(i)
		var pg: Basis = glob[skel.get_bone_name(p)] if p >= 0 else Basis()
		if not g.has(bn):
			# unchanged: it keeps its rest pose under its parent
			glob[bn] = pg * skel.get_bone_rest(i).basis
			skel.set_bone_pose_rotation(i, skel.get_bone_rest(i).basis.get_rotation_quaternion())
			continue
		glob[bn] = want
		skel.set_bone_pose_rotation(i, (pg.inverse() * want).get_rotation_quaternion())

## a fingertip in the kitchen ("Index", "Thumb", ...)
func tip(finger: String = "Index") -> Vector3:
	if skel == null: return global_position
	var bn: String = pre + finger + "Tip"
	if not bone.has(bn): return global_position
	return skel.global_transform * skel.get_bone_global_pose(bone[bn]).origin

## the middle of the palm in the kitchen
func palm() -> Vector3:
	return global_transform * PALM
