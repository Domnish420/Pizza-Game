"""The props: the back of house (fridge, freezer, dry store, cleaning, traps, boxes, dough), the small things on the
counter (pans, ladles, tickets), a dining table and a mouse. Each is built round its own origin with its base at
y = 0, and the game places it (see the positions in ART_KEYS.md)."""
import random
from lib import *
from common import *


@model("fridge")
def fridge():
    """upright fridge, door facing -Z; the thermometer hangs on the door at (0.17, 1.45, -0.35)"""
    s = steel()
    box((0.66, 1.62, 0.64), (0, 0.93, 0.0), s, bevel=0.012, name="cabinet")
    box((0.6, 1.5, 0.03), (0, 0.9, -0.335), s, bevel=0.012, name="door")
    box((0.62, 1.52, 0.012), (0, 0.9, -0.325), mat("gasket", "#2b2b2b", rough=0.8), name="gasket")
    box((0.66, 0.16, 0.64), (0, 1.78, 0.0), black(), bevel=0.01, name="top_housing")
    for i in range(6):
        box((0.56, 0.012, 0.01), (0, 1.73 + i * 0.022, -0.322), steel_dark(), name="louvre")
    box((0.1, 0.035, 0.008), (-0.2, 1.8, -0.324), black(), name="display")
    text("3.0", (-0.2, 1.8, -0.319), mat("led_green", "#5cff8a", emit="#4cff7a", emit_k=2.0), size=0.024, depth=0.001, rot=(0, 180, 0), name="display_text")
    box((0.04, 0.42, 0.045), (0.25, 0.95, -0.375), mat("handle_teal", TEAL, rough=0.45), bevel=0.016, name="handle")
    for y in (0.75, 1.15):
        box((0.03, 0.03, 0.03), (0.25, y, -0.355), chrome(), name="handle_post")
    for x in (-0.28, 0.28):
        for z in (-0.26, 0.26):
            cyl(0.025, 0.12, (x, 0.06, z), black(), seg=10, name="castor")
    box((0.6, 0.1, 0.02), (0, 0.17, -0.33), steel_dark(), name="kick")
    text("FRIGO", (0, 1.62, -0.352), black(), size=0.03, depth=0.002, rot=(0, 180, 0), name="brand")


@model("thermometer")
def thermometer():
    """a dial thermometer on the fridge door, its face toward -Z"""
    cyl(0.052, 0.02, (0, 0, 0), chrome(), axis="z", seg=28, bevel=0.006, name="rim")
    cyl(0.044, 0.002, (0, 0, -0.0105), mat("dial", "#fbfaf6", rough=0.6), axis="z", seg=28, name="face")
    lathe([(0.03, -0.001), (0.042, -0.001), (0.042, 0.001), (0.03, 0.001)], (0, 0, -0.0115), mat("cold_band", "#3c8ad9", rough=0.6), seg=28, rot=(90, 0, 0), arc=80, name="band")
    for i in range(9):
        a = math.radians(-120 + i * 30)
        box((0.002, 0.009, 0.001), (math.sin(a) * 0.036, math.cos(a) * 0.036, -0.0125), black(), rot=(0, 0, -math.degrees(a)), name="tick")
    box((0.003, 0.034, 0.001), (0.006, 0.012, -0.013), red(), rot=(0, 0, -25), name="needle")
    cyl(0.005, 0.003, (0, 0, -0.013), black(), axis="z", seg=10, name="pivot")


@model("freezer")
def freezer():
    """a chest freezer, lid handle toward -Z"""
    body = mat("freezer_white", "#eef2f4", rough=0.35, metal=0.1)
    box((0.6, 0.82, 0.45), (0, 0.45, 0), body, bevel=0.015, name="body")
    box((0.6, 0.06, 0.45), (0, 0.89, 0), body, bevel=0.015, name="lid")
    box((0.58, 0.012, 0.43), (0, 0.86, 0), mat("seal", "#3a3a3a", rough=0.8), name="seal")
    box((0.22, 0.036, 0.045), (0, 0.86, -0.243), mat("handle_teal", TEAL, rough=0.45), bevel=0.014, name="handle")
    box((0.6, 0.04, 0.45), (0, 0.02, 0), black(), name="plinth")
    for i in range(5):
        box((0.008, 0.02, 0.2), (0.302, 0.15 + i * 0.035, 0.05), steel_dark(), name="vent")
    sphere(0.008, (0.22, 0.8, -0.228), mat("lamp_green", "#3cff6a", emit="#3cff6a", emit_k=2.5), seg=8, rings=6, name="lamp")


