"""The props: the back of house (fridge, freezer, dry store, cleaning, traps, boxes, dough), the small things on the
counter (pans, ladles, tickets), a dining table and a mouse. Each is built round its own origin with its base at
y = 0, and the game places it (see the positions in ART_KEYS.md)."""
import random
from lib import *
from common import *


@model("fridge")
def fridge():
    """upright fridge (Gelida, after the common 600 litre single-door type: 680 x 810 x 2010), door facing -Z: a
    stainless cabinet on legs, the door on its grey gasket with a bar handle and a lock, the compressor housing on top
    behind a louvred grille with the controller and the maker's plate; the thermometer hangs on the door at
    (0.17, 1.45, -0.415)"""
    s = steel()
    gasket = mat("gasket", "#3a3d3f", rough=0.8)
    zf = -0.355                                   # the cabinet's front; the door stands on it
    box((0.68, 1.71, 0.76), (0, 0.1 + 1.71 / 2, 0.025), s, bevel=0.004, name="cabinet")
    for x in (-0.3, 0.3):
        for z in (-0.3, 0.33):
            cyl(0.02, 0.1, (x, 0.05, z), s, seg=12, name="leg")
            cyl(0.026, 0.02, (x, 0.01, z), black(), seg=12, name="foot")
    box((0.646, 1.666, 0.006), (0, 0.97, zf - 0.003), gasket, bevel=0, name="gasket")
    box((0.64, 1.66, 0.044), (0, 0.97, zf - 0.028), s, bevel=0.004, name="door")
    bar_handle((0.27, 0.85, zf - 0.05), (0.27, 1.3, zf - 0.05), (0, 0, -1), off=0.034)
    cyl(0.011, 0.012, (0.27, 0.72, zf - 0.056), chrome(), axis="z", seg=12, name="lock")
    box((0.003, 0.012, 0.002), (0.27, 0.72, zf - 0.0625), black(), name="lock_slot")
    # the compressor housing on top
    box((0.68, 0.2, 0.06), (0, 1.91, zf - 0.03 + 0.005), s, bevel=0.004, name="top_panel")
    for i in range(8):
        box((0.46, 0.008, 0.004), (0.07, 1.845 + i * 0.016, zf - 0.056), mat("louvre_slot", "#151718", rough=0.7), bevel=0, name="louvre")
    box((0.11, 0.045, 0.01), (-0.24, 1.94, zf - 0.06), black(), bevel=0.002, name="controller")
    # its display on the left as you face it (a dark window: the game writes the cabinet's temperature on it in red LED
    # figures, at the point 'temp_display'), its three buttons on the right
    box((0.046, 0.024, 0.001), (-0.215, 1.941, zf - 0.0655), mat("led_window", "#0b0b0c", rough=0.15), bevel=0, name="led_window")
    empty("temp_display", (-0.215, 1.941, zf - 0.0662))
    empty("coil", (0.07, 1.869, zf - 0.059))                     # (the condenser coil behind the grille: the game shows its dust)
    for i in range(3):
        cyl(0.005, 0.004, (-0.256 - i * 0.013, 1.941, zf - 0.066), mat("btn_grey", "#8d9294", rough=0.5), axis="z", seg=10, name="controller_btn")
    badge("GELIDA", (0.07, 1.975, zf - 0.0605), (0, 180, 0), 0.16, 0.034, plate_col="#eef0f1", text_col="#1f4f9a", metal_text=False)


@model("thermometer")
def thermometer():
    """a dial thermometer on the fridge door, its face toward -Z"""
    cyl(0.052, 0.02, (0, 0, 0), chrome(), axis="z", seg=28, bevel=0.006, name="rim")
    cyl(0.044, 0.002, (0, 0, -0.0105), mat("dial", "#fbfaf6", rough=0.6), axis="z", seg=28, name="face")
    lathe([(0.03, -0.001), (0.042, -0.001), (0.042, 0.001), (0.03, 0.001)], (0, 0, -0.0115), mat("cold_band", "#3c8ad9", rough=0.6), seg=28, rot=(90, 0, 0), arc=80, name="band")
    for i in range(9):
        a = math.radians(-120 + i * 30)
        box((0.002, 0.009, 0.001), (math.sin(a) * 0.036, math.cos(a) * 0.036, -0.0125), black(), rot=(0, 0, -math.degrees(a)), name="tick")
    # the needle is a part of its own that the game turns (the point 'temp_needle', the needle up its +Y, turned about
    # +Z): -30 °C at the lower left as you face it (the blue band), round the top to +50 °C at the lower right
    root = empty("temp_needle", (0, 0, -0.013))
    nd = box((0.003, 0.034, 0.001), (0, 0.012, 0), red(), bevel=0, name="temp_needle_mesh")
    nd.parent = root
    cyl(0.005, 0.003, (0, 0, -0.0135), black(), axis="z", seg=10, name="pivot")


thermometer.keep = ("temp_needle_mesh",)


@model("freezer")
def freezer():
    """a chest freezer (Polaria, 720 x 560 x 850, about 150 litres), its lid handle toward -Z: a white cabinet on a
    recessed plinth, the lid with its grey seal, a recessed handle and a lock, the thermostat dial low on the right end,
    a vent grille on the left end"""
    body = mat("freezer_white", "#f1f2f0", rough=0.3)
    grey = mat("freezer_grey", "#8f9497", rough=0.5)
    W, D = 0.72, 0.56
    box((W, 0.74, D), (0, 0.05 + 0.37, 0), body, bevel=0.012, name="body")
    box((W - 0.04, 0.05, D - 0.04), (0, 0.025, 0), mat("plinth", "#2c2f31", rough=0.7), bevel=0, name="plinth")
    box((W - 0.01, 0.012, D - 0.01), (0, 0.797, 0), mat("seal", "#3a3a3a", rough=0.8), bevel=0, name="seal")
    box((W, 0.05, D), (0, 0.828, 0), body, bevel=0.012, name="lid")
    box((0.3, 0.03, 0.03), (0, 0.8, -D / 2 - 0.006), grey, bevel=0.006, name="handle")
    box((0.26, 0.012, 0.012), (0, 0.79, -D / 2 - 0.02), mat("handle_dark", "#232527", rough=0.6), bevel=0, name="handle_grip")
    cyl(0.01, 0.01, (0.2, 0.8, -D / 2 - 0.004), chrome(), axis="z", seg=12, name="lock")
    badge("POLARIA", (-0.22, 0.828, -D / 2 - 0.001), (0, 180, 0), 0.12, 0.022, plate_col="#f1f2f0", text_col="#6d7377", metal_text=False)
    # the controller on the front: its display shows the cabinet's temperature (the game writes it at 'temp_display')
    box((0.1, 0.04, 0.012), (0.24, 0.66, -D / 2 - 0.004), black(), bevel=0.002, name="controller")
    empty("temp_display", (0.252, 0.66, -D / 2 - 0.0106))
    # where the lid meets the cabinet: the game grows ice out of the seal here as the frost builds up inside
    empty("frost", (0, 0.797, -D / 2 - 0.003))
    # the right end: thermostat dial and lamps
    cyl(0.022, 0.01, (W / 2 + 0.005, 0.2, -0.12), grey, axis="x", seg=16, name="thermostat")
    box((0.004, 0.006, 0.03), (W / 2 + 0.011, 0.2, -0.12), black(), name="thermostat_mark")
    for k, c in enumerate(("#3cff6a", "#ffb02a")):
        sphere(0.006, (W / 2 + 0.003, 0.26, -0.15 + k * 0.03), mat("lamp_" + c, c, emit=c, emit_k=2.0), seg=8, rings=6, name="lamp")
    # the left end: the compressor's vent
    for i in range(8):
        box((0.004, 0.008, 0.2), (-W / 2 - 0.001, 0.12 + i * 0.022, 0.08), mat("louvre_slot", "#151718", rough=0.7), bevel=0, name="vent")


