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
    # the cutting board (the board you slice on sits on it in service)
    box((0.56, 0.03, 0.5), (1.16, 0.935, -0.72), oak(), bevel=0.003, name="board")
    # the ladle rail on the wall, with a hook for each ladle (they hang at x 0.9 + i * 0.11)
    tube([(0.84, 1.3, -1.075), (1.64, 1.3, -1.075)], 0.008, chrome(), name="ladle_rail")
    for x in (0.86, 1.6):
        box((0.02, 0.04, 0.04), (x, 1.3, -1.095), chrome(), name="rail_bracket")
    for i in range(6):                       # six ladle sizes (data/equipment.json)
        x = 0.9 + i * 0.11
        tube([(x, 1.3, -1.075), (x, 1.32, -1.06), (x, 1.31, -1.045), (x, 1.295, -1.05)], 0.003, chrome(), caps=False, name="hook")
    # a spare peel (Palata, 330 mm perforated anodised aluminium) hanging on the right wall
    alu = mat("peel_alu", "#c9cdd0", rough=0.3, metal=1.0)
    slab([(-0.165, 0.0), (0.165, 0.0), (0.165, 0.25), (0.12, 0.33), (-0.12, 0.33), (-0.165, 0.25)], 0.003, (1.611, 1.34, -0.52), alu, rot=(0, -90, 180), name="peel_blade")
    tube([(1.613, 1.34, -0.52), (1.613, 2.0, -0.52)], 0.014, mat("peel_handle", "#2a2c2e", rough=0.4, metal=1.0), name="peel_handle")


@model("pass")
def pass_shelf():
    """prop: the heated pass (Caldoluce): a heated stainless plate on short legs under an infrared strip warmer on a
    chrome gantry (origin on the counter top)"""
    s = steel()
    for x in (-0.13, 0.13):
        for z in (-0.085, 0.085):
            cyl(0.008, 0.04, (x, 0.02, z), chrome(), seg=8, name="leg")
    box((0.3, 0.025, 0.2), (0, 0.052, 0), s, bevel=0.003, name="plate")
    box((0.27, 0.003, 0.17), (0, 0.0655, 0), mat("hot_plate", "#9fa6aa", rough=0.35, metal=1.0), bevel=0, name="hot")
    box((0.006, 0.02, 0.05), (0.151, 0.05, 0.05), black(), bevel=0.002, name="plate_switch")
    for x in (-0.14, 0.14):
        tube([(x, 0.064, -0.092), (x, 0.43, -0.092), (x, 0.455, -0.06)], 0.008, chrome(), name="gantry")
    # the strip warmer: an aluminium housing, a reflector and the glowing element under it
    box((0.32, 0.05, 0.1), (0, 0.47, -0.03), mat("warmer_alu", "#bfc4c7", rough=0.3, metal=1.0), bevel=0.004, name="lamp_housing")
    box((0.3, 0.004, 0.08), (0, 0.443, -0.03), mat("reflector", "#e6e9ea", rough=0.1, metal=1.0), bevel=0, name="reflector")
    tube([(-0.13, 0.452, -0.03), (0.13, 0.452, -0.03)], 0.006, mat("ir_element", "#ff4a1a", rough=0.4, emit="#ff3a10", emit_k=2.5), seg=8, name="element")
    badge("CALDOLUCE", (0, 0.475, 0.0205), (0, 0, 0), 0.12, 0.02, plate_col="#bfc4c7", text_col="#1c1e20", metal_text=False)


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


# ---------------------------------------------------------------- the ovens (all against the right wall, mouth facing the player)
# The mouth is where the oven view is drawn in service: x 1.04, centred y 1.1, z 0.2, 0.78 wide x 0.62 tall
# (z -0.19..0.59, y 0.79..1.41). Nothing may stand in front of that rectangle.

MZ0, MZ1, MY0, MY1 = -0.19, 0.59, 0.79, 1.41


