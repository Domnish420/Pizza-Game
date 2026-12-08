"""The fixtures you work at: the pizza counter and its rail, the side counter with the cutting board, the pass, the
bin, the sheeter, the ovens, the prep station and the logs for a wood oven. Room coordinates unless a docstring
says the model is a prop (then it is built round its own origin, base at y = 0)."""
import lib
from lib import *
from common import *


def _feet(xs, zs, y0=0.0, h=0.06):
    for x in xs:
        for z in zs:
            cyl(0.022, h, (x, y0 + h / 2, z), steel_dark(), seg=10, name="foot")


def _door_front(cx, cy, w, h, zf, handle_y):
    """a stainless door on a counter front facing the player (+Z)"""
    box((w, h, 0.02), (cx, cy, zf), steel(), bevel=0.006, name="door")
    box((w * 0.62, 0.036, 0.04), (cx, handle_y, zf + 0.03), red(), bevel=0.014, name="handle")


def _legs(xs, zs, top=0.12):
    """adjustable stainless legs with black plastic feet, as a counter stands on (150 mm class)"""
    for x in xs:
        for z in zs:
            cyl(0.019, top - 0.02, (x, 0.02 + (top - 0.02) / 2, z), steel(), seg=12, name="leg")
            cyl(0.025, 0.02, (x, 0.01, z), black(), seg=12, name="foot")


def _fridge_door(x0, x1, y0, y1, zf, handle_x, facing="+z"):
    """a counter's refrigerated door on a front facing +Z (or +X: then x0/x1 are z, zf is the x of the front): a
    stainless panel standing proud of the cabinet on its grey magnetic gasket, a vertical bar handle by its free edge"""
    gasket = mat("gasket", "#3a3d3f", rough=0.8)
    w, h, c = x1 - x0, y1 - y0, (x0 + x1) / 2
    if facing == "+z":
        box((w + 0.006, h + 0.006, 0.006), (c, (y0 + y1) / 2, zf + 0.003), gasket, bevel=0, name="gasket")
        box((w, h, 0.025), (c, (y0 + y1) / 2, zf + 0.018), steel(), bevel=0.003, name="door")
        bar_handle((handle_x, y1 - 0.38, zf + 0.03), (handle_x, y1 - 0.08, zf + 0.03), (0, 0, 1), off=0.032)
    else:
        box((0.006, h + 0.006, w + 0.006), (zf + 0.003, (y0 + y1) / 2, c), gasket, bevel=0, name="gasket")
        box((0.025, h, w), (zf + 0.018, (y0 + y1) / 2, c), steel(), bevel=0.003, name="door")
        bar_handle((zf + 0.03, y1 - 0.38, handle_x), (zf + 0.03, y1 - 0.08, handle_x), (1, 0, 0), off=0.032)


def _controller(pos, facing="+z", reading="3.0"):
    """a refrigeration controller: a black bezel, a red LED reading, three small buttons"""
    x, y, z = pos
    rot = (0, 0, 0) if facing == "+z" else (0, 90, 0)
    led = mat("led_red", "#ff4a2a", emit="#ff3a1a", emit_k=2.5)
    if facing == "+z":
        box((0.11, 0.045, 0.01), (x, y, z + 0.005), black(), bevel=0.002, name="controller")
        text(reading, (x - 0.018, y + 0.003, z + 0.0105), led, size=0.022, depth=0.001, name="controller_led")
        for i in range(3):
            cyl(0.005, 0.004, (x + 0.02 + i * 0.014, y - 0.003, z + 0.011), mat("btn_grey", "#8d9294", rough=0.5), axis="z", seg=10, name="controller_btn")
    else:
        box((0.01, 0.045, 0.11), (x + 0.005, y, z), black(), bevel=0.002, name="controller")
        text(reading, (x + 0.0105, y + 0.003, z + 0.018), led, size=0.022, depth=0.001, rot=rot, name="controller_led")
        for i in range(3):
            cyl(0.005, 0.004, (x + 0.011, y - 0.003, z - 0.02 - i * 0.014), mat("btn_grey", "#8d9294", rough=0.5), axis="x", seg=10, name="controller_btn")


def _louvres(x0, x1, y0, y1, zf, n, facing="+z"):
    """a louvred grille in front of a compressor"""
    slot = mat("louvre_slot", "#151718", rough=0.7)
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        if facing == "+z":
            box((x1 - x0, 0.007, 0.004), ((x0 + x1) / 2, y, zf + 0.001), slot, bevel=0, name="louvre")
        else:
            box((0.004, 0.007, x1 - x0), (zf + 0.001, y, (x0 + x1) / 2), slot, bevel=0, name="louvre")


@model("counter")
def counter():
    """the refrigerated pizza counter (Gelida, after the common 1600 x 800 two-door type): a stainless cabinet on legs,
    the compressor bay on the left behind a louvred grille with the controller, two doors with bar handles, the marble
    worktop, the chilled rail of gastronorm pans behind a glass guard; the ticket rail on the wall above"""
    s = steel()
    zf = -0.4                                    # the cabinet's front
    box((1.6, 0.76, 0.7), (0, 0.5, -0.75), s, bevel=0.005, name="body")            # y 0.12..0.88
    _legs((-0.76, 0.76), (-1.06, -0.44))
    # the compressor bay (x -0.8..-0.52)
    _louvres(-0.77, -0.55, 0.2, 0.6, zf, 16)
    _controller((-0.66, 0.79, zf))
    badge("GELIDA", (-0.66, 0.705, zf + 0.001), (0, 0, 0), 0.13, 0.03, plate_col="#eef0f1", text_col="#1f4f9a", metal_text=False)
    # two doors
    _fridge_door(-0.515, 0.13, 0.17, 0.83, zf, 0.095)
    _fridge_door(0.14, 0.785, 0.17, 0.83, zf, 0.175)
    # the marble worktop (top at 0.92, as the bench is), deep enough for the bench and the sheeter
    box((1.62, 0.04, 0.8), (0, 0.9, -0.72), marble(), bevel=0.003, name="marble")
    # the chilled topping rail along the back: a stainless trough the pans sit in
    for (sx, sz, cx, cz) in ((1.62, 0.02, 0, -0.88), (1.62, 0.02, 0, -1.12), (0.02, 0.26, -0.8, -1.0), (0.02, 0.26, 0.8, -1.0)):
        box((sx, 0.08, sz), (cx, 0.96, cz), s, bevel=0.003, name="rail_wall")
    box((1.6, 0.01, 0.24), (0, 0.926, -1.0), steel_dark(), bevel=0, name="rail_well")
    # the sneeze guard: 6 mm glass on chrome posts
    box((1.56, 0.006, 0.22), (0, 1.13, -1.0), glass(), rot=(25, 0, 0), bevel=0, name="guard")
    for x in (-0.79, 0.0, 0.79):
        tube([(x, 0.99, -1.1), (x, 1.17, -1.06), (x, 1.13, -0.92)], 0.008, chrome(), name="guard_post")
    tube([(-0.8, 1.13 + 0.047, -1.1), (0.8, 1.13 + 0.047, -1.1)], 0.007, chrome(), name="guard_bar")
    # the ticket rail on the wall above the hatch
    alu = mat("alu", "#c4c9cc", rough=0.3, metal=1.0)
    box((1.72, 0.032, 0.036), (0, 1.96, -1.077), alu, bevel=0.003, name="ticket_rail")
    box((1.72, 0.006, 0.004), (0, 1.951, -1.058), black(), name="ticket_slot")
    for x in (-0.87, 0.87):
        box((0.03, 0.06, 0.06), (x, 1.96, -1.09), alu, bevel=0.003, name="ticket_bracket")