@model("drystore")
def drystore():
    """chrome wire shelving (Filosteel, 900 x 450 x 1800, four shelves) against the back wall with flour, tins, oil and
    jars: 25 mm posts on levelling feet, each shelf a wire grid in a frame held on split sleeves"""
    wire = chrome()
    W, D = 0.9, 0.45
    px, pz = W / 2 - 0.0125, D / 2 - 0.0125
    for x in (-px, px):
        for z in (-pz, pz):
            cyl(0.0125, 1.79, (x, 0.905, z), wire, seg=12, name="post")
            cyl(0.016, 0.012, (x, 0.006, z), black(), seg=12, name="foot")
    for y in (0.1, 0.6, 1.1, 1.6):
        for z in (-pz + 0.012, pz - 0.012):
            box((W - 0.03, 0.022, 0.006), (0, y - 0.005, z), wire, bevel=0, name="shelf_frame")
        for x in (-px + 0.012, px - 0.012):
            box((0.006, 0.022, D - 0.03), (x, y - 0.005, 0), wire, bevel=0, name="shelf_frame")
        for k in range(1, 28):             # the wires, about 30 mm apart, front to back
            box((0.004, 0.004, D - 0.04), (-W / 2 + 0.015 + k * (W - 0.03) / 28, y + 0.004, 0), wire, bevel=0, name="shelf_wire")
        for z in (-0.1, 0.1):
            box((W - 0.04, 0.004, 0.004), (0, y, z), wire, bevel=0, name="shelf_bar")
        for x in (-px, px):
            for z in (-pz, pz):
                cyl(0.016, 0.03, (x, y - 0.02, z), mat("sleeve", "#d7d9da", rough=0.4), seg=10, r2=0.0135, name="sleeve")
    paper = kraft()
    print_red = mat("sack_print", "#b8352b", rough=0.7)
    ink = mat("ink", "#2a2a2a", rough=0.7)
    # two 25 kg sacks of 00 flour lying on the bottom shelf (Mulino Rocca: 620 x 400 x 130, kraft paper, a red band)
    for i in range(2):
        y = 0.106 + 0.065 + i * 0.128
        box((0.62, 0.13, 0.4), (0.0, y, 0.0), paper, bevel=0.045, seg=3, rot=(0, (i * 2 - 1) * 2.5, 0), name="sack")
        box((0.14, 0.135, 0.405), (0.18, y, 0.0), print_red, bevel=0.04, seg=3, rot=(0, (i * 2 - 1) * 2.5, 0), name="sack_band")
        text("MULINO ROCCA", (-0.1, y + 0.02, -0.203), print_red, size=0.032, depth=0.002, rot=(0, 180, 0), name="sack_text")
        text("TIPO 00 \u00b7 25 kg", (-0.1, y - 0.025, -0.203), ink, size=0.022, depth=0.002, rot=(0, 180, 0), name="sack_text")
    # 2.5 kg tins of peeled tomatoes (Pelati Sole: 153 x 176 mm) and 5 litre tins of olive oil on the second shelf
    tin_metal = mat("tin_metal", "#cfd3d5", rough=0.25, metal=1.0)
    label = mat("tin_label", "#c9452f", rough=0.5)
    sun = mat("tin_label_band", "#f0c43a", rough=0.5)
    cream = mat("tin_text", "#fbf3e3", rough=0.5)
    for i in range(3):
        x, z = -0.33 + i * 0.163, -0.05
        cyl(0.0765, 0.168, (x, 0.606 + 0.0895, z), label, seg=24, name="tin")
        cyl(0.0765, 0.04, (x, 0.606 + 0.088, z), sun, seg=24, name="tin_band")
        for dy in (0.004, 0.172):
            cyl(0.078, 0.008, (x, 0.606 + dy, z), tin_metal, seg=24, name="tin_rim")
        text("PELATI", (x, 0.606 + 0.088, z - 0.0775), cream, size=0.022, depth=0.0015, rot=(0, 180, 0), name="tin_text")
        text("SOLE", (x, 0.606 + 0.125, z - 0.0775), cream, size=0.018, depth=0.0015, rot=(0, 180, 0), name="tin_text")
    oil = mat("oil_can", "#2f5a2a", rough=0.35, metal=0.6)
    for i in range(2):
        x = 0.19 + i * 0.16
        box((0.155, 0.3, 0.115), (x, 0.606 + 0.15, 0.06), oil, bevel=0.006, name="oil_can")
        box((0.157, 0.1, 0.117), (x, 0.606 + 0.16, 0.06), mat("oil_label", "#e9dfc0", rough=0.5), bevel=0.004, name="oil_label")
        text("OLIO", (x, 0.606 + 0.17, 0.06 - 0.059), mat("oil_text", "#2f5a2a", rough=0.5), size=0.026, depth=0.0015, rot=(0, 180, 0), name="oil_text")
        cyl(0.014, 0.025, (x + 0.04, 0.606 + 0.312, 0.06), black(), seg=10, name="oil_cap")
    # jars, packets and boxes on the third, boxes of dry goods on the top
    jar_glass = mat("jar_glass", "#e6dcc4", rough=0.15, metal=0.05)
    cols = ["#6b8f3a", "#d9b23f", "#8a5c36", "#b8352b"]
    for i in range(4):
        x = -0.32 + i * 0.2
        lathe([(0.0, 0.0), (0.05, 0.0), (0.055, 0.02), (0.055, 0.17), (0.04, 0.19), (0.0, 0.19)], (x, 1.106, -0.04), jar_glass, seg=14, name="jar")
        cyl(0.042, 0.03, (x, 1.31, -0.04), mat("lid_" + cols[i], cols[i], rough=0.4, metal=0.3), seg=14, name="jar_lid")
    for i in range(3):
        box((0.18, 0.24, 0.14), (-0.24 + i * 0.24, 1.726, 0.0), mat("pack_%d" % i, ["#e8dcc0", "#c9d6e3", "#e3c9c9"][i], rough=0.7), bevel=0.006, name="pack")
        box((0.181, 0.06, 0.141), (-0.24 + i * 0.24, 1.76, 0.0), mat("pack_band_%d" % i, ["#b8352b", "#2f5d8a", "#3f6b35"][i], rough=0.6), name="pack_band")


MOP = (0.57, 0.34)                   # the Mopmate bucket: 570 long (X) x 340 wide (Z) over its rim
MOP_RIM = 0.43                       # the rim's height on its castors
MOP_TOP = 0.82                       # the wringer's lever at its top


@model("mop")
def mop():
    """the kitchen's mop bucket (Mopmate, about 30 litres: 570 x 340, 820 high with its side-press wringer): a moulded
    yellow bucket, tapering to its base, on four swivel castors; the grey wringer clamped over its +X end, its lever up;
    a cotton mop on a 1.4 m handle standing in the wringer and leaning on the wall behind (+Z). Built round the middle
    of its rim, its base on the floor; long side toward -Z, the room"""
    yel = mat("bucket_yellow", "#e8c23a", rough=0.45)
    ochre = mat("bucket_mould", "#c9a12a", rough=0.5)
    grey = mat("wringer", "#5d6770", rough=0.45)
    L, W = MOP
    hx, hz = L / 2 - 0.008, W / 2 - 0.008                   # the outline the profile grows from (the lip is 8 mm out)
    y0 = 0.075                                              # the bucket's base on its castors
    rlathe([(None, y0), (-0.036, y0), (-0.03, y0 + 0.012), (-0.004, MOP_RIM - 0.03), (0.006, MOP_RIM - 0.022),
            (0.008, MOP_RIM - 0.006), (0.0, MOP_RIM), (-0.008, MOP_RIM - 0.006), (-0.036, y0 + 0.02), (None, y0 + 0.02)],
           hx, hz, 0.06, (0, 0, 0), yel, cseg=4, name="bucket")
    # grey, soapy water a third full
    wy = 0.22
    s = -0.008 - 0.028 * (MOP_RIM - 0.006 - wy) / (MOP_RIM - 0.026 - y0)
    rlathe([(None, wy - 0.004), (s - 0.001, wy - 0.004), (s, wy), (None, wy)], hx, hz, 0.06, (0, 0, 0),
           mat("mop_water", "#9aaba6", rough=0.1, metal=0.1), cseg=4, name="water")
    # the name moulded in its long side, toward the room (the side leans out 5 degrees as the bucket widens)
    text("MOPMATE", (-0.08, 0.27, -(hz - 0.016) - 0.002), ochre, size=0.042, depth=0.003, rot=(4.8, 180, 0), name="mould_text")
    for x in (0.07, 0.2):
        box((0.004, 0.18, 0.012), (x, 0.26, -(hz - 0.0156) - 0.002), ochre, bevel=0, rot=(-4.8, 0, 0), name="rib")
    # four swivel castors under the base's corners (60 mm wheels)
    for x in (-0.2, 0.2):
        for z in (-0.095, 0.095):
            cyl(0.03, 0.024, (x, 0.03, z), black(), axis="z", seg=14, name="castor_wheel")
            box((0.05, 0.03, 0.034), (x, 0.06, z), steel_dark(), bevel=0.003, name="castor_fork")
            cyl(0.012, 0.012, (x, y0 - 0.004, z), steel_dark(), seg=10, name="castor_swivel")
    # the side-press wringer over the +X end: two side plates on a frame clamped to the rim, the fixed plate at the
    # end, the press plate the lever pushes, and the lever standing up, its grip at 820
    wx0, wx1 = L / 2 - 0.24, L / 2 - 0.02
    wy0, wy1 = MOP_RIM, MOP_RIM + 0.2
    wc = (wx0 + wx1) / 2
    for sz in (-1, 1):
        slab([(wx0, wy0), (wx1, wy0), (wx1, wy1 - 0.03), (wx1 - 0.05, wy1), (wx0 + 0.03, wy1 - 0.04), (wx0, wy0 + 0.06)],
             0.012, (0, 0, sz * (W / 2 - 0.045) - 0.006), grey, rot=(0, 0, 0), name="wringer_side")
        box((wx1 - wx0, 0.03, 0.02), (wc, wy0 + 0.006, sz * (W / 2 - 0.02)), grey, bevel=0.004, name="wringer_clamp")
    box((0.012, 0.17, W - 0.11), (wx1 - 0.01, wy0 + 0.1, 0), grey, bevel=0.003, name="wringer_plate")
    box((0.014, 0.15, W - 0.094), (wx0 + 0.07, wy0 + 0.085, 0), grey, bevel=0.003, rot=(0, 0, -6), name="wringer_press")     # (between the side plates)
    for k in range(4):
        box((0.002, 0.11, 0.012), (wx1 - 0.017, wy0 + 0.1, -0.075 + k * 0.05), mat("wringer_slot", "#2e3439", rough=0.6),
            bevel=0, name="wringer_slot")
    py = wy1 - 0.02
    piv = wx0 + 0.035
    for sz in (-1, 1):
        cyl(0.014, 0.03, (piv, py, sz * (W / 2 - 0.03)), steel_dark(), axis="z", seg=12, name="wringer_pivot")
        tube([(piv, py, sz * (W / 2 - 0.03)), (piv - 0.03, MOP_TOP - 0.12, sz * (W / 2 - 0.035)),
              (piv - 0.045, MOP_TOP - 0.02, sz * 0.09)], 0.011, steel_dark(), name="wringer_lever")
    cyl(0.017, 0.2, (piv - 0.045, MOP_TOP - 0.02, 0), black(), axis="z", seg=12, name="wringer_grip")
    # the mop, a part of its own the game takes out (point 'mop', at the bottom of its head, its handle up +Y): a cotton
    # head, its socket and a 1.4 m handle, standing in the wringer with its head in the water, leaning on the wall
    hx0 = (wx0 + wx1) / 2 + 0.01
    lean = math.asin((W / 2 - 0.012) / MOP_STICK)         # its top on the wall behind, 5 mm behind the rim
    root = empty("mop", (hx0, wy - 0.01, 0.0))
    root.rotation_euler = (lean, 0.0, 0.0)
    parts = mop_part()
    j = join(parts, "mop_mesh")
    j.parent = root


