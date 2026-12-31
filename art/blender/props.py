"""Plate, stand, chest animations and title. blender -b --factory-startup -P props.py -- plate|chest0|chest1|chest2|title"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

what = sys.argv[sys.argv.index('--') + 1:]


def plate():
    # 200 px per unit, pivot in the middle of the picture. Same crown as SimParams.
    reset(1280, 400, 6.4, tilt=11, samples=64)
    light((-6, -7, 8), 520, 5, (1, .95, .88)); light((7, -5, 2), 160, 5, (.75, .8, 1)); light((0, 9, 3), 260, 6, (1, .8, .95))
    R, C = 3.0, 0.20
    top = [(R * i / 20, C * (1 - (i / 20) ** 2)) for i in range(20)]
    prof = top + [(2.97, .02), (3.02, -.03), (3.0, -.09), (2.9, -.13), (2.3, -.22), (1.5, -.36), (1.1, -.42), (1.05, -.52), (.95, -.55), (0, -.55)]
    lathe(prof, mat('DCD4F2', .4, coat=.25), steps=160)
    def ring(r0, r1, c):
        n = 8
        lathe([(r0 + (r1 - r0) * i / n, C * (1 - ((r0 + (r1 - r0) * i / n) / R) ** 2) + .012) for i in range(n + 1)], mat(c, .4, coat=.25), steps=160)
    ring(2.62, 2.84, 'teal'); ring(2.5, 2.55, 'teal'); ring(.75, .8, 'C9C2EA')
    for k in range(24):
        a = TAU * k / 24
        r = 2.28
        ball((r * math.cos(a), r * math.sin(a), C * (1 - (r / R) ** 2)), .07, mat('pink' if k % 2 else 'gold', .2), (1, 1, .35))
    render('plate')


def stand():
    reset(480, 720, 3.6, tilt=11, samples=48)
    studio(1.4)
    s = mat('steel', .15, .75); r = mat('purple', .15, coat=1)
    lathe([(0, 1.62), (.34, 1.62), (.42, 1.5), (.3, 1.36), (.16, 1.3), (.16, -1.0), (.3, -1.1), (.86, -1.25), (.98, -1.38), (.98, -1.5), (0, -1.5)], r)
    pts = [(.3 * math.cos(t), .3 * math.sin(t), .1 + 1.15 * t / (TAU * 6)) for t in [TAU * 6 * i / 72 for i in range(73)]]
    tube(pts, .055, s, res=5)
    torus((0, 0, .02), .26, .08, mat('gold', .2, .5), (0, 0, 0)); torus((0, 0, -1.3), .88, .05, mat('gold', .2, .5), (0, 0, 0))
    render('stand')


TIERS = [('wood', 'steel', 'gold'), ('6C86D9', 'E6ECFA', 'teal'), ('A04DE0', 'gold', 'red')]


def chest(t):
    wood, trim, gem = TIERS[t]
    frames, N = [], 14
    for f in range(N):
        reset(256, 256, 3.3, tilt=16, samples=24)
        studio(1.1)
        k = f / (N - 1)
        # wobble, then the lid flies open with an overshoot
        if k < .3: ang, sq = 0, 1 - .14 * math.sin(k / .3 * math.pi)
        else:
            u = (k - .3) / .7
            ang = 1.95 * (1 - math.exp(-5 * u) * math.cos(8 * u)); sq = 1 + .12 * math.exp(-5 * u) * math.sin(9 * u + .5)
        w, m, g = mat(wood, .3, coat=.5), mat(trim, .15, .75 if t != 1 else .3), mat(gem, .1, coat=1, emit=.3)
        body = [box((0, 0, -.42), (1.7, 1.1, .82), w, .07)]
        for x in (-.72, .72): body.append(box((x, 0, -.42), (.2, 1.18, .88), m, .04))
        body.append(box((0, 0, -.8), (1.8, 1.2, .1), m, .03))
        if ang > .1:
            body.append(box((0, 0, .0), (1.45, .85, .04), mat('FFF2B0', .5, emit=2.5 * min(1, ang)), .01))
        # lid: half cylinder hinged at the back edge
        lid = []
        n = 14
        def arch(x0, x1, r, mt):
            pts = [(-r, 0)] + [(-r * math.cos(math.pi * i / n), r * .82 * math.sin(math.pi * i / n)) for i in range(n + 1)]
            vs = [(x, y, z) for x in (x0, x1) for y, z in pts]; c = len(pts)
            fs = [tuple(range(c))[::-1], tuple(range(c, 2 * c))] + [(i, (i + 1) % c, c + (i + 1) % c, c + i) for i in range(c)]
            me = bpy.data.meshes.new('lid'); me.from_pydata(vs, [], fs); me.validate(); o = bpy.data.objects.new('lid', me); bpy.context.scene.collection.objects.link(o)
            return finish(o, mt, .03, smooth=False)
        lid.append(arch(-.85, .85, .55, w)); lid += [arch(x - .1, x + .1, .6, m) for x in (-.72, .72)]
        lid.append(box((0, -.58, .02), (.36, .12, .36), m, .04)); lid.append(ball((0, -.66, .02), .12, g))
        for o in lid: o.location.y -= .55; 
        for o in lid[-2:]: pass
        e = group(lid, (0, .55, .02), (ang * -1.0, 0, 0))
        root = group(body + [e], (0, 0, -.35)); root.scale = (1 + (1 - sq) * .8, 1, sq)
        n_ = 'tmp_c%d_%02d' % (t, f); render(n_); frames.append(os.path.join(OUT, n_ + '.png'))
    sheet(frames, 'chest%d' % t)


def title():
    reset(1500, 620, 10.2, tilt=0, samples=64)
    light((-5, -8, 7), 1500, 6, (1, .97, .9)); light((6, -6, -2), 500, 6, (.7, .85, 1)); light((0, 7, 5), 1200, 6)
    f = bpy.data.fonts.load(os.path.join(os.path.dirname(bpy.app.binary_path), '%d.%d' % bpy.app.version[:2], 'datafiles', 'fonts', 'Inter.woff2'))
    g = mat('green', .08, coat=1, sss=.2); w = mat('white', .12, coat=1)
    a = text('SLIME', 2.5, .5, g, (0, 0, .8), .12, 1.16); b = text('BALANCE', 1.35, .4, w, (0, .1, -1.35), .07, 1.2)
    for o in (a, b): o.data.font = f; 
    # drips hanging from the green letters
    for x, L in ((-2.75, .45), (-1.35, .4), (-.6, .75), (.35, .45), (1.55, .6), (2.75, .5)):
        tube([(x, -.1, .1), (x, -.1, -.1 - L * .5), (x, -.1, -.1 - L)], .13, g, taper=[1.3, .8, 1.25]); ball((x, -.1, -.12 - L), .17, g, (1, 1, 1.2))
    render('title')


for w in what:
    if w == 'plate': plate()
    elif w == 'stand': stand()
    elif w == 'title': title()
    elif w.startswith('chest'): chest(int(w[-1]))
