"""Shared helpers for building Delphinos Pizzeria's 3D models in Blender, headless.

Everything is modelled directly in the game's own space: metres, Y up, the player at the origin facing -Z
(see ART_KEYS.md). The export keeps those axes (export_yup=False), so a model built here lands in the game
exactly where it was built, with no axis conversion to think about.

Shapes are made with bmesh (boxes with bevelled edges, lathed bowls and tubs, tubes along paths, metaball blobs
for anything soft), textures are generated with numpy (tiles, marble, wood, brushed steel, mosaic...), and every
model is exported as a single .glb into assets/models/, which the game loads by key through Art.model().
"""
import bpy
import bmesh
import math
import os
import numpy as np
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")
TEX = os.path.join(HERE, "tex")

# The look (see DESIGN.md, "The art style"): heading for realism (December 2026): real-world sizes, small rounded
# edges as made things have, photo-scanned and measured surfaces (pbr()), painted-in shadows (ambient occlusion
# baked into vertex colours).
ROUND = [True]          # boxes get rounded edges unless a model turns it off (the far-away street does)
EDGE = 0.004            # the default edge radius: a folded or machined edge (the toy look had 14 mm)

# ---------------------------------------------------------------- scene

def reset():
    """Empty the scene and every data block, ready for the next model."""
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.metaballs,
                 bpy.data.curves, bpy.data.fonts, bpy.data.armatures, bpy.data.actions):
        for b in list(coll):
            if coll is bpy.data.fonts and b.name == "Bfont": continue
            try:
                coll.remove(b)
            except Exception:
                pass
    MATS.clear()
    ROUND[0] = True


def link(ob, parent=None):
    bpy.context.scene.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
    return ob


def empty(name, pos=(0, 0, 0), parent=None):
    """A named point in the model (a joint or something the game looks up by name)."""
    ob = bpy.data.objects.new(name, None)
    ob.location = Vector(pos)
    return link(ob, parent)

# ---------------------------------------------------------------- materials and textures

MATS = {}


