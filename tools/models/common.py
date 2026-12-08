"""The registry of models and the materials most of them share."""
import math
from lib import mat, pbr

MODELS = {}


def model(*keys, **kw):
    """register a builder for one or more keys: @model("oven.gas", kind="gas")"""
    def deco(fn):
        for k in keys:
            MODELS[k] = (fn, kw)
        return fn
    return deco


# --- the palette: warm, saturated, taken from the ingredients (see DESIGN.md, "The art style") ---
TOMATO = "#e0533a"
BASIL = "#4caf50"
CHEESE = "#f4c64f"
CREAM = "#f6efe0"
CRUST = "#e3a35c"
TERRACOTTA = "#c8643a"
WOOD = "#c98b52"
WOOD_DARK = "#8a5a36"
OLIVE = "#6b8f3a"
TEAL = "#2fb39a"
SKY = "#8fc9e8"
NAVY = "#2f4a6b"
CHARCOAL = "#33383b"
STEEL = "#cfd6da"


# --- shared materials (made fresh for each model; lib.reset() clears them) ---
# Real surfaces (pbr): brushed stainless, honed Carrara marble, oak, walnut; polished chrome is a plain mirror-ish metal.
def steel(): return pbr("steel", "steel", uvs=0.5)
def steel_dark(): return pbr("steel_dark", "steel_dark", uvs=0.5)
def chrome(): return mat("chrome", "#e3e6e8", rough=0.12, metal=1.0)
def black(): return mat("black", "#26292b", rough=0.5)
def rubber(): return mat("rubber", "#2c2f31", rough=0.9)
def white(): return mat("white_plastic", "#f1f0eb", rough=0.4)
def marble(): return pbr("marble", "marble", uvs=1.4)
def oak(): return pbr("oak", "ph:kitchen_wood", uvs=0.6)
def walnut(): return pbr("walnut", "ph:kitchen_wood", uvs=0.6, tint="#8a6a52")
def kraft(): return mat("kraft", "#ffffff", rough=0.85, tex="kraft", uvs=0.5)
def glass(): return mat("glass", "#d8ecf2", rough=0.04, metal=0.0, alpha=0.18)
def dark_glass(): return mat("dark_glass", "#1d2529", rough=0.1, metal=0.0)
def red(): return mat("red", TOMATO, rough=0.45)
def emit_warm(): return mat("emit_warm", "#ffe2b0", rough=0.5, emit="#ffd9a0", emit_k=3.0)
def emit_cool(): return mat("emit_cool", "#f4fbff", rough=0.5, emit="#eaf6ff", emit_k=3.0)
def paint(name, col, rough=0.5): return mat(name, col, rough=rough)


# the side counter (FPWorld follows these): the cutting board's middle (500 x 500, its top at 0.95), and the ladle rail's
# hook for each ladle size, spaced by the bowls (a 1 oz bowl is 48 across, an 8 oz 97) so they hang clear of each other
BOARD = (1.065, 0.935, -0.72)
LADLE_X = {1: 0.86, 2: 0.923, 3: 0.996, 4: 1.077, 6: 1.168, 8: 1.268}


# where the game puts each prop (FPWorld), for baking a room with its fixtures standing in it
PLACES = [("pass", (1.47, 0.92, -0.885)), ("bin", (-0.62, 0.92, -0.78)), ("crates", (-1.2, 0, 0.72)),
          ("fridge", (-0.6, 0, 0.855)), ("freezer", (1.25, 0, 1.0)), ("drystore", (0.42, 0, 1.045)),
          ("mop", (-1.29, 0, 1.105)), ("trapbox", (-1.44, 0, 0.27)), ("boxes", (1.2, 1.56, -0.91)),
          ("box_bundle", (-0.255, 0, 0.86)), ("mixer", (-1.325, 0.92, -0.93)), ("dough_trays", (1.468, 0.92, -0.473)),
          ("dough_tray", (0.61, 0.92, -0.71)), ("clipboard", (-0.98, 1.55, -1.08)), ("timeclock", (0.0, 2.11, -1.087))]