@model("drystore")
def drystore():
    """chrome wire shelving against the back wall with flour, tins, oil and jars"""
    wire = chrome()
    for x in (-0.44, 0.44):
        for z in (-0.18, 0.18):
            cyl(0.012, 1.8, (x, 0.9, z), wire, seg=10, name="post")
    for y in (0.1, 0.6, 1.1, 1.6):
        box((0.9, 0.012, 0.38), (0, y, 0), mat("shelf_mat", "#dfe3e5", rough=0.3, metal=0.7), bevel=0.003, name="shelf")
        for z in (-0.19, 0.19):
            cyl(0.006, 0.9, (0, y + 0.005, z), wire, axis="x", seg=8, name="rail")
    paper = kraft()
    print_red = mat("sack_print", "#b8352b", rough=0.7)
    ink = mat("ink", "#2a2a2a", rough=0.7)
    # flour sacks on the bottom shelf
    for i in range(3):
        x = -0.28 + i * 0.28
        # a filled paper sack: a plump body, its top folded over and stitched
        box((0.22, 0.27, 0.16), (x, 0.106 + 0.135, 0), paper, bevel=0.05, seg=3, name="sack")         # on the shelf (top 0.106)
        box((0.2, 0.05, 0.11), (x, 0.389, -0.01), paper, bevel=0.018, rot=(-14, 0, 0), name="sack_fold")
        box((0.17, 0.008, 0.004), (x, 0.394, -0.066), mat("stitch", "#8a6a44", rough=0.9), rot=(-14, 0, 0), name="sack_stitch")
        box((0.2, 0.06, 0.004), (x, 0.26, -0.081), print_red, name="sack_band")
        text("00", (x, 0.26, -0.084), mat("sack_text", "#fbf3e3", rough=0.7), size=0.045, depth=0.002, rot=(0, 180, 0), name="sack_text")
    # tomato tins and oil cans on the second shelf
    tin_side = mat("tin_label", "#c9452f", rough=0.5)
    tin_top = mat("tin_metal", "#cfd3d5", rough=0.3, metal=0.8)
    for i in range(5):
        x = -0.34 + i * 0.13
        cyl(0.05, 0.12, (x, 0.666, -0.06), tin_side, seg=16, name="tin")
        cyl(0.051, 0.008, (x, 0.73, -0.06), tin_top, seg=16, name="tin_top")
        cyl(0.051, 0.008, (x, 0.61, -0.06), tin_top, seg=16, name="tin_bottom")
        box((0.06, 0.03, 0.002), (x, 0.67, -0.11), mat("tin_label_band", "#f0d36a", rough=0.5), name="tin_band")
    oil = mat("oil_can", "#3f6b35", rough=0.4, metal=0.4)
    for i in range(2):
        box((0.11, 0.24, 0.11), (-0.25 + i * 0.13, 0.726, 0.1), oil, bevel=0.008, name="oil_can")
        cyl(0.012, 0.03, (-0.25 + i * 0.13, 0.858, 0.1), black(), seg=8, name="oil_cap")
    # jars, packets and boxes on the third, boxes of dry goods on the top
    jar_glass = mat("jar_glass", "#e6dcc4", rough=0.15, metal=0.05)
    cols = ["#6b8f3a", "#d9b23f", "#8a5c36", "#b8352b"]
    for i in range(4):
        x = -0.32 + i * 0.2
        lathe([(0.0, 0.0), (0.05, 0.0), (0.055, 0.02), (0.055, 0.17), (0.04, 0.19), (0.0, 0.19)], (x, 1.106, -0.04), jar_glass, seg=14, name="jar")
        cyl(0.042, 0.03, (x, 1.31, -0.04), mat("lid_" + cols[i], cols[i], rough=0.4, metal=0.3), seg=14, name="jar_lid")
    for i in range(3):
        box((0.18, 0.24, 0.14), (-0.24 + i * 0.24, 1.73, 0.0), mat("pack_%d" % i, ["#e8dcc0", "#c9d6e3", "#e3c9c9"][i], rough=0.7), bevel=0.006, name="pack")
        box((0.181, 0.06, 0.141), (-0.24 + i * 0.24, 1.76, 0.0), mat("pack_band_%d" % i, ["#b8352b", "#2f5d8a", "#3f6b35"][i], rough=0.6), name="pack_band")


