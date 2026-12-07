class_name PeopleAnim
extends RefCounted
## The people's moves: Quaternius' Universal Animation Library (CC0), the moves a pizzeria needs, in one shared file
## (assets/models/fp-people-anims.gltf, built by tools/models/anims.py). Every person (the customers, the rider, the
## crew) is built on the same skeleton, each bone lying along that person's own limb (tools/models/people.py), so the
## library's turns play on any of them. Only the turns are kept, and the hips' height, scaled to each body's legs
## (Skeleton3D.motion_scale): a short body keeps its short legs and its big head.

const SRC := "res://assets/models/fp-people-anims.gltf"
const SKELETON := "rig/Skeleton3D"

static var _lib: AnimationLibrary = null
static var _hips := 0.0                 # the library's hip height (its pelvis from its feet)

## the shared moves (by the library's names, less "_Loop": Idle, Walk, Sitting_Idle...); null with no library
static func library() -> AnimationLibrary:
	if _lib != null or not ResourceLoader.exists(SRC): return _lib
	var s: Node = (load(SRC) as PackedScene).instantiate()
	var aps := s.find_children("*", "AnimationPlayer", true, false)
	var sks := s.find_children("*", "Skeleton3D", true, false)
	if aps.is_empty() or sks.is_empty():
		s.free()
		return null
	var sk: Skeleton3D = sks[0]
	_hips = sk.get_bone_rest(sk.find_bone("pelvis")).origin.length()
	var src: AnimationLibrary = (aps[0] as AnimationPlayer).get_animation_library("")
	var lib := AnimationLibrary.new()
	for nm in src.get_animation_list():
		var a: Animation = src.get_animation(nm).duplicate(true)
		var turned := {}
		for t in range(a.get_track_count() - 1, -1, -1):
			var bone := String(a.track_get_path(t)).get_slice(":", 1)
			match a.track_get_type(t):
				Animation.TYPE_ROTATION_3D: turned[bone] = true
				Animation.TYPE_POSITION_3D:
					if bone != "pelvis": a.remove_track(t)            # a body's own bone lengths stay its own
				_: a.remove_track(t)
		# a bone the move never turns holds the library's pose (the importer leaves it out): not the body's rest,
		# whose bones lie along its own limbs
		for b in sk.get_bone_count():
			var bn := sk.get_bone_name(b)
			if turned.has(bn): continue
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, SKELETON + ":" + bn)
			a.rotation_track_insert_key(t, 0.0, sk.get_bone_rest(b).basis.get_rotation_quaternion())
		lib.add_animation(nm, a)
	s.free()
	_lib = lib
	return _lib

## the skeleton in a person's model, or null (a model without one: an old or placeholder figure)
static func skeleton(fig: Node) -> Skeleton3D:
	var sk := fig.find_child("Skeleton3D", true, false) as Skeleton3D
	return sk if sk != null and sk.find_bone("pelvis") >= 0 else null

## give a person the moves: an AnimationPlayer with the shared library, the hips' moves scaled to its legs;
## null if it has no skeleton or there is no library
static func attach(fig: Node3D) -> AnimationPlayer:
	var sk := skeleton(fig)
	if sk == null or library() == null: return null
	sk.motion_scale = sk.get_bone_rest(sk.find_bone("pelvis")).origin.length() / _hips
	var ap := AnimationPlayer.new()
	ap.name = "Moves"
	var base := sk.get_parent().get_parent()
	base.add_child(ap)
	ap.root_node = ap.get_path_to(base)
	ap.add_animation_library("", library())
	ap.playback_default_blend_time = 0.25
	return ap

## the head turned toward `target` (a node: where your eyes are), within a natural reach, eased in and out by the
## modifier's influence (0 = the move's own head)
static func add_look(fig: Node3D, target: Node3D) -> LookAtModifier3D:
	var sk := skeleton(fig)
	if sk == null: return null
	var la := LookAtModifier3D.new()
	la.name = "Look"
	sk.add_child(la)
	la.bone_name = "Head"
	la.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z          # the face (the bone points up the neck)
	la.primary_rotation_axis = Vector3.AXIS_Y
	la.use_secondary_rotation = true
	la.use_angle_limitation = true
	la.symmetry_limitation = true
	la.primary_limit_angle = deg_to_rad(140.0)
	la.primary_damp_threshold = 0.6
	la.secondary_limit_angle = deg_to_rad(70.0)
	la.secondary_damp_threshold = 0.6
	la.duration = 0.35
	la.transition_type = Tween.TRANS_SINE
	la.target_node = la.get_path_to(target)
	la.influence = 0.0
	return la

## the eating arm (the left: Consume's) brought right to the mouth while taking a bite: the library's arms are long,
## a clay person's short, so the move alone stops short of the face. Its influence is the bite (0 = the move's own arm).
static func add_bite(fig: Node3D) -> TwoBoneIK3D:
	var sk := skeleton(fig)
	if sk == null or sk.find_bone("mouth") < 0: return null
	var at := BoneAttachment3D.new()
	at.name = "MouthAt"
	sk.add_child(at)
	at.bone_name = "mouth"
	# the elbow drops down and out to the side, wherever the chest turns: a point riding on the chest
	var chest := BoneAttachment3D.new()
	chest.name = "ChestAt"
	sk.add_child(chest)
	chest.bone_name = "spine_03"
	var pole := Node3D.new()
	pole.name = "ElbowPole"
	chest.add_child(pole)
	var h := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.length()
	var sh := sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
	pole.position = sk.get_bone_global_rest(sk.find_bone("spine_03")).affine_inverse() * (sh + Vector3(0.4, -0.6, -0.15) * h)
	var ik := TwoBoneIK3D.new()
	ik.name = "Bite"
	sk.add_child(ik)
	ik.setting_count = 1
	ik.set_root_bone_name(0, "upperarm_l")
	ik.set_middle_bone_name(0, "lowerarm_l")
	ik.set_end_bone_name(0, "hand_l")
	ik.set_target_node(0, ik.get_path_to(at))
	ik.set_pole_node(0, ik.get_path_to(pole))
	# the palm at the mouth, not the wrist (a bone points along its +Y)
	ik.set("settings/0/extend_end_bone", true)
	ik.set("settings/0/end_bone/direction", 2)
	ik.set("settings/0/end_bone/length", 0.06 * h / 0.5)
	ik.influence = 0.0
	return ik

## how far into a bite a figure is, 0..1 (up to the mouth, a moment there, back down), from where Sitting_Eat (or
## Consume) has got to
static func bite(ap: AnimationPlayer) -> float:
	if ap == null or not ap.current_animation in ["Sitting_Eat", "Consume"]: return 0.0
	var u := ap.current_animation_position / maxf(ap.current_animation_length, 0.01)
	return smoothstep(0.12, 0.32, u) * (1.0 - smoothstep(0.68, 0.88, u))

## where a figure's hips are when it sits (Sitting_Idle), in the figure's own space: the game puts that on the chair
static func seat_hips(fig: Node3D) -> Vector3:
	var sk := skeleton(fig)
	if sk == null or library() == null: return Vector3.ZERO
	if fig.has_meta("seat_hips"): return fig.get_meta("seat_hips")
	var a: Animation = library().get_animation("Sitting_Idle")
	var hips := Vector3.ZERO
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			hips = a.position_track_interpolate(t, 0.0) * sk.motion_scale
	var pel := sk.find_bone("pelvis")
	var root_pose := sk.get_bone_global_rest(sk.get_bone_parent(pel))
	var out := fig.to_local(sk.global_transform * (root_pose * hips))
	fig.set_meta("seat_hips", out)
	return out
