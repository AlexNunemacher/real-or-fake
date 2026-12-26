# REAL OR FAKE - measures the sounds that Tools/SoundLab.luau has fetched (Studio/Export/sounds). Nothing is played.
# Run with the Python of Blender, it has numpy:   python -I sound_lab.py <folder> [measure | pictures | mix] [names ...]
#   wav       makes <name>.wav out of the parts (measure and pictures do it by themselves when it is missing)
#   measure   one line per sound: how long, when it begins, how loud, how much of it a phone can play
#   pictures  waveform and spectrum of every sound in one picture each (needs ffmpeg)
#   mix       every sound of SoundList.luau as a new player hears it: all its parts together, with volume, speed, from, after, long, and the loudness of the settings.
#             "aim" = how loud a sound of its kind should be (AIM below), "volume x" = multiply the volumes of its parts with this and it is so loud
# Loudness: LUFS as in broadcasting (K-weighting of ITU BS.1770). For short sounds "fast" counts (like the needle of a sound level meter), "phone" is the same without
# everything below 350 Hz: small loudspeakers cannot play that. "whole" is the loudness of long recordings and of music.
import sys, os, glob, base64, wave, re, subprocess, json
import numpy as np

folder = sys.argv[1]
what = sys.argv[2] if len(sys.argv) > 2 else "measure"
only = sys.argv[3:]

def rates():
    out = {}
    for f in glob.glob(os.path.join(folder, "index*.txt")):
        for line in open(f, encoding="utf-8"):
            q = line.rstrip("\n").split("\t")
            if len(q) == 5: out[q[0]] = (int(q[1]), float(q[2]), int(q[3]), int(q[4]))
    return out

def load(name, info):
    path = os.path.join(folder, name + ".wav")
    if os.path.exists(path):
        with wave.open(path) as w: return np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(np.float64) / 32768, w.getframerate()
    data = b"".join(base64.b64decode(open(os.path.join(folder, "%s_%03d.txt" % (name, i))).read()) for i in range(info[3]))
    save(path, np.frombuffer(data, "<i2").astype(np.float64) / 32768, info[2])
    return np.frombuffer(data, "<i2").astype(np.float64) / 32768, info[2]

def save(path, x, rate):
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())

def weigh(x, rate): # K-weighting: what the ear hears. Done over the spectrum, that is quick
    n = len(x) + rate // 2
    f = np.fft.rfftfreq(n, 1 / rate)
    z = np.exp(-2j * np.pi * f / rate)
    def shelf():
        f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
        K = np.tan(np.pi * f0 / rate); Vh = 10 ** (G / 20); Vb = Vh ** 0.4996667741545416; a0 = 1 + K / Q + K * K
        b = [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0]
        a = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
        return (b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z)
    def high():
        f0, Q = 38.13547087602444, 0.5003270373238773
        K = np.tan(np.pi * f0 / rate); a0 = 1 + K / Q + K * K
        a = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
        return (1 - 2 * z + z * z) / (a[0] + a[1] * z + a[2] * z * z)
    return np.fft.irfft(np.fft.rfft(x, n) * shelf() * high(), n)[: len(x)]