def _around_mouth(m, x0, x1, z0, z1, y0, y1, name="facade"):
    """a wall of the oven's front with a hole where the mouth is"""
    xc, xs = (x0 + x1) / 2, x1 - x0
    box((xs, y1 - MY1, z1 - z0), (xc, (MY1 + y1) / 2, (z0 + z1) / 2), m, name=name)
    box((xs, MY0 - y0, z1 - z0), (xc, (y0 + MY0) / 2, (z0 + z1) / 2), m, name=name)
    box((xs, MY1 - MY0, MZ0 - z0), (xc, 1.1, (z0 + MZ0) / 2), m, name=name)
    box((xs, MY1 - MY0, z1 - MZ1), (xc, 1.1, (MZ1 + z1) / 2), m, name=name)


def _mouth_frame(m, x=1.04, w=0.05, dark_x=None):
    box((0.03, w, MZ1 - MZ0 + 2 * w), (x, MY1 + w / 2, 0.2), m, bevel=0.006, name="mouth_top")
    box((0.03, w, MZ1 - MZ0 + 2 * w), (x, MY0 - w / 2, 0.2), m, bevel=0.006, name="mouth_bottom")
    box((0.03, MY1 - MY0, w), (x, 1.1, MZ0 - w / 2), m, bevel=0.006, name="mouth_l")
    box((0.03, MY1 - MY0, w), (x, 1.1, MZ1 + w / 2), m, bevel=0.006, name="mouth_r")


# ---------------------------------------------------------------- inside the oven
# The deck you work on in service is a flat plane at YD, from the mouth (x 1.04) back to x 1.6 and across z -0.27..0.67
# (FPWorld maps the oven's 400 x 320 deck map onto it, 0.00235 m a unit). Pizzas waiting to go in sit on the landing
# shelf in front of the mouth (x 0.8..1.02). Each oven is hollow: a chamber lined in soot-dark brick or steel, seen
# through the mouth, with a stone deck, and its heat source (elements, burners, the fire bed).

YD = 0.80


def _chamber(x0, x1, z0, z1, y1, soot, deck_m, bevel):
    """the inside of the oven: an inside-out lining (seen from within, invisible from outside) and the stone deck"""
    box((x1 - x0, y1 - (YD - 0.01), z1 - z0), ((x0 + x1) / 2, (YD - 0.01 + y1) / 2, (z0 + z1) / 2), soot, bevel=bevel, seg=4, flip=True, name="chamber")
    box((x1 - x0, 0.02, z1 - z0), ((x0 + x1) / 2, YD - 0.01, (z0 + z1) / 2), deck_m, bevel=0, name="deck")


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


def _metal_stand():
    s = steel()
    for x in (1.1, 1.56):
        for z in (-0.22, 0.78):
            box((0.045, 0.52, 0.045), (x, 0.32, z), s, name="leg")
            cyl(0.03, 0.03, (x, 0.045, z), black(), axis="z", seg=12, name="castor")
            box((0.05, 0.012, 0.05), (x, 0.066, z), steel_dark(), name="castor_plate")
    box((0.52, 0.022, 1.04), (1.33, 0.2, 0.28), s, name="shelf")
    box((0.58, 0.05, 1.1), (1.33, 0.575, 0.28), s, name="stand_top")
    for i in range(3):
        box((0.42, 0.018, 0.32), (1.33, 0.22 + i * 0.019, 0.02 + i * 0.03), mat("tray", "#9aa3a8", rough=0.4, metal=0.25), name="tray")