@model("mop")
def mop():
    """mop bucket with its wringer, and the mop"""
    yel = mat("bucket_yellow", "#e8c23a", rough=0.45)
    lathe([(0.0, 0.04), (0.15, 0.04), (0.17, 0.3), (0.175, 0.31), (0.16, 0.31), (0.145, 0.06), (0.0, 0.06)], (0, 0, 0), yel, seg=20, name="bucket")
    cyl(0.14, 0.004, (0, 0.2, 0), mat("water", "#8aa7a0", rough=0.1, metal=0.1), seg=20, name="water")
    for (x, z) in [(-0.12, -0.12), (0.12, -0.12), (-0.12, 0.12), (0.12, 0.12)]:
        sphere(0.025, (x, 0.025, z), black(), seg=8, rings=6, name="wheel")
    box((0.2, 0.12, 0.14), (0.0, 0.36, 0.08), mat("wringer", "#3a5f9a", rough=0.5), bevel=0.01, name="wringer")
    tube([(0.08, 0.3, 0.08), (0.08, 0.6, 0.12)], 0.012, mat("wringer_arm", "#3a5f9a", rough=0.5), name="wringer_arm")
    tube([(-0.05, 0.12, -0.04), (0.06, 1.3, -0.16)], 0.014, mat("mop_stick", "#9aa0a3", rough=0.3, metal=0.7), name="mop_stick")
    blobs([("ball", (-0.05, 0.12, -0.04), 0.07), ("ellipsoid", (-0.05, 0.1, -0.04), 0.08, (1.0, 0.5, 1.0))], mat("mop_head", "#dfe6e8", rough=0.95), res=0.02, name="mop_head", tris=200)


@model("spray")
def spray():
    """a spray bottle of sanitiser"""
    lathe([(0.0, 0.0), (0.033, 0.0), (0.036, 0.01), (0.036, 0.12), (0.026, 0.15), (0.016, 0.16), (0.0, 0.16)], (0, 0, 0), mat("sanitiser", "#4a9ad9", rough=0.2, alpha=0.85), seg=16, name="bottle")
    box((0.03, 0.05, 0.06), (0, 0.185, 0.01), white(), bevel=0.008, name="head")
    box((0.022, 0.04, 0.012), (0, 0.15, -0.02), white(), rot=(20, 0, 0), bevel=0.004, name="trigger")
    box((0.012, 0.012, 0.02), (0, 0.195, -0.028), mat("nozzle", "#c0392b", rough=0.5), name="nozzle")
    box((0.05, 0.05, 0.002), (0, 0.07, -0.037), mat("spray_label", "#ffffff", rough=0.6), name="label")


@model("trapbox")
def trapbox():
    """a box of mouse traps"""
    box((0.3, 0.14, 0.24), (0, 0.07, 0), kraft(), bevel=0.004, name="box")
    box((0.3, 0.004, 0.24), (0, 0.205, 0.14), kraft(), rot=(-70, 0, 0), name="flap")
    text("TRAPS", (0, 0.08, -0.121), mat("trap_ink", "#b8352b", rough=0.7), size=0.045, depth=0.002, rot=(0, 180, 0), name="label")
    wood = oak()
    for i in range(3):
        box((0.1, 0.012, 0.05), (-0.08 + i * 0.08, 0.146, -0.02 + i * 0.03), wood, rot=(0, 15 * i, 0), name="trap")
        box((0.08, 0.003, 0.003), (-0.08 + i * 0.08, 0.155, -0.02 + i * 0.03), chrome(), rot=(0, 15 * i, 0), name="trap_bar")