def _col(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        rgb = [int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
        a = int(c[6:8], 16) / 255.0 if len(c) >= 8 else 1.0
        c = rgb + [a]
    c = list(c)
    if len(c) == 3: c.append(1.0)
    # the colour values are sRGB; Blender's shader inputs are linear
    lin = [((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c[:3]]
    return lin + [c[3]]


def mat(name, col="#cccccc", rough=0.6, metal=0.0, tex=None, normal=None, uvs=1.0, emit=None, emit_k=2.0, alpha=None):
    """A material, made once per model. tex/normal name a generated texture (see TEXTURES); uvs is how many
    metres one repeat of the texture covers."""
    if name in MATS: return MATS[name]
    # (real values: the toy look capped metal at 0.3 and roughness at 0.32 and had no bump maps; see pbr() for the
    # realistic surfaces with maps)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = True           # single-sided in the game, as in the preview checks (glTF doubleSided off)
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = _col(col)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if tex:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = texture(tex, "albedo")
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if normal:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = texture(normal, "normal")
        t.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if emit is not None:
        key = "Emission Color" if "Emission Color" in b.inputs else "Emission"
        b.inputs[key].default_value = _col(emit)
        b.inputs["Emission Strength"].default_value = emit_k
    if alpha is not None:
        b.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
    m["uvs"] = uvs
    MATS[name] = m
    return m

# --- numpy texture generators (all tile seamlessly) ---

def _vnoise(n, cx, cy, seed):
    """tileable value noise, n x n pixels, cx x cy cells"""
    g = np.random.default_rng(seed).random((cy, cx))
    def axis(cells):
        t = np.arange(n) * cells / n
        i0 = np.floor(t).astype(int)
        f = t - i0
        return i0 % cells, (i0 + 1) % cells, f * f * (3 - 2 * f)
    x0, x1, fx = axis(cx)
    y0, y1, fy = axis(cy)
    a = g[y0][:, x0]; b = g[y0][:, x1]; c = g[y1][:, x0]; d = g[y1][:, x1]
    fx = fx[None, :]; fy = fy[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(n, base, octaves, seed, gain=0.5, sx=1, sy=1):
    s = np.zeros((n, n)); amp = 1.0; tot = 0.0
    for o in range(octaves):
        s += amp * _vnoise(n, base * sx * 2 ** o, base * sy * 2 ** o, seed + o * 17)
        tot += amp; amp *= gain
    return s / tot


def _rgb(hexs):
    return np.array([int(hexs.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def _grid(n):
    y, x = np.mgrid[0:n, 0:n] / n
    return x, y


def _soft(d, w):
    """0 at the line, 1 more than w away"""
    return np.clip(d / w, 0.0, 1.0)


def tex_tiles(n, nx, ny, col, grout, var, seed, offset_rows=False, gw=0.012, jitter=0.06):
    x, y = _grid(n)
    row = np.floor(y * ny)
    xs = x * nx + (0.5 * (row % 2) if offset_rows else 0.0)
    col_i = np.floor(xs) % nx
    fx = xs - np.floor(xs); fy = y * ny - row
    d = np.minimum(np.minimum(fx, 1 - fx) / nx, np.minimum(fy, 1 - fy) / ny)
    h = _soft(d, gw)
    rng = np.random.default_rng(seed)
    tv = rng.normal(0, 1, (ny, nx))[row.astype(int) % ny, col_i.astype(int)]
    base = _rgb(col)[None, None, :] * (1 + var * tv[..., None]) * (1 + jitter * (fbm(n, 8, 3, seed + 3)[..., None] - 0.5))
    a = base * h[..., None] + _rgb(grout)[None, None, :] * (1 - h[..., None])
    return a, h


def tex_marble(n, seed):
    x, y = _grid(n)
    turb = fbm(n, 3, 5, seed)
    v = np.abs(np.sin((x * 2 + y * 3 + turb * 3.2) * math.pi))
    vein = np.clip(1 - v * 3.5, 0, 1) ** 2
    fine = np.clip(1 - np.abs(np.sin((x * 5 - y * 2 + fbm(n, 6, 4, seed + 9) * 4) * math.pi)) * 10, 0, 1)
    cloud = fbm(n, 4, 4, seed + 5)
    base = 0.94 + 0.05 * (cloud - 0.5)
    g = base - 0.16 * vein - 0.05 * fine
    a = np.stack([g * 1.0, g * 0.995, g * 0.985], -1)
    return a, 1 - 0.3 * vein


def tex_wood(n, seed, col="#9a6b3f", planks=0, plank_gap=0.004, var=0.12):
    x, y = _grid(n)
    warp = fbm(n, 4, 4, seed, sx=1, sy=4)
    pid = np.floor(x * planks) if planks else np.zeros_like(x)
    rng = np.random.default_rng(seed)
    pv = rng.normal(0, 1, max(planks, 1))[pid.astype(int)] if planks else 0
    rings = np.sin((x * 6 + warp * 1.2 + (pid * 3.7 if planks else 0)) * math.pi * 2)
    streak = fbm(n, 2, 4, seed + 4, sx=6, sy=1)
    grain = 0.95 + 0.025 * rings + 0.07 * (streak - 0.5)          # soft, painted-looking grain
    a = _rgb(col)[None, None, :] * grain[..., None] * (1 + var * (pv[..., None] if planks else 0))
    h = np.ones_like(x)
    if planks:
        fx = x * planks - pid
        d = np.minimum(fx, 1 - fx) / planks
        h = _soft(d, plank_gap)
        # stagger the plank ends
        ends = np.floor(y * 2 + rng.random(planks)[pid.astype(int)] * 2) % 2
        fy = (y * 2 + rng.random(planks)[pid.astype(int)] * 2) % 1
        h = np.minimum(h, _soft(np.minimum(fy, 1 - fy) / 2, plank_gap))
        a = a * (0.55 + 0.45 * h[..., None])
    return a, h


def tex_steel(n, seed):
    streak = fbm(n, 2, 5, seed, sx=1, sy=24)
    v = 0.74 + 0.07 * (streak - 0.5) + 0.02 * (fbm(n, 16, 2, seed + 2) - 0.5)
    a = np.stack([v * 0.98, v, v * 1.02], -1)
    return a, None


def tex_checker_plate(n, seed):
    cells = 8
    x, y = _grid(n)
    cx = x * cells; cy = y * cells
    ix = np.floor(cx); iy = np.floor(cy)
    fx = cx - ix - 0.5; fy = cy - iy - 0.5
    ang = np.where((ix + iy) % 2 == 0, math.pi / 4, -math.pi / 4)
    u = fx * np.cos(ang) + fy * np.sin(ang)
    v = -fx * np.sin(ang) + fy * np.cos(ang)
    h = np.clip(1 - (u / 0.36) ** 2 - (v / 0.09) ** 2, 0, 1) ** 0.5
    base = 0.62 + 0.05 * (fbm(n, 6, 3, seed) - 0.5)
    g = base + 0.12 * h
    return np.stack([g, g * 1.01, g * 1.03], -1), h


def tex_mosaic(n, seed, palette, cells=24, grout="#d8d2c4"):
    x, y = _grid(n)
    ix = np.floor(x * cells).astype(int); iy = np.floor(y * cells).astype(int)
    rng = np.random.default_rng(seed)
    pick = rng.integers(0, len(palette), (cells, cells))
    pal = np.array([_rgb(c) for c in palette])
    shade = 1 + 0.1 * rng.normal(0, 1, (cells, cells))
    a = pal[pick[iy, ix]] * shade[iy, ix][..., None]
    fx = x * cells - ix; fy = y * cells - iy
    d = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)) / cells
    h = _soft(d, 0.0035)
    a = a * h[..., None] + _rgb(grout)[None, None, :] * (1 - h[..., None])
    return a, h


def tex_asphalt(n, seed):
    v = 0.30 + 0.08 * (fbm(n, 32, 3, seed) - 0.5) + 0.10 * (np.random.default_rng(seed).random((n, n)) - 0.5)
    return np.stack([v, v, v * 1.03], -1), None


def tex_noise(n, seed, col, amt=0.08, base=6):
    v = 1 + amt * (fbm(n, base, 4, seed) - 0.5) * 2
    return _rgb(col)[None, None, :] * v[..., None], None


def tex_kraft(n, seed):
    fib = fbm(n, 4, 5, seed, sx=1, sy=6)
    v = 1 + 0.12 * (fib - 0.5) + 0.05 * (np.random.default_rng(seed).random((n, n)) - 0.5)
    return _rgb("#b48a5a")[None, None, :] * v[..., None], None


def tex_speckle(n, seed, col, dots, amt=0.25):
    rng = np.random.default_rng(seed)
    a = _rgb(col)[None, None, :] * (1 + 0.05 * (fbm(n, 6, 3, seed) - 0.5))[..., None]
    a = np.repeat(a, 1, 0)
    m = rng.random((n, n))
    for i, dc in enumerate(dots):
        sel = (m > i / len(dots) * amt + (1 - amt)) & (m <= (i + 1) / len(dots) * amt + (1 - amt))
        a[sel] = _rgb(dc)
    return a, None


def tex_checker(n, a, b, cells=4, var=0.03, seed=31):
    x, y = _grid(n)
    ix = np.floor(x * cells).astype(int); iy = np.floor(y * cells).astype(int)
    pick = ((ix + iy) % 2)[..., None]
    rng = np.random.default_rng(seed)
    shade = 1 + var * rng.normal(0, 1, (cells, cells))[iy, ix][..., None]
    c = (_rgb(a)[None, None, :] * (1 - pick) + _rgb(b)[None, None, :] * pick) * shade
    fx = x * cells - ix; fy = y * cells - iy
    d = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)) / cells
    return c * (0.82 + 0.18 * _soft(d, 0.004))[..., None], None


def tex_stripes(n, cols, widths, var=0.03, seed=40):
    """horizontal stripes (v runs up the garment)"""
    x, y = _grid(n)
    edges = np.cumsum(widths) / float(sum(widths))
    idx = np.searchsorted(edges, y, side="right")
    a = np.zeros((n, n, 3))
    for i, c in enumerate(cols): a[idx == i] = _rgb(c)
    return a * (1 + var * (fbm(n, 8, 3, seed) - 0.5))[..., None], None


def tex_floral(n, seed, base, petals, centre, cells=4):
    """a print of small five-petalled flowers on a plain ground, seamless"""
    x, y = _grid(n)
    a = (_rgb(base)[None, None, :] * (1 + 0.05 * (fbm(n, 6, 3, seed) - 0.5))[..., None]).copy()
    rng = np.random.default_rng(seed)
    k = 0
    for i in range(cells):
        for j in range(cells):
            for sub in (0.0, 0.5):
                cx = (i + 0.25 + sub + rng.uniform(-0.12, 0.12)) / cells
                cy = (j + 0.25 + sub + rng.uniform(-0.12, 0.12)) / cells
                dx = (x - cx + 0.5) % 1.0 - 0.5
                dy = (y - cy + 0.5) % 1.0 - 0.5
                r = np.sqrt(dx * dx + dy * dy) * cells
                ang = np.arctan2(dy, dx) + rng.uniform(0, 6.283)
                size = rng.uniform(0.17, 0.22)
                a[r < size * (0.55 + 0.45 * np.abs(np.cos(ang * 2.5)))] = _rgb(petals[k % len(petals)])
                a[r < size * 0.3] = _rgb(centre)
                k += 1
    return a, None


TEXTURES = {
    "checker": (256, lambda n: tex_checker(n, "#c8432f", "#f3ead6")),
    # clothes
    "floral": (256, lambda n: tex_floral(n, 41, "#94603e", ["#f3d9a6", "#eba45e", "#f7ecd6"], "#c0582e", cells=4)),
    "stripes_ginger": (128, lambda n: tex_stripes(n, ["#ea7a3c", "#f4e7d0"], [1, 1])),
    "check_bw": (256, lambda n: tex_checker(n, "#34302c", "#ece6da", cells=8, var=0.02)),
    "denim": (128, lambda n: tex_noise(n, 42, "#56769c", 0.14, 14)),
    "denim_dark": (128, lambda n: tex_noise(n, 43, "#3b4c66", 0.14, 14)),
    # name: (size, generator)
    "quarry": (256, lambda n: tex_tiles(n, 4, 4, "#c0603f", "#8c7a68", 0.05, 11, gw=0.006, jitter=0.04)),
    "subway": (256, lambda n: tex_tiles(n, 4, 8, "#f4f2ee", "#b9b5ad", 0.012, 12, offset_rows=True, gw=0.004, jitter=0.03)),
    "marble": (256, lambda n: tex_marble(n, 13)),
    "planks": (256, lambda n: tex_wood(n, 14, "#8a5c36", planks=5, plank_gap=0.003)),
    "oak": (128, lambda n: tex_wood(n, 15, "#a87a4c")),
    "walnut": (128, lambda n: tex_wood(n, 16, "#6a4428")),
    "steel": (256, lambda n: tex_steel(n, 17)),
    "plate": (256, lambda n: tex_checker_plate(n, 18)),
    "mosaic": (256, lambda n: tex_mosaic(n, 19, ["#b5472e", "#c8643a", "#9a3826", "#d9893f", "#7a2e22"])),
    "mosaic_blue": (256, lambda n: tex_mosaic(n, 20, ["#1f5f8b", "#2a7aa8", "#173f5f", "#3f9bc0", "#e8e2d0"])),
    "asphalt": (128, lambda n: tex_asphalt(n, 21)),
    "slabs": (256, lambda n: tex_tiles(n, 2, 2, "#a8a39a", "#5e5a54", 0.05, 22, gw=0.004, jitter=0.12)),
    "brick": (256, lambda n: tex_tiles(n, 4, 12, "#9c4a34", "#cfc6b8", 0.10, 23, offset_rows=True, gw=0.006, jitter=0.15)),
    "firebrick": (256, lambda n: tex_tiles(n, 4, 8, "#e0c49a", "#9a8a78", 0.10, 33, offset_rows=True, gw=0.007, jitter=0.12)),
    "brick_yellow": (256, lambda n: tex_tiles(n, 4, 12, "#c9a46a", "#e6dfd2", 0.08, 24, offset_rows=True, gw=0.006, jitter=0.15)),
    "kraft": (128, lambda n: tex_kraft(n, 25)),
    "plaster": (128, lambda n: tex_noise(n, 26, "#e9e2d4", 0.04)),
    "cladding": (256, lambda n: tex_noise(n, 27, "#eef0ee", 0.025, 3)),
    "vinyl": (256, lambda n: tex_speckle(n, 28, "#5d6266", ["#7d8388", "#3d4246", "#9aa0a4"], 0.18)),
    "terrazzo": (256, lambda n: tex_speckle(n, 29, "#d9d3c7", ["#a49a8a", "#7a6e60", "#efe9de", "#b86b4b"], 0.3)),
    "stone": (128, lambda n: tex_noise(n, 30, "#b9b3a8", 0.12, 8)),
}


def texture(name, kind="albedo"):
    """a generated texture as a Blender image, cached on disk in tools/models/tex"""
    key = "%s_%s" % (name, kind)
    if key in bpy.data.images: return bpy.data.images[key]
    os.makedirs(TEX, exist_ok=True)
    path = os.path.join(TEX, key + ".jpg")
    if not os.path.exists(path):
        size, gen = TEXTURES[name]
        a, h = gen(size)
        if kind == "normal":
            if h is None: h = np.ones((size, size))
            k = 2.5
            dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
            dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
            nrm = np.stack([-dx, -dy, np.ones_like(h)], -1)
            nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
            a = nrm * 0.5 + 0.5
        else:
            a = np.clip(a, 0, 1)                 # an 8-bit image keeps the sRGB values as they are
        img = bpy.data.images.new(key, size, size, alpha=False)
        if kind == "normal": img.colorspace_settings.name = "Non-Color"
        rgba = np.concatenate([np.clip(a, 0, 1), np.ones((size, size, 1))], -1).astype(np.float32)
        img.pixels.foreach_set(rgba.ravel())
        img.filepath_raw = path
        img.file_format = "JPEG"
        bpy.context.scene.render.image_settings.quality = 88
        img.save()
        bpy.data.images.remove(img)
    img = bpy.data.images.load(path)
    img.name = key
    return img

# ---------------------------------------------------------------- real materials
# The realistic look (DESIGN.md, "The art style", December 2026): surfaces with a colour map, a normal map and a
# roughness/metal map at real-world scale. Photo-scanned ones come from Poly Haven (CC0: free to use for anything,
# no credit needed), downloaded once at 1k into tools/models/tex/ph; the made ones (stainless steel, glazed tiles,
# marble, mosaic, firebrick) are generated here at 1k, with the measurements of the real thing.

PH = os.path.join(TEX, "ph")
PH_URL = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/{res}/{a}/{a}_{k}_{res}.jpg"


def _fetch(asset, kind, res="1k"):
    """one map of a Poly Haven texture (diff, nor_gl, arm), downloaded the first time"""
    os.makedirs(PH, exist_ok=True)
    path = os.path.join(PH, "%s_%s_%s.jpg" % (asset, kind, res))
    if not os.path.exists(path):
        import subprocess
        part = path + ".part"
        subprocess.run(["curl", "-sfL", "--retry", "3", "-o", part, PH_URL.format(res=res, a=asset, k=kind)], check=True)
        os.replace(part, path)
    return path


def _save_jpg(key, a):
    """an n x n x 3 array (0..1, stored as it is) as a cached JPEG in TEX"""
    os.makedirs(TEX, exist_ok=True)
    path = os.path.join(TEX, key + ".jpg")
    n = a.shape[0]
    img = bpy.data.images.new(key + "_tmp", n, n, alpha=False)
    rgba = np.concatenate([np.clip(a, 0, 1), np.ones((n, n, 1))], -1).astype(np.float32)
    img.pixels.foreach_set(rgba.ravel())              # row 0 is the bottom (v = 0), as Blender stores it
    img.filepath_raw = path
    img.file_format = "JPEG"
    bpy.context.scene.render.image_settings.quality = 90
    img.save()
    bpy.data.images.remove(img)
    return path


def _load(path, name, data=False):
    if name in bpy.data.images: return bpy.data.images[name]
    img = bpy.data.images.load(path)
    img.name = name
    if data: img.colorspace_settings.name = "Non-Color"
    return img


def _height_normal(h, k):
    """an OpenGL-style normal map (green up) from a height field; k is how steep one unit of height per pixel is"""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    nrm = np.stack([-dx, -dy, np.ones_like(h)], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    return nrm * 0.5 + 0.5


def _frac(v): return v - np.floor(v)


def real_tiles(n, nx, ny, tile, grout, size, grout_mm=3.0, bevel_mm=4.0, offset=False, var=0.03, rough=0.14,
               grout_rough=0.85, seed=1, palette=None, lip=0.35, wave=0.15):
    """glazed tiles, nx x ny to one texture of size metres: rounded edges, grout set back, each tile a touch different
    in shade and very slightly tilted (lippage), the glaze a little wavy; palette gives each tile a colour from a list"""
    x, y = _grid(n)
    row = np.floor(y * ny)
    xs = x * nx + (0.5 * (row % 2) if offset else 0.0)
    ci = (np.floor(xs) % nx).astype(int)
    ri = (row % ny).astype(int)
    fx = _frac(xs); fy = y * ny - row
    du = np.minimum(fx, 1 - fx) * size / nx * 1000.0          # millimetres to the nearest edge
    dv = np.minimum(fy, 1 - fy) * size / ny * 1000.0
    d = np.minimum(du, dv)
    g = grout_mm / 2.0
    t = np.clip((d - g) / bevel_mm, 0, 1)
    edge = np.sqrt(1 - (1 - t) ** 2)                          # a rounded (cushion) edge
    in_tile = d > g
    rng = np.random.default_rng(seed)
    rnd = rng.normal(0, 1, (ny, nx, 4))[ri, ci]
    tilt = lip * (rnd[..., 1] * (fx - 0.5) + rnd[..., 2] * (fy - 0.5))
    glaze = wave * fbm(n, 6, 4, seed + 5)
    h = np.where(in_tile, 0.5 + 0.5 * edge + tilt * edge + glaze * edge, 0.25 + 0.1 * fbm(n, 64, 2, seed + 7))
    if palette:
        pal = np.array([_rgb(c) for c in palette])
        pick = (np.abs(rng.normal(0, 1, (ny, nx))) * 1000).astype(int) % len(pal)
        base = pal[pick[ri, ci]]
    else:
        base = np.broadcast_to(_rgb(tile), (n, n, 3))
    shade = 1 + var * rnd[..., 0:1] + 0.02 * (fbm(n, 12, 3, seed + 9)[..., None] - 0.5)
    tile_c = base * shade
    tile_c = tile_c * (0.94 + 0.06 * edge[..., None])          # the glaze thins over the edge
    gc = _rgb(grout)[None, None, :] * (0.9 + 0.2 * fbm(n, 48, 3, seed + 11)[..., None])
    a = np.where(in_tile[..., None], tile_c, gc)
    r = np.where(in_tile, rough + 0.05 * fbm(n, 16, 3, seed + 13) + 0.1 * (1 - edge), grout_rough)
    return a, h, r, 0.0


def real_steel(n, seed=17, col="#c9cbcc"):
    """brushed stainless steel (the grain runs along u): a fine streaked finish, a little smudged"""
    streak = np.zeros((n, n))
    for i, (cx, cy, w) in enumerate([(3, 360, 0.5), (5, 700, 0.3), (2, 160, 0.2)]):
        streak += w * _vnoise(n, cx, cy, seed + i * 7)
    smudge = fbm(n, 3, 5, seed + 30)
    prints = np.clip(fbm(n, 10, 3, seed + 40) - 0.62, 0, 1) * 4
    # (the grain is far finer than a pixel at arm's length: it shows as a faint sheen, not as lines, so it barely
    # moves the surface; the smudges and prints are what you see)
    a = _rgb(col)[None, None, :] * (1 + 0.025 * (streak[..., None] - 0.5) - 0.03 * smudge[..., None])
    r = 0.34 + 0.04 * (streak - 0.5) + 0.10 * (smudge - 0.5) + 0.10 * prints
    h = streak * 0.2
    return a, h, r, 1.0


def real_marble(n, seed=13, size=1.4):
    """honed Carrara marble: a white ground with soft grey clouds and a few long, gently wandering grey veins running
    on the diagonal, broken into runs, each with a soft halo"""
    x, y = _grid(n)
    q1 = fbm(n, 2, 5, seed)
    q2 = fbm(n, 3, 5, seed + 1)
    # (whole numbers of waves across the tile, so it repeats without a seam)
    v1 = np.abs(np.sin((x * 1.0 + y * 2.0 + q1 * 1.4) * math.pi * 2))
    v2 = np.abs(np.sin((x * 3.0 - y * 1.0 + q2 * 1.8) * math.pi * 2))
    m1 = np.clip((fbm(n, 3, 4, seed + 20) - 0.42) * 5, 0, 1)
    m2 = np.clip((fbm(n, 4, 4, seed + 21) - 0.5) * 5, 0, 1)
    fine = (np.clip(1 - v1 * 14.0, 0, 1) ** 2 * 0.75 + np.clip(1 - v1 * 3.0, 0, 1) ** 2 * 0.16) * m1
    fine = fine + (np.clip(1 - v2 * 22.0, 0, 1) ** 2 * 0.45 + np.clip(1 - v2 * 5.0, 0, 1) ** 2 * 0.08) * m2
    cloud = fbm(n, 4, 6, seed + 4)
    ground = _rgb("#f0efeb")[None, None, :] * (0.99 - 0.045 * cloud[..., None])
    vein = _rgb("#858a90")[None, None, :]
    k = np.clip(fine, 0, 1)[..., None]
    a = ground * (1 - k) + vein * k
    r = 0.30 + 0.06 * fbm(n, 24, 3, seed + 12) + 0.06 * k[..., 0]
    h = 0.02 * fbm(n, 32, 3, seed + 14)
    return a, h, r, 0.0


def real_plaster(n, col, seed=26, rough=0.8):
    """smooth painted plaster: a fine orange-peel of paint, faint unevenness"""
    peel = fbm(n, 96, 3, seed)
    a = _rgb(col)[None, None, :] * (0.98 + 0.03 * fbm(n, 6, 4, seed + 1)[..., None])
    return a, peel * 0.5 + 0.2 * fbm(n, 8, 3, seed + 2), rough + 0.08 * (peel - 0.5), 0.0


# name: (pixels, generator, normal steepness)
REAL = {
    "steel": (1024, lambda n: real_steel(n), 0.05),
    "steel_dark": (1024, lambda n: real_steel(n, 19, "#a9adb0"), 0.05),
    # 150 x 75 mm white metro tiles in rows offset by half a tile; 0.6 m: 4 across, 8 up
    "subway": (1024, lambda n: real_tiles(n, 4, 8, "#f3f2ee", "#c9c6bf", 0.6, grout_mm=2.5, bevel_mm=5.0, offset=True,
                                          var=0.012, rough=0.1, seed=12), 3.0),
    "marble": (1024, lambda n: real_marble(n), 1.0),
    # 20 mm glass mosaic, the oven dome's (terracotta and copper reds)
    "mosaic": (1024, lambda n: real_tiles(n, 24, 24, None, "#d9d2c3", 0.5, grout_mm=2.0, bevel_mm=1.2, var=0.06, rough=0.12,
                                          seed=19, palette=["#b5472e", "#c8643a", "#9a3826", "#d9893f", "#7a2e22", "#a5402a"],
                                          lip=0.12, wave=0.05), 2.0),
    # 230 x 114 mm firebricks in a stretcher bond; 0.92 m: 4 across, 8 up
    "firebrick": (1024, lambda n: real_tiles(n, 4, 8, "#d8bd92", "#a89a86", 0.92, grout_mm=4.0, bevel_mm=2.0, offset=True,
                                             var=0.07, rough=0.85, grout_rough=0.95, seed=33, lip=0.2, wave=0.4), 2.0),
    "ceiling": (512, lambda n: real_plaster(n, "#f2f1ed"), 1.0),
}


def _real_maps(name):
    """the cached colour, normal and ARM (occlusion, roughness, metal) maps of a made material"""
    keys = ["real_%s_%s" % (name, k) for k in ("diff", "nor", "arm")]
    paths = [os.path.join(TEX, k + ".jpg") for k in keys]
    if not all(os.path.exists(p) for p in paths):
        size, gen, k = REAL[name]
        a, h, r, metal = gen(size)
        _save_jpg(keys[0], a)
        _save_jpg(keys[1], _height_normal(h, k * size / 256.0))
        arm = np.stack([np.ones((size, size)), np.clip(r, 0.02, 1), np.full((size, size), float(metal))], -1)
        _save_jpg(keys[2], arm)
    return paths


def _tinted(path, tint, key):
    """a copy of a colour map multiplied by a tint (sRGB), cached"""
    out = os.path.join(PH, key + ".jpg")
    if os.path.exists(out): return out
    img = bpy.data.images.load(path)
    n = img.size[0]
    px = np.empty(n * img.size[1] * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    px[:, :3] *= _rgb(tint)[None, :]
    img2 = bpy.data.images.new(key + "_tmp", img.size[0], img.size[1], alpha=False)
    img2.pixels.foreach_set(px.ravel())
    img2.filepath_raw = out
    img2.file_format = "JPEG"
    bpy.context.scene.render.image_settings.quality = 90
    img2.save()
    bpy.data.images.remove(img2)
    bpy.data.images.remove(img)
    return out


def pbr(name, src, uvs=1.0, tint=None, normal_k=1.0, alpha=None):
    """A realistic material: src is "ph:<asset>" (a Poly Haven scan) or a name in REAL (made here); uvs is how many
    metres one repeat covers (a Poly Haven texture's real size is on its page); tint multiplies the colour map."""
    if name in MATS: return MATS[name]
    if src.startswith("ph:"):
        a = src[3:]
        diff, nor, arm = _fetch(a, "diff"), _fetch(a, "nor_gl"), _fetch(a, "arm")
        if tint: diff = _tinted(diff, tint, "%s_diff_%s" % (a, tint.lstrip("#")))
        pre = a
    else:
        diff, nor, arm = _real_maps(src)
        pre = "real_" + src
        if tint: diff = _tinted(diff, tint, "%s_diff_%s" % (pre, tint.lstrip("#")))
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = _load(diff, "%s_diff%s" % (pre, "_" + tint.lstrip("#") if tint else ""))
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    t2 = nt.nodes.new("ShaderNodeTexImage")
    t2.image = _load(arm, pre + "_arm", data=True)
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(t2.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], b.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], b.inputs["Metallic"])
    t3 = nt.nodes.new("ShaderNodeTexImage")
    t3.image = _load(nor, pre + "_nor", data=True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = normal_k
    nt.links.new(t3.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if alpha is not None:
        b.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
    m["uvs"] = uvs
    MATS[name] = m
    return m

# ---------------------------------------------------------------- shapes

def _rot(rot):
    """degrees, applied the way Godot does it (Y, then X, then Z)"""
    rx, ry, rz = [math.radians(a) for a in rot]
    return Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(rz, 4, "Z")


def _finish_bm(bm, name, m, pos, rot, smooth, parent, uv=True, scale=None):
    tm = Matrix.Translation(Vector(pos)) @ _rot(rot)
    if scale is not None: tm = tm @ Matrix.Diagonal(Vector(list(scale) + [1.0]))
    bm.transform(tm)
    bm.normal_update()
    if uv:
        uvl = bm.loops.layers.uv.verify()
        k = 1.0 / float(m.get("uvs", 1.0)) if m is not None else 1.0
        for f in bm.faces:
            n = f.normal
            ax = max(range(3), key=lambda i: abs(n[i]))
            for lp in f.loops:
                co = lp.vert.co
                if ax == 0: u, v = co.z * (-1 if n.x > 0 else 1), co.y
                elif ax == 1: u, v = co.x, co.z * (-1 if n.y > 0 else 1)
                else: u, v = co.x * (1 if n.z > 0 else -1), co.y
                lp[uvl].uv = (u * k, v * k)
    for f in bm.faces: f.smooth = smooth
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(50)
    if m is not None: me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    return link(ob, parent)


def box(size, pos, m, bevel=None, seg=2, rot=(0, 0, 0), name="box", parent=None, flip=False):
    """a box; edges are rounded (chunky, toy-like) unless bevel=0 or the model turned ROUND off. flip turns it inside
    out: seen from within (a chamber you look into), and invisible from outside"""
    if bevel is None:
        thin = min(size)
        bevel = min(EDGE, thin * 0.22) if ROUND[0] and thin >= 0.006 else 0.0
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size) * 0.45), segments=seg, profile=0.5,
                        affect="EDGES", clamp_overlap=True)
    if flip: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return _finish_bm(bm, name, m, pos, rot, bevel > 0, parent)


def cyl(r, h, pos, m, axis="y", seg=24, r2=None, bevel=0.0, rot=(0, 0, 0), name="cyl", parent=None, caps=True):
    """a cylinder (or a cone, with r2 for the top radius) centred on pos along an axis"""
    r2 = r if r2 is None else r2
    prof = []
    if caps: prof.append((0.0, -h / 2))
    if bevel > 0 and caps:
        prof += [(r - bevel, -h / 2), (r, -h / 2 + bevel), (r2, h / 2 - bevel), (r2 - bevel, h / 2)]
    else:
        prof += [(r, -h / 2), (r2, h / 2)]
    if caps: prof.append((0.0, h / 2))
    extra = {"x": (0, 0, -90), "z": (90, 0, 0), "y": (0, 0, 0)}[axis]
    ob = lathe(prof, (0, 0, 0), m, seg=seg, name=name, parent=None, smooth=True)
    ob.matrix_world = Matrix.Translation(Vector(pos)) @ _rot(rot) @ _rot(extra)
    _apply(ob)
    if parent is not None: ob.parent = parent
    return ob


def _apply(ob):
    me = ob.data
    me.transform(ob.matrix_world)
    ob.matrix_world = Matrix.Identity(4)


def lathe(profile, pos, m, seg=24, name="lathe", parent=None, smooth=True, rot=(0, 0, 0), arc=360.0, scale=None, a0=0.0, flip=False):
    """spin a profile of (radius, height) points round the Y axis: bowls, tubs, tins, buckets, bottles.
    arc/a0 (degrees) spin only part of the way round, starting at a0 (0 = toward +Z, 90 = +X, 270 = -X); flip turns the
    faces inside out (the inside of an oven's dome, seen from within)"""
    bm = bmesh.new()
    rings = []
    full = abs(arc - 360.0) < 0.01
    steps = seg if full else seg + 1
    for (r, y) in profile:
        ring = []
        if r <= 1e-6:
            ring = [bm.verts.new((0.0, y, 0.0))] * steps
        else:
            for i in range(steps):
                a = math.radians(a0) + math.radians(arc) * i / seg
                ring.append(bm.verts.new((math.sin(a) * r, y, math.cos(a) * r)))
        rings.append(ring)
    for j in range(len(rings) - 1):
        A, B = rings[j], rings[j + 1]
        for i in range(seg):
            i2 = (i + 1) % steps
            vs = [A[i], A[i2], B[i2], B[i]]
            uniq = []
            for v in vs:
                if v not in uniq: uniq.append(v)
            if len(uniq) >= 3:
                try:
                    bm.faces.new(uniq)
                except ValueError:
                    pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if flip: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return _finish_bm(bm, name, m, pos, rot, smooth, parent, scale=scale)


def rlathe(profile, hx, hz, rc, pos, m, cseg=4, name="rlathe", parent=None, smooth=True, rot=(0, 0, 0)):
    """lathe() round a rounded rectangle instead of a circle: moulded tubs, buckets and bins. The rectangle has half
    sizes hx (along X) and hz (along Z) and corner radius rc; each profile point (s, y) is that outline grown by s (shrunk
    when s is negative) at height y, and s None is the centre (to close a floor or a lid)"""
    bm = bmesh.new()
    n = 4 * (cseg + 1)
    rings = []
    for (s, y) in profile:
        if s is None:
            rings.append([bm.verts.new((0.0, y, 0.0))] * n)
            continue
        r = max(rc + s, 0.002)
        cx, cz = max(hx + s - r, 0.0), max(hz + s - r, 0.0)
        ring = []
        for q, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
            for i in range(cseg + 1):
                a = math.radians(90.0 * q + 90.0 * i / cseg)
                ring.append(bm.verts.new((sx * cx + math.cos(a) * r, y, sz * cz + math.sin(a) * r)))
        rings.append(ring)
    for j in range(len(rings) - 1):
        A, B = rings[j], rings[j + 1]
        for i in range(n):
            i2 = (i + 1) % n
            uniq = []
            for v in (A[i], A[i2], B[i2], B[i]):
                if v not in uniq: uniq.append(v)
            if len(uniq) >= 3:
                try:
                    bm.faces.new(uniq)
                except ValueError:
                    pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish_bm(bm, name, m, pos, rot, smooth, parent)


def sphere(r, pos, m, seg=16, rings=10, scale=(1, 1, 1), rot=(0, 0, 0), name="sphere", parent=None):
    prof = [(math.sin(math.pi * i / rings) * r, -math.cos(math.pi * i / rings) * r) for i in range(rings + 1)]
    return lathe(prof, pos, m, seg=seg, name=name, parent=parent, rot=rot, scale=scale)


def tube(points, r, m, seg=10, name="tube", parent=None, caps=True, radii=None):
    """a round tube through a list of points (handles, pipes, wires, a mouse's tail)"""
    bm = bmesh.new()
    pts = [Vector(p) for p in points]
    rings = []
    prev_n = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if prev_n is None:
            up = Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0))
            n = t.cross(up).normalized()
        else:
            n = (prev_n - t * prev_n.dot(t)).normalized()
        prev_n = n
        b = t.cross(n).normalized()
        rr = radii[i] if radii else r
        rings.append([bm.verts.new(p + (n * math.cos(2 * math.pi * k / seg) + b * math.sin(2 * math.pi * k / seg)) * rr) for k in range(seg)])
    for j in range(len(rings) - 1):
        for k in range(seg):
            bm.faces.new([rings[j][k], rings[j][(k + 1) % seg], rings[j + 1][(k + 1) % seg], rings[j + 1][k]])
    if caps:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish_bm(bm, name, m, (0, 0, 0), (0, 0, 0), True, parent)


def cap(center, radii, plane_co, plane_no, m, seg=28, rings=18, name="cap", parent=None):
    """an ellipsoid cut by a plane, keeping the side plane_no points toward, the cut closed flat: a hair cap with a
    crisp hairline, a helmet, a hat's crown"""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    bm.transform(Matrix.Translation(Vector(center)) @ Matrix.Diagonal(Vector(list(radii) + [1.0])))
    res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(plane_co),
                                 plane_no=Vector(plane_no).normalized(), clear_inner=True)
    cut = [g for g in res["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
    bmesh.ops.holes_fill(bm, edges=cut, sides=0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish_bm(bm, name, m, (0, 0, 0), (0, 0, 0), True, parent)


def torus(R, r, pos, m, seg=24, rseg=8, rot=(0, 0, 0), name="torus", parent=None):
    pts = [(math.sin(2 * math.pi * i / seg) * R, 0.0, math.cos(2 * math.pi * i / seg) * R) for i in range(seg + 1)]
    ob = tube(pts, r, m, seg=rseg, name=name, caps=False)
    ob.matrix_world = Matrix.Translation(Vector(pos)) @ _rot(rot)
    _apply(ob)
    if parent is not None: ob.parent = parent
    return ob


def slab(poly, depth, pos, m, rot=(0, 0, 0), name="slab", parent=None, bevel=0.0):
    """a flat shape (a list of (x, y) points, anticlockwise) extruded depth along +Z, then placed"""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, 0.0)) for (x, y) in poly]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    top = [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]
    for v in top: v.co.z += depth
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, profile=0.5, affect="EDGES", clamp_overlap=True)
    return _finish_bm(bm, name, m, pos, rot, bevel > 0, parent)


