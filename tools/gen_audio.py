"""Makes every sound and the music from scratch with numpy, so there is nothing to license.
Run with any Python that has numpy (Blender's bundled one works): python tools/gen_audio.py"""
import os, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
rng = np.random.default_rng(7)


def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=.005, d=.2, p=1.0):
    x = np.arange(n) / SR
    return np.minimum(x / a, 1) * np.exp(-np.maximum(x - a, 0) / d) ** p
def sweep(f0, f1, d, k=3.0):
    x = t(d); f = f1 + (f0 - f1) * np.exp(-k * x / d); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lp(x, fc):
    """One-pole low-pass applied twice; fc may be an array."""
    a = 1 - np.exp(-2 * np.pi * np.broadcast_to(np.asarray(fc, float), x.shape) / SR)
    for _ in range(2):
        y = np.empty_like(x); s = 0.0
        for i in range(len(x)):
            s += a[i] * (x[i] - s); y[i] = s
        x = y
    return x
def hp(x, fc): return x - lp(x, fc)
def mix(*parts):
    n = max(int(o * SR) + len(p) for o, p in parts); out = np.zeros(n)
    for o, p in parts: i = int(o * SR); out[i:i + len(p)] += p
    return out
def save(name, x, peak=.85):
    x = np.asarray(x, float); x = x / max(1e-9, np.abs(x).max()) * peak
    if x.ndim == 1:
        n = min(200, len(x)); x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def bell(f, d=.5, bright=1.0):
    x = t(d); return (np.sin(2 * np.pi * f * x) + .5 * bright * np.sin(2 * np.pi * f * 2.76 * x) * np.exp(-x * 14) + .25 * np.sin(2 * np.pi * f * 2 * x) * np.exp(-x * 6)) * env(len(x), .003, d / 3.5)
def blub(f0, f1, d): return sweep(f0, f1, d, 4) * env(int(SR * d), .008, d / 2.5)
def arp(notes, gap, d=.5, br=1.0): return mix(*[(i * gap, bell(hz(n), d, br)) for i, n in enumerate(notes)])


def sfx():
    save('drop', mix((0, blub(420, 900, .11)), (.03, .4 * bell(1320, .16, .3))), .6)
    save('gold', arp([84, 88, 91, 96], .045, .5), .7)
    save('hop', mix((0, blub(180, 620, .22)), (0, .3 * lp(noise(.12), 1800) * env(int(SR * .12), .004, .05))), .7)
    save('land', mix((0, sweep(190, 70, .22) * env(int(SR * .22), .004, .08)), (0, .9 * lp(noise(.2), np.linspace(1600, 200, int(SR * .2))) * env(int(SR * .2), .003, .06))), .7)
    save('thud', sweep(150, 45, .3) * env(int(SR * .3), .003, .1), .8)
    save('burn', mix((0, hp(noise(.7), 2500) * env(int(SR * .7), .02, .25)), (0, .5 * sweep(900, 240, .4) * env(int(SR * .4), .01, .15))), .6)
    save('boom', mix((0, sweep(130, 28, .9, 5) * env(int(SR * .9), .003, .3)), (0, 1.2 * lp(noise(.9), np.linspace(3500, 120, int(SR * .9))) * env(int(SR * .9), .002, .25))), .95)
    save('squash', mix((0, lp(noise(.16), 2600) * env(int(SR * .16), .002, .04)), (0, blub(500, 130, .16))), .7)
    save('power', mix((0, sweep(300, 1200, .35, -2) * env(int(SR * .35), .03, .2) * .5), (.05, arp([72, 76, 79, 84], .06, .5))), .75)
    save('freeze', arp([96, 91, 100, 95, 103], .04, .7, 1.4), .6)
    save('tongue', mix((0, blub(260, 1100, .09)), (.11, blub(800, 200, .1))), .7)
    save('chest_drop', arp([67, 71, 74, 79], .07, .5), .65)
    wood = lp(noise(.12), 900) * env(int(SR * .12), .002, .03)
    save('chest', mix((0, wood), (.12, .8 * wood), (.24, wood), (.32, arp([60, 64, 67, 72, 76, 79, 84], .05, .9)), (.32, .35 * hp(noise(.8), 5000) * env(int(SR * .8), .1, .3))), .85)
    save('card', mix((0, .5 * hp(noise(.07), 3000) * env(int(SR * .07), .002, .02)), (.02, arp([76, 83], .06, .4))), .65)
    save('level', arp([72, 79, 84], .07, .5), .6)
    save('goal', arp([79, 79, 84], .1, .3), .6)
    save('goal_done', arp([72, 76, 79, 84, 88], .06, .7), .8)
    save('goal_failed', arp([67, 63], .14, .4, .3), .5)
    save('saved', mix((0, blub(150, 800, .5)), (.1, arp([72, 77, 81, 84, 89], .05, .8))), .85)
    save('splat', mix((0, sweep(240, 50, .35) * env(int(SR * .35), .002, .1)), (0, 1.3 * lp(noise(.45), np.linspace(2800, 250, int(SR * .45))) * env(int(SR * .45), .002, .09)), (.13, .6 * blub(300, 120, .1)), (.22, .5 * blub(380, 150, .08))), .95)
    save('buy', mix((0, arp([84, 91], .05, .35)), (0, .4 * hp(noise(.05), 4000) * env(int(SR * .05), .001, .02))), .6)
    save('perk', arp([69, 76, 81, 88], .07, .8, 1.3), .7)
    save('deny', mix((0, np.sign(np.sin(2 * np.pi * 150 * t(.09))) * .5 * env(int(SR * .09), .004, .05)), (.1, np.sign(np.sin(2 * np.pi * 120 * t(.12))) * .5 * env(int(SR * .12), .004, .06))), .3)
    save('click', mix((0, blub(700, 1000, .05))), .4)
    save('start', arp([60, 67, 72], .06, .5), .5)
    save('ascend', mix((0, .6 * sweep(120, 1400, 1.6, -2) * env(int(SR * 1.6), .5, .6)), (.5, arp([60, 64, 67, 71, 74, 79, 83, 86, 91], .09, 1.4))), .85)
    save('fanfare', mix(*[(o, bell(hz(n), d)) for o, n, d in ((0, 72, .3), (.12, 72, .3), (.24, 72, .3), (.36, 77, 1.2), (.36, 81, 1.2), (.36, 84, 1.4), (.62, 79, .5), (.78, 84, 1.4), (.78, 89, 1.4))]), .8)


