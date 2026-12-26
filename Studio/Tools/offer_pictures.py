# REAL OR FAKE - the pictures of the 5 passes, 4 products and 5 badges (512 x 512). Roblox shows them as a circle, so everything important lies inside it.
#   python -I -B offer_pictures.py <folder with the big icons> <Art/Interface/Stud.png> <folder for the results> [name name ...]
#   for example the results into Art/Roblox Page/Offers. The names are the ids in Config.OFFERS (kit, throws5, ...), nothing = all nine. About 20 seconds
#   The badges need their names: b_open b_caught b_fooled b_card b_shop (Config.BADGES), into Art/Roblox Page/Badges
# The big icons are our own: Art/Icons/make_icons.py with ICON_BIG=2 and ICON_FOLDER draws shop star rose confetti tomato box mic speech happy bolt spark goldcard stamp eye hammer glass cross crown.
# The studs and the light are ours too, nothing is copied. Needs numpy (the Python of Blender has it), ffmpeg, and page_words.ps1 beside it for "x5" and "x25".
import math, os, subprocess, sys
import numpy as np

S = 1024                                    # drawn twice as big, then made smaller
INK = np.array([30, 28, 48]) / 255
C = {k: np.array(v) / 255 for k, v in dict(
    gold=(255, 190, 40), yellow=(255, 214, 92), white=(255, 252, 246), red=(242, 60, 70), green=(66, 208, 92), blue=(58, 132, 255),
    teal=(32, 196, 188), purple=(146, 90, 242), royal=(112, 66, 204), pink=(255, 112, 182), orange=(255, 138, 44), navy=(40, 44, 92)).items()}


def load(path):
    n = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=width,height", "-of", "csv=p=0", path], capture_output=True, text=True).stdout.split(",")
    w, h = int(n[0]), int(n[1])
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo", "-pix_fmt", "rgba", "-"], capture_output=True).stdout
    a = np.frombuffer(raw, np.uint8).reshape(h, w, 4).astype(np.float32) / 255
    a = a.copy()
    a[..., :3] *= a[..., 3:]                # colour times alpha, so that edges stay clean
    return a