MOP_STICK = 1.41                     # the mop from the bottom of its head to the top of its handle


def mop_part():
    """the mop alone, upright, the bottom of its head at the origin: a cotton (Kentucky) head, a blue socket and a 1.4 m
    aluminium handle with a blue grip; its head 230 across, squeezed narrow (150) the way the wringer leaves it"""
    out = [blobs([("ellipsoid", (0.0, 0.065, 0.0), 0.1, (0.75, 0.65, 1.15)), ("ellipsoid", (0.0, 0.13, 0.0), 0.07, (0.8, 0.9, 1.0))],
                 mat("mop_head", "#dfe6e8", rough=0.95), res=0.018, name="mop_head", tris=260)]
    out.append(cyl(0.022, 0.07, (0.0, 0.19, 0.0), mat("mop_clamp", "#2f6aa8", rough=0.5), seg=12, r2=0.016, name="mop_clamp"))
    out.append(cyl(0.012, MOP_STICK - 0.2, (0.0, 0.2 + (MOP_STICK - 0.2) / 2, 0.0), mat("mop_stick", "#9aa0a3", rough=0.3, metal=0.7), seg=12, name="mop_stick"))
    out.append(cyl(0.016, 0.12, (0.0, MOP_STICK - 0.06, 0.0), mat("mop_grip", "#2f6aa8", rough=0.5), seg=12, name="mop_grip"))
    return out


mop.keep = ("mop_mesh",)


TRAPBOX = (0.24, 0.1, 0.11)          # a trade carton of twelve wooden snap traps: 240 x 100 high x 110


@model("trapbox")
def trapbox():
    """a trade carton of wooden snap traps (twelve, in two rows), its lid standing open on its +Z edge; it stands on
    the floor by the back door's hinge, its long side out from the wall (along X), printed on +Z and on its +X end.
    A trap is 98 x 46"""
    L, H, D = TRAPBOX
    k = kraft()
    box((L, H, D), (0, H / 2, 0), k, bevel=0.003, name="box")
    box((L - 0.008, 0.004, D - 0.008), (0, H - 0.003, 0), mat("box_inside", "#6f5638", rough=0.9), bevel=0, name="box_in")
    a = math.radians(75)
    box((L, 0.003, 0.09), (0, H + 0.045 * math.sin(a), D / 2 + 0.045 * math.cos(a)), k, rot=(-75, 0, 0), bevel=0, name="flap")
    ink = mat("trap_ink", "#b8352b", rough=0.7)
    text("SNAP TRAPS", (0, H * 0.58, D / 2 + 0.0015), ink, size=0.024, depth=0.0015, name="label")
    text("x12", (0, H * 0.26, D / 2 + 0.0015), mat("trap_ink_dark", "#2a2a2a", rough=0.7), size=0.02, depth=0.0015, name="label")
    text("TRAPS", (L / 2 + 0.0015, H * 0.5, 0), ink, size=0.02, depth=0.0015, rot=(0, 90, 0), name="label")
    wood = oak()
    for i in range(2):
        x = -0.055 + i * 0.105
        box((0.098, 0.01, 0.046), (x, H + 0.002, -0.02 + i * 0.012), wood, rot=(0, (i * 2 - 1) * 4, 0), bevel=0.002, name="trap")
        box((0.07, 0.003, 0.003), (x, H + 0.009, -0.02 + i * 0.012), chrome(), rot=(0, (i * 2 - 1) * 4, 0), bevel=0, name="trap_bar")
        box((0.022, 0.004, 0.016), (x + 0.025, H + 0.009, -0.02 + i * 0.012), mat("trap_pedal", "#c9a36a", rough=0.5), bevel=0, name="trap_pedal")


BOX12 = (0.318, 0.044)              # a 12-inch pizza box folded: 318 x 318 outside, 44 high
BOX_COLS = (-0.18, 0.18)             # the two columns of folded boxes on their shelf, x from its middle
BOX_SHELF = (0.72, 0.36)             # the shelf: 720 wide, 360 deep, its back on the wall


def _pizza_box(x, y, z, name="folded_box"):
    """a folded 12-inch pizza box (kraft, the lid's print on top) standing at (x, y, z), its base at y"""
    W, H = BOX12
    k = kraft()
    seam = mat("box_seam", "#8a6a44", rough=0.9)
    box((W, H, W), (x, y + H / 2, z), k, bevel=0.003, name=name)
    box((W + 0.002, 0.002, W + 0.002), (x, y + H - 0.006, z), seam, bevel=0, name=name)      # where the lid closes
    box((0.2, 0.0015, 0.004), (x, y + H * 0.45, z + W / 2 + 0.0008), seam, bevel=0, name=name)  # the tuck flap's slot
    cyl(0.085, 0.002, (x, y + H + 0.001, z), mat("box_ink", "#b8352b", rough=0.7), seg=20, name=name)
    text("PIZZA", (x, y + H + 0.0025, z), mat("box_paper", "#efe4cc", rough=0.8), size=0.04, depth=0.0006, rot=(-90, 0, 0), name=name)


@model("boxes")
def boxes():
    """the folded pizza boxes by the pass: a stainless wall shelf (720 x 360, an upstand at the back, on two brackets;
    its top at y 0, its back on the wall at z -0.18) with the folded 12-inch boxes (Kiln & Carton kraft, 318 x 318 x 44)
    in two columns. The game stacks as many as are folded: one box is the part 'folded_mesh' under the point 'folded'
    (the first column's base), and the second column stands on the point 'col1'"""
    W, D = BOX_SHELF
    s = steel()
    box((W, 0.02, D), (0, -0.01, 0), s, bevel=0.003, name="shelf")
    box((W, 0.05, 0.012), (0, 0.025, -D / 2 + 0.006), s, bevel=0.003, name="upstand")
    for x in (-0.25, 0.17):                 # (the right one clear of the pass's warmer under the shelf's end)
        box((0.025, 0.2, 0.012), (x, -0.11, -D / 2 + 0.006), steel_dark(), bevel=0.002, name="bracket")
        box((0.025, 0.012, D - 0.03), (x, -0.026, 0.0), steel_dark(), bevel=0.002, name="bracket")
        tube([(x, -0.2, -D / 2 + 0.014), (x, -0.032, D / 2 - 0.06)], 0.007, steel_dark(), seg=8, name="bracket")
    root = empty("folded", (BOX_COLS[0], 0.0, 0.01))
    empty("col1", (BOX_COLS[1], 0.0, 0.01))
    _pizza_box(BOX_COLS[0], 0.0, 0.01)
    j = join([o for o in bpy.context.scene.objects if o.name.startswith("folded_box")], "folded_mesh")
    j.data.transform(Matrix.Translation(-root.location))
    j.parent = root


boxes.keep = ("folded_mesh",)


@model("box_bundle")
def box_bundle():
    """the flat pizza boxes: a bundle of 12-inch box blanks (800 x 500, kraft corrugated, about 3 mm each) standing on
    its long edge, two plastic straps round it. 100 mm thick (about 33 blanks) at scale 1; its origin at its base on the
    side it leans on (x 0), the bundle running toward +X, its length along Z. The game scales it in X by the count"""
    k = kraft()
    edge = mat("blank_edge", "#a8875a", rough=0.9)
    L, H, T = 0.8, 0.5, 0.1
    box((T, H, L), (T / 2, H / 2, 0), k, bevel=0.004, name="bundle")
    for i in range(1, 8):                                # the blanks' edges along the top
        box((0.0015, 0.002, L - 0.01), (i * T / 8, H + 0.0002, 0), edge, bevel=0, name="blank_line")
    strap = mat("strap", "#2f6aa8", rough=0.45)
    for z in (-0.24, 0.24):
        box((T + 0.004, H + 0.004, 0.014), (T / 2, H / 2, z), strap, bevel=0, name="strap")
    text("12\" PIZZA \u00b7 100", (T + 0.0021, H * 0.62, 0.0), mat("bundle_ink", "#2a2a2a", rough=0.7), size=0.035, depth=0.0006, rot=(0, 90, 0), name="bundle_label")


