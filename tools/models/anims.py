"""The people's moves: Quaternius' Universal Animation Library 1 and 2 (CC0; the packs are in assets/source/quaternius).

`people.anims` imports both packs, keeps the moves a pizzeria needs (MOVES), adds one of its own (Sitting_Eat: seated,
taking a bite with the eating arm of Consume), turns the skeleton into the toolkit's axes (Y up, facing +Z, as the people
are built) and exports the skeleton with its moves to assets/models/fp-people-anims.gltf. The game plays them on every
person (FPWorld, "people moving"). The people are built on the same skeleton: the same 65 bones with the same names,
each bone's frame the library's own, turned to lie along that person's limb (people.py, `_rig`), so a move's rotations
play on any of them however short their legs or big their head. Its skeleton, as built here, is written to
ual_rest.json for people.py (so the people build without the packs)."""
import json
import math
import os

import bpy
from mathutils import Matrix

from lib import ROOT, link
from common import model

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "assets", "source", "quaternius")
PACKS = ("UAL1_Standard.glb", "UAL2_Standard.glb")
REST = os.path.join(HERE, "ual_rest.json")
TO_OURS = Matrix.Rotation(-math.pi / 2.0, 4, "X")       # Blender's Z up (as the importer leaves it) to the toolkit's Y up

# what the people do (the game picks them in FPWorld._clip): standing, ordering, walking (carrying a pizza box),
# paying and picking up their order, sitting down and up, at the table (idle, talking, eating), impatient (arms
# folded), unhappy (shaking the head), happy (nodding), the rider on the phone
MOVES = ["Idle_Loop", "Idle_Talking_Loop", "Walk_Loop", "Walk_Carry_Loop", "Interact", "PickUp_Table", "Consume",
         "Sitting_Enter", "Sitting_Idle_Loop", "Sitting_Talking_Loop", "Sitting_Exit", "Idle_FoldArms_Loop",
         "Idle_No_Loop", "Yes", "Idle_TalkingPhone_Loop"]
# Sitting_Eat: Sitting_Idle_Loop with these bones from Consume (the left arm takes a bite, the head goes with it)
EAT = {"neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l"}
EAT_FINGERS = ("index", "middle", "ring", "pinky", "thumb")


def _import(path):
    before = set(bpy.data.objects)
    acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == "ARMATURE")
    return arm, new, [a for a in bpy.data.actions if a not in acts]


def _copy_curves(src, dst, bones):
    """copy src's curves for these bones into dst (dst's own for them removed first)"""
    for fc in [fc for fc in dst.fcurves if fc.data_path.split('"')[1] in bones]:
        dst.fcurves.remove(fc)
    for fc in src.fcurves:
        bone = fc.data_path.split('"')[1]
        if bone not in bones: continue
        nf = dst.fcurves.new(fc.data_path, index=fc.array_index, action_group=bone)
        n = len(fc.keyframe_points)
        nf.keyframe_points.add(n)
        co = [0.0] * (2 * n)
        fc.keyframe_points.foreach_get("co", co)
        nf.keyframe_points.foreach_set("co", co)
        for kp in nf.keyframe_points: kp.interpolation = "LINEAR"
        nf.update()


def mannequin():
    """both packs' moves on one skeleton, in the toolkit's axes; returns the armature"""
    arm, objs, acts = _import(os.path.join(SRC, PACKS[0]))
    arm2, objs2, acts2 = _import(os.path.join(SRC, PACKS[1]))
    for o in objs + objs2:
        if o is not arm: bpy.data.objects.remove(o)
    by_name = {}
    for a in acts + acts2:
        by_name[a.name.rsplit("_Armature", 1)[0]] = a
    missing = [m for m in MOVES if m not in by_name]
    if missing: raise RuntimeError("moves not in the packs: " + " ".join(missing))
    keep = {by_name[m] for m in MOVES}
    for a in list(bpy.data.actions):
        if a not in keep: bpy.data.actions.remove(a)
    for m in MOVES:
        by_name[m].name = m
        by_name[m].use_fake_user = True
    # seated, taking a bite
    eat = by_name["Sitting_Idle_Loop"].copy()
    eat.name = "Sitting_Eat"
    eat.use_fake_user = True
    bones = set(EAT) | {"%s_%02d_l" % (f, i) for f in EAT_FINGERS for i in (1, 2, 3)}
    _copy_curves(by_name["Consume"], eat, bones)
    eat.use_frame_range = True
    eat.frame_start, eat.frame_end = by_name["Consume"].frame_range
    # no move playing; the rest skeleton turned into the toolkit's axes (the moves are kept relative to it)
    if arm.animation_data:
        arm.animation_data.action = None
        for t in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(t)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    arm.matrix_world = TO_OURS @ arm.matrix_world
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    arm.name = "rig"
    arm.data.name = "rig"
    return arm


def rest():
    """the skeleton: [{name, parent, m (4x4 rows, armature space, the toolkit's axes), len}] in parent-first order"""
    with open(REST) as f:
        return json.load(f)["bones"]


def write_rest(arm):
    def r6(v): return round(v, 6) + 0.0
    bones = [json.dumps({"name": b.name, "parent": b.parent.name if b.parent else None,
                         "m": [[r6(x) for x in row] for row in b.matrix_local], "len": r6(b.length)}) for b in arm.data.bones]
    with open(REST, "w") as f:
        f.write('{"moves": %s,\n"bones": [\n%s\n]}\n' % (json.dumps(MOVES + ["Sitting_Eat"]), ",\n".join(bones)))


def _anims():
    arm = mannequin()
    write_rest(arm)
    # a skeleton is only a skeleton to an importer if it moves a mesh: a speck at its feet, on the root
    me = bpy.data.meshes.new("speck")
    me.from_pydata([(0, 0, 0), (0.01, 0, 0), (0, 0, 0.01)], [], [(0, 2, 1)])
    speck = link(bpy.data.objects.new("speck", me), arm)
    speck.vertex_groups.new(name="root").add([0, 1, 2], 1.0, "REPLACE")
    speck.modifiers.new("Armature", "ARMATURE").object = arm


model("people.anims")(_anims)
_anims.anims = True             # exported with its moves
_anims.bake = False             # nothing to shade