@model("counter.side")
def side():
    """the side counter where you cut and box: a refrigerated two-drawer base (Gelida) with a stainless top, the
    wooden cutting board, the ladle rail on the wall and a peel hanging on the right wall"""
    s = steel()
    zf = -0.28
    box((0.82, 0.76, 0.84), (1.22, 0.5, -0.70), s, bevel=0.005, name="body")
    _legs((0.85, 1.59), (-1.08, -0.32))
    box((0.84, 0.04, 0.86), (1.22, 0.9, -0.70), s, bevel=0.003, name="top")
    gasket = mat("gasket", "#3a3d3f", rough=0.8)
    for y0, y1 in ((0.52, 0.85), (0.17, 0.5)):
        box((0.78, y1 - y0 + 0.006, 0.006), (1.22, (y0 + y1) / 2, zf + 0.003), gasket, bevel=0, name="gasket")
        box((0.772, y1 - y0, 0.025), (1.22, (y0 + y1) / 2, zf + 0.018), s, bevel=0.003, name="drawer")
        bar_handle((1.02, y1 - 0.05, zf + 0.03), (1.42, y1 - 0.05, zf + 0.03), (0, 0, 1), off=0.032)
    # the cutting board (500 x 500 oak; the pizza you slice sits on it in service)
    box((0.5, 0.03, 0.5), BOARD, oak(), bevel=0.003, name="board")
    # the ladle rail on the wall, a hook for each ladle size (LADLE_X: they hang clear of each other and of the pass)
    tube([(0.83, 1.3, -1.075), (1.31, 1.3, -1.075)], 0.008, chrome(), name="ladle_rail")
    for x in (0.84, 1.3):
        box((0.02, 0.04, 0.04), (x, 1.3, -1.095), chrome(), name="rail_bracket")
    for x in LADLE_X.values():
        tube([(x, 1.3, -1.075), (x, 1.32, -1.06), (x, 1.31, -1.045), (x, 1.295, -1.05)], 0.003, chrome(), caps=False, name="hook")


PASS = (0.4, 0.3)                    # the heated shelf: 400 long (along Z), 300 deep (along X)


@model("pass")
def pass_shelf():
    """prop: the heated pass (Caldoluce 400): a heated stainless shelf (400 x 300 x 45 on four short feet, a rocker switch
    and a pilot light on its front) under an 18-inch infrared strip warmer (457 x 150 x 65, aluminium, its element lit)
    held 350 above it on a chrome gantry from its two ends, flush with the shelf's back end (-Z, the wall) and reaching
    57 past its front end, over what stands beside it. It stands along the right wall, long side along Z, its front
    toward -X (the room); the origin on the counter top under the middle of the shelf"""
    s = steel()
    L, D = PASS
    for x in (-D / 2 + 0.03, D / 2 - 0.03):
        for z in (-L / 2 + 0.03, L / 2 - 0.03):
            cyl(0.01, 0.02, (x, 0.01, z), black(), seg=10, name="foot")
    box((D, 0.045, L), (0, 0.02 + 0.0225, 0), s, bevel=0.004, name="shelf")
    box((D - 0.03, 0.002, L - 0.03), (0, 0.066, 0), mat("hot_plate", "#9fa6aa", rough=0.35, metal=1.0), bevel=0, name="hot")
    box((0.004, 0.018, 0.03), (-D / 2 - 0.001, 0.042, -0.12), black(), bevel=0.002, name="switch")
    cyl(0.006, 0.004, (-D / 2 - 0.001, 0.042, -0.07), mat("pilot", "#ff9a2a", rough=0.4, emit="#ff7a10", emit_k=2.0), axis="x", seg=10, name="pilot")
    # the gantry: a chrome post up from the back of each end, over to the warmer
    yh = 0.065 + 0.35                                        # the warmer's underside
    for z in (-L / 2 + 0.012, L / 2 - 0.012):
        tube([(D / 2 - 0.025, 0.06, z), (D / 2 - 0.025, yh + 0.03, z), (D / 2 - 0.06, yh + 0.065, z), (0.05, yh + 0.065, z)], 0.0095, chrome(), name="gantry")
    # the strip warmer: an aluminium housing, a polished reflector and the glowing element under it
    alu = mat("warmer_alu", "#bfc4c7", rough=0.3, metal=1.0)
    hz = -L / 2 + 0.457 / 2                                   # the warmer's middle: its back end over the shelf's
    box((0.15, 0.065, 0.457), (0.0, yh + 0.0325, hz), alu, bevel=0.005, name="lamp_housing")
    box((0.13, 0.004, 0.44), (0.0, yh - 0.001, hz), mat("reflector", "#e6e9ea", rough=0.1, metal=1.0), bevel=0, name="reflector")
    tube([(0.0, yh - 0.012, hz - 0.2), (0.0, yh - 0.012, hz + 0.2)], 0.006, mat("ir_element", "#ff4a1a", rough=0.4, emit="#ff3a10", emit_k=2.5), seg=8, name="element")
    for z in (hz - 0.205, hz + 0.205):
        box((0.02, 0.012, 0.01), (0.0, yh - 0.006, z), black(), bevel=0, name="element_end")
    badge("CALDOLUCE", (-0.0755, yh + 0.0325, hz), (0, -90, 0), 0.12, 0.022, plate_col="#bfc4c7", text_col="#1c1e20", metal_text=False)


@model("bin")
def scrap_bin():
    """prop: the scraps bin on the counter"""
    s = steel()
    lathe([(0.0, 0.0), (0.062, 0.0), (0.068, 0.006), (0.07, 0.15), (0.0, 0.15)], (0, 0, 0), mat("bin_teal", TEAL, rough=0.45), seg=24, name="bin")
    lathe([(0.0, 0.15), (0.073, 0.15), (0.074, 0.158), (0.06, 0.175), (0.0, 0.178)], (0, 0, 0), black(), seg=24, name="lid")
    box((0.07, 0.01, 0.03), (0, 0.172, 0.03), mat("flap", "#353535", rough=0.6), rot=(-10, 0, 0), name="flap")


@model("sheeter")
def sheeter():
    """prop: a compact two-stage dough sheeter (Stendi, 420 x 300 x 500): two side plates carrying the top rollers (the
    dough goes in down the chute at the back) and the bottom rollers turned across them, the thickness levers on the
    right, the switch on the left, the guards, and the tray the rolled base comes out onto at the front"""
    s = steel()
    rollers = mat("roller", "#d9dde0", rough=0.25, metal=1.0)
    nylon = mat("roller_nylon", "#ecebe4", rough=0.4)
    box((0.42, 0.03, 0.3), (0, 0.015, 0), s, bevel=0.004, name="base")
    for x in (-0.2, 0.2):
        slab([(-0.15, 0.03), (0.15, 0.03), (0.15, 0.3), (0.06, 0.5), (-0.15, 0.5)], 0.02, (x - 0.01, 0, 0), s, rot=(0, 90, 0), bevel=0.003, name="side")
    # the top rollers (across x), fed from the chute at the back
    for dz in (-0.027, 0.027):
        cyl(0.025, 0.38, (0, 0.42, -0.05 + dz), nylon, axis="x", seg=18, name="roller_top")
    box((0.38, 0.004, 0.18), (0, 0.47, -0.13), s, rot=(-35, 0, 0), bevel=0, name="chute")
    # the bottom rollers: the base comes down the front slide and through them
    for dy in (-0.027, 0.027):
        cyl(0.025, 0.38, (0, 0.17 + dy, 0.02), rollers, axis="x", seg=18, name="roller_bottom")
    box((0.38, 0.004, 0.16), (0, 0.3, 0.07), s, rot=(40, 0, 0), bevel=0, name="slide")
    box((0.38, 0.004, 0.2), (0, 0.08, 0.13), s, rot=(18, 0, 0), bevel=0, name="tray_out")
    box((0.3, 0.004, 0.13), (0, 0.083, 0.13), mat("dough", "#efdcb6", rough=0.8), rot=(18, 0, 0), bevel=0.002, name="dough_sheet")
    # the wire guards over both pairs of rollers
    for (y, z) in ((0.455, -0.05), (0.2, 0.065)):
        for k in range(5):
            tube([(-0.18 + k * 0.09, y, z - 0.04), (-0.18 + k * 0.09, y + 0.02, z), (-0.18 + k * 0.09, y, z + 0.04)], 0.0025, chrome(), seg=6, name="guard")
    # the thickness levers on the right, the switch box on the left
    for (y, z) in ((0.42, -0.05), (0.17, 0.02)):
        cyl(0.015, 0.012, (0.216, y, z), steel_dark(), axis="x", seg=12, name="lever_hub")
        tube([(0.222, y, z), (0.226, y + 0.07, z + 0.05)], 0.005, chrome(), seg=8, name="lever")
        sphere(0.013, (0.226, y + 0.075, z + 0.055), black(), seg=10, rings=6, name="lever_knob")
    box((0.04, 0.08, 0.07), (-0.232, 0.12, 0.05), mat("switch_box", "#2c2f31", rough=0.5), bevel=0.004, name="switch_box")
    for k, c in enumerate(("#2fb35a", "#c8352b")):
        cyl(0.01, 0.008, (-0.254, 0.1 + k * 0.035, 0.05), mat("btn_" + c, c, rough=0.35), axis="x", seg=10, name="button")
    badge("STENDI", (0.211, 0.32, 0.0), (0, 90, 0), 0.1, 0.022, plate_col="#1c1e20", text_col="#d9dcdd")