@model("mixer")
def mixer():
    """a 10 litre spiral dough mixer (Impasto: 300 wide, 550 deep, 620 high; a 260 x 200 mm bowl), its front toward +X
    (the room): the base with the bowl's drive, the column at the back, the head over the bowl with the spiral hook and
    the breaker bar hanging from it, the wire safety guard over the bowl, the timer and the buttons on the head"""
    paint = mat("mixer_paint", "#e4e4df", rough=0.35)
    grey = mat("mixer_grey", "#6f7477", rough=0.45)
    s = steel()
    # the base (x -0.275..0.275) and its rounded nose under the bowl
    box((0.55, 0.19, 0.3), (0.0, 0.095 + 0.006, 0), paint, bevel=0.02, name="base")
    for x in (-0.24, 0.24):
        for z in (-0.12, 0.12):
            cyl(0.018, 0.012, (x, 0.006, z), rubber(), seg=10, name="foot")
    # the column and the head
    box((0.2, 0.3, 0.22), (-0.175, 0.34, 0), paint, bevel=0.02, name="column")
    box((0.5, 0.15, 0.24), (-0.03, 0.54, 0), paint, bevel=0.03, name="head")
    box((0.006, 0.09, 0.16), (0.222, 0.545, 0), grey, bevel=0.003, name="panel")
    cyl(0.022, 0.018, (0.232, 0.565, -0.04), black(), axis="x", seg=16, name="timer")
    box((0.004, 0.012, 0.004), (0.242, 0.575, -0.04), white(), name="timer_mark")
    for k, c in enumerate(("#2fb35a", "#c8352b")):
        cyl(0.012, 0.012, (0.23, 0.53 + 0.03 * k, 0.04), mat("btn_" + c, c, rough=0.35), axis="x", seg=12, name="button")
    sphere(0.006, (0.226, 0.578, 0.0), mat("lamp_red_off", "#4a1a16", rough=0.4), seg=10, rings=6, name="fault_lens")
    empty("fault_lamp", (0.229, 0.578, 0.0))
    badge("IMPASTO", (0.0, 0.565, 0.1205), (0, 0, 0), 0.14, 0.03, plate_col="#6f7477", text_col="#f2f2ee", metal_text=False)
    # the bowl (stainless, 260 x 200) on the base, the dough in it
    bx = 0.085
    lathe([(0.0, 0.0), (0.12, 0.0), (0.13, 0.012), (0.13, 0.2), (0.136, 0.205), (0.126, 0.205), (0.122, 0.014), (0.0, 0.012)], (bx, 0.196, 0), s, seg=28, name="bowl")
    blobs([("ellipsoid", (bx, 0.27, 0), 0.115, (1.0, 0.42, 1.0)), ("ball", (bx + 0.03, 0.29, 0.03), 0.05)], mat("dough", "#efdcb6", rough=0.8), res=0.018, name="dough", tris=300)
    # the spiral hook (off centre) and the breaker bar
    pts = [(bx + 0.045 + math.cos(t * 0.55) * 0.028, 0.465 - t * 0.011, math.sin(t * 0.55) * 0.028) for t in range(22)]
    tube([(bx + 0.045, 0.47, 0.0)] + pts, 0.007, chrome(), name="hook")
    tube([(bx - 0.03, 0.47, 0.0), (bx - 0.03, 0.24, 0.0)], 0.008, chrome(), name="breaker")
    # the safety guard: a ring with wires across, closed over the bowl
    torus(0.128, 0.004, (bx, 0.41, 0), chrome(), seg=28, rseg=6, name="guard_ring")
    for k in range(-4, 5):
        z = k * 0.026
        h = math.sqrt(max(0.0, 0.128 ** 2 - z ** 2))
        tube([(bx - h, 0.41, z), (bx + h, 0.41, z)], 0.0025, chrome(), seg=6, name="guard_wire")
    tube([(bx - 0.128, 0.41, 0.0), (-0.07, 0.47, 0.0)], 0.004, chrome(), seg=8, name="guard_arm")


@model("bowl")
def bowl():
    """a stainless mixing bowl with a dough in it"""
    lathe([(0.0, 0.0), (0.09, 0.0), (0.15, 0.08), (0.16, 0.12), (0.165, 0.125), (0.155, 0.125), (0.145, 0.085), (0.085, 0.008), (0.0, 0.008)], (0, 0, 0), steel(), seg=28, name="bowl")
    blobs([("ellipsoid", (0, 0.055, 0), 0.1, (1.0, 0.5, 1.0)), ("ball", (0.02, 0.07, 0.01), 0.05)], mat("dough", "#efdcb6", rough=0.8), res=0.02, name="dough", tris=300)
    box((0.1, 0.004, 0.07), (0.12, 0.13, 0.05), mat("scraper", "#e3e3e0", rough=0.5), rot=(0, 30, -20), bevel=0.003, name="scraper")


DT = (0.4, 0.3, 0.1)                 # a half-size dough box: 400 x 300 x 100 outside, six 250 g balls in it
DT_BALLS = [(x, z) for z in (-0.068, 0.068) for x in (-0.127, 0.0, 0.127)]   # where the balls sit (long side along X)
DT_BALL = 0.058                      # a proved 250 g ball: about 116 across, 55 high


def _dough_ball(x, y, z, name="ball"):
    """a proved ball sitting on the tray's floor at y: flat underneath, a soft dome on top"""
    r, h = DT_BALL, 0.052
    prof = [(0.0, 0.0), (r * 0.9, 0.0), (r, h * 0.2), (r * 0.97, h * 0.45), (r * 0.82, h * 0.72), (r * 0.55, h * 0.91), (r * 0.25, h * 0.985), (0.0, h)]
    lathe(prof, (x, y, z), mat("dough", "#efdcb6", rough=0.8), seg=16, name=name)


def _dough_box(y, long_x, balls=True):
    """one dough box (translucent polypropylene, slightly tapered, a rim lip and a hand hold in each end) with its base
    at y, its long side along X (long_x) or Z, and six balls proving in it"""
    tray = mat("tray_plastic", "#eef3f2", rough=0.3, alpha=0.6)
    rim = mat("tray_rim", "#dfe7e6", rough=0.35)
    L, S, H = DT
    W, D = (L, S) if long_x else (S, L)
    T = 0.004
    box((W - 0.012, T, D - 0.012), (0, y + T / 2, 0), tray, bevel=0, name="tray_floor")
    for sz in (-1, 1):
        box((W - 0.006, H - 0.008, T), (0, y + H / 2, sz * (D / 2 - T / 2 - 0.003)), tray, bevel=0, name="tray_wall")
    for sx in (-1, 1):
        box((T, H - 0.008, D - 0.014), (sx * (W / 2 - T / 2 - 0.003), y + H / 2, 0), tray, bevel=0, name="tray_wall")
    # the rim lip round the top
    for sz in (-1, 1):
        box((W, 0.008, 0.01), (0, y + H - 0.004, sz * (D / 2 - 0.005)), rim, bevel=0, name="tray_lip")
    for sx in (-1, 1):
        box((0.01, 0.008, D - 0.02), (sx * (W / 2 - 0.005), y + H - 0.004, 0), rim, bevel=0, name="tray_lip")
    # the hand holds: a ledge under the lip in the middle of each short end (inside the 400 x 300)
    for sgn in (-1, 1):
        if long_x: box((0.006, 0.006, 0.12), (sgn * (W / 2 - 0.003), y + H - 0.016, 0), rim, bevel=0, name="tray_hold")
        else: box((0.12, 0.006, 0.006), (0, y + H - 0.016, sgn * (D / 2 - 0.003)), rim, bevel=0, name="tray_hold")
    if balls:
        for (bx, bz) in DT_BALLS:
            if long_x: _dough_ball(bx, y + T, bz)
            else: _dough_ball(bz, y + T, bx)


@model("dough_trays")
def dough_trays():
    """the dough proving at the end of the side counter: three half-size dough boxes (400 x 300 x 100, translucent
    polypropylene) stacked, each with six 250 g balls in it, a lid on the top one; the long side along Z"""
    L, S, H = DT
    for i in range(3):
        _dough_box(i * H, False)
    box((S + 0.004, 0.008, L + 0.004), (0, 3 * H + 0.004, 0), mat("tray_lid", "#e9f1f0", rough=0.3, alpha=0.6), bevel=0, name="lid")
    box((S - 0.03, 0.004, L - 0.03), (0, 3 * H + 0.01, 0), mat("tray_rim", "#dfe7e6", rough=0.35), bevel=0, name="lid_rib")


@model("dough_tray")
def dough_tray():
    """the dough box you take balls from, open on the bench (400 x 300 x 100, the long side along X), its lid under it.
    The game shows the balls ready in it: one ball is the part 'ball_mesh' under the point 'ball0', the others go on the
    points 'ball1'..'ball5'"""
    L, S, H = DT
    box((L + 0.004, 0.008, S + 0.004), (0, 0.004, 0), mat("tray_lid", "#e9f1f0", rough=0.3, alpha=0.6), bevel=0, name="lid")
    _dough_box(0.008, True, balls=False)
    pts = [empty("ball%d" % i, (bx, 0.012, bz)) for i, (bx, bz) in enumerate(DT_BALLS)]
    _dough_ball(DT_BALLS[0][0], 0.012, DT_BALLS[0][1], name="ball_part")
    j = join([o for o in bpy.context.scene.objects if o.name.startswith("ball_part")], "ball_mesh")
    j.data.transform(Matrix.Translation(-pts[0].location))
    j.parent = pts[0]


dough_tray.keep = ("ball_mesh",)


@model("clipboard")
def clipboard():
    """the checklist on its clipboard, hanging on the wall, facing +Z"""
    box((0.24, 0.32, 0.008), (0, 0, 0), mat("hardboard", "#8a6a40", rough=0.7), bevel=0.003, name="board")
    box((0.21, 0.27, 0.002), (0, -0.015, 0.005), mat("paper", "#fbf8ef", rough=0.9), name="paper")
    ink = mat("pencil", "#7a7f84", rough=0.8)
    for i in range(7):
        y = 0.08 - i * 0.034
        box((0.014, 0.014, 0.001), (-0.08, y, 0.0065), ink, name="checkbox")
        box((0.13, 0.003, 0.001), (0.0, y, 0.0065), ink, name="line")
    box((0.1, 0.035, 0.02), (0, 0.145, 0.01), chrome(), bevel=0.006, name="clip")
    cyl(0.006, 0.02, (0, 0.17, -0.005), chrome(), axis="z", seg=8, name="nail")


## the paperwork rack's cells: (the game's page, the label), left to right, top row first (FPWorld.PAPERS and PH match)
PAPERS = [("home", "DIARY"), ("suppliers", "ORDERS"), ("kit", "KITBOX"), ("menu", "MENU"),
          ("boh", "KITCHEN"), ("foh", "FRONT"), ("staff", "STAFF"), ("property", "PREMISES")]
PH_CW, PH_CH, PH_D, PH_T = 0.115, 0.15, 0.13, 0.01       # a cell's width and height, the depth, the wood
PH_COLS = 2                                                 # two cells across, four down (the strip of wall by the back door)