def db(v): return 20 * np.log10(max(v, 1e-9))
def loud(k, rate, seconds): # the loudest window of this length, in LUFS (one channel)
    n = int(rate * seconds)
    e = np.concatenate([[0], np.cumsum(np.concatenate([np.zeros(n // 2), k, np.zeros(n)]) ** 2)])
    return -0.691 + 10 * np.log10(max((e[n:] - e[:-n]).max() / n, 1e-12))
def whole(k, rate): # integrated, with the gates of the norm
    n, s = int(rate * 0.4), int(rate * 0.1)
    if len(k) < n: return loud(k, rate, 0.4)
    e = np.concatenate([[0], np.cumsum(k ** 2)])
    p = np.array([(e[i + n] - e[i]) / n for i in range(0, len(k) - n + 1, s)])
    l = -0.691 + 10 * np.log10(np.maximum(p, 1e-12))
    p = p[l > -70]
    if not len(p): return -70.0
    gate = -0.691 + 10 * np.log10(p.mean()) - 10
    q = p[-0.691 + 10 * np.log10(np.maximum(p, 1e-12)) > gate]
    return -0.691 + 10 * np.log10(q.mean())

def fast(k, rate, tau=0.125): # like the needle of a sound level meter on "fast": what a short sound really feels like
    e = np.concatenate([k, np.zeros(rate // 4)]) ** 2; step = 16
    e = e[: len(e) // step * step].reshape(-1, step).mean(1); a = np.exp(-step / (tau * rate)); y = best = 0.0
    for v in e:
        y = a * y + (1 - a) * v
        if y > best: best = y
    return -0.691 + 10 * np.log10(max(best, 1e-12))
def onset(x, rate, below=20): # when it gets louder than 20 dB below its loudest 5 ms
    n = max(rate // 200, 1); e = (x[: len(x) // n * n].reshape(-1, n) ** 2).mean(1)
    return np.nonzero(e > e.max() * 10 ** (-below / 10))[0][0] * n / rate if len(e) and e.max() > 0 else 0

def facts(x, rate):
    k = weigh(x, rate)
    a = np.abs(x); peak = a.max() if len(a) else 0
    over = np.nonzero(a > peak * 0.05)[0] # 26 dB below the peak
    spec = np.abs(np.fft.rfft(x)) ** 2; f = np.fft.rfftfreq(len(x), 1 / rate); total = spec.sum() + 1e-12
    phone = np.fft.irfft(np.fft.rfft(x) * (f > 350), len(x))
    return dict(fast=fast(k, rate), phone=fast(weigh(phone, rate), rate), onset=onset(x, rate), seconds=len(x) / rate, begins=over[0] / rate if len(over) else 0, top=a.argmax() / rate if len(a) else 0, ends=over[-1] / rate if len(over) else 0,
        peak=db(peak), hit=loud(k, rate, 0.05), mom=loud(k, rate, 0.4), all=whole(k, rate),
        deep=spec[f < 200].sum() / total * 100, bright=(spec * f).sum() / total)

# how loud each kind of sound should be on "fast", for somebody who has not touched the settings (sound 8, music 5 of 10). The music lies at -28 to -30
AIM = {
    -13: "slam",
    -18.5: "stamp",
    -18: "drums gavel fanfare rank bell",
    -20: "win cheer aww gasp laugh good build thunder bang sly",
    -21: "magic",
    -22: "find bad coins splat sparkle lot outbid crow",
    -24: "coin heart shelf door note scale lamp book whoosh rocket fall pay",
    -25: "bid bin send done",
    -26: "page pop no tick hurry",
    -27: "sale lay cheaper dearer careful",
    -28: "talk",
    -29: "tap open close news",
    -30: "life wings",
}
def lua(text): # reads the table of SoundList.luau
    text = re.sub(r"--[^\n]*", "", text); text = text[text.index("return") + 6:]
    words = re.findall(r'[A-Za-z_]\w*|-?\d+\.?\d*|"[^"]*"|[{}=,]', text); at = 0
    def value():
        nonlocal at
        w = words[at]; at += 1
        if w == "{":
            keys, rows = {}, []
            while words[at] != "}":
                if words[at + 1] == "=": k = words[at]; at += 2; keys[k] = value()
                else: rows.append(value())
                if words[at] == ",": at += 1
            at += 1
            return rows if rows else keys
        return {"true": True, "false": False}.get(w, w.strip('"') if not re.match(r"-?\d", w) else float(w))
    return value()
def play(parts, byid, info, rate=48000): # one recording of all parts of a sound together
    out = np.zeros(1)
    for q in parts:
        name = byid.get(int(q["id"]))
        if not name: return None
        x, r = load(name, info[name])
        speed, start = q.get("speed", 1), q.get("from", 0)
        x = x[int(start * r):]
        n = int(len(x) / r / speed * rate); x = np.interp(np.arange(n) * speed * r / rate, np.arange(len(x)), x)
        if q.get("long"):
            stop, fade = int(q["long"] / speed * rate), int(0.15 * rate)
            x = x[: stop + fade]; m = max(len(x) - stop, 0); x[len(x) - m:] *= np.linspace(1, 0, fade)[:m] if m else 1
        first = int(q.get("after", 0) * rate); y = np.zeros(first + len(x)); y[first:] = x * q.get("volume", 0.5)
        if len(y) > len(out): y[: len(out)] += out; out = y
        else: out[: len(y)] += y
    return out

if __name__ == "__main__":
    info = rates()
    names = [n for n in sorted(info) if not only or n in only or any(o.endswith("*") and n.startswith(o[:-1]) for o in only)]
    if what == "measure":
        print("%-15s %6s %6s %6s %6s %6s %6s %6s %6s %5s %6s" % ("name", "length", "onset", "top", "ends", "peak", "fast", "phone", "whole", "<200", "bright"))
        for n in names:
            x, r = load(n, info[n]); q = facts(x, r)
            print("%-15s %6.2f %6.3f %6.3f %6.2f %6.1f %6.1f %6.1f %6.1f %4.0f%% %6.0f" % (n, info[n][1], q["onset"], q["top"], q["ends"], q["peak"], q["fast"], q["phone"], q["all"], q["deep"], q["bright"]))
    elif what == "mix":
        sounds = lua(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Game", "Client", "SoundList.luau"), encoding="utf-8").read())
        byid = {v[0]: k for k, v in info.items()}; aim = {n: a for a, t in AIM.items() for n in t.split()}
        print("%-12s %6s %6s %6s %6s %6s %6s %5s   %s" % ("sound", "fast", "phone", "peak", "onset", "ends", "aim", "<200", "volume x"))
        for n in sorted(sounds, key=lambda n: (aim.get(n, 0), n)):
            q = sounds[n]
            if only and n not in only: continue
            if isinstance(q, list): continue
            if q.get("loop"): continue
            takes = q.get("takes") or [q]
            for i, one in enumerate(takes):
                m = n + (str(i + 1) if len(takes) > 1 else "")
                y = play(one.get("parts") or [one], byid, info)
                if y is None: print("%-12s is not fetched yet" % m); continue
                y = y * 0.8 ** 1.5; f = facts(y, 48000); a = aim.get(n)
                print("%-12s %6.1f %6.1f %6.1f %6.3f %6.2f %6s %4.0f%%   %s" % (m, f["fast"], f["phone"], f["peak"], f["onset"], f["ends"], a or "?", f["deep"], "%.2f" % 10 ** ((a - f["fast"]) / 20) if a else ""))
    elif what == "pictures":
        for n in names:
            load(n, info[n])
            w = os.path.join(folder, n + ".wav")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-filter_complex", "[0:a]asplit[a][b];[a]showwavespic=s=620x110:colors=0x3a86ff[v];[b]showspectrumpic=s=620x200:legend=0:stop=16000:color=magma[s];[v][s]vstack", "-frames:v", "1", os.path.join(folder, n + ".png")])