# ---------------------------------------------------------------- the dome ovens: real size, built into the right wall
# A real Neapolitan oven (Ardente Forni, see REFERENCE.md): a round floor 1.2 m across inside (it bakes 5 pizzas), the
# crown 0.42 m over the deck, a mouth 0.52 wide and 0.27 high, the deck 1.05 m from the floor. That is too big for the
# room, so it is built into the right wall, as many pizzerias build theirs: the chamber is behind the wall (x 1.62), and
# in the kitchen you see its front, a mosaic half-dome against the wall round a flat entrance arch, on a brick base with
# the log store, the stone landing in front of the mouth and the flue rising into the hood. The kitchen has an arched
# opening in its wall behind the half-dome (rooms.OVEN_HOLE), so the chamber shows through the mouth.
# The game lays its deck map (400 x 320 units; the floor an ellipse round Oven.FLOOR_C with radii Oven.FLOOR_R) on the
# round floor, stretched: D_SZ metres a unit across (z) and D_SX into the oven (x). FPWorld's DOME_* follow these.
D_FW = 0.40                                  # the entrance arch's half-width
D_FD = 0.08                                  # its depth, back to where the vault begins at the mouth's sides


def _mouth_top(u):
    """the height of the mouth's top over the deck, u across from its middle: upright jambs, then a shallow arch (a
    segment of a circle), the shape of a Neapolitan oven's mouth"""
    a, rise = DMW / 2, DMH - DMJ
    R = (a * a + rise * rise) / (2 * rise)
    return DMH - R + math.sqrt(max(R * R - u * u, 0.0))


def _mouth_arch(n=12):
    """the mouth's arch from its right springing to its left, as (z offset, height over the deck)"""
    a = DMW / 2
    return [(a - 2 * a * i / n, _mouth_top(a - 2 * a * i / n)) for i in range(n + 1)]


def _vault(lining, deck_m):
    """the inside of a dome oven: an inside-out low dome (seen from within, invisible from outside) standing on a
    short upright wall, over the round stone deck, which runs forward to the mouth under the entrance"""
    n = 12
    prof = [(0.0, 0.0), (1.0, 0.0), (1.0, 0.1)]
    prof += [(math.cos(math.pi / 2 * i / n), 0.1 + 0.9 * math.sin(math.pi / 2 * i / n)) for i in range(1, n + 1)]
    lathe(prof, (DVX, DYD - 0.01, DVZ), lining, seg=48, scale=(DR, DVH + 0.01, DR), flip=True, name="chamber")
    lathe([(0.0, -0.01), (1.0, -0.01), (1.0, 0.01), (0.0, 0.01)], (DVX, DYD - 0.01, DVZ), deck_m, seg=48, scale=(DR, 1.0, DR), name="deck")
    # the entrance's floor, a hair below the deck so the two never fight where they overlap
    x1 = DVX - math.sqrt(DR * DR - (DMW / 2) ** 2) + 0.03
    box((x1 - DXM, 0.02, DMW), ((DXM + x1) / 2, DYD - 0.0105, DVZ), deck_m, bevel=0, name="deck_mouth")


def _soot(kind):
    """a wood oven's dome burns clean over the fire and across the crown, where the flame rolls; it is black with soot
    toward the mouth, where the smoke leaves, and low down away from the fire"""
    ob = bpy.data.objects.get("chamber")
    if kind != "wood" or ob is None: return
    fx, fz = DFIRE

    def col(p):
        h = max(0.0, min(1.0, (p.y - DYD) / DVH))
        d = math.sqrt((p.x - fx) ** 2 + (p.y - (DYD + 0.08)) ** 2 + (p.z - fz) ** 2)
        clean = max(0.0, 1.2 - d / 0.5) + 0.45 * h * h
        front = max(0.0, min(1.0, (DVX - p.x) / DR)) * h
        c = max(0.0, min(1.0, clean - 0.55 * front)) ** 1.2
        soot, white = (0.13, 0.1, 0.085), (1.0, 0.95, 0.88)
        return tuple(soot[i] + (white[i] - soot[i]) * c for i in range(3))
    paint_vertices(ob, col)


def _cut_faces(ob, where):
    """delete an object's faces where where(centre, normal) (in the model's space) is true: a hole in a shell"""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    mw = ob.matrix_world
    nm = mw.to_3x3().inverted().transposed()
    gone = [f for f in bm.faces if where(mw @ f.calc_center_median(), (nm @ f.normal).normalized())]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()


def _deck_stone():
    return mat("deck_stone", "#dcc49c", rough=0.85, tex="stone", uvs=0.5)


def _dial(x, y, z, face_m, live=False):
    """a round temperature gauge on a front facing -X, 0-500 °C clockwise from lower left to lower right (its red
    band 300-400). Live: its needle is a part of its own the game turns to the oven's heat (the point 'temp_needle' at
    its pivot, the needle up its +Y; turned about +X, clockwise as you face it)"""
    cyl(0.062, 0.024, (x - 0.006, y, z), chrome(), axis="x", seg=24, name="dial_rim")
    cyl(0.052, 0.004, (x - 0.019, y, z), mat("dial_face", "#fbfaf4", rough=0.5), axis="x", seg=24, name="dial_face")
    for i in range(7):
        a = math.radians(-135 + i * 45)
        box((0.002, 0.012, 0.003), (x - 0.0215, y + math.cos(a) * 0.04, z - math.sin(a) * 0.04), black(), rot=(math.degrees(a), 0, 0), name="dial_tick")
    lathe([(0.0, 0.0), (0.04, 0.0), (0.04, 0.003), (0.0, 0.003)], (x - 0.0215, y, z), mat("dial_hot", TOMATO, rough=0.5), seg=18, rot=(0, 0, 90), arc=70, name="dial_band")
    if live:
        root = empty("temp_needle", (x - 0.0235, y, z))
        nd = box((0.003, 0.042, 0.005), (0.0, 0.012, 0.0), red(), bevel=0, name="temp_needle_mesh")
        nd.parent = root
    else:
        box((0.003, 0.042, 0.005), (x - 0.0235, y + 0.012, z - 0.012), red(), rot=(-40, 0, 0), name="dial_needle")
    cyl(0.007, 0.006, (x - 0.024, y, z), black(), axis="x", seg=10, name="dial_pin")


def _flue(x=1.33, z=0.2, y0=1.6, r=0.09):
    cyl(r, 1.95 - y0, (x, (y0 + 1.95) / 2, z), black(), seg=18, name="flue")
    cyl(r + 0.018, 0.05, (x, y0 + 0.025, z), black(), seg=18, name="flue_collar")
    cyl(r + 0.012, 0.03, (x, 1.75, z), steel_dark(), seg=18, name="flue_band")


