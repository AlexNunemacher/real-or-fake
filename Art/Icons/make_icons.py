# Real or Fake: draws the icon set (256 x 256 PNG, see-through background, ink outline).
#
# Everything is modelled here from simple shapes: slabs cut from an outline, boxes, spun shapes and studs.
# No downloaded or generated art. One function per icon, further down.
#
# Draw icons with a closed Blender:   blender -b -P make_icons.py -- coin star heart
#   (on the PC of the owner always through safe_blender.sh, which allows one Blender at a time:
#    bash safe_blender.sh make_icons.py -- coin star heart). A few icons per run, about 1.2 seconds each.
# Draw all of them:                   blender -b -P make_icons.py -- all
# Only the contact sheet:             blender -b -P make_icons.py -- sheet
# Twice as big (512) for the pictures of the Robux shop (Studio/Tools/offer_pictures.py), into another folder:
#   ICON_BIG=2 ICON_FOLDER=<folder> before the first line above
# Inside an open Blender:             exec(compile(open(p).read(), p, "exec"),
#                                          {"__name__": "__main__", "__file__": p, "WANTED": ["coin"]})
# It works in a scene of its own and removes it at the end. An open file is not changed and not saved.
#
# Directions: x = right, z = up, t = towards the viewer. Icons are about 2 units big.

import math
import os
import struct
import sys
import tempfile
import time
import zlib
from contextlib import contextmanager

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.geometry import tessellate_polygon

TIMES = int(os.environ.get("ICON_BIG") or 1)
FOLDER = os.environ.get("ICON_FOLDER") or os.path.dirname(os.path.abspath(__file__))
if TIMES != 1 and not os.environ.get("ICON_FOLDER"):
    raise SystemExit("ICONS big ones need a folder of their own (ICON_FOLDER), the game uses the small ones here")

SIZE = 256 * TIMES            # finished picture
BIG = 4 if TIMES == 1 else 3  # drawn 4 times bigger, then made smaller for smooth edges
EDGE = 6 * TIMES              # free pixels around the outline
OUTLINE = 9 * TIMES           # ink around the silhouette
INNER = 4.5 * TIMES           # thinner ink between parts with a different group name

COLORS = {
    "gold": (244, 166, 42), "yellow": (255, 196, 46), "cream": (255, 243, 220), "white": (255, 252, 246),
    "red": (242, 60, 70), "green": (66, 208, 92), "blue": (58, 132, 255), "teal": (32, 196, 188),
    "purple": (146, 90, 242), "royal": (112, 66, 204), "pink": (255, 112, 182), "orange": (255, 138, 44),
    "navy": (46, 48, 86), "brown": (150, 92, 52), "gray": (150, 156, 172), "ink": (30, 28, 48),
}

ORDER = ("coin star starempty heart heartempty eye glass scale lamp book guide stamp hammer shop box trophy lock "
         "check cross question crown cup popcorn icecream gear clock bell tag bag arrow up market sound note hand "
         "angry happy spark trash gift pin bolt snail sweat rose confetti tomato mic speech goldcard").split()


# ------------------------------------------------------------------ colors
def rgb(c):
    return COLORS[c] if isinstance(c, str) else tuple(c)


def dark(c, k=0.72):
    return tuple(v * k for v in rgb(c))


def glow(c, k=0.6):
    """A color that shines by itself: k = how much of it does not care about the light."""
    return (*rgb(c), k)


def cloth(c):
    """A color without the shine of plastic."""
    return (*rgb(c)[:3], -1)


def mix(a, b, k):
    return tuple(x * (1 - k) + y * k for x, y in zip(rgb(a), rgb(b)))


def to_linear(v):
    v = np.asarray(v, float)
    return np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


def to_srgb(v):
    v = np.clip(v, 0, 1)
    return np.where(v <= 0.0031308, v * 12.92, 1.055 * v ** (1 / 2.4) - 0.055)


# ------------------------------------------------------------------ outlines: rows of x, z, normal x, normal z
def corners(pts, r, closed):
    P = [np.array(p[:2], float) for p in pts]
    n = len(P)
    out = []
    for i, p in enumerate(P):
        if not closed and i in (0, n - 1):
            d = P[1] - p if i == 0 else p - P[i - 1]
            d = d / np.linalg.norm(d)
            out.append((p[0], p[1], d[1], -d[0]))
            continue
        d0, d1 = p - P[i - 1], P[(i + 1) % n] - p
        l0, l1 = np.linalg.norm(d0), np.linalg.norm(d1)
        d0, d1 = d0 / l0, d1 / l1
        cr = pts[i][2] if len(pts[i]) > 2 else r
        turn = math.atan2(d0[0] * d1[1] - d0[1] * d1[0], d0 @ d1)
        n0 = np.array((d0[1], -d0[0]))
        if abs(turn) < 1e-4:
            out.append((p[0], p[1], n0[0], n0[1]))
            continue
        cr = max(cr, 1e-5)
        t = cr * math.tan(abs(turn) / 2)
        most = 0.4995 * min(l0, l1)
        if t > most:
            cr, t = cr * most / t, most
        s = 1 if turn > 0 else -1
        c = p - d0 * t - s * n0 * cr
        steps = max(2, math.ceil(abs(turn) / math.radians(9)))
        a0 = math.atan2(n0[1], n0[0])
        for k in range(steps + 1):
            a = a0 + turn * k / steps
            nx, nz = math.cos(a), math.sin(a)
            out.append((c[0] + s * cr * nx, c[1] + s * cr * nz, nx, nz))
    return np.array(out)


def poly(pts, r=0.08):
    """Closed outline with round corners. Points run counter-clockwise: (x, z) or (x, z, own corner radius)."""
    return corners(pts, r, True)


def rect(w, h, r=0.1, x=0, z=0):
    a, b = w / 2, h / 2
    return poly([(x - a, z - b), (x + a, z - b), (x + a, z + b), (x - a, z + b)], r)


def arc(x, z, r, a0, a1, step=6, inside=False):
    """Part of a circle, angles counter-clockwise from the right. inside = the material is around it."""
    n = max(2, math.ceil(abs(a1 - a0) / step))
    a = np.radians(np.linspace(a0, a1, n + 1))
    s = -1 if inside else 1
    return np.c_[x + r * np.cos(a), z + r * np.sin(a), s * np.cos(a), s * np.sin(a)]


def circle(r, x=0, z=0):
    return arc(x, z, r, 0, 354, 6)


def join(*parts):
    return np.concatenate(parts)


def hole(loop):
    return np.c_[loop[::-1, :2], -loop[::-1, 2:]]


def inset(loop, d):
    return np.c_[loop[:, :2] - d * loop[:, 2:], loop[:, 2:]]


def moved(loop, x=0, z=0, turn=0, s=1):
    a = math.radians(turn)
    R = np.array(((math.cos(a), -math.sin(a)), (math.sin(a), math.cos(a))))
    return np.c_[loop[:, :2] * s @ R.T + (x, z), loop[:, 2:] @ R.T]


def thick(path, w, r=None):
    """Outline of a thick line along a smooth path [(x, z), ...]. r = roundness of the ends."""
    P = np.array(path, float)
    r = w / 2 * 0.999 if r is None else min(r, w / 2 * 0.999)
    d = np.gradient(P, axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None]
    n = np.c_[d[:, 1], -d[:, 0]]            # to the right of the direction
    right = np.c_[P + n * w / 2, n]
    left = np.c_[P - n * w / 2, -n][::-1]

    def end(p, d, n):
        a = math.degrees(math.atan2(n[1], n[0]))
        c1 = p - d * r + n * (w / 2 - r)
        c2 = p - d * r - n * (w / 2 - r)
        return join(arc(c1[0], c1[1], r, a, a + 90, 9), arc(c2[0], c2[1], r, a + 90, a + 180, 9))

    # the straight sides stop where the round ends begin
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    keep = (along > r * 1.02) & (along < along[-1] - r * 1.02)
    return join(right[keep], end(P[-1], d[-1], n[-1]), left[keep[::-1]], end(P[0], -d[0], -n[0]))


def bow(x, z, r, a0, a1, n=40):
    a = np.radians(np.linspace(a0, a1, n))
    return np.c_[x + r * np.cos(a), z + r * np.sin(a)]


def line(a, b, n=24):
    return np.linspace(a, b, n)


# ------------------------------------------------------------------ building
PARTS = []
STACK = [Matrix.Identity(4)]
GROUP = ["body"]


@contextmanager
def group(name):
    GROUP.append(name)
    yield
    GROUP.pop()


@contextmanager
def at(x=0, z=0, t=0, turn=0, lean=0, spin=0, s=1):
    """Moves what is built inside. turn = in the picture, counter-clockwise. lean = the top towards the viewer.
    spin = around the upright axis, positive shows more of the left side. s = size (or three sizes: x, t, z)."""
    size = (s, s, s) if isinstance(s, (int, float)) else s
    M = (Matrix.Translation((x, -t, z)) @ Euler((0, math.radians(-turn), 0)).to_matrix().to_4x4()
         @ Euler((math.radians(lean), 0, 0)).to_matrix().to_4x4()
         @ Euler((0, 0, math.radians(spin))).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1)))
    STACK.append(STACK[-1] @ M)
    yield
    STACK.pop()


@contextmanager
def plane(origin, right, out):
    """A new drawing plane: origin, its right and its outward direction, all as (x, z, t)."""
    def v(p):
        return Vector((p[0], -p[2], p[1]))
    u, n = v(right).normalized(), v(out).normalized()
    w = n.cross(u)
    M = Matrix(((u.x, -n.x, w.x, 0), (u.y, -n.y, w.y, 0), (u.z, -n.z, w.z, 0), (0, 0, 0, 1)))
    STACK.append(STACK[-1] @ Matrix.Translation(v(origin)) @ M)
    yield
    STACK.pop()


def top(z, x=0, t=0):
    return plane((x, z, t), (1, 0, 0), (0, 1, 0))


def emit(V, N, F, color, g=None):
    M = np.array(STACK[-1])
    R = M[:3, :3]
    V = np.asarray(V) @ R.T + M[:3, 3]
    N = np.asarray(N) @ np.linalg.inv(R)
    N = N / np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
    faces = []
    for f in F:                             # every face must look the way its normals point
        f = np.asarray(f)
        if len(f) == 0:
            continue
        a, b, c = V[f[:, 0]], V[f[:, 1]], V[f[:, 2]]
        d = V[f[:, -1]]
        way = np.cross(c - a, d - b) if f.shape[1] == 4 else np.cross(b - a, c - a)
        good = np.linalg.norm(way, axis=1) > 1e-11
        f, way = f[good], way[good]
        wrong = np.einsum("ij,ij->i", way, N[f].mean(axis=1)) < 0
        f[wrong] = f[wrong][:, ::-1]
        faces.append(f)
    PARTS.append((V, N, faces, tuple(round(float(v), 2) for v in rgb(color)), g or GROUP[-1]))