@model("boxes")
def boxes():
    """the wall shelf of pizza boxes; the game grows the 'flat' and 'folded' stacks from their bases"""
    box((0.62, 0.02, 0.4), (0, 0, 0), steel(), bevel=0.004, name="shelf")
    for x in (-0.26, 0.26):
        box((0.02, 0.18, 0.02), (x, -0.08, -0.18), steel_dark(), rot=(45, 0, 0), name="bracket")
    k = kraft()
    flat_root = empty("flat", (-0.15, 0.01, 0))
    box((0.3, 0.12, 0.34), (-0.15, 0.07, 0), k, name="flat_stack", parent=None)
    for i in range(5):
        box((0.302, 0.002, 0.342), (-0.15, 0.025 + i * 0.022, 0), mat("flat_line", "#8a6a44", rough=0.9), name="flat_line")
    folded_root = empty("folded", (0.17, 0.01, 0))
    for i in range(5):
        box((0.27, 0.036, 0.3), (0.17 + (i % 2) * 0.006, 0.03 + i * 0.039, 0.003 * (i % 3)), k, bevel=0.004, name="folded_box")
    text("PIZZA", (0.17, 0.2, 0.154), mat("box_ink", "#b8352b", rough=0.7), size=0.04, depth=0.002, name="box_logo")
    # put each stack under its named point (origin at the stack's base), so the game can scale them
    flat_parts = [o for o in bpy.context.scene.objects if o.name.startswith(("flat_stack", "flat_line"))]
    fold_parts = [o for o in bpy.context.scene.objects if o.name.startswith(("folded_box", "box_logo"))]
    for parts, root in ((flat_parts, flat_root), (fold_parts, folded_root)):
        j = join(parts, root.name + "_mesh")
        j.data.transform(Matrix.Translation(-root.location))
        j.parent = root


boxes.keep = ("flat_mesh", "folded_mesh")


@model("mixer")
def mixer():
    """a countertop spiral mixer, its front toward +X (the room)"""
    body = mat("mixer_body", TOMATO, rough=0.4)                   # a bright stand mixer
    box((0.3, 0.07, 0.34), (0, 0.035, 0), body, bevel=0.015, name="base")
    box((0.1, 0.42, 0.14), (-0.1, 0.28, 0), body, bevel=0.02, name="column")
    box((0.3, 0.1, 0.16), (0.02, 0.5, 0), body, bevel=0.03, name="head")
    lathe([(0.0, 0.07), (0.1, 0.07), (0.13, 0.1), (0.135, 0.26), (0.128, 0.26), (0.123, 0.1), (0.095, 0.078), (0.0, 0.078)], (0.04, 0, 0), steel(), seg=24, name="bowl")
    blobs([("ellipsoid", (0.04, 0.14, 0), 0.13, (0.9, 0.45, 0.9)), ("ball", (0.07, 0.17, 0.03), 0.06)], mat("dough", "#efdcb6", rough=0.8), res=0.02, name="dough", tris=300)
    pts = [(0.04 + math.cos(t * 0.6) * 0.03, 0.44 - t * 0.012, math.sin(t * 0.6) * 0.03) for t in range(22)]
    tube(pts, 0.007, chrome(), name="hook")
    tube([(-0.08, 0.27, -0.13), (0.08, 0.3, -0.13), (0.17, 0.3, 0.0), (0.08, 0.3, 0.13), (-0.08, 0.27, 0.13)], 0.005, chrome(), caps=False, name="guard")
    for k, c in enumerate(("#3cb371", "#c0392b")):
        cyl(0.012, 0.012, (0.175, 0.5, -0.03 + k * 0.06), mat("btn_" + c, c, rough=0.4), axis="x", seg=10, name="button")