# ---------------------------------------------------------------- the deck ovens (Termoforno): real size, against the right wall
# Each is built to a real oven (REFERENCE.md) round its deck, DECKS in common.py (FPWorld.DECKS follows it): the deck's
# top at y, from the mouth line mx back d into the oven, w wide round zc, the chamber h tall. The game lays its deck map
# on the deck at 3.26 mm a unit (FPWorld.DECK_S), so a pizza in it is a real 30 cm. The cabinet is hollow round the
# chamber (its lining inside out, seen from within, a part named `chamber`), the facade a plate with the mouth cut in it,
# the landing shelf in front of the mouth where pizzas wait (its top 22 mm under the deck), all on a steel stand. The
# back is at BACK_X, against the wall, between the side counter (z -0.28) and the freezer (z 0.72).
BACK_X = 1.6


def _plate(m, x0, x1, z0, z1, y0, y1, hz0, hz1, hy0, hy1, name="facade"):
    """a plate from x0 to x1 over z0..z1, y0..y1 with a rectangular hole hz0..hz1, hy0..hy1 (the mouth) in it"""
    xc, xs = (x0 + x1) / 2, x1 - x0
    for (sy, cy, sz, cz) in ((y1 - hy1, (hy1 + y1) / 2, z1 - z0, (z0 + z1) / 2), (hy0 - y0, (y0 + hy0) / 2, z1 - z0, (z0 + z1) / 2),
                             (hy1 - hy0, (hy0 + hy1) / 2, hz0 - z0, (z0 + hz0) / 2), (hy1 - hy0, (hy0 + hy1) / 2, z1 - hz1, (hz1 + z1) / 2)):
        if sy > 0.001 and sz > 0.001: box((xs, sy, sz), (xc, cy, cz), m, bevel=0, name=name)


def _deck_cabinet(D, y0, y1, zl, zr, body_m, front_m, trim_m, lining, deck_m):
    """one deck: a hollow cabinet from y0 to y1 round the chamber (bottom, top, back and sides), its front a plate
    with the mouth in it, a stainless frame round the mouth, the inside-out lining and the stone deck"""
    mx, zc, y, h, w, d = D["mx"], D["zc"], D["y"], D["h"], D["w"], D["d"]
    xf = mx - 0.02
    zi0, zi1 = zc - w / 2, zc + w / 2
    xm, zm, zs, xs = (mx + BACK_X) / 2, (zl + zr) / 2, zr - zl, BACK_X - mx
    box((xs, y - 0.02 - y0, zs), (xm, (y0 + y - 0.02) / 2, zm), body_m, bevel=0, name="body_bottom")
    box((xs, y1 - (y + h), zs), (xm, (y + h + y1) / 2, zm), body_m, bevel=0, name="body_top")
    box((BACK_X - mx - d, h + 0.02, zs), ((mx + d + BACK_X) / 2, y - 0.02 + (h + 0.02) / 2, zm), body_m, bevel=0, name="body_back")
    for (a, b) in ((zl, zi0), (zi1, zr)):
        box((d, h + 0.02, b - a), (mx + d / 2, y - 0.02 + (h + 0.02) / 2, (a + b) / 2), body_m, bevel=0, name="body_side")
    _plate(front_m, xf, mx, zl, zr, y0, y1, zi0, zi1, y, y + h)
    f = 0.022
    for (sz, sy, cy, cz) in ((w + 2 * f, f, y + h + f / 2, zc), (w + 2 * f, 0.012, y - 0.006, zc), (f, h, y + h / 2, zi0 - f / 2), (f, h, y + h / 2, zi1 + f / 2)):
        box((0.01, sy, sz), (xf - 0.005, cy, cz), trim_m, bevel=0.003, name="mouth_frame")
    box((d, h + 0.01, w), (mx + d / 2, y - 0.01 + (h + 0.01) / 2, zc), lining, bevel=0.012, seg=3, flip=True, name="chamber")
    box((d, 0.02, w), (mx + d / 2, y - 0.01, zc), deck_m, bevel=0, name="deck")


def _deck_block(D, y0, y1, zl, zr, body_m, front_m):
    """a deck that stays shut (the twin's lower one): the cabinet solid, its door closed over the mouth"""
    xm = (D["mx"] - 0.02 + BACK_X) / 2
    box((BACK_X - D["mx"] + 0.02, y1 - y0, zr - zl), (xm, (y0 + y1) / 2, (zl + zr) / 2), body_m, bevel=0, name="body_low")
    box((0.004, y1 - y0 - 0.02, zr - zl - 0.02), (D["mx"] - 0.0215, (y0 + y1) / 2, (zl + zr) / 2), front_m, bevel=0, name="facade_low")
    deck_door(D)


def deck_door(D):
    """a deck oven's door, shut over its mouth: a brushed stainless panel 50 mm bigger than the mouth all round, a
    smoked glass window, a tubular handle on two standoffs along its top, the hinge blocks along its bottom (it drops
    down to open)"""
    mx, zc, y, h, w = D["mx"], D["zc"], D["y"], D["h"], D["w"]
    x = mx - 0.022 - 0.014                    # (its middle: 28 mm thick, against the frame round the mouth)
    st, dark = steel(), steel_dark()
    dh, dw = h + 0.07, w + 0.1
    box((0.028, dh, dw), (x, y - 0.02 + dh / 2, zc), st, bevel=0.008, name="door")
    wy0, wy1 = y + 0.02, y + h - 0.01
    box((0.004, wy1 - wy0 + 0.03, w - 0.05), (x - 0.0145, (wy0 + wy1) / 2, zc), dark, bevel=0.004, name="window_frame")
    box((0.003, wy1 - wy0, w - 0.09), (x - 0.017, (wy0 + wy1) / 2, zc), mat("smoked_glass", "#1d252b", rough=0.12, metal=0.1), bevel=0, name="window")
    box((0.001, 0.012, w * 0.6), (x - 0.0186, wy1 - 0.025, zc - 0.03), mat("glass_glint", "#5d6f7b", rough=0.1), bevel=0, name="glint")
    hy = y + h + 0.022
    for s in (-1, 1):
        cyl(0.009, 0.04, (x - 0.034, hy, zc + s * (w / 2 - 0.02)), chrome(), axis="x", seg=10, name="standoff")
    cyl(0.0125, w - 0.0, (x - 0.054, hy, zc), chrome(), axis="z", seg=14, name="handle")
    for s in (-1, 1):
        box((0.03, 0.03, 0.06), (x - 0.008, y - 0.012, zc + s * (w / 2 - 0.01)), dark, bevel=0.005, name="hinge")


def _deck_column(x, y0, y1, z0, z1, panel_m, knob_m, top=True):
    """the control column on the right of an electric deck: a black enamel panel with the thermometer, the
    temperature display, the top and deck heat knobs (cielo, platea) and the power lamp"""
    zc = (z0 + z1) / 2
    box((0.006, y1 - y0 - 0.03, z1 - z0 - 0.03), (x - 0.003, (y0 + y1) / 2, zc), panel_m, bevel=0.003, name="panel")
    _dial(x - 0.002, y1 - 0.085, zc, panel_m, live=top)
    box((0.006, 0.04, 0.1), (x - 0.008, y1 - 0.18, zc), black(), bevel=0, name="display")
    if top:                    # (the working deck's: the game writes its heat here, red figures facing the room)
        empty("temp_display", (x - 0.0115, y1 - 0.18, zc))
    for k, zz in enumerate((zc - 0.035, zc + 0.035)):
        ky = y1 - 0.26
        cyl(0.024, 0.03, (x - 0.02, ky, zz), knob_m, axis="x", seg=16, bevel=0.008, name="knob")
        box((0.005, 0.018, 0.006), (x - 0.0365, ky + 0.008, zz), white(), name="knob_mark")
    # the lamps: power (green) and heating (amber, lit while the elements are on), dark lenses the game lights at
    # 'lamp_power' and 'lamp_heat' (the working deck's)
    for k, (nm, off) in enumerate((("power", "#2a5a34"), ("heat", "#5a3a16"))):
        zz = zc - 0.025 + k * 0.05
        sphere(0.009, (x - 0.004, y1 - 0.32, zz), mat("lamp_off_" + nm, off, rough=0.4), seg=10, rings=6, name="lamp_" + nm + "_lens")
        if top: empty("lamp_" + nm, (x - 0.008, y1 - 0.32, zz))