@model("pigeonholes")
def pigeonholes():
    """the paperwork on the wall: a wooden rack of eight cells, each with what you run the place with in it (the
    diary, the order book, the KitBox catalogue, the menu folder, the kitchen's manuals, the front's bookings, the
    staff rota, the post about the premises) and a brass label under it, two across and four down. Facing +Z, its back
    on the wall at z 0, the origin at the middle of its back. You take the papers out to read and fill them in (the
    game's pages on paper)"""
    rows = (len(PAPERS) + PH_COLS - 1) // PH_COLS
    W = PH_COLS * PH_CW + (PH_COLS + 1) * PH_T
    H = rows * PH_CH + (rows + 1) * PH_T
    wood = oak()
    box((W, H, 0.008), (0, 0, 0.004), wood, name="back")
    for k in range(rows + 1):                                   # the top, the shelves and the bottom
        y = -H / 2 + PH_T / 2 + k * (PH_CH + PH_T)
        box((W, PH_T, PH_D), (0, y, PH_D / 2), wood, bevel=0.003, name="shelf")
    for k in range(PH_COLS + 1):                                # the sides and the divider
        x = -W / 2 + PH_T / 2 + k * (PH_CW + PH_T)
        box((PH_T, H, PH_D), (x, 0, PH_D / 2), wood, bevel=0.003, name="side")
    brass = mat("brass", "#c9a24a", rough=0.35, metal=0.4)
    ink = mat("label_ink", "#2a2219", rough=0.7)
    for i, (key, word) in enumerate(PAPERS):
        col, row = i % PH_COLS, i // PH_COLS
        cx = -W / 2 + PH_T + PH_CW / 2 + col * (PH_CW + PH_T)
        floor = H / 2 - PH_T - PH_CH - row * (PH_CH + PH_T)        # the shelf the cell stands on (its top)
        _paper_in(key, cx, floor)
        # the label plate on the shelf's front edge under the cell
        box((0.1, 0.022, 0.003), (cx, floor - PH_T / 2, PH_D + 0.0015), brass, bevel=0.0008, name="plate")
        text(word, (cx, floor - PH_T / 2, PH_D + 0.0035), ink, size=0.0135, depth=0.0008, name="label")


def _paper_in(key, cx, y):
    """what stands in each cell of the paperwork rack (its floor at height y, centred on x cx)"""
    def sheet(w, h, x, z, col, lean=0.0, name="sheet"):
        box((w, h, 0.004), (x, y + h / 2 * math.cos(math.radians(lean)), z), mat(name, col, rough=0.85), rot=(lean, 0, 0), name=name)
    if key == "home":                                            # the diary: a red hardback, lying flat, a ribbon out
        box((0.1, 0.03, 0.115), (cx, y + 0.015, 0.068), mat("diary", "#8e2a24", rough=0.6), bevel=0.004, name="diary")
        box((0.096, 0.024, 0.004), (cx + 0.002, y + 0.015, 0.124), mat("pages", "#f4ecd6", rough=0.9), name="pages")
        box((0.008, 0.002, 0.03), (cx + 0.042, y + 0.006, 0.128), mat("ribbon", "#e0b23a", rough=0.6), rot=(70, 0, 0), name="ribbon")
    elif key == "suppliers":                                     # the order book: a yellow carbon pad, standing
        box((0.095, 0.13, 0.016), (cx, y + 0.065, 0.06), mat("order_pad", "#f2cf3c", rough=0.8), bevel=0.002, rot=(-8, 0, 0), name="pad")
        box((0.097, 0.018, 0.018), (cx, y + 0.122, 0.069), mat("pad_spine", "#3a4b6a", rough=0.6), rot=(-8, 0, 0), name="pad_spine")
    elif key == "kit":                                           # the KitBox catalogue: glossy, leaning back
        box((0.1, 0.14, 0.008), (cx, y + 0.068, 0.05), mat("catalogue", "#2f6fb3", rough=0.3), rot=(-12, 0, 0), name="catalogue")
        box((0.08, 0.03, 0.002), (cx, y + 0.1, 0.06), mat("catalogue_band", "#f4c64f", rough=0.3), rot=(-12, 0, 0), name="band")
    elif key == "menu":                                          # the menu folder: burgundy, a gold corner
        box((0.1, 0.14, 0.012), (cx, y + 0.07, 0.07), mat("menu_folder", "#6b1f2a", rough=0.5), bevel=0.003, rot=(-6, 0, 0), name="folder")
        box((0.03, 0.03, 0.013), (cx + 0.036, y + 0.122, 0.074), mat("gilt", "#d8b04a", rough=0.35, metal=0.4), rot=(-6, 0, 0), name="corner")
    elif key == "boh":                                           # the kitchen's manuals: two grey ring binders
        for k in range(2):
            box((0.04, 0.135, 0.11), (cx - 0.024 + k * 0.046, y + 0.0675, 0.065), mat("binder", "#6d7a82", rough=0.6), bevel=0.003, name="binder")
            box((0.024, 0.03, 0.002), (cx - 0.024 + k * 0.046, y + 0.1, 0.121), mat("binder_label", "#f4ecd6", rough=0.9), name="binder_label")
    elif key == "foh":                                           # the bookings book: green, standing
        box((0.09, 0.13, 0.03), (cx, y + 0.065, 0.06), mat("bookings", "#2f6b4a", rough=0.6), bevel=0.004, rot=(-5, 0, 0), name="bookings")
    elif key == "staff":                                         # the rota: a few ruled sheets
        for k in range(3):
            sheet(0.1, 0.13, cx + (k - 1) * 0.004, 0.045 + k * 0.012, "#fbf8ef" if k != 1 else "#e8f0f6", lean=-6 - k * 2, name="rota")
        for k in range(5):
            box((0.08, 0.002, 0.001), (cx, y + 0.03 + k * 0.022, 0.075), mat("rota_line", "#8a9aa6", rough=0.8), rot=(-10, 0, 0), name="rota_line")
    elif key == "property":                                      # the post: envelopes stacked flat
        for k in range(4):
            box((0.11, 0.006, 0.075), (cx + (k % 2) * 0.004 - 0.002, y + 0.003 + k * 0.007, 0.07 + (k % 3) * 0.006), mat("envelope", ["#f3e6c8", "#d9c09a", "#fbf8ef", "#e9d2b0"][k], rough=0.9), rot=(0, (k % 3 - 1) * 5, 0), name="envelope")


