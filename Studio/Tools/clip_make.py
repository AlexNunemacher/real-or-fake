"""REAL OR FAKE - makes a short video "WHICH ONE IS FAKE?" for TikTok and YouTube Shorts: 1080 x 1920, 30 pictures a second.

    python clip_make.py plan.json out.mp4            (the Python of Blender has numpy, ffmpeg has to be in the PATH)
    python clip_make.py plan.json out.png 6.4        only the picture of second 6.4, to look at

plan.json:
    {
      "rows": ["real.mp4", "fake.mp4", "real.mp4", "real.mp4"],  recordings or pictures of the things. Four stand two by two and have numbers: the best way, every thing is big and people can
                                                      write "3!". Two or three lie one above the other: only for something wide
      "from": [0, 0, 4, 2],                           begin each recording at this second. The same recording twice looks like two things when they begin at different seconds
      "fake": 1,                                      which one is the fake, counted from 0. The last of four only when its mistake is not at the right edge: there the buttons of the apps begin
      "cut": [0.5, 0.4, 0.4],                         what we see of all of them: the middle (x, y) and the width, in parts of the recording. Four: at most 0.6 wide, 3 rows: at least 0.55
      "flaw": [0.50, 0.24, 0.07],                     where the mistake is in the recording of the fake: x, y (0 to 1) and how big (part of its height)
      "zoom": 1.9,                                    how close we go at the end
      "count": 5,                                     so many seconds to think
      "back": "studs.png",                            what lies above and below, 1080 x 1920
      "folder": "words/",                             the words and stamps as png with alpha: name, hook, 1 to 5, fake, real, why, ask (page_words.ps1 -In none:... makes them)
      "at": { "why": [0.5, 0.6] },                    other places than usual (part of the whole picture)
      "rounds": [ { ... }, { ... } ],                 several rounds in one video. Each one has its own rows, fake, cut, flaw, count, folder, the rest it takes from the plan.
                                                      "level": "level1" = this word stands in the corner,  "quick": true = the answer comes and goes faster,
                                                      "open": true = no answer! Instead the word "ask" stands in the middle. For the last round: people write what they think
      "sound": true                                   ticking, the hit of the stamp and a bell, all calculated here: nobody else has rights to it. The sounds of
                                                      the game itself belong to Roblox's library and may only be used inside Roblox
    }

What one sees: the question on top all the time - numbers run down - the stamp comes down on the fake, bricks fly - its window grows, a ring shows the mistake - and back to the beginning,
so that it runs round and round. The name of the game stands below all the time: nobody can click on a link there, they have to look for it on Roblox.
Nothing important lies at the very top (130 points), in the lowest quarter (484 points) or at the right edge: there the apps put their own words and buttons.
"""
import json, os, subprocess, sys, wave
import numpy as np

W, H, FPS = 1080, 1920, 30
TOP, LOW = 280, 1270  # the rows lie between these two lines, the question above them, the name of the game below. Both end above y 1436, there the text of a post can begin
INK, WHITE, RED, GOLD = np.array([27, 20, 64.0]), np.array([255, 255, 255.0]), np.array([255, 59, 59.0]), np.array([255, 210, 63.0])
WIDEST = {"name": 520, "hook": 860, "fake": 560, "real": 300, "why": 720, "ask": 760, "level": 280}  # a longer text gets smaller


def raw(args, shape):
    out = subprocess.run(["ffmpeg", "-v", "error", *args, "-"], capture_output=True, check=True).stdout
    return np.frombuffer(out, np.uint8).reshape(shape)


