# REAL OR FAKE - puts the pictures for the Roblox page together from layers, like stickers. PagePictures.luau builds every thing of a picture alone, Studio captures it, and here it is
# cut out, placed, gets its white line and its shadow and stands before rays with big studs.
#
#   python page_stitch.py icon_a | icon_b | icon_c | question | spot | stamp | shop | market  FOLDER  out.png  [words.png]
#          FOLDER = the captures (1920 x 1080), two for every thing: <name>_b.jpg before the black wall and <name>_w.jpg before the white one. PagePictures.luau gives back the names and cameras.
#          It writes out.png and out_small.png, as small as on the page. Look at the small one first
#          words.png = only the words: powershell -NoProfile -ExecutionPolicy Bypass -File page_words.ps1 -In none:1920x1080 -Out words.png and
#             question   -Text "REAL|OR|FAKE?" -Color "4BD15B|FFFFFF|FF4B4B" -Size 0.2 -Y 0.13
#             spot       -Text "SPOT IT!" -Size 0.25 -X 0.505 -Y 0.158 -Tilt -4
#             stamp      -Text "BUSTED!" -Size 0.25 -Y 0.135 -Tilt -4 -Color FF4B4B        and one more capture, stage.jpg: the scene "stage"
#             shop       -Text "YOUR SHOP!" -Size 0.22 -Y 0.13 -Tilt -3                    and one more capture, shelves.jpg: the scene "shelves"
#             market     has no words. Five captures with the same camera: market.jpg (the scene "market"), then with the scene "wall", at = "sky" and at = "stage", black and white:
#                        market_sky_b.jpg, market_sky_w.jpg, market_stage_b.jpg, market_stage_w.jpg
#   python page_stitch.py cut  black.jpg  white.jpg  out.png          one thing alone on nothing (transparent), for any other picture
#
# A NEW PICTURE is a function under THE PICTURES: rays and studs first, then sticker(...) for every thing from the back to the front. Its layers: a new list in SETS of PagePictures.luau.
# What helps: one big thing, at most two more. Every thing with thin line + white line + dark line. Nothing important in the lowest fifth. A picture has to be under 3 MB
#
# THE OLD WAY, from the time when a capture had only 1286 x 764 (not needed any more: use the simulated screen, see PagePictures.luau):
#   python page_stitch.py plan  x,y,z  x,y,z  [fov 70] [wide 1920] [high 1080]        where the camera stands and where it looks -> the zoom and the points for the small pictures
#   python page_stitch.py make  out.png  x,y,z  x,y,z  fov wide high  zoom  picture1 x,y,z  picture2 x,y,z ...        joins them, each picture with the point it looked at
#   python page_stitch.py half  real.png  fake.png  out.png  [size 512]  [lean 9]  [zigzag 0.028]        the left half of one picture and the right half of the other, a white crack between them
# Run it with the Python of Blender (it has numpy) and with -I -B. Needs ffmpeg.
import sys, os, subprocess, math
import numpy as np
F = np.float32

# ---- BUILDING BLOCKS. A picture is high x wide x 3, a layer high x wide x 4 (the last one = how much of the point is the thing), everything 0..1 ----
def rgb(*c): return tuple(x / 255 for x in c)
WHITE, INK, SHADOW = rgb(255, 255, 255), rgb(24, 17, 54), (0.02, 0.0, 0.08)
def run(a, inp=None): return subprocess.run(a, input=inp, capture_output=True, check=True, stdin=None if inp is not None else subprocess.DEVNULL).stdout
def size(path):
	s = run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=p=0", path]).decode().strip().split(",")
	return int(s[0]), int(s[1])
def load(path, alpha=False):
	w, h = size(path)
	n = 4 if alpha else 3
	raw = run(["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo", "-pix_fmt", "rgba" if alpha else "rgb24", "-"])
	return np.frombuffer(raw, np.uint8).reshape(h, w, n).astype(F) / 255
def save(path, img, scale=None):
	a = np.clip(img * 255 + 0.5, 0, 255).astype(np.uint8)
	h, w, n = a.shape
	cmd = ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba" if n == 4 else "rgb24", "-s", "%dx%d" % (w, h), "-i", "-"]
	if scale: cmd += ["-vf", "scale=%d:%d:flags=lanczos" % scale]
	if path.endswith(".jpg"): cmd += ["-q:v", "2"]
	run(cmd + [path], a.tobytes())
def cut(black, white):  # the same capture before a black and before a white wall -> the thing alone. Words are drawn a little different every time, so the inside comes from one of the two only
	b, w = load(black), load(white)
	a = np.clip((1 - np.clip((w - b).mean(2), 0, 1) - 0.02) / 0.96, 0, 1)[..., None]
	return np.dstack([np.where(a > 0.995, w, np.clip(b / np.maximum(a, 0.02), 0, 1) * (a > 0.02)), a]).astype(F)