def save(path, img):
    h, w = img.shape[:2]
    small = img.reshape(h // 2, 2, w // 2, 2, 3).mean(axis=(1, 3))
    raw = np.clip(np.round(small * 255), 0, 255).astype(np.uint8).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (w // 2, h // 2), "-i", "-", path], input=raw, check=True)


yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
xx, yy = (xx + 0.5) / S, (yy + 0.5) / S     # 0 .. 1
dist = np.hypot(xx - 0.5, yy - 0.5)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(a, r):
    r = int(r)
    for _ in range(3):
        for ax in (0, 1):
            p = np.concatenate([np.zeros_like(np.take(a, [0], ax)), np.cumsum(a, ax)], ax)
            n = a.shape[ax]
            hi, lo = np.clip(np.arange(n) + r + 1, 0, n), np.clip(np.arange(n) - r, 0, n)
            a = (np.take(p, hi, ax) - np.take(p, lo, ax)) / (2 * r + 1)
    return a


def over(img, color, a):                    # a = how much of it covers
    a = a[..., None]
    return img * (1 - a) + color * a


def ground(top, low, stud, rays=0.3, light=None):
    k = np.clip((yy * 0.8 + xx * 0.2), 0, 1)[..., None]
    img = top * (1 - k) + low * k
    n = 128                                 # one stud
    big = load(stud)
    i = (np.arange(n) + 0.5) * big.shape[0] / n - 0.5
    lo = np.clip(np.floor(i).astype(int), 0, big.shape[0] - 1); hi = np.clip(lo + 1, 0, big.shape[0] - 1); f = np.clip(i - lo, 0, 1)
    b = big[lo] * (1 - f)[:, None, None] + big[hi] * f[:, None, None]
    b = b[:, lo] * (1 - f)[None, :, None] + b[:, hi] * f[None, :, None]
    t = np.tile(b, (S // n, S // n, 1))
    img = img * (1 - t[..., 3:]) + t[..., :3]
    light = C["white"] if light is None else light
    img = over(img, light, 0.55 * (1 - smooth(0.0, 0.42, dist)))
    if rays:
        w = (np.arctan2(yy - 0.5, xx - 0.5) / (2 * math.pi) * 14) % 1
        e = 0.012 / np.maximum(dist * 2, 0.02)
        ray = smooth(0, 1, w / e) * (1 - smooth(0, 1, (w - 0.5 + e) / e))
        img = over(img, light, rays * ray * smooth(0.08, 0.22, dist) * (1 - smooth(0.36, 0.5, dist)))
    return over(img, INK, 0.55 * smooth(0.30, 0.52, dist))


def frame(img, color):                      # a ring along the edge of the circle
    d = 1.6 / S
    ring = lambda a, b: smooth(a - d, a + d, dist) * (1 - smooth(b - d, b + d, dist))
    img = over(img, INK, smooth(0.446 - d, 0.446 + d, dist))
    img = over(img, color, ring(0.456, 0.481))
    return over(img, C["white"], 0.45 * ring(0.456, 0.481) * smooth(0.15, -0.35, (yy - 0.5) + (xx - 0.5) * 0.6))


def put(img, icon, x, y, size, turn=0, shadow=0.42, glow=None):
    """The icon with its middle at x, y (0 .. 1), so big, turned by so many degrees. glow = a colour that shines around it"""
    n = icon.shape[0]
    a = math.radians(turn)
    dx, dy = (xx - x) / size, (yy - y) / size
    u = (dx * math.cos(a) + dy * math.sin(a) + 0.5) * n - 0.5
    v = (-dx * math.sin(a) + dy * math.cos(a) + 0.5) * n - 0.5
    inside = (u > -1) & (v > -1) & (u < n) & (v < n)
    out = np.zeros((S, S, 4), np.float32)
    uu, vv = u[inside], v[inside]
    x0, y0 = np.floor(uu).astype(int), np.floor(vv).astype(int)
    fx, fy = (uu - x0)[:, None], (vv - y0)[:, None]
    pad = np.zeros((n + 2, n + 2, 4), np.float32); pad[1:-1, 1:-1] = icon
    p = lambda i, j: pad[np.clip(j + 1, 0, n + 1), np.clip(i + 1, 0, n + 1)]
    out[inside] = (p(x0, y0) * (1 - fx) + p(x0 + 1, y0) * fx) * (1 - fy) + (p(x0, y0 + 1) * (1 - fx) + p(x0 + 1, y0 + 1) * fx) * fy
    if glow is not None:
        img = over(img, glow, np.clip(blur(out[..., 3], S * size * 0.07) * 1.5, 0, 0.95))
    if shadow:
        s = blur(out[..., 3], S * 0.012)
        k = int(S * 0.026)
        s = np.concatenate([np.zeros((k, S), np.float32), s[:-k]], 0)
        img = over(img, INK, s * shadow)
    return img * (1 - out[..., 3:]) + out[..., :3]


def streak(img, x, y, dx, dy, wide, color, much=0.85): # a tail of light that ends at x, y
    n = math.hypot(dx, dy)
    along = ((xx - x) * dx + (yy - y) * dy) / (n * n)   # 0 at the star, 1 at the end of the tail
    side = np.abs((xx - x) * dy - (yy - y) * dx) / n
    w = wide * (1 - np.clip(along, 0, 1) * 0.85)
    a = (1 - smooth(0.6, 1, side / np.maximum(w, 1e-5))) * (1 - smooth(0.0, 1.0, along)) * (along > -0.02)
    return over(img, color, np.clip(a * much, 0, 1))


def beam(img, x, turn, color, much=0.4):    # a spotlight from below
    a = math.radians(turn)
    dx, dy = xx - x, 1.02 - yy
    along, side = dx * math.sin(a) + dy * math.cos(a), dx * math.cos(a) - dy * math.sin(a)
    w = 0.02 + along * 0.2
    return over(img, color, much * (1 - smooth(0.75, 1, np.abs(side) / np.maximum(w, 1e-4))) * (along > 0) * (1 - 0.6 * smooth(0.2, 1.0, along)))


def burst(img, x, y, r, color, arms=14, start=0.0): # one rocket
    d, w = np.hypot(xx - x, yy - y), np.arctan2(yy - y, xx - x) + start
    img = over(img, color, 0.5 * (1 - smooth(0, r * 1.25, d)))
    k = w / (2 * math.pi) * arms
    off = np.abs(k - np.round(k)) * 2 * math.pi / arms * d # how far from the middle of the nearest arm
    thick = 0.006 + 0.012 * np.clip(d / r, 0, 1)
    line = (1 - smooth(0.7, 1, off / thick)) * smooth(r * 0.22, r * 0.3, d) * (1 - smooth(r * 0.93, r, d))
    img = over(img, C["white"] * 0.35 + color * 0.65, line)
    for i in range(arms):                   # a small ball at the end of every arm
        a = i * 2 * math.pi / arms - start
        q = np.hypot(xx - x - math.cos(a) * r, yy - y - math.sin(a) * r)
        img = over(img, INK, 1 - smooth(0.0215, 0.0245, q))
        img = over(img, color, 1 - smooth(0.0150, 0.0180, q))
    return img


icons, stud, out = sys.argv[1:4]
want = sys.argv[4:]
I = lambda name: load(os.path.join(icons, name + ".png"))


def kit():
    img = ground(C["teal"], C["blue"], stud, 0.34)
    img = put(img, I("shop"), 0.5, 0.435, 0.60, glow=C["yellow"])
    img = put(img, I("stamp"), 0.285, 0.70, 0.29, -8)
    img = put(img, I("star"), 0.505, 0.765, 0.27, 6)
    return put(img, I("rose"), 0.72, 0.695, 0.28, 10), C["gold"]
def throws5():
    img = ground(C["pink"], C["purple"], stud, 0.3)
    img = put(img, I("confetti"), 0.655, 0.375, 0.42, 4)
    img = put(img, I("rose"), 0.335, 0.385, 0.42, -10)
    return put(img, I("tomato"), 0.385, 0.685, 0.31, -6), C["white"]
def throws25():
    img = ground(C["orange"], C["red"], stud, 0.34, C["yellow"])
    img = put(img, I("confetti"), 0.665, 0.325, 0.30, -6)
    img = put(img, I("rose"), 0.315, 0.335, 0.32, -16)
    img = put(img, I("tomato"), 0.475, 0.255, 0.26, 4)
    img = put(img, I("rose"), 0.57, 0.42, 0.24, 14)
    img = put(img, I("tomato"), 0.40, 0.44, 0.22, -12)
    return put(img, I("box"), 0.465, 0.615, 0.50, 0), C["gold"]
def host():
    img = ground(C["royal"], C["navy"], stud, 0)
    img = beam(img, 0.10, 26, C["pink"], 0.55); img = beam(img, 0.90, -26, C["yellow"], 0.55)
    img = put(img, I("star"), 0.225, 0.40, 0.21, -14); img = put(img, I("star"), 0.735, 0.70, 0.24, 12); img = put(img, I("star"), 0.40, 0.205, 0.14, 8)
    return put(img, I("mic"), 0.515, 0.49, 0.62, 0, glow=C["white"]), C["gold"]
def lines():
    img = ground(C["green"], C["teal"], stud, 0.3)
    img = put(img, I("speech"), 0.555, 0.385, 0.60, 3)
    return put(img, I("happy"), 0.345, 0.685, 0.37, -8), C["white"]
def stars():
    img = ground(C["blue"], C["navy"], stud, 0)
    q = [(0.70, 0.27, 0.17, 12), (0.24, 0.37, 0.19, -12), (0.77, 0.60, 0.21, 16), (0.36, 0.76, 0.20, -6)]
    for x, y, s, t in q: img = streak(img, x, y, 0.13 * s / 0.2, -0.30 * s / 0.2, s * 0.42, C["yellow"], 1.25)
    img = streak(img, 0.48, 0.55, 0.20, -0.50, 0.17, C["yellow"], 1.3)
    img = streak(img, 0.48, 0.55, 0.20, -0.50, 0.08, C["white"], 0.9)
    for x, y, s, t in q: img = put(img, I("star"), x, y, s, t)
    return put(img, I("star"), 0.47, 0.55, 0.46, -10, glow=C["yellow"]), C["gold"]
def thunder():
    img = ground(C["purple"], C["navy"], stud, 0.42, C["yellow"])
    img = put(img, I("bolt"), 0.235, 0.56, 0.24, -16); img = put(img, I("bolt"), 0.765, 0.46, 0.24, 14)
    return put(img, I("bolt"), 0.50, 0.50, 0.68, 0, glow=C["yellow"]), C["gold"]
def fireworks():
    img = ground(C["royal"], C["navy"], stud, 0)
    img = burst(img, 0.33, 0.36, 0.165, C["pink"], 12, 0.1); img = burst(img, 0.70, 0.32, 0.135, C["teal"], 10, 0.3); img = burst(img, 0.70, 0.70, 0.125, C["green"], 10, 0.0); img = burst(img, 0.28, 0.71, 0.10, C["orange"], 9, 0.2)
    return put(img, I("spark"), 0.51, 0.51, 0.50, 0, glow=C["yellow"]), C["gold"]
def gold():
    img = ground(C["purple"], C["royal"] * 0.6, stud, 0.5, C["yellow"])
    img = put(img, I("goldcard"), 0.495, 0.515, 0.67, -6, glow=C["yellow"])
    return put(img, I("spark"), 0.70, 0.305, 0.23, 6), C["gold"]

# ---- the badges. A silver or golden ring, so that nobody takes them for something that costs Robux
def b_open():
    img = ground(C["green"], C["teal"], stud, 0.34)
    for x, y, z, a in ((0.30, 0.235, 0.15, -16), (0.5, 0.175, 0.19, 0), (0.70, 0.235, 0.15, 16)): img = put(img, I("star"), x, y, z, a)
    return put(img, I("shop"), 0.5, 0.565, 0.60, glow=C["yellow"]), C["white"]
def b_caught():
    img = ground(C["red"], C["purple"] * 0.8, stud, 0.3)
    img = put(img, I("glass"), 0.515, 0.525, 0.74, 0, glow=C["white"])
    return put(img, I("cross"), 0.445, 0.45, 0.25, 0, 0.2), C["white"] # in the lens: here is a mistake
def b_fooled():
    img = ground(C["purple"], C["navy"], stud, 0.4, C["yellow"])
    img = put(img, I("hammer"), 0.655, 0.36, 0.40, 8)
    return put(img, I("happy"), 0.415, 0.565, 0.56, -8, glow=C["yellow"]), C["white"]
def b_card():
    img = ground(C["blue"], C["navy"], stud, 0.42, C["yellow"])
    for i in range(7):                      # seven days, seven marks
        a = math.radians(-90 + (i - 3) * 27)
        img = put(img, I("star"), 0.5 + math.cos(a) * 0.335, 0.52 + math.sin(a) * 0.335, 0.125, (i - 3) * 9)
    eye = I("eye")                          # its teal becomes gold, as on the sign over the shop
    r, g, b = eye[..., 0], eye[..., 1], eye[..., 2]
    much = np.clip((np.minimum(g, b) - r) * 5, 0, 1)[..., None]
    gold = np.stack([np.minimum(g * 1.28, eye[..., 3]), g * 0.93, r * 1.3], -1)
    eye[..., :3] = eye[..., :3] * (1 - much) + gold * much
    return put(img, eye, 0.5, 0.565, 0.60, 0, glow=C["yellow"]), C["gold"]
def b_shop():
    img = ground(C["yellow"], C["orange"], stud, 0.42)
    img = put(img, I("shop"), 0.5, 0.60, 0.56, glow=C["white"])
    return put(img, I("crown"), 0.5, 0.275, 0.33, 0), C["gold"]


ALL = dict(kit=kit, throws5=throws5, throws25=throws25, host=host, lines=lines, stars=stars, thunder=thunder, fireworks=fireworks, gold=gold)
BADGES = dict(b_open=b_open, b_caught=b_caught, b_fooled=b_fooled, b_card=b_card, b_shop=b_shop)
WORDS = dict(throws5=("x5", 0.70, 0.695), throws25=("x25", 0.665, 0.765)) # the word and where its middle lies
NAMES = dict(kit="Grand Opening Kit", throws5="5 Throws", throws25="25 Throws", host="Host a Show", lines="Seller Lines", stars="Star Shower",
             thunder="Thunder Slam", fireworks="Fireworks", gold="Gold Card", b_open="My Own Shop", b_caught="Sharp Eyes", b_fooled="Fooled You", b_card="Golden Eye", b_shop="The Gallery")
HERE = os.path.dirname(os.path.abspath(__file__))
os.makedirs(out, exist_ok=True)
for name in want or ALL:
    img, color = (ALL.get(name) or BADGES[name])()
    path = os.path.join(out, NAMES[name] + ".png")
    save(path, frame(img, color))
    if name in WORDS:
        text, x, y = WORDS[name]
        plain = os.path.join(out, NAMES[name] + " without words.png")
        os.replace(path, plain)
        subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(HERE, "page_words.ps1"), "-In", plain, "-Out", path,
                        "-Text", text, "-Size", "0.25", "-Tilt", "-6", "-X", str(x), "-Y", str(y)], check=True, capture_output=True)
        os.remove(plain)
    print(NAMES[name], flush=True)