def _deck_stand(x0, x1, z0, z1, top):
    """the steel stand: square legs on castors, a frame under the oven, a shelf low down with trays on it"""
    s = steel()
    for x in (x0 + 0.025, x1 - 0.025):
        for z in (z0 + 0.025, z1 - 0.025):
            box((0.04, top - 0.07, 0.04), (x, 0.07 + (top - 0.07) / 2, z), s, bevel=0.004, name="leg")
            cyl(0.028, 0.028, (x, 0.032, z), black(), axis="z", seg=12, name="castor")
            box((0.05, 0.012, 0.05), (x, 0.064, z), steel_dark(), bevel=0, name="castor_plate")
    box((x1 - x0, 0.035, z1 - z0), ((x0 + x1) / 2, top - 0.0175, (z0 + z1) / 2), s, bevel=0.004, name="stand_top")
    sy = min(0.2, top * 0.35)
    box((x1 - x0 - 0.05, 0.02, z1 - z0 - 0.05), ((x0 + x1) / 2, sy, (z0 + z1) / 2), s, bevel=0.003, name="shelf")
    if top - sy > 0.14:
        for i in range(3):
            box((min(0.42, x1 - x0 - 0.12), 0.018, 0.32), (x0 + 0.06 + min(0.42, x1 - x0 - 0.12) / 2, sy + 0.02 + i * 0.019, z0 + 0.22 + i * 0.03),
                mat("tray", "#9aa3a8", rough=0.4, metal=0.25), name="tray")


def _deck_landing(D, depth=0.28):
    """the loading shelf in front of the mouth, its top 22 mm under the deck, on two brackets to the facade"""
    mx, zc, y, w = D["mx"], D["zc"], D["y"], D["w"]
    xf = mx - 0.02
    box((depth, 0.02, w + 0.04), (xf - depth / 2, y - 0.032, zc), steel(), bevel=0.005, name="landing")
    for s in (-1, 1):
        tube([(xf, y - 0.1, zc + s * (w / 2 - 0.06)), (xf - depth + 0.06, y - 0.043, zc + s * (w / 2 - 0.06))], 0.008, steel_dark(), name="landing_bracket")


@model("oven.electric", key="electric")
@model("oven.electric2", key="electric2")
@model("oven.gas", key="gas")
def deck_oven(key):
    """a Termoforno deck oven, real size round its deck (DECKS): the compact electric for 2 pizzas, the twin-deck
    electric (two decks stacked; the game works the upper one and the lower stays shut) or the gas deck for 6"""
    D = DECKS[key]
    mx, zc, y, h, w, d = D["mx"], D["zc"], D["y"], D["h"], D["w"], D["d"]
    gas = key == "gas"
    xf = mx - 0.02
    side = 0.03 if gas else 0.05
    zl, zr = zc - w / 2 - side, zc + w / 2 + side
    zcol = zr + (0 if gas else 0.18)                           # an electric's control column on the right
    body_m = mat("enamel", CHARCOAL, rough=0.4) if gas else steel()
    front_m = steel()
    trim = steel_dark()
    lining = mat("oven_steel_in", "#3b3836", rough=0.7)
    deck_m = _deck_stone()
    y1 = y + h + (0.17 if gas else 0.15)                       # the top of the working deck's cabinet
    y0 = y - (0.35 if gas else 0.12)                           # its bottom (the gas burners' chamber under the deck)
    if key == "electric2":
        low = dict(D, y=y - 0.42)                              # the lower deck, 420 mm under the upper one
        _deck_stand(xf, BACK_X, zl, zcol, low["y"] - 0.1)
        _deck_block(low, low["y"] - 0.1, y0, zl, zr, body_m, front_m)
        box((BACK_X - xf, y0 - low["y"] + 0.1, 0.18), ((xf + BACK_X) / 2, (low["y"] - 0.1 + y0) / 2, zr + 0.09), body_m, bevel=0, name="column_low")
        _deck_column(xf, low["y"] - 0.1, y0, zr, zcol, black(), mat("knob_cheese", CHEESE, rough=0.4), top=False)
    else:
        _deck_stand(xf, BACK_X, zl, zcol, y0)
    _deck_cabinet(D, y0, y1, zl, zr, body_m, front_m, trim, lining, deck_m)
    _deck_landing(D)
    if not gas:
        box((BACK_X - xf, y1 - y0, 0.18), ((xf + BACK_X) / 2, (y0 + y1) / 2, zr + 0.09), body_m, bevel=0, name="column")
        _deck_column(xf, y0, y1, zr, zcol, black(), mat("knob_cheese", CHEESE, rough=0.4))
        # the elements glowing under the ceiling, across the chamber
        glow = mat("element", "#ff7a3a", rough=0.5, emit="#ff5a1a", emit_k=2.2)
        n = max(2, int(round(d / 0.16)))
        els = []
        for i in range(n):
            ex = mx + d * (i + 0.5) / n
            els.append(tube([(ex, y + h - 0.014, zc - w / 2 + 0.03), (ex, y + h - 0.014, zc + w / 2 - 0.03)], 0.006, glow, name="element"))
            for s in (-1, 1):
                box((0.016, 0.02, 0.01), (ex, y + h - 0.006, zc + s * (w / 2 - 0.04)), steel_dark(), bevel=0, name="element_clip")
        lib.join(els, "elements")                  # (the game lights them while they heat)
    else:
        # the burner along the back of the deck, its row of blue flames (so the back bakes first)
        bx = mx + d - 0.03
        box((0.03, 0.02, w - 0.06), (bx, y + 0.01, zc), black(), bevel=0, name="burner")
        flame_in = mat("gas_flame_in", "#4aa8ff", rough=0.4, emit="#3a9cff", emit_k=3.5)
        n = int((w - 0.08) / 0.06)
        fl = []
        for i in range(n):
            fl.append(cyl(0.009, 0.032, (bx - 0.004, y + 0.036, zc - (w - 0.1) / 2 + i * (w - 0.1) / (n - 1)), flame_in, seg=8, r2=0.002, name="burner_flame"))
        # the control panel under the landing: two burner knobs, the igniter, the flame window
        py = (y0 + y - 0.06) / 2
        box((0.006, y - 0.08 - y0 - 0.04, w - 0.1), (xf - 0.003, py, zc), steel_dark(), bevel=0.003, name="gas_panel")
        for zz in (zc - 0.3, zc - 0.18):
            cyl(0.028, 0.03, (xf - 0.02, py + 0.03, zz), black(), axis="x", seg=16, bevel=0.008, name="knob")
            box((0.005, 0.02, 0.006), (xf - 0.0365, py + 0.04, zz), white(), name="knob_mark")
        cyl(0.012, 0.016, (xf - 0.012, py + 0.03, zc - 0.07), red(), axis="x", seg=12, name="igniter")
        empty("pilot", (xf - 0.03, py + 0.03, zc - 0.13))     # the pilot's knob and igniter (the game: hold it in to light it)
        box((0.004, 0.05, 0.3), (xf - 0.007, py - 0.04, zc + 0.18), mat("slot", "#141617", rough=0.6), bevel=0, name="flame_window")
        flame = mat("gas_flame", "#4aa8ff", rough=0.4, emit="#3a9cff", emit_k=3.5)
        for i in range(6):
            fl.append(cyl(0.008, 0.026, (xf - 0.01, py - 0.045, zc + 0.06 + i * 0.048), flame, seg=8, r2=0.002, name="flame"))
        lib.join(fl, "flames")                     # (the game shows them while it burns)
        # the thermometer over the mouth, the flue up from the back into the hood, the gas pipe from the wall
        _dial(xf - 0.002, y + h + 0.085, zc + w / 2 - 0.12, steel(), live=True)
        _flue(BACK_X - 0.16, zc, y1, 0.065)
        tube([(BACK_X - 0.06, 0.25, zr - 0.06), (BACK_X - 0.06, y0 + 0.05, zr - 0.06)], 0.016, mat("gas_pipe", "#d4a72c", rough=0.4, metal=0.3), name="gas_pipe")
        box((0.05, 0.03, 0.03), (BACK_X - 0.06, 0.45, zr - 0.06), mat("valve", "#e0b23a", rough=0.4, metal=0.3), bevel=0.006, name="gas_valve")
    # the badge over the mouth: black enamel, red letters
    bz = zc - (0.08 if gas else 0.0)
    badge("TERMOFORNO", (xf - 0.002, y + h + (y1 - y - h) * 0.55, bz), (0, -90, 0), 0.26, 0.045, plate_col="#1c1e20", text_col="#e0533a", metal_text=False)
    # louvres on the side you see from the counter, vents along the top
    for i in range(4):
        box((min(0.3, d * 0.6), 0.012, 0.01), (mx + d * 0.45, y - 0.02 + 0.03 + i * 0.045, zl - 0.004), black(), bevel=0, name="louvre")
    for i in range(5):
        box((0.26, 0.004, 0.018), (mx + d * 0.55, y1 + 0.002, zc - w / 2 + 0.08 + i * (w - 0.16) / 4), black(), bevel=0, name="vent")


