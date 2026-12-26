# REAL OR FAKE - makes one sharp picture out of several zoomed ones. Studio gives us pictures of only 1286 x 764, a picture for the Roblox page has 1920 x 1080.
# All of them are taken from the same place, each one looks a little to another side. So nothing is guessed: every point of the big picture is looked up in the small ones.
#
#   python page_stitch.py plan  x,y,z  x,y,z  [fov 70] [wide 1920] [high 1080]
#          where the camera stands and where it looks -> the zoom and the points to look at for the small pictures. In Edit:
#          workspace.CurrentCamera.FieldOfView = <zoom>, then one screen_capture for every point, afterwards FieldOfView = 70 again
#   python page_stitch.py make  out.png  x,y,z  x,y,z  fov wide high  zoom  picture1 x,y,z  picture2 x,y,z ...
#          each picture with the point it looked at. Needs ffmpeg
#   python page_stitch.py half  real.png  fake.png  out.png  [size 512]  [lean 9]  [zigzag 0.028]
#          for the icon: the left half of one picture and the right half of the other, with a white crack between them. Both must have the same size
# Run it with the Python of Blender (it has numpy) and with -I -B.
import sys, subprocess, math
import numpy as np

SW, SH = 1286, 764  # what screen_capture gives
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

def load(path):
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
	size = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=p=0", path], capture_output=True, text=True, check=True).stdout.strip().split(",")
	w, h = int(size[0]), int(size[1])
	return np.frombuffer(raw, np.uint8).reshape(h, w, 3).astype(np.float32)

def make(out, eye, to, fov, w, h, zoom, tiles):
	r = look(eye, to)
	t = tan(fov)
	u, v = np.meshgrid((np.arange(w) + 0.5) / w * 2 - 1, 1 - (np.arange(h) + 0.5) / h * 2)
	d = np.stack([u * t * w / h, v * t, -np.ones_like(u)], -1) @ r.T
	total, weight = np.zeros((h, w, 3), np.float32), np.zeros((h, w, 1), np.float32)
	for path, point in tiles:
		img = load(path)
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
	l, r = load(left), load(right)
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

a = sys.argv[1:]
if a[0] == "half":
	half(a[1], a[2], a[3], int(a[4]) if len(a) > 4 else 512, float(a[5]) if len(a) > 5 else 9, float(a[6]) if len(a) > 6 else 0.028)
elif a[0] == "plan":
	fov, w, h = (float(a[3]) if len(a) > 3 else 70), (int(a[4]) if len(a) > 4 else 1920), (int(a[5]) if len(a) > 5 else 1080)
	zoom, points = plan(vec(a[1]), vec(a[2]), fov, w, h)
	print("zoom %.3f" % zoom)
	for p in points: print("%.4f,%.4f,%.4f" % tuple(p))
else:
	out, eye, to, fov, w, h, zoom = a[1], vec(a[2]), vec(a[3]), float(a[4]), int(a[5]), int(a[6]), float(a[7])
	rest = a[8:]
	make(out, eye, to, fov, w, h, zoom, [(rest[i], vec(rest[i + 1])) for i in range(0, len(rest), 2)])