def cap(flat):
    """Triangles that fill an outline with holes. Points on top of each other are left out."""
    rows, polys, base = [], [], 0
    for Q in flat:
        far_on = np.linalg.norm(Q - np.roll(Q, 1, axis=0), axis=1) > 1e-6
        keep = np.flatnonzero(far_on)
        rows.append(keep + base)
        polys.append([Vector((x, z, 0)) for x, z in Q[keep]])
        base += len(Q)
    return np.concatenate(rows)[np.array(tessellate_polygon(polys))]


def slab(loops, back, front, color, b=0.06, bb=None, g=None, seg=5):
    """A thick plate cut from an outline (or outline + holes), from t = back to t = front, with round edges."""
    bb = min(b, (front - b - back) * 0.9) if bb is None else bb
    if isinstance(loops, np.ndarray):
        loops = [loops]
    V, N, quads, base = [], [], [], 0
    for L in loops:
        P, M, m = L[:, :2], L[:, 2:], len(L)
        d0 = np.roll(P, -1, axis=0) - P
        d1 = d0 - b * (np.roll(M, -1, axis=0) - M)
        if (np.einsum("ij,ij->i", d0, d1) < -1e-6).any():
            print("ICONS   a corner is too sharp for its bevel (%.2f, %s)" % (b, color))
        rings = []
        if bb > 0:
            for k in range(seg + 1):
                a = math.pi / 2 * (1 - k / seg)
                rings.append((bb * (1 - math.cos(a)), back + bb * (1 - math.sin(a)), math.cos(a), -math.sin(a)))
        else:
            rings.append((0, back, 1, 0))
        if b > 0:
            for k in range(seg + 1):
                a = math.pi / 2 * k / seg
                rings.append((b * (1 - math.cos(a)), front - b * (1 - math.sin(a)), math.cos(a), math.sin(a)))
        else:
            rings.append((0, front, 1, 0))
        for off, t, ca, sa in rings:
            Q = P - off * M
            V.append(np.c_[Q[:, 0], np.full(m, -t), Q[:, 1]])
            N.append(np.c_[ca * M[:, 0], np.full(m, -sa), ca * M[:, 1]])
        j = np.arange(m)
        k = (j + 1) % m
        for i in range(len(rings) - 1):
            a, c = base + i * m, base + (i + 1) * m
            quads.append(np.c_[a + j, a + k, c + k, c + j])
        base += len(rings) * m
    tris = []
    for side, off, t in ((1, b, front), (-1, bb, back)):
        flat = [L[:, :2] - off * L[:, 2:] for L in loops]
        Q = np.concatenate(flat)
        V.append(np.c_[Q[:, 0], np.full(len(Q), -t), Q[:, 1]])
        N.append(np.tile((0, -side, 0), (len(Q), 1)))
        tris.append(cap(flat) + base)
        base += len(Q)
    emit(np.concatenate(V), np.concatenate(N).astype(float), [np.concatenate(quads), np.concatenate(tris)], color, g)


def box(w, h, d, color, r=0.08, g=None, seg=4):
    """A box with round edges around the middle: w = right, h = up, d = deep."""
    half = np.array((w, d, h)) / 2
    r = min(r, half.min() * 0.999)
    V, N, F = [], [], []
    k = np.tan(np.radians(np.linspace(0, 45, seg + 1))) * r
    base = 0
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        gu = np.r_[-(half[u] - r) - k[::-1], (half[u] - r) + k]
        gv = np.r_[-(half[v] - r) - k[::-1], (half[v] - r) + k]
        for side in (1, -1):
            U, W = np.meshgrid(gu, gv, indexing="ij")
            p = np.zeros((U.size, 3))
            p[:, u], p[:, v], p[:, ax] = U.ravel(), W.ravel(), side * half[ax]
            c = np.clip(p, -(half - r), half - r)
            n = p - c
            n /= np.linalg.norm(n, axis=1)[:, None]
            V.append(c + r * n)
            N.append(n)
            i, j = np.meshgrid(np.arange(len(gu) - 1), np.arange(len(gv) - 1), indexing="ij")
            q = (i * len(gv) + j).ravel()
            F.append(base + np.c_[q, q + len(gv), q + len(gv) + 1, q + 1])
            base += len(p)
    emit(np.concatenate(V), np.concatenate(N), [np.concatenate(F)], color, g)


def spun(profile, color, r=0.05, a0=-180, a1=180, step=6, g=None):
    """Spins a profile [(radius, height), ...] (bottom to top) around the upright axis. Angle 0 is the front."""
    L = corners(profile, r, False)
    n = max(2, math.ceil((a1 - a0) / step))
    a = np.radians(np.linspace(a0, a1, n + 1))
    m = len(L)
    V = np.concatenate([np.c_[L[:, 0] * math.sin(x), -L[:, 0] * math.cos(x), L[:, 1]] for x in a])
    N = np.concatenate([np.c_[L[:, 2] * math.sin(x), -L[:, 2] * math.cos(x), L[:, 3]] for x in a])
    j = np.arange(m - 1)
    F = [np.c_[i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1] for i in range(n)]
    emit(V, N, [np.concatenate(F)], color, g)


def ball(r, color, s=1, x=0, z=0, t=0, g=None, step=6):
    a = np.radians(np.linspace(0, 360, round(360 / step) + 1))
    e = np.radians(np.linspace(-90, 90, round(180 / step) + 1))
    A, E = np.meshgrid(a, e, indexing="ij")
    N = np.c_[(np.cos(E) * np.sin(A)).ravel(), (-np.cos(E) * np.cos(A)).ravel(), np.sin(E).ravel()]
    m = len(e)
    i, j = np.meshgrid(np.arange(len(a) - 1), np.arange(m - 1), indexing="ij")
    q = (i * m + j).ravel()
    with at(x, z, t, s=s):
        emit(N * r, N, [np.c_[q, q + m, q + m + 1, q + 1]], color, g)


def rod(r, a, b, color, edge=0.05, r2=None, g=None):
    """A round rod from point a to point b, both (x, z, t)."""
    a, b = (Vector((p[0], -p[2], p[1])) for p in (a, b))
    d = b - a
    M = Matrix.Translation(a) @ Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
    STACK.append(STACK[-1] @ M)
    r2 = r if r2 is None else r2
    spun([(0, 0), (r, 0), (r2, d.length), (0, d.length)], color, edge, g=g)
    STACK.pop()


# ------------------------------------------------------------------ studs
def stud(x, z, w, color, t=0, turn=0, h=0.24, g=None):
    """One low bump with round corners, w wide, on the plane at t."""
    high = h * w
    slab(moved(rect(w, w, w * 0.3), x, z, turn), t - 0.03, t + high, color, b=high * 0.8, g=g, seg=4)


def studs(nx, nz, cell, color, x=0, z=0, t=0, fill=0.6, turn=0, g=None, skip=()):
    """Rows of studs around x, z. fill = width of a stud compared to its cell."""
    a = math.radians(turn)
    for i in range(nx):
        for j in range(nz):
            if (i, j) in skip:
                continue
            u, v = (i - (nx - 1) / 2) * cell, (j - (nz - 1) / 2) * cell
            stud(x + u * math.cos(a) - v * math.sin(a), z + u * math.sin(a) + v * math.cos(a),
                 cell * fill, color, t, turn, g=g)


# ------------------------------------------------------------------ the Blender side
KEY_DIR = Vector((-0.45, -0.85, 0.60)).normalized()     # where the light comes from (x, -t, z)
FILL_DIR = Vector((0.80, -0.62, 0.05)).normalized()
KEY, FILL, SKY = 1.02, 0.24, 0.30                       # parts of the light on a front face


class Studio:
    """A scene of its own with a camera and the three lights."""

    def __init__(self):
        self.mats = {}
        s = self.scene = bpy.data.scenes.new("Real or Fake icons")
        s.render.engine = "BLENDER_EEVEE"
        s.render.resolution_x = s.render.resolution_y = SIZE * BIG
        s.render.resolution_percentage = 100
        s.render.film_transparent = True
        s.render.dither_intensity = 0
        s.render.use_compositing = False
        s.render.use_sequencer = False
        s.render.image_settings.file_format = "OPEN_EXR"
        s.render.image_settings.color_mode = "RGBA"
        s.render.image_settings.color_depth = "16"
        s.view_settings.view_transform = "Standard"
        s.eevee.use_raytracing = True
        s.eevee.use_fast_gi = True
        s.eevee.fast_gi_method = "AMBIENT_OCCLUSION_ONLY"
        s.eevee.fast_gi_ray_count = 3
        s.eevee.fast_gi_distance = 0.9
        s.eevee.shadow_pool_size = "256"
        s.eevee.shadow_ray_count = 2
        w = self.world = bpy.data.worlds.new("Real or Fake icons")
        s.world = w
        self.sky = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
        cam = bpy.data.cameras.new("Icon camera")
        cam.type = "ORTHO"
        cam.clip_start, cam.clip_end = 1, 100
        self.cam = bpy.data.objects.new("Icon camera", cam)
        self.cam.rotation_euler = (math.radians(90), 0, 0)
        s.collection.objects.link(self.cam)
        s.camera = self.cam
        self.key = self.sun("Icon key", KEY_DIR, (1.0, 0.965, 0.90), 14, True)
        self.fill = self.sun("Icon fill", FILL_DIR, (0.72, 0.80, 1.0), 40, False)
        m = self.idmat = bpy.data.materials.new("Icon parts")
        m.node_tree.nodes.clear()
        out = m.node_tree.nodes.new("ShaderNodeOutputMaterial")
        em = m.node_tree.nodes.new("ShaderNodeEmission")
        info = m.node_tree.nodes.new("ShaderNodeObjectInfo")
        m.node_tree.links.new(info.outputs["Color"], em.inputs["Color"])
        m.node_tree.links.new(em.outputs[0], out.inputs["Surface"])
        self.objects = []

    def sun(self, name, way, color, soft, shadow):
        d = bpy.data.lights.new(name, "SUN")
        d.color, d.angle, d.use_shadow = color, math.radians(soft), shadow
        o = bpy.data.objects.new(name, d)
        o.rotation_euler = way.to_track_quat("Z", "Y").to_euler()
        self.scene.collection.objects.link(o)
        return o

    def light(self, root):
        """The same light for every icon, just as bright on a front face seen from the front or from the side."""
        n = root @ Vector((0, -1, 0))
        have = KEY * max(0, n.dot(KEY_DIR)) + FILL * max(0, n.dot(FILL_DIR)) + SKY
        k = 1.05 / have
        self.key.data.energy = KEY * k * math.pi
        self.fill.data.energy = FILL * k * math.pi
        self.sky.inputs["Color"].default_value = (0.90, 0.93, 1.0, 1)
        self.sky.inputs["Strength"].default_value = SKY * k

    def material(self, color):
        if color not in self.mats:
            m = bpy.data.materials.new("Icon %d %d %d" % color[:3])
            p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            c, k = to_linear(np.array(color[:3]) / 255), color[3] if len(color) > 3 else 0
            matte, k = k < 0, max(k, 0)
            if min(color[:3]) > 215:
                c = c * 0.94                         # white and cream keep room for a brighter edge
            shine = c * k
            r, g, b = color[:3]
            if not k and r > 220 and 0.5 < g / r < 0.85 and b < 0.45 * r:
                shine = c * (0.30, 0.17, 0.10)      # yellow gets warm shadows, not green ones
            p.inputs["Base Color"].default_value = (*(c - shine), 1)
            p.inputs["Emission Color"].default_value = (*shine, 1)
            p.inputs["Emission Strength"].default_value = 1
            p.inputs["Roughness"].default_value = 0.42
            p.inputs["Specular IOR Level"].default_value = 0 if matte else 0.3
            self.mats[color] = m
        return self.mats[color]

    def build(self, root):
        """Turns the parts into objects, one for each color and group. Returns the frame on the picture plane."""
        sets, groups = {}, []
        R = np.array(root)
        for V, N, F, color, g in PARTS:
            if g not in groups:
                groups.append(g)
            sets.setdefault((color, g), []).append((V @ R.T, N @ R.T, F))
        low, high = np.full(3, 1e9), np.full(3, -1e9)
        for (color, g), parts in sets.items():
            VV, NN, FF, base = [], [], [], 0
            for V, N, F in parts:
                VV.append(V)
                NN.append(N)
                FF += [(f + base).tolist() for f in F]
                base += len(V)
            VV, NN = np.concatenate(VV), np.concatenate(NN)
            low, high = np.minimum(low, VV.min(0)), np.maximum(high, VV.max(0))
            me = bpy.data.meshes.new("Icon part")
            me.from_pydata(VV.tolist(), [], [f for fs in FF for f in fs], shade_flat=False)
            me.normals_split_custom_set_from_vertices(NN.tolist())
            me.materials.append(self.material(color))
            o = bpy.data.objects.new("Icon part", me)
            i = groups.index(g) + 1
            o.color = ((i * 0.37) % 1.0, (i * 0.61) % 1.0, (i * 0.23) % 1.0, 1)
            self.scene.collection.objects.link(o)
            self.objects.append(o)
        return low, high

    def shoot(self, name, samples, flat):
        s = self.scene
        s.eevee.taa_render_samples = samples
        s.render.filter_size = 0.01 if flat else 1.2
        path = os.path.join(tempfile.gettempdir(), "rof_icon_%s.exr" % name)
        s.render.filepath = path
        bpy.ops.render.render(write_still=True, scene=s.name)
        import OpenImageIO as oiio
        a = oiio.ImageBuf(path).get_pixels(oiio.FLOAT)
        os.remove(path)
        return np.array(a, dtype=np.float32)

    def clear(self):
        for o in self.objects:
            me = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(me)
        self.objects = []

    def close(self):
        self.clear()
        for o in (self.cam, self.key, self.fill):
            d = o.data
            bpy.data.objects.remove(o)
            (bpy.data.cameras if isinstance(d, bpy.types.Camera) else bpy.data.lights).remove(d)
        for m in list(self.mats.values()) + [self.idmat]:
            bpy.data.materials.remove(m)
        bpy.data.scenes.remove(self.scene)
        bpy.data.worlds.remove(self.world)