def _dial(x, y, z, face_m):
    """a round temperature gauge on a front facing -X"""
    cyl(0.062, 0.024, (x - 0.006, y, z), chrome(), axis="x", seg=24, name="dial_rim")
    cyl(0.052, 0.004, (x - 0.019, y, z), mat("dial_face", "#fbfaf4", rough=0.5), axis="x", seg=24, name="dial_face")
    for i in range(7):
        a = math.radians(-135 + i * 45)
        box((0.002, 0.012, 0.003), (x - 0.0215, y + math.cos(a) * 0.04, z - math.sin(a) * 0.04), black(), rot=(math.degrees(a), 0, 0), name="dial_tick")
    lathe([(0.0, 0.0), (0.04, 0.0), (0.04, 0.003), (0.0, 0.003)], (x - 0.0215, y, z), mat("dial_hot", TOMATO, rough=0.5), seg=18, rot=(0, 0, 90), arc=70, name="dial_band")
    box((0.003, 0.042, 0.005), (x - 0.0235, y + 0.012, z - 0.012), red(), rot=(-40, 0, 0), name="dial_needle")
    cyl(0.007, 0.006, (x - 0.024, y, z), black(), axis="x", seg=10, name="dial_pin")


def _controls(face_m, knobs, display=True):
    """the control column to the right of the mouth: a big temperature dial, knobs, a power lamp"""
    box((0.016, 0.6, 0.16), (1.034, 1.1, 0.705), face_m, name="panel")
    _dial(1.026, 1.3, 0.705, face_m)
    knob_m = mat("knob_" + ("cheese" if face_m.name == "black" else "tomato"), CHEESE if face_m.name == "black" else TOMATO, rough=0.4)
    for k, y in enumerate((1.13, 1.0, 0.88)[:knobs]):
        cyl(0.034, 0.036, (1.008, y, 0.705), knob_m, axis="x", seg=18, bevel=0.012, name="knob")
        box((0.006, 0.026, 0.008), (0.988, y + 0.01, 0.705), white(), name="knob_mark")
    if display:
        box((0.006, 0.05, 0.11), (1.024, 1.2, 0.705), black(), name="display")
        text("400", (1.0205, 1.2, 0.705), mat("led", "#ff5a2a", emit="#ff4a1a", emit_k=2.5), size=0.032, depth=0.002, rot=(0, -90, 0), name="display_text")
    sphere(0.011, (1.024, 1.385, 0.76), mat("lamp_green", "#3cff6a", emit="#3cff6a", emit_k=2.5), seg=10, rings=6, name="power")


def _flue(x=1.33, z=0.2, y0=1.6, r=0.09):
    cyl(r, 1.95 - y0, (x, (y0 + 1.95) / 2, z), black(), seg=18, name="flue")
    cyl(r + 0.018, 0.05, (x, y0 + 0.025, z), black(), seg=18, name="flue_collar")
    cyl(r + 0.012, 0.03, (x, 1.75, z), steel_dark(), seg=18, name="flue_band")


def _handle_bar(x, y, z0, z1, m):
    """a chunky bar across the front, on two posts"""
    for z in (z0, z1):
        box((0.055, 0.03, 0.03), (x + 0.0275, y, z), m, name="bar_post")
    tube([(x, y, z0 - 0.02), (x, y, z1 + 0.02)], 0.016, m, name="bar")