@model("bowl")
def bowl():
    """a stainless mixing bowl with a dough in it"""
    lathe([(0.0, 0.0), (0.09, 0.0), (0.15, 0.08), (0.16, 0.12), (0.165, 0.125), (0.155, 0.125), (0.145, 0.085), (0.085, 0.008), (0.0, 0.008)], (0, 0, 0), steel(), seg=28, name="bowl")
    blobs([("ellipsoid", (0, 0.055, 0), 0.1, (1.0, 0.5, 1.0)), ("ball", (0.02, 0.07, 0.01), 0.05)], mat("dough", "#efdcb6", rough=0.8), res=0.02, name="dough", tris=300)
    box((0.1, 0.004, 0.07), (0.12, 0.13, 0.05), mat("scraper", "#e3e3e0", rough=0.5), rot=(0, 30, -20), bevel=0.003, name="scraper")


@model("dough_trays")
def dough_trays():
    """lidded proving trays, stacked: open trays in see-through plastic, each with six dough balls proving in it, and
    a clear lid on the top one"""
    tray = mat("tray_plastic", "#eaf2f5", rough=0.3, alpha=0.55)
    rim = mat("tray_rim", "#cfdde3", rough=0.35)
    dough = mat("dough", "#efdcb6", rough=0.8)
    W, D, H, T = 0.3, 0.19, 0.06, 0.006
    for i in range(3):
        y = i * (H + 0.004)
        box((W - 2 * T, T, D - 2 * T), (0, y + T / 2, 0), tray, bevel=0, name="tray_floor")
        for z in (-D / 2 + T / 2, D / 2 - T / 2):
            box((W, H, T), (0, y + H / 2, z), tray, bevel=0, name="tray_wall")
        for x in (-W / 2 + T / 2, W / 2 - T / 2):
            box((T, H, D - 2 * T), (x, y + H / 2, 0), tray, bevel=0, name="tray_wall")
        for (x, z) in [(x, z) for x in (-0.09, 0.0, 0.09) for z in (-0.043, 0.043)]:
            sphere(0.041, (x, y + T + 0.027, z), dough, seg=12, rings=7, scale=(1.0, 0.66, 1.0), name="ball")
        for z in (-D / 2 - 0.002, D / 2 + 0.002):
            box((W + 0.004, 0.008, 0.008), (0, y + H - 0.004, z), rim, bevel=0, name="tray_lip")
    top = 2 * (H + 0.004) + H
    box((W + 0.004, 0.005, D + 0.004), (0, top + 0.0025, 0), glass(), bevel=0, name="lid")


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


# ---------------------------------------------------------------- oven doors (shut between services)
# Both are placed like the ovens (scene coordinates): over the mouth (y 0.79..1.41, z -0.19..0.59), facing -X.

@model("oven_door.steel")
def oven_door_steel():
    """a deck oven's door: a brushed stainless panel with a smoked glass window, a tubular handle on standoffs, the
    hinge blocks along the bottom (it drops down to open) and a kick strip"""
    st = steel()
    dark = steel_dark()
    x = 1.0
    box((0.03, 0.67, 0.84), (x, 1.1, 0.2), st, bevel=0.012, name="door")
    # the window: a recessed dark frame and smoked glass
    box((0.006, 0.3, 0.6), (x - 0.016, 1.12, 0.2), dark, bevel=0.01, name="window_frame")
    box((0.004, 0.26, 0.56), (x - 0.019, 1.12, 0.2), mat("smoked_glass", "#1d252b", rough=0.12, metal=0.1), bevel=0.0, name="window")
    box((0.002, 0.03, 0.5), (x - 0.0215, 1.21, 0.18), mat("glass_glint", "#5d6f7b", rough=0.1), bevel=0.0, rot=(0, 0, 0), name="glint")
    # the handle bar on two standoffs, above the window
    for z in (-0.12, 0.52):
        cyl(0.012, 0.05, (x - 0.035, 1.34, z), chrome(), axis="x", seg=12, name="standoff")
    cyl(0.017, 0.76, (x - 0.06, 1.34, 0.2), chrome(), axis="z", seg=16, name="handle")
    # the hinge blocks and a kick strip along the bottom
    for z in (-0.13, 0.53):
        box((0.04, 0.05, 0.08), (x - 0.005, 0.79, z), dark, bevel=0.008, name="hinge")
    box((0.006, 0.05, 0.78), (x - 0.017, 0.83, 0.2), dark, bevel=0.004, name="kick_strip")
    # a small maker's plate
    box((0.004, 0.035, 0.14), (x - 0.017, 0.92, 0.2), mat("plate_brass", "#c9973a", rough=0.35, metal=0.3), bevel=0.004, name="maker_plate")