# ------------------------------------------------------------------ after the render
def far(mask, most):
    """Distance in pixels to the nearest marked pixel, up to `most`."""
    d = np.where(mask, 0.0, 1e4).astype(np.float32)
    for y in range(1, len(d)):
        np.minimum(d[y], d[y - 1] + 1, out=d[y])
    for y in range(len(d) - 2, -1, -1):
        np.minimum(d[y], d[y + 1] + 1, out=d[y])
    d = d * d
    best = d.copy()
    for k in range(1, int(most) + 2):
        np.minimum(best[:, k:], d[:, :-k] + k * k, out=best[:, k:])
        np.minimum(best[:, :-k], d[:, k:] + k * k, out=best[:, :-k])
    return np.sqrt(best)


def ink(look, flat):
    """Puts the ink around the silhouette and between the groups, then makes the picture small."""
    a = np.clip(look[..., 3], 0, 1)
    color = to_srgb(look[..., :3] / np.maximum(a, 1e-4)[..., None])
    k = np.clip((color.min(axis=-1, keepdims=True) - 0.88) / 0.08, 0, 1)       # never pure white
    color = color * (1 - k) + np.minimum(color, np.array(COLORS["white"]) / 255) * k
    tint = np.array(COLORS["ink"]) / 255
    solid = flat[..., 3] > 0.5
    ids = flat[..., :3]
    edge = np.zeros(solid.shape, bool)
    for ax in (0, 1):
        q = [slice(None), slice(None)]
        p = [slice(None), slice(None)]
        q[ax], p[ax] = slice(1, None), slice(None, -1)
        q, p = tuple(q), tuple(p)
        cut = (np.abs(ids[q] - ids[p]).max(axis=-1) > 0.01) & solid[q] & solid[p]
        edge[q] |= cut
        edge[p] |= cut
    if edge.any():
        half = INNER * BIG / 2
        k = np.clip(half + 0.5 - far(edge, half + 1), 0, 1)[..., None]
        color = color * (1 - k) + tint * k
    ring = OUTLINE * BIG
    around = np.clip(ring + 0.5 - far(a > 0.5, ring + 1), 0, 1)
    alpha = np.maximum(around, a)
    color = color * a[..., None] + tint * (1 - a[..., None])
    pre = np.concatenate([color * alpha[..., None], alpha[..., None]], axis=-1)
    pre = pre.reshape(SIZE, BIG, SIZE, BIG, 4).mean(axis=(1, 3))
    al = pre[..., 3:]
    # see-through pixels keep the ink color, so the game never shows a light edge around an icon
    out = np.where(al > 1e-4, pre[..., :3] / np.maximum(al, 1e-4), tint)
    return np.concatenate([out, al], axis=-1)