def text(s, pos, m, size=0.05, depth=0.002, rot=(0, 0, 0), align="CENTER", name="text", parent=None):
    """words as geometry, facing +Z (labels on sacks, tins, boxes)"""
    cu = bpy.data.curves.new(name, "FONT")
    cu.body = s
    cu.size = size
    cu.extrude = depth / 2
    cu.align_x = align
    cu.align_y = "CENTER"
    cu.resolution_u = 3                     # few curve steps: letters stay cheap on a phone
    ob = bpy.data.objects.new(name, cu)
    link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    me.materials.clear()
    me.materials.append(m)
    o2 = bpy.data.objects.new(name, me)
    link(o2)
    # Blender text lies in its XY plane facing +Z: that is already the game's front
    o2.matrix_world = Matrix.Translation(Vector(pos)) @ _rot(rot)
    _apply(o2)
    if parent is not None: o2.parent = parent
    return o2


_mb_n = [0]


def decimate(ob, tris):
    """cut a mesh down to about this many triangles, keeping its shape"""
    have = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if have <= tris: return ob
    md = ob.modifiers.new("dec", "DECIMATE")
    md.ratio = tris / float(have)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.clear()
    old = ob.data
    ob.data = me
    bpy.data.meshes.remove(old)
    for p in me.polygons: p.use_smooth = True
    return ob