def bar_handle(p0, p1, out, off=0.035, r=0.0095, m=None):
    """a tubular stainless pull handle from p0 to p1 (points on the surface it is fixed to), standing off it along
    out (a unit vector) on two posts, as on a commercial fridge or counter door"""
    from lib import tube
    from mathutils import Vector
    m = m or chrome()
    a, b, o = Vector(p0), Vector(p1), Vector(out)
    d = (b - a).normalized()
    tube([a + o * off - d * 0.01, b + o * off + d * 0.01], r, m, seg=12, name="handle_bar")
    for p in (a + d * 0.02, b - d * 0.02):
        tube([p, p + o * off], r * 0.8, m, seg=10, name="handle_post")


def badge(text_s, pos, rot, w, h, plate_col="#1c1e20", text_col="#d9dcdd", size=None, metal_text=True):
    """a maker's name plate: a thin plate and raised letters, facing +Z before rot"""
    from lib import box, text, _rot
    from mathutils import Vector
    rm = _rot(rot)
    p = Vector(pos)
    box((w, h, 0.002), tuple(p), mat("badge_" + plate_col, plate_col, rough=0.35, metal=0.0), rot=rot, bevel=0, name="badge")
    q = p + (rm @ Vector((0, 0, 0.0012, 1.0))).to_3d()
    text(text_s, tuple(q), mat("badge_text_" + text_col, text_col, rough=0.25, metal=1.0 if metal_text else 0.0),
         size=size or h * 0.62, depth=0.0008, rot=rot, name="badge_text")


# ---- the deck ovens (fixtures.deck_oven; the game's FPWorld.DECKS follows these): the mouth line (x), the middle across
# (z), the deck's top, and the chamber's height, width (z) and depth (x). Every pizza in them is a real 30 cm.
DECKS = {
    "electric": dict(mx=1.08, zc=0.12, y=0.95, h=0.17, w=0.68, d=0.385),      # the compact: 2 side by side
    "electric2": dict(mx=0.79, zc=0.12, y=0.96, h=0.17, w=0.68, d=0.705),     # the twin-deck's upper deck: 2 x 2
    "gas": dict(mx=0.79, zc=0.22, y=0.95, h=0.2, w=0.92, d=0.705),            # the gas deck: 3 x 2
}


# ---- the dome ovens' size and place (fixtures.dome_oven builds them, rooms.room opens the wall behind them; the game's
# FPWorld.DOME_* follow these). A real Neapolitan oven, built into the right wall: see fixtures.py.
DYD = 1.05                                   # the deck
DXM = 1.35                                   # the mouth line: the face of the entrance arch (the deck map's y 250)
DR, DVH = 0.6, 0.42                          # the floor's radius inside, the crown's height over the deck
D_SZ, D_SX = DR / 197.9, DR / 121.3          # metres per deck-map unit across (z) and into the oven (x)
DVX, DVZ = DXM + (250 - 124.5) * D_SX, 0.2   # the floor's centre (x 1.97)
DMW, DMJ, DMH = 0.52, 0.19, 0.27             # the mouth: its width, its jambs' height, its height at the crown
DFIRE = (DXM + (250 - 129) * D_SX, DVZ + (58 - 200) * D_SZ)     # the deck map's fire_pos (58, 129)
WALL_X = 1.62                                # the kitchen side of the right wall
DOME_F = (0.27, 0.62, 0.5)                   # the half-dome in the kitchen: its depth out from the wall, height, half-width
LAND_X = 0.99                                # the landing's front edge


def vault_height(r):
    """the vault's height over the deck at r from its middle (0..DR): a low wall, then a quarter ellipse"""
    t = min(max(r / DR, 0.0), 1.0)
    return (DVH + 0.01) * (0.1 + 0.9 * math.sqrt(max(1.0 - t * t, 0.0)))


def oven_hole(margin=0.012, n=24):
    """the opening in the right wall behind a dome oven, as (z, y) round the wall: the vault's section where it
    passes through the wall, a little bigger (the half-dome in front covers it)"""
    dx = WALL_X - DVX
    half = math.sqrt(max(DR * DR - dx * dx, 0.0)) + margin
    pts = []
    for i in range(n + 1):
        u = -half + 2 * half * i / n
        r = math.sqrt(dx * dx + u * u)
        pts.append((DVZ + u, DYD - 0.015 + (vault_height(r) if r < DR else 0.0) + margin))
    return [(DVZ + half, DYD - 0.015)] + pts[::-1] + [(DVZ - half, DYD - 0.015)]