def save_png(path, img):
    a = np.clip(np.round(np.asarray(img) * 255), 0, 255).astype(np.uint8)
    h, w, n = a.shape
    bpp = n
    up = np.zeros_like(a)
    up[1:] = a[:-1]
    left = np.zeros_like(a)
    left[:, 1:] = a[:, :-1]
    ul = np.zeros_like(a)
    ul[1:, 1:] = a[:-1, :-1]
    L, U, C = left.astype(int), up.astype(int), ul.astype(int)
    p = L + U - C
    pa, pb, pc = abs(p - L), abs(p - U), abs(p - C)
    paeth = np.where((pa <= pb) & (pa <= pc), L, np.where(pb <= pc, U, C)).astype(np.uint8)
    tries = np.stack([a, a - left, a - up, a - ((L + U) // 2).astype(np.uint8), a - paeth]).reshape(5, h, w * bpp)
    cost = np.abs(tries.astype(np.int8).astype(int)).sum(axis=2)
    best = cost.argmin(axis=0)
    raw = b"".join(bytes([int(best[y])]) + tries[best[y], y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, {3: 2, 4: 6}[n], 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def load_png(path):
    import OpenImageIO as oiio
    spec = oiio.ImageSpec()
    spec["oiio:UnassociatedAlpha"] = 1
    inp = oiio.ImageInput.open(path, spec)
    a = np.array(inp.read_image("uint8"), dtype=np.float32) / 255
    inp.close()
    return a


def smaller(img, n):
    """Area average, the way a screen shows an icon at a small size."""
    old = len(img)
    W = np.zeros((n, old), np.float32)
    k = old / n
    for i in range(n):
        lo, hi = i * k, (i + 1) * k
        for j in range(int(lo), min(old, math.ceil(hi))):
            W[i, j] = max(0, min(hi, j + 1) - max(lo, j))
    W /= W.sum(axis=1)[:, None]
    p = np.concatenate([img[..., :3] * img[..., 3:], img[..., 3:]], axis=-1)
    p = np.einsum("ab,bcd->acd", W, p)
    return np.einsum("ab,cbd->cad", W, p)       # color already multiplied with alpha


def write(img, words, px, color=(1, 1, 1)):
    """Writes [(x, y from the top, text), ...] into a picture."""
    import blf
    import imbuf
    h, w = img.shape[:2]
    ib = imbuf.new((w, h))
    blf.size(0, px)
    blf.color(0, 1, 1, 1, 1)
    with blf.bind_imbuf(0, ib):
        for x, y, text in words:
            blf.position(0, x, h - y, 0)
            blf.draw_buffer(0, text)
    with ib.with_buffer() as buf:
        a = np.array(buf, dtype=np.float32)[::-1]
    ib.free()
    k = a[..., 3:4] / 255
    img[...] = img * (1 - k) + np.array(color) * k


def sheet(path, names, across=5, sizes=(96, 32)):
    names = [n for n in names if os.path.exists(os.path.join(FOLDER, n + ".png"))]
    pad = 8
    half = sum(sizes) + pad * (len(sizes) + 1)
    cw, ch = half * 2 + 6, max(sizes) + pad * 2 + 18
    rows = math.ceil(len(names) / across)
    img = np.ones((rows * ch, across * cw, 3), np.float32) * (np.array((24, 25, 44)) / 255)
    words = []
    for i, name in enumerate(names):
        pic = load_png(os.path.join(FOLDER, name + ".png"))
        x0, y0 = (i % across) * cw, (i // across) * ch
        words.append((x0 + pad, y0 + ch - 6, name))
        small = [pic if n == len(pic) else smaller(pic, n) for n in sizes]
        for b, back in enumerate(("navy", "green")):
            x1 = x0 + b * half
            img[y0:y0 + ch - 18, x1:x1 + half] = np.array(COLORS[back]) / 255
            x = x1 + pad
            for n, p in zip(sizes, small):
                if n == len(pic):
                    p = np.concatenate([pic[..., :3] * pic[..., 3:], pic[..., 3:]], axis=-1)
                y = y0 + pad + (max(sizes) - n) // 2
                spot = img[y:y + n, x:x + n]
                spot[...] = p[..., :3] + spot * (1 - p[..., 3:])
                x += n + pad
    try:
        write(img, words, 13)
    except Exception as e:
        print("ICONS no names on the sheet:", type(e).__name__, e)
    save_png(path, img)


# ------------------------------------------------------------------ shapes that several icons share
WOOD = mix("brown", "orange", 0.35)
CARD = mix(mix("brown", "orange", 0.4), "cream", 0.28)
PANE = mix(mix("blue", "teal", 0.4), "white", 0.62)
STEEL = mix("gray", "white", 0.4)


def ring(r, w, x=0, z=0):
    return [circle(r, x, z), hole(circle(r - w, x, z))]


def oval(a, b, x=0, z=0, turn=0):
    q = np.radians(np.arange(0, 360, 6))
    n = np.c_[np.cos(q) / a, np.sin(q) / b]
    n /= np.linalg.norm(n, axis=1)[:, None]
    return moved(np.c_[a * np.cos(q), b * np.sin(q), n], x, z, turn)


def soft(pts):
    """A smooth closed shape through a few points (each corner as round as possible)."""
    return poly(pts, 9)


def bez(a, b, c, d, n=24):
    t = np.linspace(0, 1, n)[:, None]
    a, b, c, d = (np.array(p, float) for p in (a, b, c, d))
    return a * (1 - t) ** 3 + 3 * b * t * (1 - t) ** 2 + 3 * c * t * t * (1 - t) + d * t ** 3


def track(*pieces):
    """Joins pieces of a path and drops double points."""
    P = np.concatenate(pieces)
    keep = np.r_[True, np.linalg.norm(np.diff(P, axis=0), axis=1) > 1e-6]
    return P[keep]


def along(path, n, w, color, t, first=0.5, last=0.5):
    """n studs evenly along a path, each turned with it. first, last = free room at the ends in stud steps."""
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    step = d[-1] / (n - 1 + first + last)
    for i in range(n):
        s = step * (first + i)
        x, z = np.interp(s, d, path[:, 0]), np.interp(s, d, path[:, 1])
        x2, z2 = np.interp(s + 0.01, d, path[:, 0]), np.interp(s + 0.01, d, path[:, 1])
        stud(x, z, w, color, t, math.degrees(math.atan2(z2 - z, x2 - x)))


def round_stud(way, z, r, w, color, up=0):
    """A stud on a round wall. way = degrees to the right of the front, up = how far the wall looks up."""
    a, e = math.radians(way), math.radians(up)
    with plane((r * math.sin(a), z, r * math.cos(a)), (math.cos(a), 0, -math.sin(a)),
               (math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))):
        stud(0, 0, w, color, -0.01)


def plate(shape, color, low=None, m=0.1):
    """For icons seen from the front: a darker base that sticks out by m, and the bright plate on top (at t = 0.12)."""
    slab(inset(shape, -m), -0.3, 0, low or dark(color, 0.8), b=0.09)
    slab(shape, -0.1, 0.12, color, b=0.06)


def ell(w, long, short, r=0.12, dent=0.16):
    """The check mark before it is turned: a long and a short arm, counted in cells of size w."""
    return poly([(0, 0), (long * w, 0), (long * w, w), (w, w, dent), (w, short * w), (0, short * w)], r)


def plus(w, r=0.12, dent=0.16):
    a, h = w / 2, w * 1.5
    return poly([(h, -a), (h, a), (a, a, dent), (a, h), (-a, h), (-a, a, dent), (-h, a), (-h, -a), (-a, -a, dent),
                 (-a, -h), (a, -h), (a, -a, dent)], r)


def drop(r, h, tip):
    """A drop with its tip up: a circle around 0, 0 and a tip at height h."""
    q = math.degrees(math.asin(r / h))
    return join(arc(0, 0, r, 180 - q, 360 + q), arc(0, h - tip / math.sin(math.radians(q)), tip, q, 180 - q))


def almond(w, h, r):
    """The outline of an eye: two big arcs with round corners."""
    a, b = w / 2, h / 2
    R = (a * a + b * b) / (2 * b)
    c = R - b
    x = math.sqrt((R - r) ** 2 - c * c)
    q = math.degrees(math.atan2(c, x))
    return join(arc(x, 0, r, -q, q), arc(0, -c, R, q, 180 - q, 4), arc(-x, 0, r, 180 - q, 180 + q),
                arc(0, c, R, 180 + q, 360 - q, 4))


DIGITS = {      # 3 wide, 5 high
    "1": [(0, 0), (3, 0), (3, 1.1), (2.1, 1.1), (2.1, 5), (1, 5), (0, 4.1), (0, 3), (0.9, 3.3), (0.9, 1.1), (0, 1.1)],
    "2": [(0, 0), (3, 0), (3, 1.1), (1.2, 1.1), (1.2, 1.95), (3, 1.95), (3, 5), (0, 5), (0, 3.9), (1.8, 3.9), (1.8, 3.05),
          (0, 3.05)],
    "3": [(0, 0), (3, 0), (3, 5), (0, 5), (0, 3.9), (1.8, 3.9), (1.8, 3.05), (0.6, 3.05), (0.6, 1.95), (1.8, 1.95),
          (1.8, 1.1), (0, 1.1)],
}


def number(text, u, x, z, back, front, color):
    """Block numbers, u = size of one little square, in the middle of x, z."""
    wide = len(text) * 3 + (len(text) - 1) * 0.75
    for i, c in enumerate(text):
        shape = poly([((px - wide / 2 + i * 3.75) * u + x, (pz - 2.5) * u + z) for px, pz in DIGITS[c]], 0.28 * u)
        slab(shape, back, front, color, b=0.26 * u)


# ------------------------------------------------------------------ the icons
ICONS = {}
VIEWS = {"side": (-20, 20), "front": (0, 0)}


def icon(name, view="side"):
    def keep(fn):
        ICONS[name] = (fn, view)
        return fn
    return keep


@icon("coin")
def coin():
    slab(circle(1), -0.2, 0.17, "gold", b=0.08)
    slab(ring(1, 0.34), 0.0, 0.3, "yellow", b=0.07)
    for i in range(10):
        a = math.radians(90 + 36 * i)
        stud(0.83 * math.cos(a), 0.83 * math.sin(a), 0.22, "yellow", 0.3, 36 * i)
    with group("sign"), at(-0.1, 0.1):
        slab(ring(0.38, 0.18), 0.1, 0.32, "white", b=0.05)
        slab(moved(rect(0.22, 0.38, 0.08), 0.39, -0.39, 45), 0.1, 0.32, "white", b=0.05)


def star_shape(R=1.0, k=0.52, tip=0.13, dent=0.07, n=5, first=90):
    pts = []
    for i in range(2 * n):
        a = math.radians(first + 180 / n * i)
        r = R if i % 2 == 0 else R * k
        pts.append((r * math.cos(a), r * math.sin(a), tip if i % 2 == 0 else dent))
    return poly(pts)


@icon("star", "front")
def star():
    slab(star_shape(), -0.3, 0, "gold", b=0.09)
    slab(star_shape(0.76, tip=0.1, dent=0.06), -0.1, 0.12, "yellow", b=0.06)
    stud(0, 0, 0.21, "yellow", 0.12)
    for i in range(5):
        a = math.radians(90 + 72 * i)
        stud(0.42 * math.cos(a), 0.42 * math.sin(a), 0.21, "yellow", 0.12)


EMPTY = mix("navy", "white", 0.42)


@icon("starempty", "front")
def starempty():
    slab([star_shape(), hole(star_shape(0.71, tip=0.09, dent=0.1))], -0.3, 0, EMPTY, b=0.09)
    slab(star_shape(0.9), -0.32, -0.26, "navy", b=0.02)


def heart_shape(tip=0.26, cleft=0.08):
    r, cx, cz, tz = 0.55, 0.47, 0.32, -1.02
    d = math.hypot(cx, cz - tz)
    way = math.degrees(math.atan2(cz - tz, cx)) - math.degrees(math.asin(r / d))    # the straight side, upwards
    out = way - 90
    zc = cz + math.sqrt((r + cleft) ** 2 - cx ** 2)
    a = math.degrees(math.atan2(zc - cz, -cx))
    low = tz + tip / math.sin(math.radians(90 - way))
    return join(arc(0, low, tip, 180 - out, 360 + out), arc(cx, cz, r, out, a),
                arc(0, zc, cleft, a - 180, -a, inside=True)[1:-1], arc(-cx, cz, r, 180 - a, 180 - out))


@icon("heart", "front")
def heart():
    slab(heart_shape(), -0.3, 0, dark("red", 0.8), b=0.1)
    slab(inset(heart_shape(), 0.15), -0.1, 0.12, "red", b=0.07)
    for x, z in ((-0.46, 0.42), (0.46, 0.42), (-0.46, -0.04), (0, -0.04), (0.46, -0.04), (0, -0.48)):
        stud(x, z, 0.24, "red", 0.12)


@icon("heartempty", "front")
def heartempty():
    slab([heart_shape(), hole(inset(heart_shape(), 0.19))], -0.3, 0, EMPTY, b=0.09)
    slab(inset(heart_shape(), 0.05), -0.32, -0.26, "navy", b=0.02)


@icon("eye")
def eye():
    with group("white"):
        slab(almond(2.3, 1.74, 0.34), -0.28, 0.12, "white", b=0.14)
        for s in (-1, 1):
            stud(0.8 * s, -0.06, 0.2, "white", 0.12)
    with group("iris"):
        slab(circle(0.6, 0, -0.1), 0, 0.2, "teal", b=0.07)
    with group("pupil"):
        slab(circle(0.35, 0, -0.1), 0, 0.25, "navy", b=0.05)
        slab(rect(0.28, 0.28, 0.09, -0.17, 0.1), 0, 0.3, "white", b=0.04)
        slab(rect(0.13, 0.13, 0.045, 0.16, -0.27), 0, 0.29, "white", b=0.03)
    with group("lid"):
        R = (1.15 ** 2 + 0.87 ** 2) / 1.74
        up = [(x, math.sqrt((R + 0.05) ** 2 - x * x) + 0.87 - R) for x in (0.98, 0.8, 0.5, 0.17, -0.17, -0.5, -0.8, -0.98)]
        low = [(x, math.sqrt(1.25 ** 2 - x * x) + 0.64 - 1.25) for x in (-0.9, -0.6, -0.2, 0.2, 0.6, 0.9)]
        up[0], up[-1], low[0], low[-1] = (*up[0], 0.07), (*up[-1], 0.07), (*low[0], 0.07), (*low[-1], 0.07)
        slab(soft(up + low), -0.32, 0.3, dark("teal", 0.8), b=0.06)


@icon("glass")
def glass():
    with at(-0.22, 0.22):
        with group("lens"):
            slab(circle(0.6), -0.1, 0.02, PANE, b=0.02)
            slab(moved(rect(0.14, 0.5, 0.06), -0.16, 0.12, -45), 0, 0.06, "white", b=0.03)
            slab(moved(rect(0.13, 0.24, 0.06), 0.08, -0.04, -45), 0, 0.06, "white", b=0.03)
        with group("ring"):
            slab(ring(0.8, 0.26), -0.2, 0.2, "yellow", b=0.08)
            for i in range(8):
                a = math.radians(22.5 + 45 * i)
                stud(0.67 * math.cos(a), 0.67 * math.sin(a), 0.16, "yellow", 0.2, 22.5 + 45 * i)
        with at(0.6, -0.6, turn=45):
            with group("neck"):
                box(0.28, 0.32, 0.28, "gold", 0.05)
            with group("grip"), at(0, -0.5):
                box(0.44, 0.84, 0.42, "red", 0.12)
                studs(1, 2, 0.36, "red", 0, 0, 0.21)


@icon("scale")
def scale():
    with group("body"):
        slab(poly([(-0.86, -0.95), (0.86, -0.95), (0.72, 0.36), (-0.72, 0.36)], 0.14), -0.45, 0.4, "teal", b=0.1)
        for x, z in ((-0.6, -0.74), (0.6, -0.74), (-0.52, 0.16), (0.52, 0.16)):
            stud(x, z, 0.2, "teal", 0.4)
    with group("dial"):
        slab(circle(0.5, 0, -0.3), 0.3, 0.5, "white", b=0.06)
        for i in range(8):
            a = math.radians(45 * i)
            slab(moved(rect(0.12, 0.06, 0.02), 0.38 * math.cos(a), -0.3 + 0.38 * math.sin(a), 45 * i), 0.45, 0.53,
                 "navy", b=0.01)
        slab(moved(rect(0.1, 0.44, 0.045), 0.11, -0.19, -45), 0.45, 0.58, "red", b=0.03)
        slab(circle(0.1, 0, -0.3), 0.45, 0.62, "red", b=0.04)
    with group("tray"):
        with at(0, 0.46):
            box(0.5, 0.3, 0.5, "gold", 0.06)
        with at(0, 0.7):
            box(1.9, 0.24, 1.0, "yellow", 0.1)
            with top(0.12):
                studs(4, 2, 0.44, "yellow")


def beam(half, long, deep=0.55, r=0.13):
    """A light beam: a slice of a pie that starts at the lamp and has a round far end."""
    w = deep * math.tan(math.radians(half))
    far_end = [(long * math.sin(math.radians(a)), long * math.cos(math.radians(a)) - deep, r if abs(a) == half else 9)
               for a in np.linspace(half, -half, 7)]
    return poly([(-w, 0, 0.01), (w, 0, 0.01)] + far_end)


@icon("lamp")
def lamp():
    with at(turn=-45):
        with group("light"):
            slab(beam(37, 1.75), -0.14, 0.08, glow("purple", 0.75), b=0.0)
            slab(beam(24, 1.56), -0.1, 0.1, glow(mix("purple", "white", 0.32), 0.75), b=0.0)
            slab(beam(11, 1.36), -0.1, 0.12, glow(mix("purple", "white", 0.66), 0.75), b=0.0)
        with group("rim"):
            slab(rect(1.1, 0.26, 0.1, 0, 0.0), -0.44, 0.44, "white", b=0.09)
        with group("body"):
            slab(poly([(-0.3, -1.6), (0.3, -1.6), (0.3, -0.66, 0.3), (0.48, -0.1), (-0.48, -0.1), (-0.3, -0.66, 0.3)], 0.13),
                 -0.32, 0.32, "orange", b=0.1)
            studs(1, 2, 0.37, "orange", 0, -1.2, 0.32)
        with group("switch"):
            slab(rect(0.24, 0.24, 0.07, 0, -0.52), 0.24, 0.44, "white", b=0.05)


@icon("book")
def book():
    with group("pages"), at(0.03, 0):
        box(1.5, 1.72, 0.56, "cream", 0.05)
    with group("cover"):
        slab(rect(1.64, 1.94, 0.12), 0.24, 0.42, "blue", b=0.07)
        slab(rect(1.64, 1.94, 0.12), -0.42, -0.24, "blue", b=0.06)
        with at(-0.76, 0):
            box(0.16, 1.94, 0.82, "blue", 0.07)
        studs(3, 1, 0.5, "blue", 0, 0.7, 0.42, fill=0.52)
        studs(3, 1, 0.5, "blue", 0, -0.7, 0.42, fill=0.52)
    with group("number"):
        number("123", 0.136, 0, 0, 0.36, 0.54, "yellow")


@icon("guide", (-10, 24))
def guide():
    for s in (-1, 1):
        with at(spin=-13 * s):
            with group("cover%d" % s):
                slab(rect(1.1, 1.62, 0.1, 0.55 * s, 0), -0.14, 0.02, "purple", b=0.05)
            with group("page%d" % s):
                slab(rect(0.98, 1.46, 0.06, 0.5 * s, 0), 0, 0.2, "cream", b=0.05)
                studs(2, 1, 0.42, "cream", 0.5 * s, -0.5, 0.2)
            with group("sign%d" % s):
                if s < 0:
                    with at(-0.62, -0.17, 0.2, turn=45):
                        slab(ell(0.25, 3.1, 1.9, 0.07, 0.06), -0.02, 0.13, "green", b=0.05)
                else:
                    with at(0.5, 0.2, 0.2, turn=45):
                        slab(plus(0.27, 0.07, 0.06), -0.02, 0.13, "red", b=0.05)


@icon("stamp")
def stamp():
    with group("foot"), at(0, -0.84):
        box(1.84, 0.32, 1.16, "red", 0.09)
    with group("base"), at(0, -0.46):
        box(1.6, 0.48, 0.96, WOOD, 0.12)
        studs(3, 1, 0.46, WOOD, 0, 0, 0.48)
    with group("handle"):
        spun([(0, -0.3), (0.5, -0.3, 0.06), (0.21, 0.02, 9), (0.21, 0.28, 9), (0.52, 0.5, 9), (0.52, 0.86, 9), (0.34, 1.06, 9),
              (0, 1.06)], "gold", 0.14)


@icon("hammer")
def hammer():
    with at(turn=42):
        with group("handle"):
            with at(0, -0.95):
                box(0.27, 1.5, 0.27, WOOD, 0.09)
            with at(0, -1.62):
                box(0.42, 0.3, 0.42, "gold", 0.1)
        with group("head"):
            box(0.94, 0.8, 0.8, "brown", 0.14)
            studs(2, 1, 0.4, "brown", 0, 0, 0.4, fill=0.62)
        for s in (-1, 1):
            with group("band%d" % s), at(0.54 * s, 0):
                box(0.22, 0.96, 0.96, "gold", 0.09)
            with group("end%d" % s), at(0.76 * s, 0):
                box(0.32, 0.8, 0.8, "brown", 0.13)


def stripes(n, w, long, a, b, z, t, lean, stud_z):
    """A striped cloth roof: n strips, hanging forward from z, t, with round tips."""
    a, b = cloth(dark(a, 0.9)), cloth(dark(b, 0.92))        # it looks up into the light, so it starts a bit darker
    with at(0, z, t, lean=-lean):
        for i in range(n):
            x, c = (i - (n - 1) / 2) * w, (a, b)[i % 2]
            with group("strip%d" % (i % 2)):
                slab(poly([(x - w / 2, -long, w * 0.45), (x + w / 2, -long, w * 0.45), (x + w / 2, 0, 0.06),
                           (x - w / 2, 0, 0.06)]), 0, 0.14, c, b=0.05)
                stud(x, stud_z, w * 0.52, c, 0.14)


@icon("shop")
def shop():
    with group("step"), at(0, -0.94):
        box(2.0, 0.2, 1.5, "red", 0.06)
    with group("house"), at(0, -0.28):
        box(1.72, 1.2, 1.1, "cream", 0.06)
    with group("door"):
        slab(rect(0.54, 0.8, 0.06, -0.42, -0.46), 0.5, 0.62, "teal", b=0.04)
        slab(circle(0.055, -0.25, -0.46), 0.6, 0.68, "cream", b=0.02)
    with group("window"):
        slab(rect(0.68, 0.5, 0.06, 0.38, -0.4), 0.5, 0.62, "teal", b=0.04)
        slab(rect(0.5, 0.32, 0.03, 0.38, -0.4), 0.55, 0.64, PANE, b=0.02)
    with group("roof"), at(0, 0.44):
        box(1.84, 0.28, 1.2, "red", 0.09)
        with top(0.14):
            studs(4, 2, 0.43, "red")
    stripes(5, 0.42, 0.72, "red", "white", 0.42, 0.56, 42, -0.26)


@icon("market")
def market():
    with group("table"), at(0, -0.66):
        box(1.8, 0.62, 0.9, WOOD, 0.08)
        studs(4, 1, 0.43, WOOD, 0, 0.0, 0.45)
    with group("board"), at(0, -0.3):
        box(1.98, 0.16, 1.08, "white", 0.06)
    for i, (x, s) in enumerate(((-0.56, 0.36), (-0.06, 0.44), (0.42, 0.36))):
        with group("goods%d" % i), at(x, -0.22 + s / 2, 0.24):
            box(s, s, s, "yellow", 0.09)
    with group("posts"):
        for s in (-1, 1):
            with at(0.84 * s, 0.2, -0.3):
                box(0.15, 1.0, 0.15, "brown", 0.04)
            with at(0.84 * s, 0.14, 0.42):
                box(0.15, 0.9, 0.15, "brown", 0.04)
    stripes(5, 0.44, 1.0, "teal", "white", 1.0, -0.06, 50, -0.45)


@icon("box")
def carton():
    W, H, D = 1.44, 1.0, 1.2
    with group("inside"):
        with at(0, -0.5, -D / 2 + 0.05):
            box(W, H, 0.1, dark(CARD, 0.55), 0.02)
        for s in (-1, 1):
            with at(s * (W / 2 - 0.05), -0.5):
                box(0.1, H, D, dark(CARD, 0.62), 0.02)
        with at(0, -0.6):
            box(W, 0.1, D, dark(CARD, 0.45), 0.02)
    with group("walls"):
        with at(0, -0.5, D / 2):
            box(W + 0.06, H, 0.12, CARD, 0.05)
            studs(3, 1, 0.46, CARD, 0, -0.16, 0.06)
        with at(W / 2, -0.5):
            box(0.12, H, D + 0.06, CARD, 0.05)
    with group("flaps"):
        light = mix(CARD, "cream", 0.22)
        with at(0, 0, -D / 2 + 0.02, lean=-24):
            slab(rect(W, 0.56, 0.07, 0, 0.28), -0.05, 0.05, light, b=0.04)
        for s in (-1, 1):
            with at(s * W / 2, 0, 0, turn=-56 * s), at(0, 0.27):
                box(0.1, 0.56, D - 0.06, light, 0.04)
        with at(0, 0.0, D / 2 + 0.02, lean=112):
            slab(rect(W, 0.4, 0.07, 0, 0.2), -0.05, 0.05, light, b=0.04)


@icon("trophy")
def trophy():
    with group("base"), at(0, -0.86):
        box(1.08, 0.38, 0.9, "brown", 0.09)
        studs(2, 1, 0.42, "brown", 0, 0, 0.45)
    with group("ears"):
        for s in (-1, 1):
            path = track(line((0.6, 0.66), (0.72, 0.66)), bow(0.74, 0.32, 0.34, 90, -68), line((0.86, 0.0), (0.36, -0.2)))
            slab(thick(path * (s, 1), 0.2, 0.09), -0.1, 0.1, "gold", b=0.08)
    with group("cup"):
        spun([(0, -0.7), (0.4, -0.7, 0.05), (0.38, -0.56, 0.08), (0.16, -0.48, 9), (0.15, -0.32, 9), (0.46, -0.12, 9),
              (0.65, 0.3, 9), (0.7, 0.86, 0.02), (0, 0.86)], "yellow")
        for w in (-36, 0, 36):
            round_stud(w, 0.36, 0.655, 0.26, "yellow", -7)
    with group("rim"):
        spun([(0.5, 0.82), (0.8, 0.82), (0.8, 1.02), (0.64, 1.02), (0.62, 0.9), (0, 0.9)], "yellow", 0.06)


@icon("lock")
def lock():
    with group("shackle"):
        path = track(line((-0.44, -0.1), (-0.44, 0.42)), bow(0, 0.42, 0.44, 180, 0), line((0.44, 0.42), (0.44, -0.1)))
        slab(thick(path, 0.27, 0.11), -0.14, 0.14, STEEL, b=0.1)
    with group("body"), at(0, -0.44):
        box(1.64, 1.14, 0.76, "yellow", 0.15)
        for x in (-0.56, 0.56):
            for z in (-0.32, 0.32):
                stud(x, z, 0.24, "yellow", 0.38)
    with group("key"):
        slab(circle(0.18, 0, -0.33), 0.3, 0.42, "navy", b=0.03)
        slab(poly([(-0.17, -0.74), (0.17, -0.74), (0.09, -0.36), (-0.09, -0.36)], 0.04), 0.3, 0.42, "navy", b=0.03)


@icon("check", "front")
def check():
    w = 0.58
    with at(turn=45):
        plate(ell(w, 3, 2), "green")
        for i, j in ((0, 0), (1, 0), (2, 0), (0, 1)):
            stud((i + 0.5) * w, (j + 0.5) * w, 0.3, "green", 0.12)


@icon("cross", "front")
def cross():
    w, long, cell = 0.56, 0.97, 0.66
    a = w / 2
    shape = []
    for x, z in ((1, 0), (0, 1), (-1, 0), (0, -1)):          # one arm after the other
        shape += [(x * long + z * a, z * long - x * a), (x * long - z * a, z * long + x * a),
                  ((x - z) * a, (z + x) * a, 0.16)]
    with at(turn=45):
        plate(poly(shape, 0.13), "red")
        for i, j in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            stud(i * cell, j * cell, 0.3, "red", 0.12)


@icon("question", "front")
def question():
    # an open ring that swings back into a short straight stem
    r, r2, z = 0.5, 0.46, 0.52
    a = math.degrees(math.acos(r2 / (r + r2)))
    z2 = z - (r + r2) * math.sin(math.radians(a))
    path = track(bow(0, z, r, 184, -a), bow(r2, z2, r2, 180 - a, 180), line((0, z2), (0, z2 - 0.14)))
    plate(thick(path, 0.46, 0.14), "purple", dark("purple", 0.84), 0.09)
    along(path, 5, 0.25, "purple", 0.12, 0.46, 0.46)
    plate(rect(0.48, 0.46, 0.15, 0, z2 - 0.68), "purple", dark("purple", 0.84), 0.09)
    stud(0, z2 - 0.68, 0.25, "purple", 0.12)


@icon("crown")
def crown():
    with group("crown"):
        slab(poly([(-0.86, -0.7), (0.86, -0.7), (1.0, 0.4, 0.09), (0.5, -0.02, 0.07), (0, 0.72, 0.09), (-0.5, -0.02, 0.07),
                   (-1.0, 0.4, 0.09)], 0.09), -0.3, 0.26, "yellow", b=0.08)
        for x, z in ((0, 0.22), (-0.68, -0.08), (0.68, -0.08)):
            stud(x, z, 0.23, "yellow", 0.26)
    with group("balls"):
        for x, z in ((-1.0, 0.5), (0, 0.84), (1.0, 0.5)):
            ball(0.17, "yellow", x=x, z=z)
    with group("band"):
        slab(rect(1.9, 0.46, 0.12, 0, -0.62), -0.36, 0.36, "gold", b=0.08)
    with group("gems"):
        slab(moved(rect(0.27, 0.27, 0.07), 0, -0.62, 45), 0.3, 0.46, "red", b=0.06)
        for s in (-1, 1):
            slab(rect(0.25, 0.25, 0.07, 0.58 * s, -0.62), 0.3, 0.45, "blue", b=0.06)


@icon("cup")
def cup():
    juice = glow((255, 212, 72), 0.55)
    with group("straw"):
        a, b = np.array((0.12, -0.3, 0.0)), np.array((0.52, 1.18, -0.12))
        for i in range(6):
            rod(0.11, a + (b - a) * i / 6, a + (b - a) * (i + 1) / 6, ("white", "red")[i % 2], 0.01 if i < 5 else 0.04)
    with group("glass"):
        spun([(0, -1.0), (0.54, -1.0), (0.56, -0.8), (0, -0.8)], PANE, 0.06)
        spun([(0.6, 0.2), (0.74, 0.2), (0.78, 0.52), (0.68, 0.52), (0.62, 0.24)], PANE, 0.04)
    with group("drink"):
        spun([(0, -0.82), (0.55, -0.82), (0.73, 0.24), (0, 0.24)], juice, 0.04)
        for w in (-22, 22):
            for z in (-0.12, -0.5):
                round_stud(w, z, 0.55 + 0.18 * (z + 0.82) / 1.06, 0.26, juice, -9)
    with group("lemon"), at(-0.62, 0.5, 0.3, spin=8):
        slab(circle(0.4), -0.08, 0.06, "yellow", b=0.04)
        slab(circle(0.31), 0, 0.09, "cream", b=0.02)
        for i in range(5):
            slab(moved(poly([(-0.03, 0.05), (0.03, 0.05), (0.13, 0.25), (-0.13, 0.25)], 0.02), 0, 0, 72 * i), 0, 0.12,
                 "yellow", b=0.015)


def puff(x, z, t, r, turn, color, shell):
    """One popped corn: round lobes of different sizes. shell = direction of its bit of golden shell, None = without."""
    ball(r * 0.68, color, x=x, z=z, t=t + r * 0.12, step=9)
    for i, (k, d, up) in enumerate(((0.62, 0.62, 0.1), (0.46, 0.74, 0.0), (0.58, 0.6, 0.25), (0.44, 0.78, -0.1), (0.54, 0.66, 0.05))):
        a = math.radians(turn + 72 * i)
        ball(r * k, color, x=x + r * d * math.cos(a), z=z + r * d * math.sin(a), t=t + r * up, step=9)
    if shell is not None:
        a = math.radians(shell)
        ball(r * 0.25, "gold", x=x + r * 0.42 * math.cos(a), z=z + r * 0.42 * math.sin(a), t=t + r * 0.66, step=12)


@icon("popcorn")
def popcorn():
    for i in range(-3, 4):
        with group("strip%d" % (i % 2)):
            c = ("red", "white")[i % 2]
            spun([(0, -1.0), (0.56, -1.0), (0.8, 0.22), (0.7, 0.22), (0.66, 0.1), (0, 0.1)], c, 0.04, 36 * i - 18, 36 * i + 18)
            if abs(i) < 2:
                for z in (-0.12, -0.56):
                    round_stud(36 * i, z, 0.56 + 0.24 * (z + 1) / 1.22, 0.24, c, -11)
    butter = mix("yellow", "cream", 0.72)
    for i, (x, z, t, r, turn, shell) in enumerate(((-0.6, 0.38, 0.3, 0.31, 20, 35), (0.0, 0.38, 0.5, 0.34, 55, None),
                                                   (0.6, 0.38, 0.3, 0.31, 118, 130), (-0.36, 0.76, 0.05, 0.33, 40, None),
                                                   (0.34, 0.76, 0.05, 0.33, 10, 75), (-0.02, 1.08, -0.1, 0.31, 70, 150),
                                                   (-0.74, 0.62, -0.3, 0.26, 0, None), (0.74, 0.62, -0.3, 0.26, 30, None))):
        with group("puff%d" % i):
            puff(x, z, t, r, turn, ("cream", butter)[i % 2], shell)


@icon("icecream")
def icecream():
    cone = mix("gold", "brown", 0.25)
    with at(turn=-15):
        with group("cone"):
            spun([(0, -1.16), (0.12, -1.16), (0.62, 0.0), (0, 0.0)], cone, 0.07)
            for row, (z, ways) in enumerate(((-0.27, (-36, 0, 36)), (-0.62, (-24, 24)), (-0.91, (0,)))):
                for w in ways:
                    round_stud(w, z, 0.12 + 0.5 * (z + 1.16) / 1.16, 0.23 - 0.02 * row, cone, -23)
        with group("scoop"):
            ball(0.72, "pink", z=0.42)
            for i in range(11):
                a = math.radians(360 / 11 * i + 8)
                ball(0.21, "pink", x=0.57 * math.sin(a), z=0.02, t=0.57 * math.cos(a), step=9)
            for w, up in ((-24, 12), (24, 12), (0, 42), (68, 26), (-50, 40)):
                e = math.radians(up)
                round_stud(w, 0.42 + 0.71 * math.sin(e), 0.72 * math.cos(e), 0.25, "pink", up)
        with group("cherry"):
            ball(0.2, "red", x=0.0, z=1.2)


@icon("gear")
def gear():
    pts = []
    for i in range(8):
        for r, a in ((0.76, -15), (1.02, -10), (1.02, 10), (0.76, 15)):
            q = math.radians(45 * i + a + 22.5)
            pts.append((r * math.cos(q), r * math.sin(q), 0.08))
    with group("gear"):
        slab([poly(pts), hole(circle(0.3))], -0.26, 0.2, "gray", b=0.07)
        for i in range(8):
            q = math.radians(45 * i + 22.5)
            stud(0.8 * math.cos(q), 0.8 * math.sin(q), 0.2, "gray", 0.2, 45 * i + 22.5)
    with group("hub"):
        slab([circle(0.56), hole(circle(0.28))], 0.1, 0.34, "blue", b=0.07)


@icon("clock")
def clock():
    with group("feet"):
        for s in (-1, 1):
            rod(0.13, (0.4 * s, -0.5, 0), (0.68 * s, -0.98, 0), "gold", 0.05)
    with group("bells"):
        for s in (-1, 1):
            with at(0.56 * s, 0.78, 0, turn=-38 * s):
                spun([(0, -0.1), (0.34, -0.1), (0.3, 0.12), (0.16, 0.26), (0, 0.28)], "yellow", 0.12)
        with at(0, 0.86):
            box(0.16, 0.34, 0.16, "gold", 0.05)
    with group("case"):
        slab(circle(0.86), -0.3, 0.24, "blue", b=0.12)
        slab(ring(0.86, 0.2), 0, 0.34, "blue", b=0.08)
    with group("face"):
        slab(circle(0.68), 0, 0.26, "white", b=0.02)
        for i in range(4):
            a = math.radians(90 * i)
            stud(0.51 * math.cos(a), 0.51 * math.sin(a), 0.17, "blue", 0.26)
    with group("hands"):
        slab(thick(line((0, -0.03), (0, 0.37)), 0.14), 0.24, 0.36, "navy", b=0.04)
        slab(thick(line((-0.03, 0), (0.29, 0.0)), 0.14), 0.24, 0.36, "navy", b=0.04)
        slab(circle(0.11), 0.24, 0.42, "red", b=0.04)


@icon("bell", (-20, 12))
def bell():
    with at(turn=12):
        with group("clapper"):
            ball(0.27, glow("orange", 0.35), z=-0.84)
        with group("loop"):
            slab(ring(0.31, 0.15, 0, 1.0), -0.1, 0.1, "gold", b=0.06)
        with group("bell"):
            spun([(0, -0.4), (0.76, -0.4, 0.05), (0.62, 0.0, 9), (0.57, 0.5, 9), (0.4, 0.88, 9), (0, 0.88)], "yellow")
            for w in (-30, 30):
                round_stud(w, 0.02, 0.625, 0.26, "yellow", 8)
            round_stud(0, 0.42, 0.56, 0.26, "yellow", 12)
        with group("lip"):
            spun([(0, -0.68), (0.92, -0.68), (0.92, -0.42), (0.72, -0.32), (0, -0.32)], "gold", 0.08)


@icon("tag")
def tag():
    with at(turn=-38):
        with group("tag"):
            slab([poly([(-0.62, -0.62), (0.98, -0.62), (0.98, 0.62), (-0.62, 0.62), (-1.14, 0.2), (-1.14, -0.2)], 0.12),
                  hole(circle(0.15, -0.72, 0))], -0.14, 0.14, "cream", b=0.07)
            studs(3, 2, 0.44, "cream", 0.28, 0, 0.14)
        with group("eyelet"):
            slab(ring(0.29, 0.13, -0.72, 0), 0.08, 0.22, "gold", b=0.04)
        with group("string"):
            path = track(bez((-0.74, 0.03), (-1.05, 0.5), (-1.7, 0.62), (-1.66, 0.12)),
                         bez((-1.66, 0.12), (-1.62, -0.38), (-1.1, -0.3), (-0.74, -0.03)))
            slab(thick(path, 0.13, 0.05), 0.2, 0.32, "red", b=0.04)


@icon("bag")
def bag():
    for name, t in (("back", -0.34), ("front", 0.34)):
        with group(name):
            path = track(line((-0.37, 0.14), (-0.37, 0.56)), bow(0, 0.56, 0.37, 180, 0), line((0.37, 0.56), (0.37, 0.14)))
            slab(thick(path, 0.2, 0.06), t - 0.09, t + 0.13, "white", b=0.05)
    with group("bag"):
        slab(poly([(-0.86, -1.0), (0.86, -1.0), (0.72, 0.4), (-0.72, 0.4)], 0.09), -0.42, 0.42, "orange", b=0.08)
        studs(3, 2, 0.48, "orange", 0, -0.46, 0.42)
    with group("mouth"), top(0.4):
        slab(rect(1.2, 0.56, 0.05), -0.02, 0.01, dark("orange", 0.5), b=0.0)


def arrow_plate():
    plate(poly([(-1.0, -0.33), (0.0, -0.33, 0.16), (0.0, -0.86), (0.98, 0), (0.0, 0.86), (0.0, 0.33, 0.16), (-1.0, 0.33)],
               0.12), "green")
    for x, z in ((-0.72, 0), (-0.28, 0), (0.16, 0), (0.58, 0), (0.16, 0.44), (0.16, -0.44)):
        stud(x, z, 0.26, "green", 0.12)


@icon("arrow", "front")
def arrow():
    arrow_plate()


@icon("up", "front")
def up():
    with at(turn=90):
        arrow_plate()


@icon("sound")
def sound():
    with group("cone"):
        slab(poly([(-0.62, -0.34), (0.06, -0.86), (0.06, 0.86), (-0.62, 0.34)], 0.09), -0.3, 0.3, "blue", b=0.09)
        studs(1, 2, 0.5, "blue", -0.17, 0, 0.3, fill=0.54)
    with group("back"):
        slab(rect(0.52, 0.8, 0.1, -0.76, 0), -0.34, 0.34, "blue", b=0.09)
        stud(-0.76, 0, 0.27, "blue", 0.34)
    for i, r in enumerate((0.42, 0.8)):
        with group("wave%d" % i):
            slab(thick(bow(0.06, 0, r, -48, 48), 0.2), -0.1, 0.1, "white", b=0.07)


@icon("note")
def note():
    with group("note"):
        for x, z in ((-0.62, -0.72), (0.56, -0.42)):
            slab(oval(0.4, 0.3, x, z, 18), -0.22, 0.22, "pink", b=0.12)
            stud(x, z, 0.24, "pink", 0.22, 14)
        for x, a, b in ((-0.34, -0.66, 0.6), (0.84, -0.36, 0.9)):
            slab(rect(0.2, b - a, 0.07, x, (a + b) / 2), -0.12, 0.12, "pink", b=0.06)
        with at(0.25, 0.72, turn=14):
            slab(rect(1.42, 0.46, 0.1), -0.2, 0.2, "pink", b=0.08)
            studs(3, 1, 0.42, "pink", 0, 0, 0.2)


@icon("hand")
def hand():
    with group("cuff"), at(0.16, -0.88):
        box(1.36, 0.44, 0.78, "blue", 0.1)
        studs(3, 1, 0.42, "blue", 0, 0, 0.39)
    with group("palm"):
        slab(poly([(-0.44, -0.72), (0.84, -0.72), (0.96, 0.1), (-0.54, 0.1)], 0.2), -0.26, 0.26, "white", b=0.12)
        studs(2, 1, 0.46, "white", 0.24, -0.42, 0.26)
    with group("thumb"), at(-0.66, -0.18, 0.02, turn=38):
        box(0.42, 0.9, 0.44, "white", 0.2)
    with group("index"), at(-0.28, 0.4):
        box(0.5, 1.4, 0.5, "white", 0.22)
    for i, (x, h) in enumerate(((0.17, 0.32), (0.52, 0.25), (0.86, 0.12))):
        with group("finger%d" % i), at(x, h - 0.26, 0.1):
            box(0.37, 0.66, 0.52, "white", 0.17)


def face_block(color):
    with group("face"):
        slab(circle(1), -0.3, 0.26, color, b=0.2)
        for s in (-1, 1):
            stud(0.27 * s, 0.68, 0.24, color, 0.25)


@icon("angry")
def angry():
    face_block("red")
    for s in (-1, 1):
        with group("eye%d" % s):
            slab(rect(0.28, 0.4, 0.11, 0.36 * s, -0.02), 0.2, 0.36, "navy", b=0.05)
            slab(rect(0.11, 0.11, 0.03, 0.36 * s - 0.04, 0.04), 0.3, 0.39, "white", b=0.02)
        with group("brow%d" % s):
            slab(moved(rect(0.62, 0.21, 0.08), 0.39 * s, 0.33, 22 * s), 0.2, 0.44, "navy", b=0.06)
    with group("mouth"):
        slab(thick(bow(0, -0.92, 0.42, 145, 35), 0.18), 0.2, 0.36, "navy", b=0.05)


@icon("happy")
def happy():
    face_block("yellow")
    for s in (-1, 1):
        with group("eye%d" % s):
            slab(rect(0.27, 0.46, 0.11, 0.36 * s, 0.18), 0.2, 0.36, "navy", b=0.05)
            slab(rect(0.12, 0.13, 0.03, 0.36 * s - 0.04, 0.28), 0.3, 0.39, "white", b=0.02)
        with group("cheek%d" % s):
            stud(0.65 * s, -0.16, 0.24, "pink", 0.25)
    with group("mouth"):
        low = [(0.46 * math.cos(math.radians(a)), -0.2 + 0.46 * math.sin(math.radians(a))) for a in range(195, 350, 22)]
        slab(poly([(0.48, -0.18, 0.08), (-0.48, -0.18, 0.08)] + [(x, z, 9) for x, z in low]), 0.2, 0.34, "navy", b=0.04)
        slab(oval(0.25, 0.13, 0, -0.5), 0.3, 0.37, "red", b=0.03)


@icon("spark", "front")
def spark():
    with group("big"), at(-0.16, -0.06):
        slab(star_shape(1.0, 0.36, 0.09, 0.24, 4), -0.3, 0, "gold", b=0.08)
        slab(star_shape(0.76, 0.36, 0.07, 0.18, 4), -0.1, 0.12, "yellow", b=0.06)
        for x, z in ((0, 0), (0, 0.33), (0, -0.33), (0.33, 0), (-0.33, 0)):
            stud(x, z, 0.19 if x or z else 0.24, "yellow", 0.12)
    for x, z, r in ((0.7, 0.66, 0.44), (0.66, -0.72, 0.36)):
        with group("small%d" % (z > 0)), at(x, z):
            slab(star_shape(r, 0.42, 0.06, 0.08, 4), -0.2, 0.06, "yellow", b=0.05)


@icon("trash")
def trash():
    lid = mix("gray", "white", 0.3)
    with group("can"):
        spun([(0, -1.0), (0.6, -1.0), (0.74, 0.34), (0, 0.34)], "gray", 0.08)
        for w in (-36, 0, 36):
            for z in (-0.14, -0.6):
                round_stud(w, z, 0.6 + 0.14 * (z + 1) / 1.34, 0.25, "gray", -6)
    with group("lid"):
        spun([(0, 0.32), (0.9, 0.32), (0.9, 0.54), (0.5, 0.68), (0, 0.7)], lid, 0.08)
    with group("grip"):
        path = track(line((-0.27, 0.6), (-0.27, 0.78)), bow(-0.12, 0.78, 0.15, 180, 90, 12), bow(0.12, 0.78, 0.15, 90, 0, 12),
                     line((0.27, 0.78), (0.27, 0.6)))
        slab(thick(path, 0.16, 0.06), -0.09, 0.09, lid, b=0.05)


@icon("gift")
def gift():
    with group("box"), at(0, -0.52):
        box(1.6, 0.96, 1.2, "pink", 0.09)
        for s in (-1, 1):
            studs(1, 2, 0.4, "pink", 0.47 * s, -0.02, 0.6)
    with group("band"):
        with at(0, -0.52):
            box(0.34, 0.98, 1.3, "yellow", 0.05)
        with at(0, 0.08):
            box(0.36, 0.42, 1.52, "yellow", 0.06)
    with group("lid"), at(0, 0.08):
        box(1.82, 0.34, 1.42, "pink", 0.09)
        with top(0.17):
            for s in (-1, 1):
                stud(0.55 * s, -0.36, 0.28, "pink")
    for s in (-1, 1):
        with group("loop%d" % s):
            path = bez((0.04 * s, 0.32), (0.5 * s, 1.07), (1.15 * s, 0.77), (0.06 * s, 0.32), 40)
            slab(thick(path, 0.2, 0.09), -0.14, 0.14, "yellow", b=0.07)
    with group("knot"), at(0, 0.4, 0.08):
        box(0.36, 0.36, 0.44, "yellow", 0.1)


@icon("pin")
def pin():
    with group("pin"):
        slab(moved(drop(0.76, 1.45, 0.14), 0, 0.3, 180), -0.24, 0.2, "red", b=0.12)
        for a in (45, 135, 225, 315):
            q = math.radians(a)
            stud(0.52 * math.cos(q), 0.3 + 0.52 * math.sin(q), 0.2, "red", 0.2)
    with group("dot"):
        slab(circle(0.33, 0, 0.3), 0.1, 0.3, "white", b=0.06)


@icon("bolt")
def bolt():
    shape = poly([(-0.2, -1.05, 0.1), (0.66, 0.24, 0.1), (0.16, 0.24, 0.1), (0.46, 1.0, 0.11), (-0.3, 1.0, 0.11),
                  (-0.64, -0.16, 0.1), (-0.1, -0.16, 0.1)])
    slab(shape, -0.24, 0.2, "yellow", b=0.09)
    for x, z in ((0.04, 0.72), (-0.13, 0.28), (0.2, -0.08)):
        stud(x, z, 0.25, "yellow", 0.2)


@icon("snail")
def snail():
    with group("body"):
        slab(soft([(-1.1, -0.95), (0.3, -0.95), (0.98, -0.95), (1.08, -0.4), (1.08, 0.16), (0.72, 0.3), (0.5, 0.0),
                   (0.44, -0.5), (-0.4, -0.62)]), -0.24, 0.24, "teal", b=0.07)
    with group("eyes"):
        for x, x2, t in ((0.68, 0.6, 0.1), (0.94, 1.04, -0.1)):
            rod(0.08, (x, 0.1, t), (x2, 0.62, t), "teal", 0.02)
            ball(0.18, "white", x=x2, z=0.68, t=t)
            ball(0.105, "navy", x=x2 + 0.05, z=0.71, t=t + 0.105)
    with group("smile"):
        slab(thick(bow(0.84, -0.06, 0.17, 215, 330), 0.07), 0.2, 0.27, "navy", b=0.02)
    with group("shell"):
        slab(circle(0.82, -0.28, -0.08), -0.36, 0.34, "orange", b=0.16)
    with group("swirl"):
        a = np.radians(np.linspace(-60, 400, 80))
        r = np.linspace(0.6, 0.12, 80)
        path = np.c_[-0.28 + r * np.cos(a), -0.08 + r * np.sin(a)]
        slab(thick(path[::-1], 0.17, 0.06), 0.28, 0.42, dark("orange", 0.72), b=0.04)


@icon("sweat", "front")
def sweat():
    water = mix(mix("blue", "teal", 0.35), "white", 0.36)
    for x, z, s in ((-0.32, -0.12, 1.0), (0.77, 0.5, 0.58)):
        with group("drop%d" % (x > 0)), at(x, z, s=s):
            plate(drop(0.62, 1.3, 0.12), water, dark(water, 0.78), 0.12)
            for u, v in ((0.0, 0.34), (0.22, -0.06), (0.0, -0.4)) if s == 1 else ((0.04, -0.04),):
                stud(u, v, 0.25 if s == 1 else 0.38, water, 0.12)
            if s == 1:
                slab(thick(bow(0, 0, 0.42, 212, 158), 0.12), 0.1, 0.16, "white", b=0.03)


def leaf(long, wide, x, z, turn):
    """A green leaf with a line in the middle. Its foot is at x, z."""
    with at(x, z, turn=turn):
        slab(moved(almond(long, wide, 0.05), long / 2, 0), -0.08, 0.1, "green", b=0.05)
        slab(rect(long * 0.62, 0.05, 0.02, long * 0.46, 0), 0.08, 0.12, dark("green", 0.7), b=0.01)


@icon("rose", (-12, 12))
def rose():
    low = dark("red", 0.8)
    with at(0.06, 0.2, turn=-10):
        with group("stem"):
            slab(thick(bez((0, -0.3), (0.0, -0.6), (0.1, -0.9), (0.02, -1.25)), 0.17, 0.06), -0.09, 0.09, "green", b=0.06)
        with group("leaf1"):
            leaf(0.82, 0.42, 0.04, -0.98, 28)
        with group("leaf2"):
            leaf(0.7, 0.38, 0.02, -0.82, 156)
        with group("back"):
            for x in (-0.44, 0.44):
                slab(circle(0.46, x, 0.42), -0.34, -0.06, low, b=0.1)
        with group("heart"):
            slab(circle(0.52, 0, 0.5), -0.3, 0.12, "red", b=0.12)
        with group("swirl"):
            a = np.radians(np.linspace(-150, 330, 70))
            r = np.linspace(0.33, 0.06, 70)
            slab(thick(np.c_[r * np.cos(a), 0.54 + r * np.sin(a)][::-1], 0.1, 0.04), 0.08, 0.17, dark("red", 0.62), b=0.03)
        for s in (-1, 1):
            with group("petal%d" % s):
                slab(oval(0.56, 0.44, 0.35 * s, 0.02, 38 * s), -0.2, 0.22 + 0.04 * s, "red", b=0.13)
                stud(0.42 * s, 0.1, 0.24, "red", 0.22 + 0.04 * s, 38 * s)
        with group("cup"):
            slab(poly([(-0.42, -0.3), (-0.12, -0.48), (0.12, -0.48), (0.42, -0.3), (0.14, -0.3, 0.05), (0, -0.14), (-0.14, -0.3, 0.05)], 0.06), 0.1, 0.32, "green", b=0.05)


@icon("confetti")
def confetti():
    with at(-0.34, -0.36, turn=-42):
        for i in range(-2, 3):
            with group("strip%d" % (i % 2)):
                c = ("purple", "yellow")[i % 2]
                spun([(0, -0.95), (0.07, -0.95), (0.5, 0.5), (0.4, 0.5), (0, 0.42)], c, 0.03, 40 * i - 20, 40 * i + 20)
                if abs(i) < 2:
                    round_stud(40 * i, 0.18, 0.4, 0.22, c, -16)
        with group("rim"):
            spun([(0.36, 0.42), (0.56, 0.42), (0.56, 0.58), (0.4, 0.58)], "white", 0.05)
        with group("hole"):
            spun([(0, 0.46), (0.4, 0.46)], dark("purple", 0.45), 0.01)
    for i, (x, z, s, turn, c) in enumerate(((0.3, 0.86, 0.3, 18, "red"), (0.92, 0.36, 0.3, -24, "blue"), (0.66, 0.66, 0.26, 40, "yellow"), (-0.22, 0.8, 0.24, -14, "green"),
                                          (0.92, -0.18, 0.24, 30, "pink"), (0.94, 0.94, 0.26, 8, "teal"))):
        with group("bit%d" % i):
            slab(moved(rect(s, s, 0.05), x, z, turn), 0.1, 0.26, c, b=0.04)
            stud(x, z, s * 0.6, c, 0.26, turn)
    with group("ribbon"):
        path = track(bez((0.14, 0.28), (0.1, 0.62), (0.52, 0.34), (0.46, 0.66)), bez((0.46, 0.66), (0.4, 0.98), (0.78, 0.8), (0.72, 1.12)))
        slab(thick(path, 0.11, 0.05), 0.0, 0.12, "orange", b=0.04)


@icon("tomato", (-16, 24))
def tomato():
    with group("tomato"):
        spun([(0, -0.72), (0.68, -0.72, 0.42), (1.06, -0.04, 0.66), (0.86, 0.62, 0.44), (0.26, 0.6, 0.2), (0, 0.42)], "red", 0.3)
        for w, z, r, up in ((-34, 0.1, 0.975, 4), (14, 0.1, 0.975, 4), (-10, -0.36, 0.87, -28), (38, -0.36, 0.87, -28)):
            round_stud(w, z, r, 0.28, "red", up)
    with group("leaves"), top(0.62):
        slab(star_shape(0.78, 0.3, 0.05, 0.1, 5, 270), -0.06, 0.08, "green", b=0.05)
    with group("stem"):
        rod(0.12, (0, 0.6, 0), (0.12, 1.02, 0), dark("green", 0.82), 0.04, 0.1)


@icon("mic")
def mic():
    metal, r = mix("gray", "white", 0.3), 0.56
    with at(0.06, -0.06, turn=-38):
        with group("handle"):
            spun([(0, -1.3), (0.2, -1.3), (0.36, 0.06), (0, 0.06)], "blue", 0.07)
            round_stud(2, -0.78, 0.262, 0.2, "blue", -7)
            round_stud(2, -0.42, 0.303, 0.2, "blue", -7)
        with group("ring"):
            spun([(0, 0.0), (0.47, 0.0), (0.47, 0.24), (0, 0.24)], "yellow", 0.07)
        with group("head"):
            ball(r, metal, z=0.68)
            for up, ways in ((-6, (-62, -20, 22, 64)), (30, (-58, -10, 38)), (62, (-40, 40))):
                e = math.radians(up)
                for w in ways:
                    round_stud(w, 0.68 + r * math.sin(e), r * math.cos(e), 0.22, metal, up)


@icon("speech")
def speech():
    with group("bubble"):
        slab(poly([(-1.05, -0.42), (-0.62, -0.42, 0.05), (-0.78, -0.98, 0.07), (0.02, -0.42, 0.05), (1.05, -0.42), (1.05, 0.88), (-1.05, 0.88)], 0.3), -0.2, 0.18, "cream", b=0.06)
    for i, c in enumerate(("red", "yellow", "blue")):
        with group("dot%d" % i):
            stud(-0.56 + 0.56 * i, 0.23, 0.4, c, 0.17)


@icon("goldcard", (-24, 16))
def goldcard():
    with at(turn=10):
        with group("card"):
            slab(rect(2.1, 1.4, 0.18), -0.16, 0.0, "gold", b=0.06)
            slab(rect(1.86, 1.16, 0.12), -0.06, 0.1, "yellow", b=0.05)
            for x in (-0.68, 0.68):
                for z in (-0.35, 0.35):
                    stud(x, z, 0.24, "yellow", 0.1)
        with group("crown"):
            slab(poly([(-0.42, -0.34), (0.42, -0.34), (0.52, 0.28), (0.21, 0.02, 0.03), (0, 0.42), (-0.21, 0.02, 0.03), (-0.52, 0.28)], 0.05), 0.08, 0.26, "purple", b=0.05)
            for x, z in ((-0.52, 0.34), (0, 0.48), (0.52, 0.34)):
                slab(circle(0.09, x, z), 0.08, 0.28, "purple", b=0.04)


# ------------------------------------------------------------------ run
def draw(studio, name):
    fn, view = ICONS[name]
    PARTS.clear()
    fn()
    yaw, pitch = VIEWS[view] if isinstance(view, str) else view
    root = Matrix.Rotation(math.radians(pitch), 3, "X") @ Matrix.Rotation(math.radians(yaw), 3, "Z")
    studio.light(root)
    low, high = studio.build(root)
    wide = max(high[0] - low[0], high[2] - low[2])
    studio.cam.data.ortho_scale = wide * SIZE / (SIZE - 2 * (EDGE + OUTLINE))
    studio.cam.location = ((low[0] + high[0]) / 2, -50, (low[2] + high[2]) / 2)
    look = studio.shoot("look", 32, False)
    for o in studio.objects:
        o.data.materials[0] = studio.idmat
    flat = studio.shoot("parts", 1, True)
    studio.clear()
    save_png(os.path.join(FOLDER, name + ".png"), ink(look, flat))


def main(names):
    studio = Studio()
    try:
        for name in names:
            t = time.time()
            draw(studio, name)
            print("ICONS %s drawn in %.1f s" % (name, time.time() - t), flush=True)
    finally:
        studio.close()
    sheet(os.path.join(FOLDER, "Sheet.png"), ORDER)


if __name__ == "__main__":
    want = globals().get("WANTED") or (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    if want == ["all"]:
        want = [n for n in ORDER if n in ICONS]
    unknown = [n for n in want if n not in ICONS and n != "sheet"]
    if unknown:
        print("ICONS unknown:", *unknown)
    main([n for n in want if n in ICONS])