def pre(img): return np.dstack([img[..., :3] * img[..., 3:], img[..., 3]])
def unpre(p): return np.dstack([np.clip(p[..., :3] / np.maximum(p[..., 3:], 1e-4), 0, 1), np.clip(p[..., 3], 0, 1)]).astype(F)
def place(img, w, h, cx, cy, k=1.0, turn=0.0, mid=None, flip=False):  # the picture img on an empty sheet w x h: its point mid lands on cx, cy, k times as big, turned by so many degrees (left is plus)
	if flip: img = img[:, ::-1]
	ih, iw = img.shape[:2]
	mx, my = mid or (iw / 2, ih / 2)
	if flip and mid: mx = iw - mx
	src = pre(img) if img.shape[2] == 4 else img
	kk = k
	while kk <= 0.5:  # smaller in steps, so that nothing flickers
		src = src[:src.shape[0] // 2 * 2, :src.shape[1] // 2 * 2]
		src = (src[0::2, 0::2] + src[1::2, 0::2] + src[0::2, 1::2] + src[1::2, 1::2]) / 4
		kk *= 2; mx /= 2; my /= 2
	if kk < 0.98: # a little soft before it gets smaller
		src = blur(src, 0.45 * (1 / kk - 1) + 0.12)
	sh, sw = src.shape[:2]
	a = math.radians(turn)
	r = math.hypot(sw, sh) * kk + 4
	x0, x1, y0, y1 = max(int(cx - r), 0), min(int(cx + r), w), max(int(cy - r), 0), min(int(cy + r), h)
	out = np.zeros((h, w, src.shape[2]), F)
	if x1 <= x0 or y1 <= y0: return out
	X, Y = np.meshgrid(np.arange(x0, x1) + 0.5 - cx, np.arange(y0, y1) + 0.5 - cy)
	u = (X * math.cos(a) - Y * math.sin(a)) / kk + mx - 0.5
	v = (X * math.sin(a) + Y * math.cos(a)) / kk + my - 0.5
	inside = (u > -1) & (v > -1) & (u < sw) & (v < sh)
	u0, v0 = np.floor(u).astype(int), np.floor(v).astype(int)
	fu, fv = (u - u0)[..., None].astype(F), (v - v0)[..., None].astype(F)
	def at(yy, xx):
		ok = (xx >= 0) & (yy >= 0) & (xx < sw) & (yy < sh)
		return src[np.clip(yy, 0, sh - 1), np.clip(xx, 0, sw - 1)] * ok[..., None]
	q = (at(v0, u0) * (1 - fu) + at(v0, u0 + 1) * fu) * (1 - fv) + (at(v0 + 1, u0) * (1 - fu) + at(v0 + 1, u0 + 1) * fu) * fv
	out[y0:y1, x0:x1] = q * inside[..., None]
	return unpre(out) if src.shape[2] == 4 else out
def blur(a, s):
	if s < 0.05: return a
	r = max(1, int(math.ceil(s * 3)))
	k = np.exp(-0.5 * (np.arange(-r, r + 1) / s) ** 2); k = (k / k.sum()).astype(F)
	if r > 24:  # big ones: smaller picture first
		f = 2
		while s / f > 6: f *= 2
		h, w = a.shape[:2]
		H, W = -(-h // f) * f, -(-w // f) * f
		p = np.pad(a, ((0, H - h), (0, W - w)) + ((0, 0),) * (a.ndim - 2), mode="edge")
		sm = p.reshape((H // f, f, W // f, f) + a.shape[2:]).mean((1, 3))
		sm = blur(sm, s / f)
		yy = np.clip((np.arange(h) + 0.5) / f - 0.5, 0, H // f - 1); xx = np.clip((np.arange(w) + 0.5) / f - 0.5, 0, W // f - 1)
		y0 = np.minimum(yy.astype(int), max(H // f - 2, 0)); x0 = np.minimum(xx.astype(int), max(W // f - 2, 0))
		fy = (yy - y0).astype(F).reshape((-1, 1) + (1,) * (a.ndim - 2)); fx = (xx - x0).astype(F).reshape((1, -1) + (1,) * (a.ndim - 2))
		y1, x1 = np.minimum(y0 + 1, H // f - 1), np.minimum(x0 + 1, W // f - 1)
		top = sm[y0][:, x0] * (1 - fx) + sm[y0][:, x1] * fx; low = sm[y1][:, x0] * (1 - fx) + sm[y1][:, x1] * fx
		return (top * (1 - fy) + low * fy).astype(F)
	for ax in (0, 1):
		pad = [(0, 0)] * a.ndim; pad[ax] = (r, r)
		p = np.pad(a, pad, mode="edge")
		n = a.shape[ax]
		out = np.zeros_like(a)
		for i, c in enumerate(k):
			out += c * (p[i:i + n] if ax == 0 else p[:, i:i + n])
		a = out
	return a
def shift(a, dx, dy):
	out = np.zeros_like(a)
	h, w = a.shape[:2]
	if abs(dx) >= w or abs(dy) >= h: return out
	out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
	return out
def grow(a, r):  # a mask made bigger all around by r points, round corners, soft edge stays
	if r <= 0: return a
	n = int(math.ceil(r))
	out = a.copy()
	for dy in range(-n, n + 1):
		wide = math.sqrt(max(r * r - dy * dy, 0))
		if dy != 0 and abs(dy) > r: continue
		k = int(wide)
		row = shift(a, 0, dy)
		# the widest value among 2k + 1 neighbours, by doubling
		m, have = row, 1
		left = row
		width = 2 * k + 1
		while have * 2 <= width:
			left = np.maximum(left, shift(left, have, 0)); have *= 2
		if have < width: left = np.maximum(left, shift(left, width - have, 0))
		left = shift(left, -k, 0)
		out = np.maximum(out, left)
	return out
def over(back, img, k=1.0):  # img (with alpha) on back (without)
	a = img[..., 3:] * k
	return back * (1 - a) + img[..., :3] * a
def flat(mask, col): return np.dstack([np.broadcast_to(np.array(col, F), mask.shape + (3,)), mask]).astype(F)
def stack(back, top):  # both with alpha
	a, b = pre(top), pre(back)
	return unpre(a + b * (1 - a[..., 3:]))
def sticker(back, img, thin=5, white=18, dark=9, drop=14, soft=16, shade=0.45, wcol=WHITE, dcol=INK):  # a layer on a picture: thin dark line, white line, dark line, soft shadow
	a = img[..., 3]
	t = grow(a, thin) if thin else a
	w = grow(t, white) if white else t
	d = grow(w, dark) if dark else w
	if drop or soft:
		s = blur(shift(d, 0, int(drop)), soft) if soft else shift(d, 0, int(drop))
		back = over(back, flat(s * shade, SHADOW))
	if dark: back = over(back, flat(d, dcol))
	if white: back = over(back, flat(w, wcol))
	if thin: back = over(back, flat(t, dcol))
	return over(back, img)
def paste(back, img, cx, cy, k=1.0, turn=0.0, drop=0, soft=0, shade=0.4):  # a layer with alpha onto a picture, with a soft shadow
	h, w = back.shape[:2]
	p = place(img, w, h, cx, cy, k, turn)
	if drop or soft: back = over(back, flat(blur(shift(p[..., 3], 0, int(drop)), soft) * shade, SHADOW))
	return over(back, p)
def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def studs(w, h, cell, dx=0, dy=0, size=0.57, power=1.0, turn=0):  # light and dark of a wall of studs like in the game: 0 = no change, plus = lighter
	Y, X = np.mgrid[0:h, 0:w].astype(F) + 0.5
	if turn:
		a = math.radians(turn); X, Y = X * math.cos(a) - Y * math.sin(a), X * math.sin(a) + Y * math.cos(a)
	def sd(X, Y, s):  # how far from the edge of the next stud, minus = on it
		u, v = np.abs(((X + dx) / cell) % 1 - 0.5) * cell, np.abs(((Y + dy) / cell) % 1 - 0.5) * cell
		r = cell * 0.09; b = cell * s / 2 - r
		qx, qy = u - b, v - b
		return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
	e = cell * 0.012 + 0.6
	on = 1 - smooth(sd(X, Y, size), -e, e)
	low = 1 - smooth(sd(X - cell * 0.055, Y - cell * 0.06, size), -e * 2.4, e * 2.4)  # the shadow falls to the right and down
	inner = 1 - smooth(sd(X + cell * 0.0, Y + cell * 0.0, size - 0.13), -e, e)
	# the slanted edge around the top: light on the left and above, dark on the right and below
	u, v = ((X + dx) / cell) % 1 - 0.5, ((Y + dy) / cell) % 1 - 0.5
	edge = np.clip(on - inner, 0, 1)
	way = np.where(np.abs(u) > np.abs(v), -np.sign(u), -np.sign(v))
	return (power * (0.10 * on * inner + edge * np.where(way > 0, 0.30, -0.22) - 0.42 * np.clip(low - on, 0, 1))).astype(F)
def light(col, d):  # col (h x w x 3) made lighter where d is above 0 and darker below
	d = d[..., None]
	return np.where(d > 0, col + (1 - col) * np.minimum(d, 1), col * (1 + np.maximum(d, -1)))
def burst(w, h, cx, cy, n, a, b, turn=0.0, glow=None, reach=None, soft=1.2):  # rays of two colors around a point. glow = color of the light in the middle, reach = how far it goes
	Y, X = np.mgrid[0:h, 0:w].astype(F) + 0.5
	X, Y = X - cx, Y - cy
	r = np.hypot(X, Y)
	t = (np.arctan2(Y, X) / (2 * np.pi) * n + turn) % 1  # 0..1 inside a pair of rays
	d = (0.25 - np.abs(t - 0.5)) * 2 * np.pi / n * r  # how far from the edge of the ray, in points
	k = np.clip(d / soft + 0.5, 0, 1)[..., None]
	a, b = np.array(a, F), np.array(b, F)
	img = a * (1 - k) + b * k
	if glow is not None:
		g = np.exp(-(r / reach) ** 2 * 1.6)[..., None]
		img = img * (1 - g) + np.array(glow, F) * g
	return img.astype(F)
def poly(w, h, pts):  # a filled outline, soft edge (four times as fine)
	f = 4
	Y = np.zeros((h * f, w * f), bool)
	ys = (np.arange(h * f) + 0.5) / f
	for i, y in enumerate(ys):
		xs = []
		for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
			if (y0 <= y) != (y1 <= y): xs.append(x0 + (y - y0) / (y1 - y0) * (x1 - x0))
		xs.sort()
		for a, b in zip(xs[0::2], xs[1::2]):
			a, b = int(round(a * f)), int(round(b * f))
			Y[i, max(a, 0):max(min(b, w * f), 0)] = True
	return Y.reshape(h, f, w, f).mean((1, 3)).astype(F)
def line(w, h, pts, thick):  # a line through points, thick points wide, sharp corners cut round
	Y, X = np.mgrid[0:h, 0:w].astype(F) + 0.5
	best = np.full((h, w), 1e9, F)
	for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
		dx, dy = x1 - x0, y1 - y0
		t = np.clip(((X - x0) * dx + (Y - y0) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
		best = np.minimum(best, np.hypot(X - x0 - t * dx, Y - y0 - t * dy))
	return np.clip(thick / 2 - best + 0.5, 0, 1).astype(F)
def side(w, h, pts):  # 1 on the right of a line that runs from top to bottom (it may zigzag as long as it always goes down), 0 on the left
	ys = np.array([p[1] for p in pts], F); xs = np.array([p[0] for p in pts], F)
	at = np.interp(np.arange(h) + 0.5, ys, xs)[:, None]
	return np.clip(np.arange(w)[None, :] + 0.5 - at + 0.5, 0, 1).astype(F)
def disc(w, h, cx, cy, r):
	Y, X = np.mgrid[0:h, 0:w].astype(F) + 0.5
	return np.clip(r - np.hypot(X - cx, Y - cy) + 0.5, 0, 1).astype(F)
def rect(w, h, cx, cy, a, b, turn):  # a small turned piece
	c, s = math.cos(turn), math.sin(turn)
	return poly(w, h, [(cx + x * c - y * s, cy + x * s + y * c) for x, y in ((-a / 2, -b / 2), (a / 2, -b / 2), (a / 2, b / 2), (-a / 2, b / 2))])
def confetti(back, pieces, edge=4):  # { x, y, wide, high, angle, color }: small bricks with one stud
	h, w = back.shape[:2]
	for x, y, a, b, t, col in pieces:
		r = int(max(a, b)) + 16
		x0, y0 = int(x) - r, int(y) - r
		m = rect(2 * r, 2 * r, x - x0, y - y0, a, b, t)
		hi = rect(2 * r, 2 * r, x - x0 - 1, y - y0 - 2, a * 0.5, b * 0.5, t)
		col = np.array(col, F)
		img = np.dstack([np.broadcast_to(col, m.shape + (3,)), m]).astype(F)
		img[..., :3] = light(img[..., :3].copy(), hi * 0.35 - (1 - hi) * 0.06)
		d = grow(m, edge)
		def put(p):
			X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + 2 * r, w), min(y0 + 2 * r, h)
			if X1 <= X0 or Y1 <= Y0: return
			q = p[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]; al = q[..., 3:]
			back[Y0:Y1, X0:X1] = back[Y0:Y1, X0:X1] * (1 - al) + q[..., :3] * al
		put(flat(d, INK)); put(img)
	return back
def badge(good, r):  # a round sign with a check (good) or a cross, r = its outer edge. Drawn on a sheet of its own with alpha
	n = int(r * 2 + 8); c = n / 2
	img = np.zeros((n, n, 4), F)
	img = stack(img, flat(disc(n, n, c, c, r), INK))
	img = stack(img, flat(disc(n, n, c, c, r * 0.93), WHITE))
	img = stack(img, flat(disc(n, n, c, c, r * 0.79), INK))
	Y, X = np.mgrid[0:n, 0:n].astype(F) + 0.5
	a, b = (rgb(70, 236, 104), rgb(14, 168, 66)) if good else (rgb(255, 92, 96), rgb(214, 18, 44))
	t = np.clip((Y - c + r * 0.75) / (r * 1.5), 0, 1)[..., None]
	col = np.array(a, F) * (1 - t) + np.array(b, F) * t
	col = light(col, studs(n, n, r * 0.52, dx=-c + r * 0.26, dy=-c + r * 0.26, power=0.6))
	img = stack(img, np.dstack([col, disc(n, n, c, c, r * 0.73)]).astype(F))
	k = r * 0.36  # how thick the mark is
	if good: m = line(n, n, [(c - r * 0.37, c + r * 0.04), (c - r * 0.10, c + r * 0.32), (c + r * 0.40, c - r * 0.28)], k * 0.9)
	else: m = np.maximum(line(n, n, [(c - r * 0.31, c - r * 0.31), (c + r * 0.31, c + r * 0.31)], k * 0.92), line(n, n, [(c + r * 0.31, c - r * 0.31), (c - r * 0.31, c + r * 0.31)], k * 0.92))
	e = max(r * 0.045, 1.5)
	img = stack(img, flat(shift(grow(m, e), 0, int(round(r * 0.05))), INK))
	img = stack(img, flat(grow(m, e), INK))
	return stack(img, flat(m, WHITE))
def bigeye(n, look=(0, 0), lid=0.3, low=0.0, tilt=0.0, iris=(rgb(150, 240, 70), rgb(24, 150, 60)), fur=rgb(246, 160, 62), size=0.58, slit=0.62, red=0.0):
	# an eye that fills a sheet n x n (round, radius n / 2). look = where the iris stands (-1..1), lid / low = how far the upper and the lower lid come in (0..1), tilt = degrees of the lids
	Y, X = np.mgrid[0:n, 0:n].astype(F) + 0.5
	R = n / 2
	x, y = (X - R) / R, (Y - R) / R
	r = np.hypot(x, y)
	img = np.zeros((n, n, 3), F)
	# white of the eye, darker towards the edge
	d = np.clip(np.hypot(x + 0.12, y + 0.18), 0, 1.2)[..., None]
	img[:] = np.array(rgb(255, 255, 255), F) * (1 - d * d * 0.42) + np.array(rgb(128, 140, 205), F) * (d * d * 0.42)
	if red:  # small red veins from the edge, only a few
		for a in (0.4, 1.2, 2.5, 3.4, 4.6, 5.6):
			p = [(R + math.cos(a + 0.10 * math.sin(i * 2.1 + a)) * R * t, R + math.sin(a + 0.10 * math.sin(i * 2.1 + a)) * R * t) for i, t in enumerate((1.0, 0.92, 0.84, 0.77, 0.70))]
			m = line(n, n, p, n * 0.012) * red
			img = img * (1 - m[..., None]) + np.array(rgb(240, 80, 90), F) * m[..., None]
	cx, cy = look[0] * (1 - size) * 0.95, look[1] * (1 - size) * 0.95
	u, v = (x - cx) / size, (y - cy) / size
	q = np.hypot(u, v)
	e = 1.6 / (R * size)
	ring = 1 - smooth(q, 1 - e, 1 + e)
	img = img * (1 - ring[..., None]) + np.array(INK, F) * ring[..., None]
	inner = 1 - smooth(q, 0.88 - e, 0.88 + e)
	t = np.clip(0.5 + v * 0.62, 0, 1)[..., None]
	col = np.array(iris[1], F) * (1 - t) + np.array(iris[0], F) * t
	rays = 0.5 + 0.5 * np.cos(np.arctan2(v, u) * 22)
	col = light(col, (rays * 0.16 - 0.06) * smooth(q, 0.35, 0.6))
	img = img * (1 - inner[..., None]) + col * inner[..., None]
	pu = np.hypot(u / slit, v / 0.70)
	ep = 1.6 / (R * size * 0.6)
	pupil = 1 - smooth(pu, 1 - ep, 1 + ep)
	img = img * (1 - pupil[..., None]) + np.array(rgb(12, 8, 26), F) * pupil[..., None]
	for gx, gy, gr, k in ((-0.34, -0.40, 0.25, 1.0), (0.36, 0.34, 0.12, 0.85)):
		g = 1 - smooth(np.hypot(u - gx, v - gy), gr - e, gr + e)
		img = img * (1 - g[..., None] * k) + g[..., None] * k
	# lids: a bow from the left to the right
	a = math.radians(tilt)
	X2, Y2 = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a)
	def lids(edge, up):  # edge = height of the lid in the middle (-1 = top)
		bow = edge + (0.16 * X2 * X2 if up else -0.16 * X2 * X2)
		s = (bow - Y2) if up else (Y2 - bow)  # inside the lid = plus
		return s
	if lid > 0:
		s = lids(-1 + lid * 2, True)
		sh = np.exp(-np.clip(-s, 0, 9) / 0.10) * 0.45 * (s < 0)  # shadow of the lid on the eye
		img = img * (1 - sh[..., None])
		m = smooth(s, -0.004, 0.012); shade_ = np.clip(1.10 - 0.35 * np.clip(s, 0, 1.2), 0.6, 1.1)[..., None]
		img = img * (1 - m[..., None]) + np.clip(np.array(fur, F) * shade_, 0, 1) * m[..., None]
		l = 1 - smooth(np.abs(s), 0.045, 0.06)
		img = img * (1 - l[..., None]) + np.array(INK, F) * l[..., None]
	if low > 0:
		s = lids(1 - low * 2, False)
		m = smooth(s, -0.004, 0.012)
		img = img * (1 - m[..., None]) + np.clip(np.array(fur, F) * 0.92, 0, 1) * m[..., None]
		l = 1 - smooth(np.abs(s), 0.035, 0.05)
		img = img * (1 - l[..., None]) + np.array(INK, F) * l[..., None]
	alpha = np.clip((1 - r) * R + 0.5, 0, 1)
	return np.dstack([np.clip(img, 0, 1), alpha]).astype(F)
def onto(layer, img):  # draws something on a layer, only where the thing is
	a = img[..., 3:]
	layer[..., :3] = layer[..., :3] * (1 - a) + img[..., :3] * a
def dot(layer, x, y, r, col): onto(layer, flat(disc(layer.shape[1], layer.shape[0], x, y, r), col))
def thirdeye(img, cx=959.5, cy=475.5, ball=75.0, ring=114.0):  # the round holder of the third eye clean and round (the real one has corners and one square stud behind the ball)
	h, w = img.shape[:2]
	Y, X = np.mgrid[0:h, 0:w].astype(F) + 0.5
	dx, dy = (X - cx) / ring, (Y - cy) / ring
	r = np.hypot(X - cx, Y - cy)
	t = np.clip(0.5 + (dx + dy) * 0.42, 0, 1)[..., None]  # light from the upper left
	face = np.array(rgb(240, 240, 246), F) * (1 - t) + np.array(rgb(196, 197, 214), F) * t
	inner = np.array(rgb(150, 151, 176), F) * (1 - t) + np.array(rgb(214, 215, 228), F) * t
	k = smooth(r, ring * 0.76, ring * 0.79)[..., None]
	col = inner * (1 - k) + face * k
	edge = smooth(r, ring * 0.93, ring)[..., None]
	col = col * (1 - 0.16 * edge)
	a = np.clip(ring - r + 0.5, 0, 1) * np.clip(r - ball + 0.5, 0, 1)
	out = img.copy()
	out[..., :3] = img[..., :3] * (1 - a[..., None]) + col * a[..., None]
	return out
def noblock(s):  # the stamps: takes the small block on top of the handle away, the ball stays round
	h, w = s.shape[:2]
	Y, X = np.mgrid[0:h, 0:w].astype(F) + 0.5
	r = np.hypot(X - 960, Y - 368)
	keep = np.clip(121 - r + 0.5, 0, 1)
	up = (Y < 262) & (np.abs(X - 960) < 60)
	s = s.copy(); s[..., 3] = np.where(up, np.minimum(s[..., 3], keep), s[..., 3])
	return s

# ---- THE PICTURES. get("name") = the layer with this name. Icons are made with 1024 x 1024 and saved with 512 x 512 ----
def icon_a(get):  # the robot, left half real, right half fake
	W = 1024
	def half(img, a, b, glow, turn, x, y):
		bg = light(burst(W, W, 512, 500, 16, a, b, 0.25, glow, 400), studs(W, W, 128, 64, 0, power=0.55))
		img[784:, :640, 3] = 0; img[784:, 1280:, 3] = 0  # the arms would only be crumbs under the signs
		return sticker(bg, place(img, W, W, x, y, 0.97, turn, mid=(960, 468)), 5, 20, 10, 14, 16)
	real = half(get("face_real"), rgb(30, 182, 78), rgb(88, 228, 100), rgb(214, 255, 190), 0, 506, 500)
	fake = half(thirdeye(get("face_fake")), rgb(222, 26, 48), rgb(255, 74, 76), rgb(255, 196, 150), -2.5, 528, 512)
	crack = [(622, -30), (500, 110), (575, 225), (436, 375), (420, 540), (462, 640), (398, 742), (505, 850), (450, 930), (560, 1060)]  # between the red eye and the third one, never through an eye
	m = side(W, W, crack)[..., None]
	img = real * (1 - m) + fake * m
	img = over(img, flat(line(W, W, crack, 50), INK)); img = over(img, flat(line(W, W, crack, 30), WHITE))
	img = paste(img, badge(True, 150), 158, 866, 1, 8, 12, 12)
	return paste(img, badge(False, 150), 866, 866, 1, -8, 12, 12)

def icon_b(get):  # the stamp hits a fake teddy
	W, cx, cy = 1024, 512, 430
	teddy, mark = get("teddy"), noblock(get("stamp_fake"))
	m = np.zeros(teddy.shape[:2], F); m[290:360, 1145:1192] = 1; m = blur(m, 5)[..., None]  # a bit of thread hangs at the right ear: the left ear once more, mirrored
	teddy = teddy * (1 - m) + np.roll(teddy[:, ::-1], 1, axis=1) * m
	for x in (880, 1040): dot(teddy, x, 300, 21, rgb(12, 8, 26)); dot(teddy, x - 7, 292, 7, WHITE)  # it looks up at the stamp
	img = light(burst(W, W, cx, cy, 18, rgb(255, 168, 20), rgb(255, 210, 46), 0.1, rgb(255, 248, 190), 430), studs(W, W, 128, 0, 0, power=0.5))
	def star(far, near):  # long points above the arms, the ones below hide behind the teddy
		pts, rnd, n = [], np.random.default_rng(7), 15
		for i in range(n * 2):
			a = math.pi * i / n + 0.31
			r = far * (1 + 0.2 * (rnd.random() - 0.5)) if i % 2 == 0 else near * (1 + 0.05 * (rnd.random() - 0.5))
			if math.sin(a) >= 0.12: r = 240
			pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
		return poly(W, W, pts)
	out = star(560, 350)
	for mask, col in ((grow(out, 9), INK), (out, rgb(255, 78, 32)), (star(470, 300), WHITE)): img = over(img, flat(mask, col))
	t = place(teddy, W, W, 512, 668, 1.10, 0, mid=(960, 400))
	Y, X = np.mgrid[0:W, 0:W].astype(F)
	glow = np.exp(-(((X - 512) / 300) ** 2 + ((Y - 520) / 120) ** 2)) * smooth(t[..., :3].max(-1), 0.2, 0.5)  # red light of the stamp on the fur, black stays black
	t[..., :3] = np.clip(t[..., :3] + np.array([0.26, 0.02, 0.0], F) * glow[..., None], 0, 1)
	img = sticker(img, t, 5, 18, 9, 12, 14, 0.4)
	s = place(mark, W, W, 520, 442, 0.70, 7, mid=(945, 900))
	s[..., :3] = np.clip(s[..., :3] * 1.07, 0, 1)
	img = sticker(img, s, 5, 18, 9, 16, 14, 0.5)
	R, G, B, K, U = rgb(255, 64, 72), rgb(70, 214, 92), rgb(60, 170, 255), rgb(255, 96, 190), rgb(150, 90, 255)
	return confetti(img, [(92, 96, 74, 42, 0.5, B), (206, 52, 54, 36, -0.7, G), (58, 262, 52, 38, 1.1, K), (948, 112, 74, 42, -0.5, G), (842, 40, 54, 38, 0.8, K), (976, 290, 54, 38, -1.0, B),
		(92, 852, 74, 44, 0.4, R), (186, 962, 54, 38, -0.6, G), (928, 862, 74, 44, -0.5, U), (842, 968, 56, 38, 0.7, R)], 6)

def icon_c(get):  # the cat looks at you through the big magnifying glass
	W = 1024
	bg = light(burst(W, W, 640, 520, 16, rgb(108, 44, 232), rgb(152, 86, 255), 0.2, rgb(222, 180, 255), 480), studs(W, W, 128, 0, 64, power=0.55))
	k, cx, cy = 1.14, 418, 540
	cat = place(get("catface"), W, W, cx, cy, k, 0, mid=(962, 535))
	small = place(bigeye(220, (-0.55, 0.62), 0.42, 0.17, 15, slit=0.5), W, W, cx + (858 - 962) * k, cy + (432 - 535) * k, 0.88)
	onto(cat, flat(grow(small[..., 3], 9), INK)); onto(cat, small)
	gx, gy, gk = 700, 520, 0.92
	eye = place(bigeye(480, (-0.68, 0.50), 0.26, 0.0, -8, size=0.62, slit=0.5), W, W, gx, gy, gk)
	glass = place(get("glass"), W, W, gx, gy, gk, -13, mid=(843, 363))
	arm = place(get("arm"), W, W, 830, 948, 0.335, -2, mid=(940, 590))
	thing = flat(poly(W, W, [(600, 760), (790, 760), (790, 940), (600, 940)]), rgb(26, 92, 196))  # the shoulder in the shade, so that no hole stays between body, frame and arm
	thing = stack(stack(thing, cat), flat(grow(glass[..., 3], 7), INK))
	thing = stack(thing, stack(eye, glass))
	thing = stack(stack(thing, flat(grow(arm[..., 3], 7), INK)), arm)
	img = sticker(bg, thing)
	return sticker(img, place(get("robot"), W, W, 150, 772, 0.47, 5, mid=(955, 560)), 4, 14, 8, 12, 14, 0.5)

def question(get):  # REAL OR FAKE? The robot between the two stamps, a cat and a panda cannot decide
	W, H = 1920, 1080
	def ground(a, b, glow): return light(burst(W, H, 960, 560, 22, a, b, 0.25, glow, 560), studs(W, H, 160, 0, 60, power=0.55))
	m = side(W, H, [(985, -40), (985, 1120)])[..., None]
	img = ground(rgb(20, 162, 70), rgb(70, 214, 88), rgb(200, 255, 130)) * (1 - m) + ground(rgb(206, 18, 42), rgb(250, 62, 68), rgb(255, 150, 96)) * m
	robot = get("bust")
	nose = poly(W, H, [(960, 286), (989, 434), (960, 439), (931, 434)])[..., None]  # it shines pink from this side: red again
	robot[..., :3] *= 1 - nose * np.array([0, 0.68, 0.64], F)
	img = sticker(img, place(robot, W, H, 960, 540, 1.08, 0, mid=(960, 340)), 5, 18, 9, 14, 20)
	for name, x, turn in (("stamp_real", 300, 8), ("stamp_fake", 1620, -8)): img = sticker(img, place(noblock(get(name)), W, H, x, 458, 0.64, turn, mid=(960, 620)), 5, 16, 8, 14, 16)
	for name, x in (("cat", 330), ("panda", 1590)): img = sticker(img, place(get(name), W, H, x, 908, 0.77, 0, mid=(970, 440)), 5, 16, 8, 14, 16)
	return img

def solid(img, lo=0.06, hi=0.40):  # a thing with parts of glass (lamps): nothing shines through it any more
	out = img.copy()
	out[..., 3] = smooth(img[..., 3], lo, hi)
	return out
def spot(get):  # SPOT IT! The same robot twice, real and fake, the glass in the middle shows the mistake: one ear lamp is white
	W, H = 1920, 1080
	img = light(burst(W, H, 960, 600, 22, rgb(0, 158, 190), rgb(24, 200, 214), 0.25, rgb(190, 255, 246), 700), studs(W, H, 160, 0, 60, power=0.55))
	for name, x in (("machino_real", 325), ("machino_fake", 1595)): img = sticker(img, solid(place(get(name), W, H, x, 286, 1.12, 0, mid=(960, 62))), 8, 18, 9, 14, 20)
	gx, gy, gk = 960, 632, 0.87
	R = 226 * gk  # the opening of the glass
	Y, X = np.mgrid[0:H, 0:W].astype(F) + 0.5
	r = np.hypot(X - gx, Y - gy)
	view = over(burst(W, H, gx + 40, gy, 16, rgb(0, 66, 134), rgb(0, 88, 160), 0.1, rgb(0, 150, 214), 230), solid(place(get("machino_near"), W, H, gx, gy, 1.14, 0, mid=(944, 522))))
	view = view * (1 - 0.30 * smooth(r, R * 0.74, R)[..., None])
	shine = blur(np.clip(np.clip(R * 0.90 - r, 0, 1) - np.clip(R * 1.02 - np.hypot(X - gx - R * 0.22, Y - gy - R * 0.22), 0, 1), 0, 1), 2)[..., None] * 0.42
	lens = np.dstack([view * (1 - shine) + shine, np.clip(R - r + 0.5, 0, 1)]).astype(F)
	return sticker(img, stack(lens, place(get("glass"), W, H, gx, gy, gk, -37, mid=(843, 363))), 5, 18, 9, 18, 22, 0.5)

def star(w, h, cx, cy, far, near, low=None, n=17, wide=1.3, high=0.86, seed=7):  # a comic star. low = how far it goes below the middle, there it has no points
	pts, rnd = [], np.random.default_rng(seed)
	for i in range(n * 2):
		a = math.pi * i / n + 0.2
		r = far * (1 + 0.24 * (rnd.random() - 0.5)) if i % 2 == 0 else near * (1 + 0.05 * (rnd.random() - 0.5))
		if low and math.sin(a) > 0.42: r = low
		pts.append((cx + math.cos(a) * r * wide, cy + math.sin(a) * r * high))
	return poly(w, h, pts)
def stamp(get):  # BUSTED! The stamp hits the fake buggy, a dog and a bear cannot believe it. Behind them the real stage at night
	W, H = 1920, 1080
	Y, X = np.mgrid[0:H, 0:W].astype(F) + 0.5
	img = blur(place(get("stage", True), W, H, 960, 548, 1.12, 0, mid=(960, 540)), 2.2) * np.array([0.84, 0.78, 0.92], F)  # a little out of focus and darker, so that the things in front stand out
	img = img * (1 - 0.35 * smooth(np.hypot((X - 960) / 1150, (Y - 560) / 760), 0.6, 1.15)[..., None])
	dark = np.clip(blur(np.clip(1 - np.hypot((X - 985) / 470, (Y - 950) / 92), 0, 1) * 1.6, 14), 0, 0.72)[..., None]
	img = img * (1 - dark) + np.array(SHADOW, F) * dark
	out = star(W, H, 960, 560, 600, 400, 330)
	for mask, col in ((grow(out, 10), INK), (out, rgb(255, 78, 32)), (star(W, H, 960, 560, 515, 350, 300), rgb(255, 210, 40)), (star(W, H, 960, 560, 430, 300, 270), rgb(255, 250, 214))): img = over(img, flat(mask, col))
	cols, rnd, bits = (rgb(255, 64, 72), rgb(70, 214, 92), rgb(60, 170, 255), rgb(255, 96, 190), rgb(255, 200, 40), WHITE), np.random.default_rng(11), []
	for i in range(54):  # confetti where nothing important is
		for _ in range(80):
			x, y = rnd.uniform(16, W - 16), rnd.uniform(16, 800)
			busy = (600 < x < 1340 and y > 230) or (x < 420 and y > 372) or (x > 1500 and y > 372) or (400 < x < 1520 and y < 300) or (420 < x < 600 and y > 480) or (1330 < x < 1500 and y > 480)
			if not busy and all(math.hypot(x - q[0], y - q[1]) > 112 for q in bits): break
		else: continue
		k = rnd.uniform(0.8, 1.3)
		bits.append((x, y, 62 * k, 37 * k, rnd.uniform(-1.3, 1.3), cols[i % 6]))
	img = confetti(img, bits, 6)
	img = sticker(img, place(get("buggy"), W, H, 960, 982, 0.80, 0, mid=(925, 941)), 5, 18, 9, 12, 16, 0.5)
	s = place(noblock(get("stamp_fake")), W, H, 985, 544, 0.67, 5, mid=(945, 900))
	s[..., :3] = np.clip(s[..., :3] * 1.07, 0, 1)
	img = sticker(img, s, 5, 18, 9, 18, 18, 0.55)
	img = over(img, flat(poly(W, H, [(1046, 236), (1096, 236), (1096, 272), (1046, 276)]), WHITE))  # here the white line of the stamp meets the white edge of the word, no dark crumb between them
	for name, x, m in (("dog", 205, 975), ("bear", 1715, 965)): img = sticker(img, place(get(name), W, H, x, 392, 0.90, 0, mid=(m, 100)), 5, 18, 9, 14, 18, 0.5)
	c = place(get("crowd"), W, H, 960, 912, 0.66, 0, mid=(965, 440))  # the audience from behind: violet, the light of the stage on heads and arms
	g, m = smooth(c[..., :3].mean(-1), 0.0, 1.0)[..., None], c[..., 3]
	full = 1 - grow(1 - grow(m, 9), 9)
	edge = np.clip(full - shift(full, 0, 7), 0, 1)[..., None] * 0.9
	c[..., :3] = (np.array(rgb(34, 18, 84), F) * (1 - g) + np.array(rgb(104, 62, 196), F) * g) * (1 - edge) + np.array(rgb(255, 176, 96), F) * edge
	return over(over(img, flat(grow(m, 8), INK)), c)

def glint(img, cx, cy, r):  # a white star with four points on something precious, with a soft dark edge
	h, w = img.shape[:2]
	g = poly(w, h, [(cx + math.cos(math.pi * i / 4) * r * (1 if i % 2 == 0 else 0.2), cy + math.sin(math.pi * i / 4) * r * (1 if i % 2 == 0 else 0.2)) for i in range(8)])
	return over(over(img, flat(blur(grow(g, 5), 5) * 0.55, rgb(20, 40, 130))), flat(g, WHITE))
def shop(get):  # YOUR SHOP! The wall of a big shop full of goods, the proud owner beside it, three guests from behind exactly before the price tags
	W, H = 1920, 1080
	Y, X = np.mgrid[0:H, 0:W].astype(F) + 0.5
	img = get("shelves", True)
	violet = smooth(np.minimum(img[..., 0], img[..., 2]) - img[..., 1], 0.0, 0.04) * poly(W, H, [(115, 296), (287, 296), (287, 556), (115, 556)])  # the lamps of the shop make Bleepo Grape pale: violet again, its lines ...
	front = poly(W, H, [(131, 412), (164, 417), (198, 419), (231, 417), (266, 410), (268, 522), (260, 532), (198, 537), (139, 532), (129, 522)])  # ... and its front under the screen
	img = img * (1 - np.maximum(blur(violet, 1.2) * 0.9, blur(front, 1.2) * 0.62)[..., None] * np.array([0.12, 0.34, 0.0], F))
	light = np.clip(1 - np.hypot((X - 1560) / 620, (Y - 600) / 560), 0, 1)[..., None] * (X > 1182)[..., None] * 0.55  # the wall behind the owner shines
	img = img + (1 - img) * light
	dark = 0.55 * (1 - smooth(Y, 90, 300))[..., None]  # behind the word
	img = img * (1 - dark) + np.array(rgb(24, 20, 90), F) * dark
	for x, y, r in ((792, 338, 46), (300, 352, 40), (556, 402, 34), (1062, 322, 36), (560, 640, 36), (806, 676, 38), (284, 786, 32)): img = glint(img, x, y, r)
	img = sticker(img, place(get("owner"), W, H, 1545, 640, 1.18, 0, mid=(1012, 370)), 5, 18, 9, 16, 20, 0.5)
	return sticker(img, place(get("queue"), W, H, 424, 912, 0.74, 0, mid=(960, 402)), 4, 12, 7, 8, 12, 0.45)

def ramp(d, stops):  # colors from the inside to the outside: (how far, color), (how far, color) ...
	return np.stack([np.interp(d, [q[0] for q in stops], [q[1][c] for q in stops]) for c in range(3)], -1).astype(F)
def market(get):  # the whole town when the bell rings: the real one, only the sky behind it gets rays of evening light and the stage a white line, so that it is the big thing of the picture
	W, H = 1920, 1080
	Y, X = np.mgrid[0:H, 0:W].astype(F) + 0.5
	img = get("market", True)
	sky, free = [np.clip((get(n + "_w", True) - get(n + "_b", True)).mean(2) * 1.02, 0, 1) for n in ("market_sky", "market_stage")]  # 1 where nothing is before the sky, where nothing is before the wall behind the stage
	r = np.hypot(X - 960, Y - 430)
	k = burst(W, H, 960, 430, 20, (0, 0, 0), (1, 1, 1), 0.25, soft=2.5)[..., :1]
	new = ramp(r, [(0, rgb(255, 250, 205)), (260, rgb(255, 240, 170)), (560, rgb(255, 206, 134)), (900, rgb(255, 164, 130)), (1250, rgb(232, 124, 160))]) * (1 - k) \
		+ ramp(r, [(0, rgb(255, 242, 176)), (260, rgb(255, 216, 124)), (560, rgb(255, 178, 104)), (900, rgb(248, 134, 116)), (1250, rgb(206, 96, 158))]) * k
	c = smooth(img[..., 0], 0.79, 0.90) * smooth(img[..., 1], 0.76, 0.84) * (1 - smooth(Y, 212, 262)) * sky  # the clouds of the game stay
	c = np.maximum(c, 0.72 * (1 - grow(1 - grow(c, 11), 11)))[..., None] * 0.84
	new = new * (1 - c) + np.array(rgb(255, 245, 230), F) * c
	s = sky[..., None]
	old = np.clip(blur(img * s, 5) / np.maximum(blur(sky, 5)[..., None], 0.02), 0, 1)  # the color of the old sky at the edges of the things
	img = np.where(s > 0.99, new, np.clip(img + s * (new - old), 0, 1))
	front = 1 - free
	front[:, :634] = 0; front[:, 1286:] = 0  # only the stage, not the trees beside it
	low = free * (1 - smooth(Y, 575, 632))
	g = (np.clip(blur(front * (Y < 640), 46) * 1.5, 0, 1) * low * 0.55)[..., None]  # it shines
	img = img * (1 - g) + np.array(rgb(255, 242, 184), F) * g
	low[160:242, 922:998] = 0  # no line around the bell
	img = over(over(img, flat(grow(front, 13) * low, INK)), flat(grow(front, 8) * low, WHITE))
	img = img * 0.8 + smooth(img, 0, 1) * 0.2
	m = (img * np.array([0.3, 0.59, 0.11], F)).sum(-1, keepdims=True)
	img = np.clip(m + (img - m) * 1.05, 0, 1)
	return img * (1 - 0.15 * smooth(np.hypot((X - 960) / 1180, (Y - 480) / 820), 0.62, 1.15)[..., None] * np.array([1, 0.95, 0.8], F))

PICTURES = {"icon_a": icon_a, "icon_b": icon_b, "icon_c": icon_c, "question": question, "spot": spot, "stamp": stamp, "shop": shop, "market": market}
def snug(w, r=9):  # colored words: the narrow white gaps between two letters become dark, small holes in the white edge white, a word is one piece. Not for white letters, their corners would get round
	def close(m, r):
		p = r + 2  # beyond the edge of the picture there is nothing
		return smooth(1 - grow(1 - grow(np.pad(m, p), r), r), 0.4, 0.7)[p:-p, p:-p]
	d = w[..., 3] * (1 - smooth(w[..., :3].min(-1), 0.6, 0.95))
	full = close(d, r)
	gap = (grow(smooth(full - d, 0.04, 0.2), 9) * full)[..., None]  # 9 more points around it are dark anyway, the letters are further away
	ink = np.median(w[(w[..., 3] > 0.99) & (w[..., :3].max(-1) < 0.35)][:, :3], axis=0)  # the dark of these letters
	w = np.dstack([w[..., :3] * (1 - gap) + ink * gap, np.maximum(w[..., 3], gap[..., 0])]).astype(F)
	return stack(flat(close(w[..., 3], 12), WHITE), w)
def picture(name, folder, out, words=None):
	def get(n, plain=False): return load(os.path.join(folder, n + ".jpg")) if plain else cut(os.path.join(folder, n + "_b.jpg"), os.path.join(folder, n + "_w.jpg"))  # plain = one whole capture, a background
	img = PICTURES[name](get)
	if words: img = over(img, load(words, True) if name == "question" else snug(load(words, True)))
	icon = img.shape[0] == img.shape[1]
	base, kind = os.path.splitext(out)
	save(out, img, (512, 512) if icon else (1920, 1080)); save(base + "_small" + kind, img, (150, 150) if icon else (384, 216))
	if kind == ".png" and os.path.getsize(out) > 2950000:  # a picture full of small things: every color goes to the next even step (of 256), nobody sees that, and the file is a sixth smaller
		a = np.clip(img * 255 + 0.5, 0, 255).astype(int)
		save(out, np.where(a == 255, 255, (a + 1) // 2 * 2) / 255, (512, 512) if icon else (1920, 1080))
	kb = os.path.getsize(out) / 1024
	print("%s: %d KB%s" % (out, kb, "" if kb < 3000 else "   TOO BIG for the page (3 MB): give it a name with .jpg"))

# ---- THE OLD WAY ----
SW, SH = 1286, 764  # what screen_capture gives without the simulated screen
def vec(s): return np.array([float(q) for q in s.split(",")])
def look(eye, to):  # the axes of a camera like CFrame.lookAt: right, up, back
	back = eye - to
	back /= np.linalg.norm(back)
	right = np.cross([0, 1, 0], back)
	right /= np.linalg.norm(right)
	return np.stack([right, np.cross(back, right), back], 1)
def tan(fov): return math.tan(math.radians(fov) / 2)

def plan(eye, to, fov, w, h):
	t, wide = tan(fov), tan(fov) * w / h
	need = 1.2 * h / SH  # the small pictures are a bit sharper than the big one
	small = t / need
	side = small * SW / SH
	nx, ny = math.ceil(wide / side * 1.06), math.ceil(t / small * 1.06)
	small = max(t / ny * 1.06, wide / nx * 1.06 * SH / SW)  # as big as they may be so that they still overlap
	side = small * SW / SH
	r = look(eye, to)
	xs = [0] if nx == 1 else [-wide + side / 1.06 + i * (2 * wide - 2 * side / 1.06) / (nx - 1) for i in range(nx)]
	ys = [0] if ny == 1 else [-t + small / 1.06 + i * (2 * t - 2 * small / 1.06) / (ny - 1) for i in range(ny)]
	points = [eye + r @ np.array([x, y, -1.0]) * 20 for y in reversed(ys) for x in xs]
	zoom = math.degrees(math.atan(small)) * 2
	u, v = np.meshgrid(np.linspace(-1, 1, 97), np.linspace(-1, 1, 55))
	d = np.stack([u * wide, v * t, -np.ones_like(u)], -1) @ r.T
	while zoom < fov:  # the lower pictures lean apart: a little wider, until every point is on one of them
		seen = np.zeros(u.shape, bool)
		for point in points:
			q = d @ look(eye, point)
			s = tan(zoom) * 0.97
			seen |= (q[..., 2] < 0) & (abs(q[..., 0]) < -q[..., 2] * s * SW / SH) & (abs(q[..., 1]) < -q[..., 2] * s)
		if seen.all(): break
		zoom *= 1.02
	return zoom, points
def make(out, eye, to, fov, w, h, zoom, tiles):
	r = look(eye, to)
	t = tan(fov)
	u, v = np.meshgrid((np.arange(w) + 0.5) / w * 2 - 1, 1 - (np.arange(h) + 0.5) / h * 2)
	d = np.stack([u * t * w / h, v * t, -np.ones_like(u)], -1) @ r.T
	total, weight = np.zeros((h, w, 3), np.float32), np.zeros((h, w, 1), np.float32)
	for path, point in tiles:
		img = load(path) * 255
		sh, sw = img.shape[:2]
		q = d @ look(eye, point)
		z = np.where(q[..., 2] < -1e-6, -q[..., 2], np.inf)
		s = tan(zoom)
		x, y = (q[..., 0] / z / (s * sw / sh) + 1) / 2 * sw - 0.5, (1 - q[..., 1] / z / s) / 2 * sh - 0.5
		inside = np.minimum(np.minimum(x, sw - 1 - x), np.minimum(y, sh - 1 - y))
		k = np.where(np.isfinite(z), np.clip(inside / 24, 0, 1), 0)[..., None].astype(np.float32)  # soft edges, so no line can be seen
		x, y = np.clip(x, 0, sw - 1.001), np.clip(y, 0, sh - 1.001)
		x0, y0 = x.astype(int), y.astype(int)
		fx, fy = (x - x0)[..., None], (y - y0)[..., None]
		x1, y1 = np.minimum(x0 + 1, sw - 1), np.minimum(y0 + 1, sh - 1)
		c = (img[y0, x0] * (1 - fx) + img[y0, x1] * fx) * (1 - fy) + (img[y1, x0] * (1 - fx) + img[y1, x1] * fx) * fy
		total += (c * k).astype(np.float32)
		weight += k
	bare = int((weight < 1e-3).sum())
	pic = np.clip(total / np.maximum(weight, 1e-3) + 0.5, 0, 255).astype(np.uint8)
	subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (w, h), "-i", "-", out], input=pic.tobytes(), check=True)
	print("%s: %d x %d from %d pictures, %d points without a picture" % (out, w, h, len(tiles), bare))
def half(left, right, out, size, lean, zig):
	l, r = load(left) * 255, load(right) * 255
	h, w = l.shape[:2]
	x, y = np.meshgrid(np.arange(w) + 0.5, np.arange(h) + 0.5)
	wave = np.abs((y / h * 5) % 1 * 2 - 1) * 2 - 1  # five teeth from top to bottom
	d = (x - w / 2 - math.tan(math.radians(lean)) * (h / 2 - y) - wave * zig * w) / w  # how far right of the crack, as a part of the picture
	def step(edge): return np.clip((d - edge) * w + 0.5, 0, 1)[..., None]
	white, ink = 0.011, 0.018
	pic = l
	for edge, color in ((-ink, (24, 17, 54)), (-white, (255, 255, 255)), (white, (24, 17, 54)), (ink, None)):
		pic = pic * (1 - step(edge)) + (r if color is None else np.array(color, np.float32)) * step(edge)
	pic = np.clip(pic + 0.5, 0, 255).astype(np.uint8)
	subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (w, h), "-i", "-", "-vf", "scale=%d:%d:flags=lanczos" % (size, size * h // w), out], input=pic.tobytes(), check=True)
	print("%s: %d x %d" % (out, size, size * h // w))

if __name__ == "__main__":
	a = sys.argv[1:]
	if not a: sys.exit("what shall I make? The head of this file says it")
	if a[0] in PICTURES: picture(*a[:4])
	elif a[0] == "cut": save(a[3], cut(a[1], a[2]))
	elif a[0] == "half":
		half(a[1], a[2], a[3], int(a[4]) if len(a) > 4 else 512, float(a[5]) if len(a) > 5 else 9, float(a[6]) if len(a) > 6 else 0.028)
	elif a[0] == "plan":
		fov, w, h = (float(a[3]) if len(a) > 3 else 70), (int(a[4]) if len(a) > 4 else 1920), (int(a[5]) if len(a) > 5 else 1080)
		zoom, points = plan(vec(a[1]), vec(a[2]), fov, w, h)
		print("zoom %.3f" % zoom)
		for p in points: print("%.4f,%.4f,%.4f" % tuple(p))
	elif a[0] == "make":
		out, eye, to, fov, w, h, zoom = a[1], vec(a[2]), vec(a[3]), float(a[4]), int(a[5]), int(a[6]), float(a[7])
		rest = a[8:]
		make(out, eye, to, fov, w, h, zoom, [(rest[i], vec(rest[i + 1])) for i in range(0, len(rest), 2)])
	else: sys.exit("I do not know " + a[0])