@model("oven_door.electric", key="electric")
@model("oven_door.electric2", key="electric2")
@model("oven_door.gas", key="gas")
def oven_door_deck(key):
    """the door that shuts a deck oven's mouth between services (room coordinates, like the oven)"""
    deck_door(DECKS[key])


def _half_dome(m, rx, ry, rz, y0, name="dome"):
    """the part of the dome you see in the kitchen: a quarter of an ellipsoid standing against the wall (x < WALL_X)
    on its springline y0, round the oven's middle, with its flat underside closed"""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=56, v_segments=28, radius=1.0)
    c = Vector((WALL_X + 0.01, y0, DVZ))
    bm.transform(Matrix.Translation(c) @ Matrix.Diagonal(Vector((rx + 0.01, ry, rz, 1.0))))
    for no in ((1, 0, 0), (0, -1, 0)):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=c, plane_no=Vector(no), clear_outer=True)
    # the entrance passes through it: open the mouth's shape (and a little more, its ragged edge hidden behind the
    # entrance arch's face) so you see into the vault
    a, mg = DMW / 2, 0.04
    cut = []
    for f in bm.faces:
        p = f.calc_center_median()
        u, h = abs(p.z - DVZ), p.y - DYD
        if u < a + mg and -0.01 < h < _mouth_top(min(u, a)) + mg: cut.append(f)
    bmesh.ops.delete(bm, geom=cut, context="FACES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = lib._finish_bm(bm, name, m, (0, 0, 0), (0, 0, 0), True, None)
    # the underside, where it overhangs the base: a half-ellipse plate
    pts = [(math.cos(math.pi / 2 + math.pi * i / 24) * rx, math.sin(math.pi / 2 + math.pi * i / 24) * rz) for i in range(25)]
    slab([(x, -z) for (x, z) in pts], 0.012, (WALL_X, y0, DVZ), m, rot=(90, 0, 0), name=name + "_under")
    return ob


def _entrance_arch(face_m, stone_m, iron_m, key_m):
    """the flat arch in front of the dome that the mouth is in: pillars either side of the mouth, the ring of stones
    round it with a keystone, the iron frame on its edge, and a deeper cap over it that meets the dome"""
    a, W = DMW / 2, D_FW
    ring = 0.36                               # the arch's top edge over the mouth; the cap above runs up to the outer arch
    arch = _mouth_arch()                      # (right to left)
    inner = arch[::-1][1:-1]                  # (left to right, without the springings)

    def put(poly, depth, m, name, x=DXM):
        # a shape drawn in z-y round the oven's middle and the deck, extruded back into the oven from x
        slab(poly, depth, (x + depth, DYD, DVZ), m, rot=(0, -90, 0), name=name)
    for s in (-1, 1):
        put([(s * a, -0.05), (s * W, -0.05), (s * W, DMJ), (s * a, DMJ)], D_FD, face_m, "pillar")
    put([(-W, DMJ), (-a, DMJ)] + inner + [(a, DMJ), (W, DMJ), (W, ring), (-W, ring)], D_FD, face_m, "arch_face")
    outer = [(W * math.cos(math.pi * i / 20), DMJ + W * math.sin(math.pi * i / 20)) for i in range(21)]
    put([(W, ring)] + [p for p in outer if p[1] > ring + 0.005] + [(-W, ring)], 0.26, face_m, "arch_cap")
    # the stones round the mouth, wedge-shaped, the keystone at the crown, with a little gap between them; two upright
    # stones down each jamb
    n = len(arch) - 1
    for i in range(n):
        (z0, y0), (z1, y1) = arch[i], arch[i + 1]
        (nz0, ny0), (nz1, ny1) = _arch_out(z0), _arch_out(z1)
        poly = [(z0, y0), (z0 + nz0 * 0.075, y0 + ny0 * 0.075), (z1 + nz1 * 0.075, y1 + ny1 * 0.075), (z1, y1)]
        cz, cy = sum(p[0] for p in poly) / 4, sum(p[1] for p in poly) / 4
        poly = [(cz + (pz - cz) * 0.93, cy + (py - cy) * 0.93) for (pz, py) in poly]
        put(poly, 0.014, key_m if i == n // 2 else stone_m, "voussoir", x=DXM - 0.012)
    for s in (-1, 1):
        for k in range(2):
            y0, y1 = k * DMJ / 2 + 0.003, (k + 1) * DMJ / 2 - 0.003
            put([(s * (a + 0.003), y0), (s * (a + 0.075), y0), (s * (a + 0.075), y1), (s * (a + 0.003), y1)], 0.014, stone_m, "jamb_stone", x=DXM - 0.012)
    # the iron frame on the mouth's edge
    pts = [(-a, 0.0), (-a, DMJ)] + inner + [(a, DMJ), (a, 0.0)]
    tube([(DXM - 0.006, DYD + y, DVZ + z) for (z, y) in pts], 0.006, iron_m, seg=8, name="mouth_frame")


def _tunnel_lining(m):
    """the entrance's inside, through the arch's depth: its sides and the soffit of its arch lined with firebrick, as
    the vault is (just inside the arch's own faces)"""
    a, d = DMW / 2 - 0.003, D_FD + 0.02
    x = DXM + 0.004 + d / 2
    for s in (-1, 1):
        box((d, DMJ, 0.006), (x, DYD + DMJ / 2, DVZ + s * a), m, bevel=0, name="tunnel_side")
    arch = _mouth_arch(16)
    for i in range(len(arch) - 1):
        (z0, y0), (z1, y1) = arch[i], arch[i + 1]
        ln = math.hypot(z1 - z0, y1 - y0)
        ang = math.degrees(math.atan2(y1 - y0, z1 - z0))
        box((d, 0.006, ln + 0.004), (x, DYD + (y0 + y1) / 2 - 0.003, DVZ + (z0 + z1) / 2), m, rot=(-ang, 0, 0), bevel=0, name="tunnel_soffit")


def _arch_out(z):
    """the outward direction from the mouth's arch at z (its normal, in z-y)"""
    a = DMW / 2
    R = (a * a + (DMH - DMJ) ** 2) / (2 * (DMH - DMJ))
    cy = DMH - R
    y = _mouth_top(z)
    v = Vector((z, y - cy))
    v.normalize()
    return v.x, v.y


def _base(base_m, stone_m, wood):
    """the oven's base: brick (or steel cladding) from the floor to the hearth, with the log store, an opening under
    the landing; the landing itself, a stone slab in front of the mouth on two corbels"""
    x0, z0, z1, top = DXM - 0.04, DVZ - 0.48, DVZ + 0.48, DYD - 0.02
    nz0, nz1, ny0, ny1 = DVZ - 0.28, DVZ + 0.28, 0.12, 0.62          # the log store's opening (fp.logs stands in it)
    xc = (x0 + WALL_X) / 2
    d = WALL_X - x0
    box((d, ny0, z1 - z0), (xc, ny0 / 2, (z0 + z1) / 2), base_m, bevel=0, name="base")
    box((d, top - ny1, z1 - z0), (xc, (ny1 + top) / 2, (z0 + z1) / 2), base_m, bevel=0, name="base")
    box((d, ny1 - ny0, nz0 - z0), (xc, (ny0 + ny1) / 2, (z0 + nz0) / 2), base_m, bevel=0, name="base")
    box((d, ny1 - ny0, z1 - nz1), (xc, (ny0 + ny1) / 2, (nz1 + z1) / 2), base_m, bevel=0, name="base")
    # inside the log store: soot-dark brick, its floor, logs stacked at the back with their ends to you
    dark = mat("store_in", "#3a2a22", rough=0.9)
    box((0.02, ny1 - ny0, nz1 - nz0), (1.55, (ny0 + ny1) / 2, (nz0 + nz1) / 2), dark, bevel=0, name="store_back")
    for z in (nz0 + 0.01, nz1 - 0.01):
        box((1.55 - x0, ny1 - ny0, 0.02), ((x0 + 1.55) / 2, (ny0 + ny1) / 2, z), dark, bevel=0, name="store_side")
    box((1.55 - x0, 0.02, nz1 - nz0), ((x0 + 1.55) / 2, ny1 - 0.01, (nz0 + nz1) / 2), dark, bevel=0, name="store_top")
    box((1.55 - x0, 0.02, nz1 - nz0), ((x0 + 1.55) / 2, ny0 + 0.01, (nz0 + nz1) / 2), dark, bevel=0, name="store_floor")
    if wood:
        # (the game's rack of logs to take from stands in the middle, fp.logs; these fill the store either side of it)
        bark = mat("bark", "#6b4a2b", rough=0.9)
        end = mat("end_grain", "#d6b27a", rough=0.8)
        import random
        rnd = random.Random(11)
        for zc in (nz0 + 0.085, nz1 - 0.085):
            for row in range(6):
                for k in (-1, 1):
                    r = rnd.uniform(0.032, 0.038)
                    z = zc + k * 0.037 + (0.018 if row % 2 else 0.0) * -k
                    y = ny0 + 0.02 + r + row * 0.075
                    if y + r > ny1 - 0.02: continue
                    cyl(r, 0.22, (x0 + 0.125, y, z), bark, axis="x", seg=10, name="stored_log")
                    cyl(r * 0.85, 0.004, (x0 + 0.013, y, z), end, axis="x", seg=10, name="stored_log_end")
    # the landing: a slab in front of the mouth, just under the deck, on two corbels
    box((DXM + 0.04 - LAND_X, 0.04, 0.94), ((LAND_X + DXM + 0.04) / 2, DYD - 0.03, DVZ), stone_m, bevel=0.004, name="landing")
    for z in (DVZ - 0.4, DVZ + 0.4):
        slab([(0.2, 0.0), (0.2, 0.16), (0.0, 0.16)], 0.05, (x0 - 0.2, DYD - 0.05 - 0.16, z - 0.025), stone_m, name="corbel")


@model("oven.wood", kind="wood")
@model("oven.rotary", kind="rotary")
def dome_oven(kind):
    """a Neapolitan dome oven at its real size, built into the right wall (see above): in the kitchen, the brick base
    with the log store, the stone landing, the entrance arch with the mouth framed in stones and iron, the mosaic
    half-dome round it, the badge and thermometer, the flue up into the hood; behind the wall, the firebrick vault over
    the round deck with the fire bed against its left side. The rotary version is clad in steel and blue mosaic, with
    the turning hearth."""
    wood = kind == "wood"
    if wood:
        base_m = pbr("oven_brick", "ph:red_brick", uvs=0.9)
        dome_m = pbr("mosaic", "mosaic", uvs=0.5)
        face_m = pbr("mosaic_face", "mosaic", uvs=0.5)
        stone_m = marble()
        arch_m = mat("arch_stone", "#d9cfbd", rough=0.75, tex="stone", uvs=0.5)
        key_m = mat("brass", "#c9973a", rough=0.35, metal=1.0)
    else:
        base_m = steel()
        dome_m = mat("mosaic_blue_dome", "#ffffff", rough=0.3, tex="mosaic_blue", uvs=0.45)
        face_m = mat("mosaic_blue", "#ffffff", rough=0.3, tex="mosaic_blue", uvs=0.45)
        stone_m = steel_dark()
        arch_m = steel_dark()
        key_m = red()
    iron = mat("iron", "#2e2a27", rough=0.5, metal=1.0)
    _base(base_m, stone_m, wood)
    # the vault (its soot painted on after the bake: _soot)
    lining = pbr("firebrick", "firebrick", uvs=0.92) if wood else mat("oven_steel_in", "#3b3836", rough=0.7)
    _vault(lining, _deck_stone())
    if wood:
        # the fire bed against the left wall: embers in their ash, the charred ends of logs laid along the wall (the
        # game burns its own logs on top of these; the flames are the game's too)
        fx, fz = DFIRE
        cyl(0.15, 0.008, (fx, DYD + 0.004, fz), mat("ash", "#8a8580", rough=0.95), seg=20, name="ash")
        blobs([("ellipsoid", (fx, DYD + 0.012, fz), 0.11, (1.0, 0.22, 0.9))], mat("embers", "#ff6a1a", rough=0.6, emit="#ff4a0a", emit_k=2.2), res=0.012, name="embers", tris=200)
        # the ash the fires leave, raked to the side of the bed: a part of its own the game grows with the ash in the
        # oven (the point 'ash_heap' on the deck, the heap 'ash_heap_mesh' round it) and hides when it is raked out
        heap = empty("ash_heap", (fx + 0.06, DYD, fz + 0.13))
        hm = sphere(0.1, (0, 0, 0), mat("ash_heap", "#8f8b86", rough=0.95), seg=18, rings=8, scale=(1.0, 0.32, 0.85), name="ash_heap_mesh")
        hm.parent = heap
        char = mat("charred", "#2a1d16", rough=0.95)
        for (ang, dy, dz) in ((6, 0.03, -0.04), (-8, 0.03, 0.03), (3, 0.075, -0.005)):
            cyl(0.03, 0.3, (fx, DYD + dy, fz + dz), char, axis="x", seg=10, rot=(0, ang, 0), name="charred_log")
    else:
        # the gas burner on the left, and the turning hearth itself
        fx, fz = DFIRE
        box((0.3, 0.025, 0.06), (fx, DYD + 0.0125, fz), steel_dark(), bevel=0, name="burner")
        cyl(DR - 0.12, 0.004, (DVX + 0.02, DYD + 0.002, DVZ + 0.08), mat("turntable", "#cdb48a", rough=0.85), seg=48, name="turntable")
        cyl(0.04, 0.01, (DVX + 0.02, DYD + 0.005, DVZ + 0.08), steel_dark(), seg=16, name="hub")
    # the front: the entrance arch, the half-dome round it, the flue
    _entrance_arch(face_m, arch_m, iron, key_m)
    _tunnel_lining(lining)
    fx_, fy_, fz_ = DOME_F
    _half_dome(dome_m, fx_, fy_, fz_, DYD - 0.03)
    _flue(DXM + 0.15, DVZ, 1.55, 0.08)
    # the maker's badge on the arch, the thermometer beside it
    badge("ARDENTE" if wood else "ARDENTE ROTO", (DXM - 0.002, DYD + 0.47, DVZ), (0, -90, 0), 0.26, 0.05,
          plate_col="#b8862e", text_col="#2a2118", metal_text=False)
    _dial(DXM + 0.002, DYD + 0.43, DVZ + 0.25, face_m, live=True)


# the inside-out chamber stays its own part, so the checks can tell it is meant to be inside out
deck_oven.keep = ("chamber", "temp_needle_mesh", "elements", "flames")
dome_oven.keep = ("chamber", "temp_needle_mesh", "ash_heap_mesh")
dome_oven.after = _soot


@model("logs")
def logs():
    """prop: logs for the wood oven in an iron rack (origin on the oven base, beside the mouth)"""
    bark = mat("bark", "#5c4330", rough=0.95)
    end = mat("end_grain", "#c9a774", rough=0.8)
    iron = mat("iron", "#2a2522", rough=0.5, metal=0.6)
    import random
    rnd = random.Random(3)
    rows = [(3, 0.0), (2, 0.065), (1, 0.13)]
    for n, y in rows:
        for i in range(n):
            z = (i - (n - 1) / 2) * 0.066
            r = rnd.uniform(0.031, 0.038)
            L = rnd.uniform(0.2, 0.25)
            x = rnd.uniform(-0.015, 0.015)
            cyl(r, L, (x, y + 0.04 + r, z), bark, axis="x", seg=9, name="log")
            for sx in (-1, 1):
                cyl(r * 0.85, 0.004, (x + sx * L / 2, y + 0.04 + r, z), end, axis="x", seg=9, name="log_end")
    for x in (-0.07, 0.07):
        tube([(x, 0.0, -0.11), (x, 0.03, -0.11), (x, 0.03, 0.11), (x, 0.0, 0.11)], 0.008, iron, name="rack_base")
        tube([(x, 0.03, -0.11), (x, 0.22, -0.115)], 0.007, iron, name="rack_up")
        tube([(x, 0.03, 0.11), (x, 0.22, 0.115)], 0.007, iron, name="rack_up")


@model("prep")
def prep():
    s = steel()
    # the counter along the left wall, its front facing the player (+X)
    # the cabinet, open over the sink (its bowl drops 190 mm into it): full height either side of the sink, and under
    # the bowl only up to the bowl's floor, with a front and back rail and an end panel round it
    box((0.6, 0.76, 0.9), (-1.33, 0.5, -0.65), s, bevel=0.005, name="body")
    box((0.6, 0.59, 0.4), (-1.33, 0.415, 0.0), s, bevel=0.005, name="body_sink")
    box((0.05, 0.18, 0.4), (-1.055, 0.79, 0.0), s, bevel=0, name="body_front")
    box((0.07, 0.18, 0.4), (-1.595, 0.79, 0.0), s, bevel=0, name="body_back")
    box((0.6, 0.18, 0.012), (-1.33, 0.79, 0.194), s, bevel=0, name="body_end")
    _legs((-1.58, -1.08), (-1.04, 0.14))
    for (z0, z1, hz) in ((-1.07, -0.47, -0.51), (-0.43, 0.17, -0.39)):
        _fridge_door(z0, z1, 0.17, 0.83, -1.03, hz, facing="+x")
    # the top, round the sink (sink x -1.55..-1.09, z -0.2..0.2)
    box((0.64, 0.04, 0.91), (-1.32, 0.9, -0.655), s, bevel=0.005, name="top_a")
    box((0.64, 0.04, 0.02), (-1.32, 0.9, 0.2), s, name="top_b")
    box((0.07, 0.04, 0.4), (-1.6, 0.9, 0.0), s, name="top_c")
    box((0.08, 0.04, 0.4), (-1.05, 0.9, 0.0), s, name="top_d")
    box((0.04, 0.12, 1.32), (-1.61, 0.98, -0.45), s, name="upstand")
    # the sink bowl and its tap
    for (sx, sz, cx, cz) in [(0.48, 0.01, -1.32, -0.2), (0.48, 0.01, -1.32, 0.2), (0.01, 0.4, -1.56, 0.0), (0.01, 0.4, -1.08, 0.0)]:
        box((sx, 0.2, sz), (cx, 0.81, cz), steel_dark(), name="sink_wall")
    box((0.48, 0.01, 0.4), (-1.32, 0.715, 0.0), steel_dark(), name="sink_floor")
    cyl(0.025, 0.004, (-1.32, 0.722, 0.0), black(), seg=12, name="drain")
    tube([(-1.6, 0.92, 0.12), (-1.6, 1.22, 0.12), (-1.56, 1.27, 0.12), (-1.48, 1.25, 0.12), (-1.44, 1.16, 0.12)], 0.012, chrome(), name="tap")
    box((0.08, 0.015, 0.02), (-1.6, 1.05, 0.16), chrome(), rot=(0, 0, 20), name="tap_lever")
    # the prep tablet's mount on the wall (the screen itself is drawn by the game in service)
    box((0.04, 0.69, 0.92), (-1.627, 1.42, -0.42), black(), bevel=0.012, name="tablet_bezel")
    box((0.004, 0.63, 0.86), (-1.6055, 1.42, -0.42), dark_glass(), name="tablet_screen")
    # deli tubs with coloured lids and a day dot, a chopping board and a knife
    tub = mat("tub", "#f6f6f2", rough=0.35)
    lids = [mat("lid_red", "#c0392b", rough=0.4), mat("lid_white", "#eeeeea", rough=0.4), mat("lid_blue", "#2f6aa8", rough=0.4)]
    dots = [mat("dot_yellow", "#f1c40f", rough=0.5), mat("dot_green", "#2ecc71", rough=0.5), mat("dot_orange", "#e67e22", rough=0.5)]
    for k, (x, z) in enumerate([(-1.46, -0.68), (-1.46, -0.52), (-1.28, -0.62)]):
        box((0.14, 0.13, 0.14), (x, 0.985, z), tub, bevel=0.012, name="tub")
        box((0.15, 0.015, 0.15), (x, 1.057, z), lids[k], bevel=0.005, name="tub_lid")
        cyl(0.012, 0.002, (x + 0.071, 0.99, z), dots[k], axis="x", seg=10, name="day_dot")
    box((0.38, 0.015, 0.28), (-1.3, 0.928, -0.36), mat("board_green", "#3f9a5a", rough=0.6), bevel=0.004, name="chop_board")
    box((0.2, 0.003, 0.04), (-1.28, 0.94, -0.34), chrome(), rot=(0, 20, 0), name="knife_blade")
    box((0.1, 0.016, 0.022), (-1.42, 0.945, -0.385), mat("knife_handle", "#2f6aa8", rough=0.5), rot=(0, 20, 0), bevel=0.004, name="knife_handle")
    # a shelf of jars above
    box((0.24, 0.025, 1.0), (-1.5, 1.9, -0.45), s, bevel=0.004, name="shelf")
    jar_cols = ["#c0392b", "#d9b23f", "#3f6b35", "#8a5c36", "#efe6d0"]
    for k in range(6):
        jm = mat("jar_" + jar_cols[k % 5], jar_cols[k % 5], rough=0.5)
        z = -0.88 + k * 0.17
        lathe([(0.0, 0.0), (0.045, 0.0), (0.05, 0.01), (0.05, 0.12), (0.0, 0.12)], (-1.5, 1.913, z), jm, seg=14, name="jar")
        lathe([(0.0, 0.12), (0.048, 0.12), (0.048, 0.15), (0.0, 0.15)], (-1.5, 1.913, z), mat("jar_lid", "#d0d4d6", rough=0.3, metal=0.7), seg=14, name="jar_lid")