def blobs(elems, m, res=0.012, name="blob", parent=None, thresh=0.6, tris=None):
    """soft shapes from metaballs (hands, people, dough, a mouse): elems are
    ("ball", pos, radius), ("capsule", pos, radius, half_length, rot), ("ellipsoid", pos, radius, (sx, sy, sz), rot)"""
    _mb_n[0] += 1
    fam = "mb%d" % _mb_n[0]
    mb = bpy.data.metaballs.new(fam)
    mb.resolution = res
    mb.render_resolution = res
    mb.threshold = thresh
    ob = bpy.data.objects.new(fam, mb)
    link(ob)
    for e in elems:
        kind = e[0]
        el = mb.elements.new()
        el.co = Vector(e[1])
        el.radius = e[2] / 0.57             # a metaball's surface sits at about 0.57 of its radius: sizes here are the real ones
        el.stiffness = 2.0
        if kind == "capsule":
            el.type = "CAPSULE"
            el.size_x = e[3]                # half the length between the two ends' centres
            if len(e) > 4: el.rotation = _rot(e[4]).to_quaternion()
        elif kind == "ellipsoid":
            el.type = "ELLIPSOID"
            el.size_x, el.size_y, el.size_z = e[3]
            if len(e) > 4: el.rotation = _rot(e[4]).to_quaternion()
        else:
            el.type = "BALL"
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    bpy.data.metaballs.remove(mb)
    me.name = name
    for p in me.polygons: p.use_smooth = True
    me.materials.append(m)
    o2 = bpy.data.objects.new(name, me)
    link(o2, parent)
    if tris: decimate(o2, tris)
    boxuv(o2, float(m.get("uvs", 1.0)) if m is not None else 1.0)
    return o2