@model("oven_door.iron")
def oven_door_iron():
    """a wood oven's door: a black iron plate shaped to the mouth with its top corners rounded, a riveted border, two
    wooden handles on iron brackets, a thermometer dial and a sliding air vent along the bottom"""
    iron = mat("iron_door", "#2c2a28", rough=0.55, metal=0.3)
    rim = mat("iron_rim", "#3c3936", rough=0.5, metal=0.3)
    x = 0.963                     # the plate's front face (it is 24 mm thick, its back against the mouth's frame)
    W, H = 0.84, 0.67
    r = 0.12
    poly = []
    for (cx, cy, a0) in ((W / 2 - r, H / 2 - r, 0.0), (-W / 2 + r, H / 2 - r, math.pi / 2)):
        poly += [(cx + math.cos(a0 + math.pi / 2 * i / 6) * r, cy + math.sin(a0 + math.pi / 2 * i / 6) * r) for i in range(7)]
    poly += [(-W / 2, -H / 2), (W / 2, -H / 2)]
    # the plate (drawn in z-y, facing -X) and a raised border round it
    slab([(-z, y) for (z, y) in poly], 0.024, (x + 0.024, 1.1, 0.2), iron, rot=(0, -90, 0), name="door")
    inner = [(z * 0.9, y * 0.88) for (z, y) in poly]
    slab([(-z, y) for (z, y) in inner], 0.006, (x + 0.001, 1.1, 0.2), rim, rot=(0, -90, 0), name="door_panel")
    # rivets round the border
    rv = mat("rivet", "#55504a", rough=0.4, metal=0.3)
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.11))
        for k in range(n):
            t = (k + 0.5) / n
            z, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            sphere(0.009, (x - 0.001, 1.1 + y * 0.94, 0.2 + z * 0.95), rv, seg=8, rings=5, scale=(0.6, 1, 1), name="rivet")
    # two handles: iron brackets and turned wooden grips
    wood = oak()
    for z in (-0.06, 0.46):
        for y in (1.0, 1.24):
            cyl(0.01, 0.07, (x - 0.035, y, z), iron, axis="x", seg=10, name="bracket")
        cyl(0.02, 0.3, (x - 0.07, 1.12, z), wood, seg=14, bevel=0.008, name="grip")
    # a thermometer dial at the top
    cyl(0.05, 0.016, (x - 0.01, 1.33, 0.2), chrome(), axis="x", seg=24, name="dial_rim")
    cyl(0.043, 0.004, (x - 0.019, 1.33, 0.2), mat("dial_face", "#f3ead6", rough=0.4), axis="x", seg=24, name="dial_face")
    box((0.002, 0.006, 0.036), (x - 0.0215, 1.335, 0.21), red(), bevel=0.0, rot=(30, 0, 0), name="needle")
    # the air vent: a row of slots with a sliding cover and its knob
    for k in range(5):
        box((0.004, 0.022, 0.05), (x - 0.0015, 0.86, 0.06 + k * 0.07), mat("vent_slot", "#151413", rough=0.7), bevel=0.0, name="vent_slot")
    box((0.006, 0.04, 0.2), (x - 0.004, 0.86, 0.36), rim, bevel=0.004, name="vent_cover")
    sphere(0.014, (x - 0.014, 0.86, 0.36), wood, seg=10, rings=6, name="vent_knob")