@model("wallphone")
def wallphone():
    """the shop's telephone on the wall, for phone orders: a chunky cream wall phone, its red handset in the cradle on
    the left, the keypad on the right. Facing +Z, its back on the wall at z 0, the origin at the middle of its back.
    The handset is its own part (handset_mesh, round its pivot "handset" in the middle of its grip) so you can lift it
    off; the game draws its coiled cord, from the socket under the body (-0.04, -0.112, 0.03) to the jack under the
    mouthpiece (0, -0.104, 0) in the handset's own space. The game shakes it while it rings"""
    body = mat("phone_body", "#f1e6cf", rough=0.45)
    box((0.17, 0.21, 0.05), (0, 0, 0.025), body, bevel=0.014, name="body")
    cradle = mat("phone_cradle", "#ddcfb2", rough=0.5)
    box((0.05, 0.2, 0.012), (-0.04, 0, 0.054), cradle, bevel=0.004, name="cradle")
    for y in (-0.035, 0.035):                                    # the hook switch the handset holds down
        box((0.014, 0.012, 0.012), (-0.04, y, 0.064), mat("phone_hook", CHARCOAL, rough=0.5), bevel=0.003, name="hook")
    box((0.022, 0.012, 0.016), (-0.04, -0.106, 0.03), cradle, bevel=0.004, name="socket")
    dial = mat("phone_key", CHARCOAL, rough=0.5)
    for i in range(12):                                          # the keypad
        x, y = 0.02 + (i % 3) * 0.022, 0.03 - (i // 3) * 0.022
        box((0.015, 0.014, 0.006), (x, y, 0.052), dial, bevel=0.002, name="key")
    box((0.06, 0.022, 0.004), (0.042, 0.075, 0.051), mat("phone_window", "#cfe0c8", rough=0.3), name="display")
    hs = mat("phone_handset", TOMATO, rough=0.4)
    root = empty("handset", (-0.04, 0, 0.078))
    parts = [box((0.036, 0.17, 0.03), (-0.04, 0, 0.078), hs, bevel=0.012, name="handset_grip")]
    for y in (-0.078, 0.078):
        parts.append(box((0.056, 0.05, 0.042), (-0.04, y, 0.082), hs, bevel=0.016, name="handset_cup"))
        # the holes you speak into and listen at, on the side that faces the wall (and your face)
        parts.append(cyl(0.014, 0.003, (-0.04, y, 0.0605), mat("phone_holes", "#7a2a1f", rough=0.6), axis="z", seg=12, name="handset_holes"))
    parts.append(box((0.014, 0.01, 0.012), (-0.04, -0.104, 0.078), dial, bevel=0.003, name="handset_jack"))
    j = join(parts, "handset_mesh")
    j.data.transform(Matrix.Translation(-root.location))
    j.parent = root


wallphone.keep = ("handset_mesh",)


@model("apptablet")
def apptablet():
    """the delivery app's tablet in a holder on the wall: orders come up on its screen and you tap to accept them.
    Facing +Z, its back on the wall at z 0, the origin at the middle of its back. The game writes on its screen"""
    box((0.26, 0.18, 0.012), (0, 0, 0.012), mat("tablet_case", CHARCOAL, rough=0.45), bevel=0.008, name="case")
    box((0.235, 0.155, 0.002), (0, 0, 0.0185), mat("tablet_screen", "#15201a", rough=0.2), name="screen")
    box((0.2, 0.03, 0.02), (0, -0.098, 0.012), steel(), bevel=0.004, name="holder")
    for x in (-0.11, 0.11):
        box((0.02, 0.05, 0.016), (x, -0.075, 0.012), steel(), bevel=0.004, name="holder_arm")


@model("sign")
def sign():
    """the chalkboard sign hanging in the hatch (the game writes OPEN / LOCK UP on it)"""
    frame = walnut()
    box((0.42, 0.24, 0.02), (0, 0, -0.005), frame, bevel=0.006, name="frame")
    box((0.38, 0.2, 0.004), (0, 0, 0.004), mat("chalkboard", "#1e2a22", rough=0.85), name="board")
    for x in (-0.15, 0.15):
        tube([(x, 0.12, -0.005), (x * 0.7, 0.19, -0.005)], 0.0025, mat("string", "#cdbf9a", rough=0.9), name="string")
        cyl(0.008, 0.012, (x, 0.115, 0.002), chrome(), axis="z", seg=8, name="eyelet")


@model("timeclock")
def timeclock():
    """the clock you clock in and out on: a chunky staff clock on the wall above the pass (or the hatch), facing +Z,
    its back on the wall at z 0 and its dial's centre at the origin. The game turns the hands to the time of day:
    the parts named hand_h and hand_m each turn about their own origin (the dial's centre) and point to 12 at rest"""
    R = 0.13
    rim = mat("clock_rim", TOMATO, rough=0.42)
    face = mat("clock_face", "#fbf8ef", rough=0.6)
    ink = mat("clock_ink", CHARCOAL, rough=0.55)
    cyl(R, 0.045, (0, 0, 0.0225), rim, axis="z", seg=40, bevel=0.014, name="rim")
    cyl(R - 0.016, 0.006, (0, 0, 0.046), face, axis="z", seg=40, name="dial")
    torus(R - 0.012, 0.006, (0, 0, 0.047), chrome(), seg=40, rseg=8, rot=(90, 0, 0), name="bezel")
    # hour marks (long at 12, 3, 6, 9), little minute dots, and the four numbers
    for i in range(12):
        a = math.radians(i * 30)
        L = 0.02 if i % 3 == 0 else 0.012
        r0 = R - 0.03 - L / 2
        box((0.007 if i % 3 == 0 else 0.005, L, 0.003), (math.sin(a) * r0, math.cos(a) * r0, 0.0505), ink, bevel=0,
            rot=(0, 0, -i * 30), name="tick")
    for i in range(60):
        if i % 5 == 0: continue
        a = math.radians(i * 6)
        box((0.0026, 0.0026, 0.002), (math.sin(a) * (R - 0.032), math.cos(a) * (R - 0.032), 0.05), ink, bevel=0, name="dot")
    for s, (x, y) in (("12", (0, 0.062)), ("3", (0.066, 0)), ("6", (0, -0.064)), ("9", (-0.066, 0))):
        text(s, (x, y, 0.0505), ink, size=0.03, depth=0.002, name="numeral")
    text("CLOCK IN", (0, -0.033, 0.0505), mat("clock_word", TOMATO, rough=0.6), size=0.012, depth=0.0015, name="word")
    # the hands, each round its own pivot at the dial's centre, pointing to 12 (the game turns them)
    for nm, length, width, z in (("hand_h", 0.044, 0.012, 0.0535), ("hand_m", 0.078, 0.008, 0.0565)):
        root = empty(nm, (0, 0, z))
        blade = box((width, length, 0.0025), (0, length / 2 - 0.004, z), ink, bevel=0.0012, name=nm + "_blade")
        tip = cyl(width * 0.9, 0.0025, (0, length - 0.004, z), ink, axis="z", seg=12, name=nm + "_tip")
        tail = box((width * 0.8, 0.018, 0.0025), (0, -0.011, z), ink, bevel=0.0012, name=nm + "_tail")
        j = join([blade, tip, tail], nm + "_mesh")
        j.data.transform(Matrix.Translation(-root.location))
        j.parent = root
    cyl(0.009, 0.008, (0, 0, 0.059), rim, axis="z", seg=16, bevel=0.002, name="pin")


timeclock.keep = ("hand_h_mesh", "hand_m_mesh")


@model("gravlever")
def gravlever():
    """Operation Pizza: the artificial gravity lever on the orbital kitchen's wall. A steel panel in a yellow and black
    hazard frame, a slot from ON at the top to OFF at the bottom, and a big lever on a hub in the middle of the slot
    with a red ball on its end; an amber beacon on top. Facing +Z, its back on the wall at z 0, the origin at the
    middle of its back. The lever is its own part (handle_mesh, round its pivot "handle" at the hub, pointing up at ON
    at rest: gravity on); the game swings it about X, out from the wall and down to OFF, when the gravity trips, and
    you pull it back up. The beacon's glass is its own part (beacon_mesh) for the game to light when the gravity
    fails"""
    yellow = mat("hazard_yellow", CHEESE, rough=0.5)
    black = mat("hazard_black", CHARCOAL, rough=0.55)
    box((0.21, 0.44, 0.014), (0, 0, 0.007), yellow, bevel=0.006, name="frame")
    for y in (-0.197, 0.197):                                    # black chevrons across the top and bottom of the frame
        for k in range(5):                                       # (their inner ends go under the plate)
            box((0.012, 0.04, 0.002), (-0.08 + k * 0.04, y, 0.0145), black, bevel=0, rot=(0, 0, 40), name="stripe")
    plate = mat("lever_plate", "#5d676c", rough=0.38, metal=0.6)
    box((0.17, 0.37, 0.02), (0, 0, 0.022), plate, bevel=0.008, name="plate")
    box((0.032, 0.25, 0.004), (0, 0.0, 0.0335), mat("lever_slot", "#15191b", rough=0.7), bevel=0, name="slot")
    ink = mat("lever_ink", "#f7eed9", rough=0.6)
    text("GRAVITY", (0, 0.152, 0.033), ink, size=0.022, depth=0.0015, name="word")
    text("ON", (0.055, 0.1, 0.033), mat("lever_on", BASIL, rough=0.6), size=0.018, depth=0.0015, name="on")
    text("OFF", (0.055, -0.1, 0.033), mat("lever_off", TOMATO, rough=0.6), size=0.018, depth=0.0015, name="off")
    for x in (-0.07, 0.07):                                      # the bolts
        for y in (-0.168, 0.168):
            cyl(0.006, 0.004, (x, y, 0.034), chrome(), axis="z", seg=10, name="bolt")
    # the hub in the middle of the slot, and the lever on it
    piv = (0, 0.0, 0.05)
    cyl(0.03, 0.04, piv, chrome(), axis="x", seg=24, bevel=0.004, name="hub")
    root = empty("handle", piv)
    arm = box((0.018, 0.1, 0.016), (piv[0], piv[1] + 0.05, piv[2] + 0.008), chrome(), bevel=0.005, name="arm")
    knob = sphere(0.027, (piv[0], piv[1] + 0.105, piv[2] + 0.008), mat("lever_knob", TOMATO, rough=0.3), seg=20, rings=12, name="knob")
    j = join([arm, knob], "handle_mesh")
    j.data.transform(Matrix.Translation(-root.location))
    j.parent = root
    # the beacon on top: a dark base and an amber glass dome
    cyl(0.03, 0.018, (0, 0.229, 0.03), black, axis="y", seg=20, bevel=0.003, name="beacon_base")
    lathe([(0.0, 0.0), (0.024, 0.0), (0.024, 0.02), (0.018, 0.036), (0.0, 0.042)], (0, 0.238, 0.03),
          mat("beacon_glass", "#f08a2a", rough=0.25), seg=20, name="beacon_mesh")


gravlever.keep = ("handle_mesh", "beacon_mesh")


@model("crates")
def crates():
    """today's delivery by the back door: a taped box, a crate of tomatoes and a sack of flour"""
    k = kraft()
    box((0.5, 0.3, 0.38), (0, 0.15, 0), k, bevel=0.006, name="carton")
    box((0.08, 0.002, 0.385), (0, 0.301, 0), mat("tape", "#c9a36a", rough=0.4), name="tape")
    text("FRAGILE", (0.252, 0.17, 0), mat("carton_ink", "#b8352b", rough=0.7), size=0.04, depth=0.002, rot=(0, 90, 0), name="carton_text")
    crate = mat("crate_green", "#2e8a4f", rough=0.5)
    box((0.44, 0.02, 0.34), (0.03, 0.31, 0.01), crate, name="crate_floor")
    for (sx, sz, cx, cz) in [(0.44, 0.02, 0.03, -0.16), (0.44, 0.02, 0.03, 0.18), (0.02, 0.34, -0.19, 0.01), (0.02, 0.34, 0.25, 0.01)]:
        box((sx, 0.14, sz), (cx, 0.39, cz), crate, name="crate_wall")
    tom = mat("tomato", "#d6402b", rough=0.35)
    rnd = random.Random(5)
    r = 0.038
    for ix in range(5):
        for iz in range(4):
            x = 0.03 + (ix - 2) * 0.078 + rnd.uniform(-0.006, 0.006)
            z = 0.01 + (iz - 1.5) * 0.078 + rnd.uniform(-0.006, 0.006)
            sphere(r, (x, 0.32 + r, z), tom, seg=10, rings=7, name="tomato")          # on the crate floor
    for (ix, iz) in [(0.5, 0.5), (1.5, 1.5), (2.5, 0.5), (1.5, -0.5), (3.0, 1.2)]:
        sphere(r, (0.03 + (ix - 2) * 0.078, 0.32 + r + 0.055, 0.01 + (iz - 1.0) * 0.078), tom, seg=10, rings=7, name="tomato")
    box((0.16, 0.3, 0.13), (-0.34, 0.15, 0.08), k, bevel=0.04, seg=3, name="flour_sack")
    box((0.14, 0.045, 0.09), (-0.34, 0.315, 0.07), k, bevel=0.015, rot=(-14, 0, 0), name="flour_sack_fold")


@model("pan")
def pan():
    """one gastronorm pan, 0.1 wide (the game stretches it to fit the rail), 0.2 deep, rim at y 0.03"""
    s = mat("pan_steel", "#d3d8da", rough=0.25, metal=0.75)
    W, D, H, T = 0.096, 0.196, 0.06, 0.002
    box((W - 2 * T, T, D - 2 * T), (0, -0.03 + T / 2, 0), s, name="bottom")
    for z in (-D / 2 + T / 2, D / 2 - T / 2):
        box((W, H, T), (0, 0, z), s, name="wall")
    for x in (-W / 2 + T / 2, W / 2 - T / 2):
        box((T, H, D), (x, 0, 0), s, name="wall")
    for z in (-D / 2 - 0.0025, D / 2 + 0.0025):
        box((W + 0.004, T, 0.005), (0, 0.03, z), s, name="rim")
    for x in (-W / 2 - 0.001, W / 2 + 0.001):
        box((0.002, T, D + 0.01), (x, 0.03, 0), s, name="rim")


LADLE_COLS = {1: "#c0392b", 2: "#2f6aa8", 3: "#7a7f84", 4: "#3cb371", 5: "#8e44ad", 6: "#e6b422", 7: "#e67e22", 8: "#2a2a2a"}


def _ladle(oz):
    """a portion ladle hanging from its hook at the origin, bowl at the bottom facing the player (+Z)"""
    s = chrome()
    r = (3 * oz * 29.6 / (2 * math.pi)) ** (1 / 3) / 100.0
    tube([(0, 0.0, -0.006), (0, 0.012, 0.0), (0, 0.0, 0.008), (0, -0.02, 0.01), (0, -0.25, 0.01)], 0.004, s, name="handle")
    box((0.016, 0.07, 0.01), (0, -0.07, 0.012), mat("grip_%d" % oz, LADLE_COLS.get(oz, "#7a7f84"), rough=0.5), bevel=0.004, name="grip")
    prof = [(0.0, -r), ]
    for i in range(1, 9):
        a = math.pi / 2 * i / 8
        prof.append((math.sin(a) * r, -math.cos(a) * r))
    prof += [(r * 0.97, 0.0)]
    for i in range(8, 0, -1):
        a = math.pi / 2 * i / 8
        prof.append((math.sin(a) * r * 0.93, -math.cos(a) * r * 0.93 + 0.0015))
    prof.append((0.0, -r * 0.93 + 0.0015))
    lathe(prof, (0, -0.25 - r, 0.01 + r * 0.2), s, seg=18, rot=(90, 0, 0), name="bowl")
    text(str(oz), (0, -0.05, 0.018), mat("grip_text", "#ffffff", rough=0.5), size=0.012, depth=0.001, name="oz")


for _oz in range(1, 9):
    model("ladle.%d" % _oz, oz=_oz)(_ladle)


@model("ticket")
def ticket():
    """a paper order ticket, centred on its origin, facing +Z (the game prints the order on it)"""
    box((0.19, 0.26, 0.001), (0, 0, -0.0006), mat("ticket_paper", "#fbf8ef", rough=0.95), name="paper")
    box((0.19, 0.012, 0.0012), (0, -0.124, -0.0006), mat("ticket_tear", "#ece6d6", rough=0.95), name="tear")
    box((0.05, 0.03, 0.012), (0, 0.135, -0.005), mat("ticket_clip", "#2a2a2a", rough=0.4, metal=0.4), bevel=0.003, name="clip")


@model("table")
def table():
    """a dining table, top at 0.765, with four bistro chairs 0.62 m out facing it"""
    top = walnut()
    iron = mat("cast_iron", "#26282a", rough=0.45, metal=0.5)
    box((0.8, 0.04, 0.8), (0, 0.745, 0), top, bevel=0.008, name="top")
    cyl(0.04, 0.69, (0, 0.375, 0), iron, seg=12, name="column")
    for a in range(4):
        ang = math.radians(45 + a * 90)
        box((0.36, 0.03, 0.05), (math.cos(ang) * 0.16, 0.015, math.sin(ang) * 0.16), iron, rot=(0, -math.degrees(ang), 0), bevel=0.008, name="foot")
    cyl(0.06, 0.03, (0, 0.71, 0), iron, seg=12, name="collar")
    # the caddy at the far side: salt, pepper, oil, a little vase
    for k, (c, x) in enumerate([("#f2f2ef", -0.12), ("#2a2a2a", -0.07)]):
        lathe([(0.0, 0.0), (0.018, 0.0), (0.02, 0.05), (0.012, 0.07), (0.0, 0.07)], (x, 0.765, -0.28), mat("shaker_%d" % k, c, rough=0.4), seg=12, name="shaker")
    lathe([(0.0, 0.0), (0.028, 0.0), (0.03, 0.12), (0.01, 0.16), (0.008, 0.2), (0.0, 0.2)], (0.0, 0.765, -0.29), mat("oil_glass", "#9a8a2a", rough=0.1, alpha=0.75), seg=12, name="oil")
    lathe([(0.0, 0.0), (0.03, 0.0), (0.035, 0.06), (0.018, 0.1), (0.0, 0.1)], (0.1, 0.765, -0.28), mat("vase", "#2f6aa8", rough=0.3), seg=12, name="vase")
    tube([(0.1, 0.84, -0.28), (0.11, 0.95, -0.27)], 0.003, mat("stem", "#3f6b35", rough=0.7), name="stem")
    sphere(0.02, (0.11, 0.96, -0.27), mat("flower", "#e8553c", rough=0.6), seg=8, rings=6, name="flower")
    # four chairs, each facing the table
    seat = oak()
    for a in range(4):
        ang = a * math.pi / 2
        ux, uz = math.cos(ang), math.sin(ang)        # from the table out to the chair
        cx, cz = ux * 0.62, uz * 0.62
        yaw = -math.degrees(ang) + 90                 # the chair's back on the far side
        parts = []
        parts.append(box((0.4, 0.03, 0.4), (0, 0.45, 0), seat, bevel=0.008, name="seat"))
        for (lx, lz) in [(-0.17, -0.17), (0.17, -0.17), (-0.17, 0.17), (0.17, 0.17)]:
            parts.append(cyl(0.014, 0.44, (lx, 0.22, lz), iron, seg=8, name="chair_leg"))
        for lx in (-0.17, 0.17):
            parts.append(cyl(0.013, 0.42, (lx, 0.66, 0.19), iron, seg=8, rot=(-6, 0, 0), name="chair_back_post"))
        parts.append(box((0.38, 0.09, 0.025), (0, 0.84, 0.2), seat, bevel=0.008, rot=(-6, 0, 0), name="chair_back"))
        ch = join(parts, "chair")
        ch.data.transform(Matrix.Translation(Vector((cx, 0, cz))) @ Matrix.Rotation(math.radians(yaw), 4, "Y"))


@model("mouse")
def mouse():
    """a mouse, nose toward +X"""
    fur = mat("fur", "#77706a", rough=0.9)
    pink = mat("pink", "#e0a0a0", rough=0.7)
    blobs([("ellipsoid", (0, 0.03, 0), 0.04, (1.4, 0.75, 0.85)), ("ellipsoid", (0.045, 0.028, 0), 0.025, (1.3, 0.85, 0.85))], fur, res=0.006, name="body", tris=300)
    for z in (-0.014, 0.014):
        sphere(0.012, (0.04, 0.05, z), pink, seg=10, rings=6, scale=(0.4, 1.0, 1.0), name="ear")
        sphere(0.004, (0.064, 0.038, z * 0.93), black(), seg=8, rings=5, name="eye")
    sphere(0.005, (0.082, 0.026, 0), pink, seg=8, rings=5, name="nose")
    tube([(-0.05, 0.025, 0), (-0.08, 0.012, 0.01), (-0.11, 0.008, -0.01), (-0.14, 0.012, 0.01)], 0.003, pink, name="tail")


@model("peel")
def peel():
    """the launching peel: a perforated aluminium blade, its centre at the origin with its top at y 0.004, the neck and a
    long wooden handle running back toward you along -X"""
    alu = mat("peel_alu", "#d9dde0", rough=0.3, metal=0.3)
    wood = oak()
    W, L = 0.33, 0.33
    poly = [(-L / 2, -W / 2)] + [(L / 2 - 0.08 + math.cos(-math.pi / 2 + math.pi * i / 8) * 0.08, math.sin(-math.pi / 2 + math.pi * i / 8) * W / 2) for i in range(9)] + [(-L / 2, W / 2)]
    # the blade lies flat: the polygon is drawn in x-z, extruded up 4 mm
    slab([(x, -z) for (x, z) in poly], 0.004, (0, 0.004, 0), alu, rot=(90, 0, 0), name="blade")
    # the perforations: rows of slots across the blade
    dark = mat("peel_holes", "#6f7478", rough=0.6)
    for r in range(4):
        for c in range(6):
            box((0.03, 0.001, 0.008), (-0.1 + r * 0.065, 0.0045, -0.11 + c * 0.044), dark, bevel=0, name="slot")
    # the neck tapering to the handle, the handle, its cap
    slab([(-L / 2, -0.12), (-L / 2, 0.12), (-L / 2 - 0.09, 0.03), (-L / 2 - 0.09, -0.03)], 0.004, (0, 0.004, 0), alu, rot=(90, 0, 0), name="neck")
    tube([(-L / 2 - 0.06, 0.012, 0), (-1.1, 0.03, 0)], 0.016, wood, name="handle")
    cyl(0.019, 0.03, (-1.1, 0.03, 0), alu, axis="x", seg=14, bevel=0.006, name="handle_cap")
    for x in (-L / 2 - 0.07, -L / 2 - 0.1):
        cyl(0.005, 0.004, (x, 0.012 + 0.016, 0), alu, seg=8, name="rivet")


@model("cutter.wheel")
def pizza_wheel():
    """the pizza wheel: a steel wheel standing upright (its axle along Z, the bottom of its rim at the origin, where it
    touches the board), in a fork running back to a red handle along -X, rising a little toward the end. The wheel is
    its own part (wheel_mesh, round its pivot "wheel" at the axle) so the game can roll it"""
    R = 0.05
    blade = mat("wheel_blade", "#dfe4e7", rough=0.28, metal=0.35)
    root = empty("wheel", (0, R, 0))
    parts = [cyl(R, 0.0024, (0, R, 0), blade, axis="z", seg=36, name="disc"),
             cyl(0.013, 0.012, (0, R, 0), chrome(), axis="z", seg=16, bevel=0.002, name="hub")]
    j = join(parts, "wheel_mesh")
    j.data.transform(Matrix.Translation(-root.location))
    j.parent = root
    # the fork: a cheek each side of the wheel, meeting in the ferrule
    for z in (-0.009, 0.009):
        tube([(0, R, z), (-0.03, R + 0.016, z * 0.8), (-0.055, R + 0.026, 0)], 0.0035, chrome(), seg=8, name="fork")
    cyl(0.006, 0.026, (0, R, 0), chrome(), axis="z", seg=10, name="axle")
    tube([(-0.05, R + 0.024, 0), (-0.07, R + 0.031, 0)], 0.009, chrome(), seg=12, name="ferrule")
    tube([(-0.068, R + 0.03, 0), (-0.12, R + 0.046, 0), (-0.19, R + 0.064, 0)], 0.014, mat("wheel_handle", TOMATO, rough=0.45),
         seg=14, radii=[0.012, 0.0145, 0.013], name="handle")
    sphere(0.013, (-0.19, R + 0.064, 0), mat("wheel_handle", TOMATO, rough=0.45), seg=12, rings=8, name="handle_end")


pizza_wheel.keep = ("wheel_mesh",)


@model("ir_gun")
def ir_gun():
    """an infrared thermometer, the pistol kind (about 130 mm long): its lens at the front (-Z), a pistol grip sloping
    back under it with the trigger, and on the back, facing you (+Z), the LCD where the game writes the reading (the
    point 'lcd'); the laser comes out under the lens (the point 'laser')"""
    body = mat("ir_body", "#e2ad22", rough=0.45)
    dark = mat("ir_dark", "#26292b", rough=0.6)
    box((0.04, 0.048, 0.13), (0, 0.0, 0), body, bevel=0.01, name="body")
    box((0.032, 0.09, 0.036), (0, -0.062, 0.038), dark, bevel=0.008, rot=(-15, 0, 0), name="grip")
    box((0.01, 0.022, 0.012), (0, -0.034, 0.004), dark, bevel=0.003, name="trigger")
    cyl(0.015, 0.012, (0, 0.004, -0.068), dark, axis="z", seg=16, name="lens_ring")
    cyl(0.01, 0.002, (0, 0.004, -0.0745), mat("ir_lens", "#4a2a5c", rough=0.15, metal=0.3), axis="z", seg=16, name="lens")
    sphere(0.003, (0.0, -0.016, -0.066), mat("ir_laser", "#ff2a1a", emit="#ff2a1a", emit_k=1.5), seg=8, rings=6, name="laser_exit")
    box((0.034, 0.03, 0.004), (0, 0.008, 0.066), dark, bevel=0.002, name="screen_bezel")
    box((0.028, 0.021, 0.001), (0, 0.008, 0.0685), mat("ir_lcd", "#b4c8a2", rough=0.4), bevel=0, name="lcd_glass")
    empty("lcd", (0, 0.008, 0.0693))
    empty("laser", (0, -0.016, -0.069))


@model("peel.turning")
def turning_peel():
    """the turning peel: a small round aluminium blade (its centre at the origin, top at y 0.003) on a long thin
    handle with a wooden grip, running back toward you along -X"""
    alu = mat("peel_alu", "#d9dde0", rough=0.3, metal=0.3)
    cyl(0.1, 0.003, (0, 0.0015, 0), alu, seg=32, name="blade")
    dark = mat("peel_holes", "#6f7478", rough=0.6)
    for k in range(7):
        a = k * math.tau / 7
        cyl(0.009, 0.0008, (math.cos(a) * 0.055, 0.0034, math.sin(a) * 0.055), dark, seg=10, name="hole")
    tube([(-0.09, 0.003, 0), (-0.16, 0.012, 0), (-1.2, 0.03, 0)], 0.0085, alu, name="shaft")
    tube([(-0.95, 0.0272, 0), (-1.22, 0.0305, 0)], 0.016, oak(), name="grip")


@model("oven_brush")
def oven_brush():
    """the oven brush: a 200 mm beech head with a block of brass bristles under it (their tips on the deck at y 0, the
    head's middle at the origin, across Z) and a steel scraper blade along its back edge, on a long aluminium handle
    with a wooden grip running back toward you along -X, tipped up as you hold it to sweep"""
    beech = mat("brush_beech", "#c9a06a", rough=0.7)
    brass = mat("brush_brass", "#b8913f", rough=0.45, metal=0.6)
    steel = mat("brush_steel", "#a9b0b4", rough=0.35, metal=0.5)
    alu = mat("peel_alu", "#d9dde0", rough=0.3, metal=0.3)
    box((0.05, 0.03, 0.2), (0, 0.047, 0), beech, bevel=0.006, name="head")
    # the bristles in tufts, 4 rows of 13, splayed a little at the tips
    for r in range(4):
        for k in range(13):
            z = -0.09 + k * 0.015
            x = -0.0165 + r * 0.011
            box((0.007, 0.032, 0.009), (x, 0.016, z), brass, bevel=0.0, name="tuft")
    box((0.003, 0.034, 0.19), (-0.028, 0.03, 0), steel, bevel=0.0, rot=(0, 0, -12), name="scraper")
    # the handle: from a socket on the head's back, up and back to your hand
    cyl(0.013, 0.04, (-0.03, 0.06, 0), steel, axis="x", seg=12, name="socket")
    tube([(-0.04, 0.062, 0), (-0.3, 0.12, 0), (-1.25, 0.33, 0)], 0.011, alu, name="shaft")
    tube([(-1.0, 0.276, 0), (-1.27, 0.335, 0)], 0.016, oak(), name="grip")


# ---------------------------------------------------------------- oven doors (shut between services)
# Both are placed like the ovens (scene coordinates): over the mouth (y 0.79..1.41, z -0.19..0.59), facing -X.

@model("oven_door.iron")
def oven_door_iron():
    """a wood oven's door: a black iron plate cut to the mouth's shape (upright sides, a shallow arched top) and 50 mm
    bigger all round, a raised inner panel, rivets round the border, one wooden grip bar on two iron brackets and a
    sliding air vent along the bottom. It stands on the landing against the mouth's iron frame."""
    iron = mat("iron_door", "#2c2a28", rough=0.55, metal=0.3)
    rim = mat("iron_rim", "#3c3936", rough=0.5, metal=0.3)
    x = DXM - 0.042               # the plate's front face (24 mm thick, its back just clear of the mouth's iron frame)
    b = 0.05
    a = DMW / 2 + b
    rise = DMH - DMJ
    R = ((DMW / 2) ** 2 + rise * rise) / (2 * rise)
    cy = DMH - R
    n = 14
    top = [(a - 2 * a * i / n, cy + math.sqrt(max((R + b) ** 2 - (a - 2 * a * i / n) ** 2, 0.0))) for i in range(n + 1)]
    poly = [(-a, -0.006), (a, -0.006)] + top           # (z across, height over the deck), anticlockwise

    def put(pl, depth, m, name, front):
        slab(pl, depth, (front + depth, DYD, DVZ), m, rot=(0, -90, 0), name=name)
    put(poly, 0.024, iron, "door", x)
    mid = 0.13
    inner = [(z * 0.84, mid + (y - mid) * 0.8) for (z, y) in poly]
    put(inner, 0.006, rim, "door_panel", x - 0.005)
    # rivets round the border, 22 mm in from the edge
    rv = mat("rivet", "#55504a", rough=0.4, metal=0.3)
    ring = [(z * (a - 0.022) / a, mid + (y - mid) * 0.88) for (z, y) in poly]
    for i in range(len(ring)):
        p0, p1 = ring[i], ring[(i + 1) % len(ring)]
        k = max(1, int(math.hypot(p1[0] - p0[0], p1[1] - p0[1]) / 0.09))
        for j in range(k):
            t = j / k
            z, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
            sphere(0.008, (x - 0.001, DYD + y, DVZ + z), rv, seg=8, rings=5, scale=(0.6, 1, 1), name="rivet")
    # the grip: a turned wooden bar on two iron brackets, across the middle
    wood = oak()
    hy = DYD + DMJ * 0.75
    for z in (-0.13, 0.13):
        cyl(0.009, 0.06, (x - 0.03, hy, DVZ + z), iron, axis="x", seg=10, name="bracket")
        sphere(0.016, (x - 0.004, hy, DVZ + z), iron, seg=10, rings=6, scale=(0.4, 1, 1), name="bracket_foot")
    cyl(0.017, 0.34, (x - 0.062, hy, DVZ), wood, axis="z", seg=16, bevel=0.006, name="grip")
    # the air vent: a row of slots with a sliding cover and its knob
    for k in range(5):
        box((0.004, 0.018, 0.034), (x - 0.0015, DYD + 0.045, DVZ - 0.12 + k * 0.06), mat("vent_slot", "#151413", rough=0.7), bevel=0.0, name="vent_slot")
    box((0.006, 0.034, 0.15), (x - 0.004, DYD + 0.045, DVZ + 0.09), rim, bevel=0.004, name="vent_cover")
    sphere(0.012, (x - 0.014, DYD + 0.045, DVZ + 0.09), wood, seg=10, rings=6, name="vent_knob")