def boxuv(ob, scale=1.0):
    """UVs projected from whichever side each face looks to (as the hard shapes get them), for a mesh made without
    any: so a soft shape can wear a print (a floral cardigan, stripes, checked trousers)"""
    me = ob.data
    # the same name bmesh gives the hard shapes' UVs ("Float2"), so a joined model keeps a single UV layer (with two,
    # the material reads one and the print is lost on the other)
    if not me.uv_layers: me.uv_layers.new(name="Float2")
    uvl = me.uv_layers.active.data
    k = 1.0 / scale
    for p in me.polygons:
        n = p.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if ax == 0: u, v = co.z * (-1 if n.x > 0 else 1), co.y
            elif ax == 1: u, v = co.x, co.z * (-1 if n.y > 0 else 1)
            else: u, v = co.x * (1 if n.z > 0 else -1), co.y
            uvl[li].uv = (u * k, v * k)


def densify(ob, max_len):
    """cut long edges so baked shading has vertices to live on (big walls and floors)"""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for _ in range(7):
        long = [e for e in bm.edges if e.calc_length() > max_len]
        if not long: break
        bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=True)
    bm.to_mesh(ob.data)
    bm.free()


def bake_ao(objs, dist=0.35, samples=32, tint=(0.5, 0.5, 0.5), strength=1.0, max_len=None, ground=True):
    """paint ambient occlusion into vertex colours (the game multiplies them into the colours): corners, creases and
    where things meet the ground go softly darker, neutral grey as real contact shadows are (never black). Everything else in the scene
    counts as an occluder, so a room can be baked with its fixtures standing in it."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = False          # this Blender has no denoiser: with it on, the bake fails silently (all black)
    if sc.world is None: sc.world = bpy.data.worlds.new("bake_world")
    sc.world.light_settings.distance = dist
    plane = None
    meshes = [o for o in objs if o is not None and o.type == "MESH"]
    if not meshes: return
    if ground:
        # a floor under the model, so its base darkens where it stands
        lo = min((o.matrix_world @ Vector(c)).y for o in meshes for c in o.bound_box)
        pm = bpy.data.meshes.new("bake_ground")
        s = 30.0
        pm.from_pydata([(-s, lo, -s), (s, lo, -s), (s, lo, s), (-s, lo, s)], [], [(0, 3, 2, 1)])
        plane = bpy.data.objects.new("bake_ground", pm)
        link(plane)
    peak = 0.0
    for ob in meshes:
        if max_len: densify(ob, max_len)
        me = ob.data
        for a in list(me.color_attributes): me.color_attributes.remove(a)
        attr = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        me.color_attributes.active_color = attr
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        attr = me.color_attributes["Col"]
        n = len(attr.data)
        c = np.empty(n * 4, dtype=np.float32)
        attr.data.foreach_get("color", c)
        c = c.reshape(-1, 4)
        peak = max(peak, float(c[:, 0].max()))
        ao = np.clip(c[:, 0], 0, 1) ** (0.8 * strength)
        t = np.array(tint, dtype=np.float32)
        rgb = t[None, :] + (1 - t[None, :]) * ao[:, None]
        c[:, :3] = rgb
        c[:, 3] = 1.0
        attr.data.foreach_set("color", c.ravel())
    if plane is not None:
        bpy.data.objects.remove(plane)
        bpy.data.meshes.remove(pm)
    # a small part shut inside another can be black; everything black means the bake failed (see the denoiser note)
    if peak <= 0.0:
        raise RuntimeError("ambient occlusion bake came out black")


def paint_vertices(ob, fn):
    """set an object's vertex colours from where its vertices are, in place of the baked shadows: fn((x, y, z)) gives
    (r, g, b) for a point in the model's space (the soot inside an oven's dome)"""
    if ob is None or ob.type != "MESH": return
    me = ob.data
    for a in list(me.color_attributes): me.color_attributes.remove(a)
    attr = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    me.color_attributes.active_color = attr
    me.color_attributes.render_color_index = me.color_attributes.active_color_index
    mw = ob.matrix_world
    cols = []
    for lp in me.loops:
        r, g, b = fn(mw @ me.vertices[lp.vertex_index].co)
        cols += [r, g, b, 1.0]
    attr.data.foreach_set("color", cols)


def join(objs, name):
    """merge meshes into one object (fewer draw calls on a phone)"""
    objs = [o for o in objs if o is not None and o.type == "MESH"]
    if not objs: return None
    if len(objs) == 1:
        objs[0].name = name
        return objs[0]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name
    return o


def mirror_x(ob, name=None):
    """a copy mirrored left to right"""
    me = ob.data.copy()
    me.transform(Matrix.Scale(-1, 4, Vector((1, 0, 0))))
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o2 = bpy.data.objects.new(name or ob.name + "_m", me)
    return link(o2, ob.parent)


def finish(keep=()):
    """join every loose mesh into one, except named parts the game moves (and anything parented under them)"""
    loose = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.parent is None and o.name not in keep]
    if loose: join(loose, "model")


def _tidy(ob):
    """triangulate the way that avoids slivers, then drop zero-area faces and zero-length edges (they give Godot's
    LOD generator non-finite normals)"""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    mw = ob.matrix_world.copy()
    world = abs(mw.determinant()) > 1e-12
    if world: bm.transform(mw)                     # measured at its real size (small parts are often scaled down)
    # (merging first: merging after triangulating can leave many-sided faces that the exporter cuts into slivers)
    # (Godot welds points closer than about 0.01 mm when it builds levels of detail: edges that short go first)
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-8], context="FACES_ONLY")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    if world: bm.transform(mw.inverted())
    bm.to_mesh(ob.data)
    bm.free()


def _plain(m):
    """a material that is only a colour: no texture, no glow, not see-through"""
    if m is None or not m.use_nodes: return False
    b = m.node_tree.nodes.get("Principled BSDF")
    if b is None or b.inputs["Base Color"].is_linked or m.blend_method != "OPAQUE": return False
    key = "Emission Color" if "Emission Color" in b.inputs else "Emission"
    if b.inputs["Emission Strength"].default_value > 0.0 and max(b.inputs[key].default_value[:3]) > 0.0: return False
    return True


def flatten(fine=True):
    """Fewer draw calls: every plain colour in the model (see _plain) is multiplied into the vertex colours, on top of
    the baked shadows, and the faces share one material per finish (roughness, metal or not), so a model draws in a
    few calls per part instead of one per colour. Textured, glowing and see-through materials are left as they are.
    It looks the same: the game multiplies the vertex colours into the material's colour, which is now white. (The
    colour is stored as the sRGB value, because Godot's Compatibility renderer uses vertex colours as they are; on the
    Forward+ or Mobile renderer the material would need vertex_color_is_srgb.)"""
    def finish_of(b):
        # plain colours share a material per finish: roughness to the nearest 0.1, metal or not (fine: the kitchen's
        # real materials); or just matte and metal (the people, drawn in as few calls as possible)
        mt = 1.0 if b.inputs["Metallic"].default_value > 0.5 else 0.0
        r = round(b.inputs["Roughness"].default_value * 10) / 10.0 if fine else (0.35 if mt else 0.55)
        return mat("flat_r%02d_m%d" % (int(r * 10), int(mt)), "#ffffff", rough=r, metal=mt)
    flats = set()
    for ob in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        me = ob.data
        if not me.materials or not me.color_attributes or not me.polygons: continue
        attr = me.color_attributes.get("Col") or me.color_attributes[0]
        if attr.domain != "CORNER": continue
        plain = {}
        for i, m in enumerate(me.materials):
            if _plain(m) and m.name not in flats:
                b = m.node_tree.nodes.get("Principled BSDF")
                lin = np.array(b.inputs["Base Color"].default_value[:3], dtype=np.float32)
                # the game's renderer (Godot's Compatibility) uses a vertex colour as it is, the way it uses a material
                # colour written in sRGB: so the colour goes in as sRGB, times the shadow, exactly as it shaded before
                srgb = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.power(np.maximum(lin, 0.0), 1.0 / 2.4) - 0.055)
                f = finish_of(b)
                flats.add(f.name)
                plain[i] = (srgb.astype(np.float32), f)
        if not plain: continue
        npoly = len(me.polygons)
        mi = np.empty(npoly, np.int32)
        me.polygons.foreach_get("material_index", mi)
        ls = np.empty(npoly, np.int32)
        me.polygons.foreach_get("loop_start", ls)
        lt = np.empty(npoly, np.int32)
        me.polygons.foreach_get("loop_total", lt)
        col = np.empty(len(me.loops) * 4, np.float32)
        attr.data.foreach_get("color", col)
        col = col.reshape(-1, 4)
        mats = list(me.materials)
        for _, f in plain.values():
            if f not in mats: mats.append(f)
        loop_poly = np.repeat(np.arange(npoly), lt)
        loop_idx = np.concatenate([np.arange(a, a + n) for a, n in zip(ls, lt)]) if npoly else np.zeros(0, np.int32)
        orig = mi.copy()
        for i, (rgb, f) in plain.items():
            faces = orig == i
            if not faces.any(): continue
            loops = loop_idx[faces[loop_poly]]
            col[loops, :3] *= rgb[None, :]
            mi[faces] = mats.index(f)
        attr.data.foreach_set("color", col.ravel())
        # keep only the materials still used, in order, and renumber the faces
        used = sorted(set(mi.tolist()))
        remap = {old: new for new, old in enumerate(used)}
        me.materials.clear()
        for old in used: me.materials.append(mats[old])
        me.polygons.foreach_set("material_index", np.array([remap[x] for x in mi], np.int32))
        me.update()


def export(key, animations=False):
    """write the model (with its armature's actions when animations: the people's moves)"""
    os.makedirs(OUT, exist_ok=True)
    for o in bpy.context.scene.objects:
        if o.type == "MESH": _tidy(o)
    # .gltf + .bin, with the textures in one shared folder (assets/models/tex) so each is stored once, not once per model
    path = os.path.join(OUT, "fp-" + key.replace(".", "-") + ".gltf")
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.data.update()
    kw = dict(filepath=path, export_format="GLTF_SEPARATE", export_texture_dir="tex", export_yup=False, export_apply=True,
              use_selection=False, export_image_format="JPEG", export_cameras=False, export_lights=False, export_colors=True,
              export_animations=animations, export_extras=False)
    try:
        bpy.ops.export_scene.gltf(**kw, export_jpeg_quality=85)
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    size = os.path.getsize(path) + os.path.getsize(path[:-5] + ".bin")
    print("EXPORTED %-22s %6d tris %7.1f KB" % (key, tris, size / 1024.0))
    return path