BPM = 118
BEAT = 60 / BPM
BARS = 16
LEN = int(SR * BEAT * 4 * BARS)
# a cheeky lounge loop: F  Dm  Gm7  C7 | F  A7  Dm  Bb C
CH = [(53, [57, 60, 64]), (50, [57, 60, 65]), (55, [58, 62, 65]), (48, [58, 60, 64]), (53, [57, 60, 64]), (57, [57, 61, 67]), (50, [57, 60, 65]), (46, [58, 62, 65])] * 2


def track(): return np.zeros((LEN, 2))
def put(tr, beat, x, vol=1.0, pan=0.0):
    i = int(beat * BEAT * SR) % LEN; idx = (i + np.arange(len(x))) % LEN   # tails wrap, so the loop is seamless
    np.add.at(tr[:, 0], idx, x * vol * (1 - max(0, pan))); np.add.at(tr[:, 1], idx, x * vol * (1 + min(0, pan)))
def marimba(m, d=.45): x = t(d); f = hz(m); return (np.sin(2 * np.pi * f * x) + .35 * np.sin(2 * np.pi * f * 4 * x) * np.exp(-x * 30)) * env(len(x), .003, .12)
def pluck(m, d=.4): x = t(d); f = hz(m); return sum(np.sin(2 * np.pi * f * k * x) * np.exp(-x * 5 * k) / k for k in (1, 2, 3, 4)) * env(len(x), .003, .16)
def lead(m, d): x = t(d); f = hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.5 * x)); p = np.cumsum(f) / SR; return (np.sin(2 * np.pi * p) + .3 * np.sin(6 * np.pi * p)) * np.minimum(x / .02, 1) * np.minimum((d - x) / .06, 1)


def music():
    base, mid, hot = track(), track(), track()
    pat = [0, 1, 2, 1, 0, 2, 1, 2]
    for b, (root, ch) in enumerate(CH):
        for k in range(8):
            if (k in (1, 6)) and b % 2: continue
            put(base, b * 4 + k * .5 + (.06 if k % 2 else 0), marimba(ch[pat[k]] + 12), .30, .35 if k % 2 else -.35)
        for m in ch:
            x = t(BEAT * 3.8); put(base, b * 4, np.sin(2 * np.pi * hz(m) * x) * np.minimum(x / .3, 1) * np.minimum((x[-1] - x) / .4, 1), .05)
        for k, off in ((0, 0), (1.5, 0), (2, 7), (3, 0), (3.5, 5 if b % 2 else 7)): put(mid, b * 4 + k, pluck(root - 12 + off, .5), .55)
        for k in (0, 2): put(mid, b * 4 + k, sweep(140, 45, .22, 5) * env(int(SR * .22), .002, .08), .7)
        for k in (1, 3): put(mid, b * 4 + k, hp(noise(.16), 1500) * env(int(SR * .16), .001, .05), .22, .1)
        for k in range(8): put(mid, b * 4 + k * .5 + (.06 if k % 2 else 0), hp(noise(.05), 7000) * env(int(SR * .05), .001, .014), .12 if k % 2 else .2, -.2)
        for k in range(16): put(hot, b * 4 + k * .25, hp(noise(.04), 8000) * env(int(SR * .04), .001, .01), .12 if k % 4 else .22, .3)
        for k in (.75, 2.75, 3.25): put(hot, b * 4 + k, hp(noise(.1), 900) * env(int(SR * .1), .001, .03), .16)
        for k in (0, .5, 1.5, 2.5, 3): 
            for m in ch: put(hot, b * 4 + k, pluck(m + 12, .16), .10, -.25)
    tune = [(0, 77, .5), (.5, 81, .5), (1, 84, 1), (2, 81, .5), (2.5, 77, 1), (4, 74, .5), (4.5, 77, .5), (5, 81, 1.5), (8, 82, .5), (8.5, 81, .5), (9, 79, 1), (10, 82, 1), (11, 86, .75), (12, 84, 1.5), (14, 79, .5), (14.5, 76, .5),
            (16, 77, .5), (16.5, 81, .5), (17, 84, 1), (18, 89, 1.5), (20, 88, .5), (20.5, 85, .5), (21, 81, 1), (22, 79, 1), (24, 77, 1.5), (26, 74, .5), (26.5, 77, .5), (28, 82, .5), (28.5, 81, .5), (29, 79, .5), (30, 76, .5), (30.5, 79, .5), (31, 84, .75)]
    for o in (0, 32):
        for k, m, d in tune: put(hot, o + k, lead(m, d * BEAT), .16, .15)
    k = max(np.abs(base + mid + hot).max(), 1e-9)
    for n, x in (('music_base', base), ('music_mid', mid), ('music_hot', hot)):
        save(n, x / k, .9 * np.abs(x / k).max())


os.makedirs(OUT, exist_ok=True)
sfx()
music()
print('done', len(os.listdir(OUT)))