@model("oven.electric", kind="electric")
@model("oven.gas", kind="gas")
def deck_oven(kind):
    """a deck oven on a stand: a stainless (or charcoal enamel) cabinet, its mouth framed like a door opening, a handle
    bar above it, the control column with a big dial on the right, louvres on the side"""
    _metal_stand()
    gas = kind == "gas"
    body_m = steel() if not gas else mat("enamel", CHARCOAL, rough=0.4)
    trim = steel_dark() if not gas else mat("brass", "#c9973a", rough=0.35, metal=0.3)
    front_m = mat("front", "#d9dee1" if not gas else "#2b2f31", rough=0.4, metal=0.2)
    # the cabinet, hollow: bottom, top, back and sides round the baking chamber (x 1.06..1.58, z -0.24..0.64)
    box((0.56, 0.18, 1.08), (1.34, 0.69, 0.28), body_m, name="body_bottom")
    box((0.56, 0.15, 1.08), (1.34, 1.525, 0.28), body_m, name="body_top")
    box((0.04, 0.67, 1.08), (1.6, 1.115, 0.28), body_m, bevel=0, name="body_back")
    box((0.52, 0.67, 0.02), (1.32, 1.115, -0.25), body_m, bevel=0, name="body_side")
    box((0.52, 0.67, 0.18), (1.32, 1.115, 0.73), body_m, bevel=0, name="body_side")
    _around_mouth(front_m, 1.04, 1.06, -0.26, 0.82, 0.6, 1.6)
    _mouth_frame(trim, x=1.035, w=0.045)
    _chamber(1.06, 1.58, -0.24, 0.64, 1.45, mat("oven_steel_in", "#3b3836", rough=0.7), _deck_stone(), 0.03)
    if not gas:
        # heating elements glowing under the ceiling
        glow = mat("element", "#ff7a3a", rough=0.5, emit="#ff5a1a", emit_k=2.2)
        for x in (1.14, 1.32, 1.5):
            tube([(x, 1.415, -0.21), (x, 1.415, 0.61)], 0.008, glow, name="element")
            for z in (-0.2, 0.6):
                box((0.02, 0.035, 0.012), (x, 1.432, z), steel_dark(), bevel=0, name="element_clip")
    else:
        # the burners along the back of the deck
        box((0.03, 0.02, 0.84), (1.555, YD + 0.01, 0.2), black(), bevel=0, name="burner")
        flame_in = mat("gas_flame_in", "#4aa8ff", rough=0.4, emit="#3a9cff", emit_k=3.5)
        for i in range(12):
            cyl(0.011, 0.04, (1.555, YD + 0.04, -0.17 + i * 0.068), flame_in, seg=8, r2=0.002, name="burner_flame")
    # the fold-down landing shelf where pizzas wait to go in
    box((0.24, 0.02, 0.8), (0.92, 0.775, 0.2), steel(), bevel=0.006, name="landing")
    for z in (-0.15, 0.55):
        tube([(1.04, 0.66, z), (0.83, 0.765, z)], 0.008, steel_dark(), name="landing_bracket")
    # a red (or brass) band across the top, the handle bar, the badge
    box((0.585, 0.08, 1.1), (1.335, 1.56, 0.28), mat("top_band", TOMATO, rough=0.45) if not gas else trim, name="top_band")
    _handle_bar(0.985, 1.475, -0.12, 0.52, chrome() if not gas else trim)
    text("FORNO", (1.0405, 1.56, 0.12), white() if not gas else black(), size=0.055, depth=0.004, rot=(0, -90, 0), name="brand")
    _controls(black() if not gas else steel(), 3 if not gas else 2, display=not gas)
    # louvres on the side you see from the counter, vents on top
    for i in range(6):
        box((0.3, 0.014, 0.012), (1.34, 0.85 + i * 0.07, -0.266), black(), name="louvre")
    for i in range(5):
        box((0.3, 0.012, 0.02), (1.34, 1.605, 0.0 + i * 0.1), black(), name="vent")
    if gas:
        # the burners under the deck show through a slot: a row of small blue flames
        box((0.012, 0.06, 0.6), (1.033, 0.67, 0.2), mat("slot", "#141617", rough=0.6), name="flame_slot")
        flame = mat("gas_flame", "#4aa8ff", rough=0.4, emit="#3a9cff", emit_k=3.5)
        for i in range(9):
            cyl(0.012, 0.035, (1.022, 0.668, -0.06 + i * 0.065), flame, seg=8, r2=0.002, name="flame")
        _flue(1.42, 0.6, 1.6, 0.07)
        tube([(1.5, 0.2, 0.7), (1.5, 0.6, 0.7)], 0.02, mat("gas_pipe", "#d4a72c", rough=0.4, metal=0.3), name="gas_pipe")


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
    _dial(DXM + 0.002, DYD + 0.43, DVZ + 0.25, face_m)


# the inside-out chamber stays its own part, so the checks can tell it is meant to be inside out
deck_oven.keep = ("chamber",)
dome_oven.keep = ("chamber",)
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
    box((0.6, 0.76, 1.3), (-1.33, 0.5, -0.45), s, bevel=0.005, name="body")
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