def size_of(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=p=0", path], capture_output=True, check=True, text=True).stdout
    return [int(n) for n in out.strip().split(",")[:2]]


class Reel:
    """one recording, picture after picture. Never all of them at once: that would be gigabytes"""
    def __init__(self, path, start, part, wide=W):
        self.still = path.lower().endswith((".png", ".jpg", ".jpeg"))
        self.path, self.start = path, start
        w, h = size_of(path)
        self.w = int(round(wide / part / 2)) * 2  # the whole recording, so big that the wished part of it is as wide as its place
        self.h = int(round(self.w * h / w / 2)) * 2
        see = f"scale={self.w}:{self.h}:flags=lanczos"
        self.p = subprocess.Popen(["ffmpeg", "-v", "error", "-threads", "2", *(() if self.still else ("-ss", str(start))), "-i", path, "-map", "0:v:0", "-vf", see if self.still else f"fps={FPS},{see}",
                                   "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE, stdin=subprocess.DEVNULL)
        self.n, self.img = -1, None

    def fine(self, n, k):
        """the picture n once more, k times as big, made from the recording itself: for the closer look at the end"""
        w, h = int(self.w * k / 2) * 2, int(self.h * k / 2) * 2
        see = f"scale={w}:{h}:flags=lanczos"
        return raw([*(() if self.still else ("-ss", str(self.start))), "-i", self.path, "-map", "0:v:0", "-vf", see if self.still else f"fps={FPS},select='gte(n,{n})',{see}", "-frames:v", "1",
                    "-f", "rawvideo", "-pix_fmt", "rgb24"], (h, w, 3))

    def at(self, n):
        size = self.w * self.h * 3
        while self.n < n:
            data = self.p.stdout.read(size)
            if len(data) < size:  # it is over: the last picture stays
                self.n = 1 << 30
                assert self.img is not None, "no picture in the recording"
            else:
                self.img, self.n = np.frombuffer(data, np.uint8).reshape(self.h, self.w, 3), self.n + 1
        return self.img

    def end(self):
        self.p.kill(); self.p.stdout.close(); self.p.wait()


def sprite(path):
    w, h = size_of(path)
    a = raw(["-i", path, "-f", "rawvideo", "-pix_fmt", "rgba"], (h, w, 4)).astype(np.float32)
    rows, cols = np.where(a[..., 3].max(1) > 0)[0], np.where(a[..., 3].max(0) > 0)[0]
    a = a[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1]
    a[..., :3] *= a[..., 3:] / 255  # premultiplied: no dark or light fringe when it is scaled
    return a


def sample(img, x, y):
    """bilinear, x and y in points of img. Outside: the edge"""
    h, w = img.shape[:2]
    x, y = np.clip(x, 0, w - 1.001), np.clip(y, 0, h - 1.001)
    x0, y0 = x.astype(np.int32), y.astype(np.int32)
    fx, fy = (x - x0).astype(np.float32)[None, :, None], (y - y0).astype(np.float32)[:, None, None]
    a, b = img[y0].astype(np.float32), img[y0 + 1].astype(np.float32)
    top, low = a[:, x0] * (1 - fx) + a[:, x0 + 1] * fx, b[:, x0] * (1 - fx) + b[:, x0 + 1] * fx
    return top * (1 - fy) + low * fy


def look(img, x, y, k, wide, high, deep=0.5):
    """a picture of wide x high out of a recording: x, y (0 to 1) comes to lie in the middle and so far down as deep says, k times as big. It never looks over the edge.
    Also says where the upper left corner lies in the recording"""
    h, w = img.shape[:2]
    k = max(k, high / h, wide / w)
    left, top = float(np.clip(x * w - wide / k / 2, 0, w - wide / k)), float(np.clip(y * h - high / k * deep, 0, h - high / k))
    if abs(k - 1) < 0.0001:
        a, b = min(int(round(top)), h - high), min(int(round(left)), w - wide)
        return img[a:a + high, b:b + wide].astype(np.float32), left, top, 1.0
    return sample(img, left + np.arange(wide) / k, top + np.arange(high) / k), left, top, k


def put(frame, s, cx, cy, k=1.0, alpha=1.0):
    """lays a sprite on the picture, its middle at cx, cy in points"""
    if alpha <= 0 or k <= 0.02:
        return
    h, w = max(int(s.shape[0] * k), 2), max(int(s.shape[1] * k), 2)
    if abs(k - 1) > 0.001:
        step = max(int(1 / k), 1)
        s = sample(s[::step, ::step], *(np.arange(n) / k / step for n in (w, h)))
    x, y = int(round(cx - w / 2)), int(round(cy - h / 2))
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, W), min(y + h, H)
    if x1 <= x0 or y1 <= y0:
        return
    q = s[y0 - y:y1 - y, x0 - x:x1 - x] * alpha
    frame[y0:y1, x0:x1] = frame[y0:y1, x0:x1] * (1 - q[..., 3:] / 255) + q[..., :3]


def ring(frame, cx, cy, r, width, color, part=1.0, alpha=1.0):
    """a ring, or a part of it that begins at the top and runs with the clock"""
    m = int(r + width + 3)
    x0, y0, x1, y1 = max(int(cx) - m, 0), max(int(cy) - m, 0), min(int(cx) + m, W), min(int(cy) + m, H)
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    d = np.hypot(xx - cx, yy - cy)
    a = np.clip(width / 2 + 0.5 - np.abs(d - r), 0, 1) * alpha
    if part < 1:
        a *= (np.arctan2(xx - cx, cy - yy) % (2 * np.pi)) <= part * 2 * np.pi
    frame[y0:y1, x0:x1] = frame[y0:y1, x0:x1] * (1 - a[..., None]) + color * a[..., None]


def disc(frame, cx, cy, r, color):
    m = int(r + 2)
    y0, x0 = int(cy) - m, int(cx) - m
    yy, xx = np.mgrid[y0:y0 + 2 * m, x0:x0 + 2 * m].astype(np.float32)
    a = np.clip(r + 0.5 - np.hypot(xx - cx, yy - cy), 0, 1)[..., None]
    frame[y0:y0 + 2 * m, x0:x0 + 2 * m] = frame[y0:y0 + 2 * m, x0:x0 + 2 * m] * (1 - a) + color * a


def ease(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def pop(t, long=0.18, big=1.35):  # comes in big and settles
    return 1 + (big - 1) * (1 - min(t / long, 1)) ** 2


class Clip:
    def __init__(self, plan):
        self.plan, self.count = plan, plan.get("count", 5)
        self.quick, self.open = plan.get("quick", False), plan.get("open", False)
        self.begin = plan.get("hook", 0.8)  # so long nothing counts yet
        self.hit = self.begin + self.count  # the stamp
        self.why, self.ask = self.hit + (0.55 if self.quick else 1.0), self.hit + (0 if self.open else 2.9)
        self.long = self.hit + (2.2 if self.open else 2.5 if self.quick else 4.9)
        self.home = self.long - (0.25 if self.open else 0.4)  # from here everything goes back to the beginning
        self.reels = None  # the recordings are opened with the first picture and closed at the end
        self.n, self.fake = len(plan["rows"]), plan["fake"]
        self.four, self.near = self.n == 4, None
        self.wide, self.high = (W // 2, (LOW - TOP) // 2) if self.four else (W, (LOW - TOP) // self.n)
        self.cells = [(i % 2 * self.wide, TOP + i // 2 * self.high) if self.four else (0, TOP + i * self.high) for i in range(self.n)]  # the upper left corner of every thing
        self.back = raw(["-i", plan["back"], "-vf", f"scale={W}:{H}", "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24"], (H, W, 3)).astype(np.float32)
        folder = plan["folder"]
        self.s = {n[:-4]: sprite(os.path.join(folder, n)) for n in os.listdir(folder) if n.endswith(".png")}
        self.fit = {n: min(1, WIDEST.get(n, W) / s.shape[1]) for n, s in self.s.items()}
        chance = np.random.default_rng(3)  # the bricks that fly: direction, speed, size, which color
        self.bricks = [(a, v, s, u) for a, v, s, u in zip(chance.uniform(-np.pi, 0, 70), chance.uniform(300, 1500, 70), chance.integers(14, 40, 70), chance.uniform(0, 1, 70))]
        self.colors = None

    def end(self):
        for reel in self.reels or ():
            reel.end()
        self.reels, self.near = None, None

    def word(self, f, name, x, y, k=1.0, alpha=1.0):
        put(f, self.s[name], x, y, k * self.fit[name], alpha)

    def place(self, name, x, y):
        q = self.plan.get("at", {}).get(name)
        return (q[0] * W, q[1] * H) if q else (x, y)

    def burst(self, f, q, x, y):
        """the bricks of the fake fly away"""
        for i, (a, v, s, u) in enumerate(self.bricks):
            bx, by = x + np.cos(a) * v * q, y + np.sin(a) * v * q + 1900 * q * q
            s = int(s * (1 - 0.35 * q))
            x0, y0 = int(bx - s / 2), int(by - s / 2)
            if x0 < 0 or y0 < TOP or x0 + s > W or y0 + s > H:
                continue
            color = self.colors[int(u * (len(self.colors) - 1))]
            f[y0:y0 + s, x0:x0 + s] = color * 0.62
            f[y0:y0 + int(s * 0.86), x0:x0 + int(s * 0.86)] = color
            f[y0:y0 + max(s // 7, 2), x0:x0 + int(s * 0.86)] = color + (255 - color) * 0.35

    def picture(self, t):
        cut = self.plan.get("cut", [0.5, 0.5, 1.0])
        if self.reels is None:
            start = self.plan.get("from", [0] * self.n)
            self.reels = [Reel(path, start[i], cut[2], self.wide) for i, path in enumerate(self.plan["rows"])]
        f = self.back.copy()
        fx, fy, fr = self.plan["flaw"]
        back = ease((t - self.home) / (self.long - self.home))  # 0 to 1 at the very end
        near = 0 if self.open else ease((t - self.why) / (0.3 if self.quick else 0.45)) * (1 - back)
        left_, mine = self.cells[self.fake]
        # the window of the fake grows: over all four, or over one neighbour when there are three
        grown = self.high * 2 if self.n > 2 else self.high
        upper = TOP if self.four else min(mine, LOW - grown) if self.n > 2 else mine
        x0, y0 = int(round(left_ * (1 - near))), int(round(mine + (upper - mine) * near))
        wide, high = int(round(self.wide + (W - self.wide) * near)), int(round(self.high + (grown - self.high) * near))
        stands = min(t, self.hit)  # with the stamp everything stands still: so the ring fits
        order = [i for i in range(self.n) if i != self.fake] + [self.fake]
        for i in order:
            img = self.reels[i].at(0 if self.reels[i].still else int(stands * FPS + 1e-6))
            if i != self.fake:
                x, y = self.cells[i]
                f[y:y + self.high, x:x + self.wide] = look(img, cut[0], cut[1], 1, self.wide, self.high)[0]
                if not self.four:
                    f[y - 5:y + 5] = WHITE
                continue
            if self.colors is None and t >= self.hit:  # the bricks have the colors of the thing in the middle
                h, w = img.shape[:2]
                a = img[int((cut[1] - 0.12) * h):int((cut[1] + 0.12) * h):9, int((cut[0] - 0.07) * w):int((cut[0] + 0.07) * w):9].reshape(-1, 3).astype(np.float32)
                self.colors = a[np.random.default_rng(5).permutation(len(a))[:40]]
            k = 1 + (self.plan.get("zoom", 1.9) - 1) * near
            if k > 1.2:  # sharp: the same picture again, bigger
                if self.near is None:
                    most = min(self.plan.get("zoom", 1.9), 2.6)
                    self.near = (self.reels[i].fine(0 if self.reels[i].still else int(self.hit * FPS + 1e-6), most), most)
                img, k = self.near[0], k / self.near[1]
            see, left, top, k = look(img, cut[0] + (fx - cut[0]) * near, cut[1] + (fy - cut[1]) * near, k, wide, high, 0.5 - 0.08 * near)
            f[y0:y0 + high, x0:x0 + wide] = see
            spot = ((fx * img.shape[1] - left) * k + x0, (fy * img.shape[0] - top) * k + y0, fr * img.shape[0] * k)
        if self.four and near < 0.999:  # the white cross between the four, and the frame of the fake while it grows over it
            m = (TOP + LOW) // 2
            if near == 0:
                f[m - 5:m + 5] = WHITE; f[TOP:LOW, W // 2 - 5:W // 2 + 5] = WHITE
            else:
                for x in (x0, x0 + wide):
                    f[y0:y0 + high, max(x - 5, 0):min(x + 5, W)] = WHITE
        for y in (y0, y0 + high):
            f[y - 5:y + 5, x0:x0 + wide] = WHITE
        for y in (TOP, LOW - (LOW - TOP) % self.n if not self.four else LOW):
            f[y - 10:y + 10] = INK
            f[y - 5:y + 5] = WHITE
        if self.four:  # the numbers, away from the clock and the word LEVEL in the middle. Number 4 not at the right edge: there lie the buttons of the apps
            for i, (x, y) in enumerate(self.cells):
                x, y = x + (self.wide - 66 if i == 1 else 66), y + (66 if i < 2 else self.high - 66)
                if near == 0 or not (x0 - 50 < x < x0 + wide + 50 and y0 - 50 < y < y0 + high + 50):
                    disc(f, x, y, 48, WHITE); disc(f, x, y, 42, INK)
                    self.word(f, str(i + 1), x, y, 0.42)

        s = self.s["hook"]
        first = self.plan.get("first", True)  # in a later round the question stands there already
        self.word(f, "hook", *self.place("hook", W / 2, TOP - 24 - s.shape[0] * self.fit["hook"] / 2), pop(t, 0.25, 1.12) if first else 1)
        s = self.s["name"]
        self.word(f, "name", *self.place("name", W / 2, LOW + 26 + s.shape[0] * self.fit["name"] / 2))
        if "level" in self.plan:
            s = self.s[self.plan["level"]]
            x, y = self.place("level", W / 2, TOP + 56) if self.four else self.place("level", 0.82 * W, TOP + 52)
            put(f, s, x, y, pop(t, 0.2, 1.5) * min(1, WIDEST["level"] / s.shape[1]), 1 - near)

        if t < self.begin:
            pass
        elif t < self.hit:
            left = self.hit - t
            n = int(np.ceil(left - 1e-6))
            x, y = self.place("count", (0.5 if self.four else 0.145) * W, (TOP + LOW) / 2)  # where it hides nothing: between the four, or at the side
            grow = pop(t - self.begin, 0.15, 0.3)
            disc(f, x, y, 92 * grow, WHITE); disc(f, x, y, 85 * grow, INK)
            ring(f, x, y, 73 * grow, 13, GOLD, left / self.count)
            self.word(f, str(n), x, y, 0.82 * pop(n - left, 0.16, 1.5))
        elif self.open:
            self.word(f, "ask", *self.place("ask", W / 2, (TOP + LOW) / 2), pop(t - self.hit), 1 - back)
        else:
            q, stay = t - self.hit, 1 - back
            # the stamp comes down, stays, then makes room for the mistake
            small = ease((t - self.why) / 0.35)
            land = 0.12
            size = 2.6 - 1.6 * min(q / land, 1) ** 2 if q < land else 1 - 0.48 * small
            x, y = self.place("fake", left_ + self.wide / 2, mine + self.high / 2)
            tx, ty = self.place("corner", 0.17 * W, y0 + 76)
            if land < q < land + 0.9:
                self.burst(f, q - land, x, y)
            self.word(f, "fake", x + (tx - x) * small, y + (ty - y) * small, size, min(q / 0.05, 1) * stay)
            if q > 0.4:
                for i, (x, y) in enumerate(self.cells):
                    if i != self.fake and not (y < y0 + high - 20 and y + self.high > y0 + 20 and near > 0.02):  # not where the grown window lies over it
                        self.word(f, "real", *((x + self.wide / 2, y + self.high / 2) if self.four else self.place("real", 0.16 * W, y + 70)), pop(q - 0.4, 0.16, 1.6), stay)
            if t > self.why + 0.3:  # the ring lies where the mistake is now, after going closer
                r = spot[2] * (1 + 0.05 * np.sin((t - self.why) * 9)) * pop(t - self.why - 0.3, 0.2, 1.8)
                ring(f, spot[0], spot[1], r, 30, WHITE, alpha=stay); ring(f, spot[0], spot[1], r, 18, RED, alpha=stay)
                self.word(f, "why", *(self.place("why", W / 2, y0 + 0.765 * high) if self.four else self.place("why", 0.47 * W, y0 + 0.84 * high)), pop(t - self.why - 0.3), stay)
            if t > self.ask and "ask" in self.s and not self.quick:
                free = [i for i in range(self.n) if TOP + (i + 0.5) * self.high < y0 or TOP + (i + 0.5) * self.high > y0 + high]
                self.word(f, "ask", *self.place("ask", W / 2, TOP + (1.81 if self.four else (free or [0])[0] + 0.72) * self.high), pop(t - self.ask), stay)
            if q > land:
                # everything shakes, a short flash
                e = max(0.0, 1 - (q - land) / 0.35)
                if e > 0:
                    dx, dy = int(16 * e * np.sin(q * 95)), int(14 * e * np.cos(q * 80))
                    f = np.roll(f, (dy, dx), (0, 1))
                glow = max(0.0, 0.5 * (1 - (q - land) / 0.12))
                f += (255 - f) * glow
        return np.clip(f, 0, 255).astype(np.uint8)


class Rounds:
    """several rounds, one after the other. Only the recordings of the one that runs are open"""
    def __init__(self, plan):
        self.parts, self.long = [], 0.0
        for i, q in enumerate(plan["rounds"]):
            c = Clip({**{k: v for k, v in plan.items() if k != "rounds"}, "first": i == 0, **q})
            self.parts.append((self.long, c))
            self.long += round(c.long * FPS) / FPS

    def picture(self, t):
        now = [q for q in self.parts if t + 1e-6 >= q[0]][-1]
        for q in self.parts:
            if q is not now:
                q[1].end()
        return now[1].picture(t - now[0])

    def end(self):
        for q in self.parts:
            q[1].end()


RATE = 48000


def noises(clip):
    """the sounds of the video, one channel, -1 to 1"""
    if isinstance(clip, Rounds):
        out = np.zeros(int(clip.long * RATE) + RATE, np.float32)
        for at, c in clip.parts:
            one = noises(c)
            out[int(at * RATE):int(at * RATE) + len(one)] += one
        return out[:int(clip.long * RATE)]
    a = np.zeros(int(clip.long * RATE), np.float32)
    chance = np.random.default_rng(7)

    def add(at, wave_, loud):
        i = int(at * RATE)
        n = min(len(wave_), len(a) - i)
        if n > 0:
            a[i:i + n] += wave_[:n] * loud

    def tone(freqs, long, fall, parts=(1.0,)):
        t = np.arange(int(long * RATE)) / RATE
        out = sum(p * np.sin(2 * np.pi * f * t) for f, p in zip(freqs, parts))
        return (out * np.exp(-t / fall) * np.minimum(t / 0.002, 1)).astype(np.float32)

    def slide(f0, f1, long, fall):
        t = np.arange(int(long * RATE)) / RATE
        f = f1 + (f0 - f1) * np.exp(-t * 14)
        return (np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / fall) * np.minimum(t / 0.002, 1)).astype(np.float32)

    def hiss(long, soft):  # noise, soft = so many points are averaged
        n = int(long * RATE)
        x = chance.standard_normal(n + soft).astype(np.float32)
        c = np.cumsum(x)
        return (c[soft:] - c[:-soft]) / np.sqrt(soft)

    def bubble(at, loud=0.42):
        t = np.arange(int(0.09 * RATE)) / RATE
        add(at, (np.sin(2 * np.pi * (380 * t + 3400 * t * t)) * np.sin(np.pi * t / 0.09)).astype(np.float32), loud)

    bubble(0.02)
    for i in range(clip.count):  # a wooden clock, the last two seconds twice as fast
        hurry = i >= clip.count - 2
        for half in (0, 0.5) if hurry else (0,):
            high = 1.12 if hurry else 1.0
            add(clip.begin + i + half, tone((1150 * high, 1890 * high), 0.12, 0.022, (1.0, 0.5)), 0.5)
    if clip.open:  # nobody says what it was
        bubble(clip.hit); bubble(clip.hit + 0.16, 0.5)
        return np.tanh(a * 1.1)
    rise = min(1.4, clip.hit)
    up = hiss(rise, 6) * np.linspace(0, 1, int(rise * RATE)) ** 2  # it gets louder, then a tiny silence, then the hit
    add(clip.hit - rise - 0.05 if rise < clip.hit - 0.05 else 0, up, 0.055)
    hit = clip.hit + 0.12
    add(hit, slide(170, 46, 0.7, 0.17), 0.95)
    burst = hiss(0.22, 3)
    add(hit, burst * np.exp(-np.arange(len(burst)) / RATE / 0.035), 0.20)
    for i, at in enumerate(np.sort(chance.uniform(0.08, 0.75, 14))):  # the bricks fall down
        add(hit + at, tone((chance.uniform(700, 1500),), 0.05, 0.010), 0.16 * (1 - at))
    add(clip.hit + 0.42, tone((988, 1976, 2964), 0.9, 0.24, (1.0, 0.35, 0.12)), 0.20)
    add(clip.hit + 0.52, tone((1319, 2638), 0.9, 0.26, (1.0, 0.3)), 0.20)
    bubble(clip.why + 0.3)
    add(clip.why + 0.37, slide(240, 150, 0.3, 0.1), 0.35)
    if "ask" in clip.s and not clip.quick:
        bubble(clip.ask)
    return np.tanh(a * 1.1)


def main():
    plan = json.load(open(sys.argv[1], encoding="utf-8"))
    clip, out = Rounds(plan) if "rounds" in plan else Clip(plan), sys.argv[2]
    if out.endswith(".png"):
        p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-i", "-", "-frames:v", "1", out], stdin=subprocess.PIPE)
        p.communicate(clip.picture(float(sys.argv[3])).tobytes())
        clip.end()
        return
    sound, extra = out + ".wav", ["-an"]
    if plan.get("sound", True):
        with wave.open(sound, "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
            f.writeframes((noises(clip) * 32000).astype(np.int16).tobytes())
        extra = ["-c:a", "aac", "-b:a", "160k", "-ac", "2", "-shortest"]
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", *(["-i", sound] if len(extra) > 1 else []), *extra,
                          "-c:v", "libx264", "-preset", "medium", "-crf", str(plan.get("crf", 21)), "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-threads", "4", out], stdin=subprocess.PIPE)
    n = int(clip.long * FPS)
    for i in range(n):
        p.stdin.write(clip.picture(i / FPS).tobytes())
    p.stdin.close()
    p.wait()
    clip.end()
    if os.path.exists(sound):
        os.remove(sound)
    print(f"{out}: {n / FPS:.1f} s, {os.path.getsize(out) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
