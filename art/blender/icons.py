"""Icons and small sprites, 192 px. blender -b --factory-startup -P icons.py -- [name ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *


def slime_blob(c='green', s=1.0, z=0.0, look=(0, .02)):
    m = mat(c, .12, sss=.35, coat=1)
    o = [ball((0, 0, z - .1 * s), s, m, (1.05, .85, .82)), ball((0, 0, z - .52 * s), s * 1.02, m, (1.14, .9, .38))]
    return o + eyes(z + .08 * s, -.82 * s, .34 * s, .19 * s, look)


def i_slime(): slime_blob()
def i_sticky():
    m = mat('green', .1, sss=.3, coat=1)
    meta([(0, 0, .45, .62), (-.55, 0, .5, .45), (.55, 0, .5, .45), (-.6, 0, -.05, .24), (-.6, 0, -.42, .26), (0, 0, -.2, .28), (0, 0, -.62, .26), (0, 0, -.85, .3), (.58, 0, .0, .22), (.58, 0, -.25, .27)], m)
def i_toes():
    m = mat('green', .15, sss=.3, coat=1)
    ball((0, 0, -.3), .62, m, (1, .6, .85))
    for x, z, r in ((-.62, .3, .23), (-.24, .62, .26), (.24, .62, .26), (.62, .3, .23)): ball((x, 0, z), r, m, (1, .8, 1.2))
def i_cool():
    m = mat('ice', .08, coat=1); 
    group([ball((0, 0, .42), .55, mat('pink', .35)), ball((-.36, 0, .15), .4, mat('ice', .3)), ball((.36, 0, .15), .4, mat('cream', .3)), cyl((0, 0, -.55), .02, 1.15, mat('amber', .6), .0, r2=.6)])
def i_ice():
    o = box((0, 0, 0), (1.35, 1.35, 1.35), mat('ice', .06, coat=1, emit=.12), .2)
    w = box((0, 0, 0), (.7, .7, .7), mat('white', .3, emit=.4), .2)
    group([o], rot=(.45, 0, .7))
    box((-.35, -1.1, .3), (.12, .05, .42), mat('white', .2, emit=1), .05, (0, .4, 0))
def i_snow():
    m = mat('ice', .15, emit=.25, coat=1)
    for k in range(3):
        a = k * math.pi / 3
        d = Vector((math.sin(a), 0, math.cos(a)))
        tube([tuple(-d), (0, 0, 0), tuple(d)], .11, m)
        for s in (-1, 1):
            for t in (-1, 1):
                p = d * s * .55; q = Vector((math.sin(a + t * .8), 0, math.cos(a + t * .8))) * s * .38
                tube([tuple(p), tuple(p + q * .5), tuple(p + q)], .085, m)
def i_pill():
    a, b = mat('blue', .1, coat=1), mat('white', .15, coat=1)
    g = [cyl((0, 0, .3), .42, .6, a, 0), ball((0, 0, .6), .42, a), cyl((0, 0, -.3), .42, .6, b, 0), ball((0, 0, -.6), .42, b)]
    group(g, rot=(0, .7, 0))
def drop(c, face=False):
    m = mat(c, .08, coat=1, sss=.2)
    prof = [(0, 1.0)] + [(.66 * math.sin(t) * (1 - .5 * (1 - t / math.pi) ** 1.5), .18 - .78 * -math.cos(t) if False else (.92 * math.cos(t) if t < math.pi / 2 else .72 * math.cos(t)) - .1) for t in [math.pi * i / 24 for i in range(1, 24)]] + [(0, -.82)]
    o = lathe(prof, m, sub=1)
    ball((-.24, -.5, .0), .12, mat('white', .1, emit=1), (.7, .4, 1.3))
    return o
def i_drop(): drop('green')
def i_golddrop():
    m = 'gold'; o = drop(m); o.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = rgb('gold'); o.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = .35
def star_pts(R=1.0, r=.5, n=5): return [((R if i % 2 == 0 else r) * math.sin(math.pi * i / n), (R if i % 2 == 0 else r) * math.cos(math.pi * i / n)) for i in range(2 * n)]
def i_star(): shape(star_pts(.76, .42), .2, mat('gold', .15, coat=1, emit=.12), .16)
def i_candy():
    m, w = mat('red', .1, coat=1), mat('white', .15, coat=1)
    g = [ball((0, 0, 0), .55, m)]
    for k in (-1, 1): g.append(torus((k * .18, 0, 0), .5, .07, w, (0, math.pi / 2, 0)))
    for s in (-1, 1): g.append(cyl((s * .78, 0, 0), .42 if s > 0 else .08, .42, mat('pink', .25), .02, (0, math.pi / 2, 0), .08 if s > 0 else .42))
    group(g, rot=(0, -.5, 0))
def i_spring():
    pts = [(.5 * math.cos(t), .5 * math.sin(t), -.7 + 1.3 * t / (TAU * 4)) for t in [TAU * 4 * i / 48 for i in range(49)]]
    tube(pts, .11, mat('steel', .15, .8), res=6)
    cyl((0, 0, -.82), .66, .16, mat('red', .2)); cyl((0, 0, .74), .66, .16, mat('red', .2))
def i_hop():
    slime_blob(s=.62, z=.42)
    for x in (-.45, 0, .45): tube([(x, 0, -.35), (x, 0, -.6), (x, 0, -.9 + abs(x) * .3)], .07, mat('ice', .2, emit=.5))
def i_cloud():
    m = mat('white', .5, coat=0)
    meta([(-.5, 0, .35, .42), (0, 0, .55, .55), (.5, 0, .35, .45), (0, 0, .25, .5)], m)
    g = mat('green', .1, coat=1)
    for x, z in ((-.5, -.45), (0, -.72), (.5, -.42)): ball((x, 0, z), .16, g, (.85, .85, 1.35))
def i_plate():
    m = mat('white', .1, coat=1)
    group([cyl((0, 0, 0), .98, .12, m, .05), cyl((0, 0, .07), .82, .06, mat('blue', .15), .02), cyl((0, 0, .1), .68, .07, m, .03)], rot=(.95, 0, .2))
def i_magnet():
    r, s = mat('red', .15, coat=1), mat('steel', .15, .7)
    pts = [(.52 * math.cos(t), 0, .52 * math.sin(t) + .1) for t in [math.pi * i / 10 for i in range(11)]]
    g = [tube([(.52, 0, -.35)] + pts + [(-.52, 0, -.35)], .23, r)]
    for x in (-.52, .52): g.append(cyl((x, 0, -.55), .235, .4, s, .03))
    group(g, rot=(0, .35, 0))
def i_jar():
    lathe([(0, -.8), (.6, -.8), (.68, -.7), (.68, .35), (.5, .52), (.5, .62)], mat('ice', .05, alpha=.45, coat=1))
    for x, y, z, c in ((-.25, -.1, -.5, 'pink'), (.25, .0, -.5, 'gold'), (0, -.2, -.1, 'green'), (-.3, .1, .05, 'blue'), (.32, -.1, .02, 'purple')): ball((x, y, z), .26, mat(c, .15, coat=1))
    cyl((0, 0, .72), .58, .24, mat('amber', .25), .06)
def i_dumbbell():
    s, d = mat('steel', .2, .7), mat('purple', .2, coat=1)
    g = [cyl((0, 0, 0), .11, 1.2, s, .02, (0, math.pi / 2, 0))]
    for x in (-1, 1):
        g += [cyl((x * .5, 0, 0), .52, .24, d, .08, (0, math.pi / 2, 0)), cyl((x * .76, 0, 0), .38, .2, d, .07, (0, math.pi / 2, 0))]
    group(g, rot=(0, -.45, .35))
def i_shield():
    pts = [(-.7, .7), (0, .9), (.7, .7), (.7, 0), (.52, -.45), (0, -.92), (-.52, -.45), (-.7, 0)]
    shape(pts, .2, mat('steel', .2, .6), .1); shape([(x * .74, z * .74 + .02) for x, z in pts], .2, mat('blue', .15, coat=1), .08, (0, -.12, 0))
    shape(star_pts(.3, .16), .1, mat('gold', .2), .05, (0, -.34, .05))
def i_x():
    text('x2', 1.25, .3, mat('gold', .15, coat=1), bevel=.07)
def chefhat(z=0, s=1.0):
    w = mat('white', .5, coat=0)
    return [cyl((0, 0, z - .45 * s), .5 * s, .55 * s, w, .04 * s), meta([(-.42 * s, 0, z + .15 * s, .42 * s), (.42 * s, 0, z + .15 * s, .42 * s), (0, -.25 * s, z + .25 * s, .46 * s), (0, .2 * s, z + .3 * s, .46 * s)], w), cyl((0, 0, z - .62 * s), .53 * s, .16 * s, mat('red', .3), .03 * s)]
def i_chef(): chefhat()
def i_ring():
    r, w = mat('red', .2, coat=1), mat('white', .2, coat=1)
    g = [torus((0, 0, 0), .62, .27, w)]
    for k in range(4):
        a = k * math.pi / 2 + .4
        pts = [(.62 * math.cos(a + t), 0, .62 * math.sin(a + t)) for t in (0, .2, .4, .6, .78)]
        g.append(tube(pts, .285, r))
    group(g, rot=(0, .2, .25))
def i_bubble():
    ball((0, 0, 0), .85, mat('ice', .02, alpha=.28, coat=1))
    torus((0, 0, 0), .84, .035, mat('white', .1, emit=.7)); slime_blob(s=.45, z=-.05)
    ball((-.38, -.75, .42), .14, mat('white', .1, emit=1), (1.3, .4, .8))
def i_clock():
    cyl((0, 0, 0), .82, .3, mat('teal', .2, coat=1), .08, (math.pi / 2, 0, 0)); cyl((0, -.12, 0), .66, .2, mat('cream', .3), .03, (math.pi / 2, 0, 0))
    k = mat('dark', .3)
    tube([(0, -.26, 0), (0, -.26, .22), (0, -.26, .46)], .055, k); tube([(0, -.26, 0), (.15, -.26, -.05), (.32, -.26, -.12)], .055, k); ball((0, -.26, 0), .09, mat('red', .3))
    for x in (-.55, .55): ball((x, 0, .78), .22, mat('gold', .2))
def i_hourglass():
    lathe([(0, -.62), (.48, -.6), (.42, -.25), (.09, 0), (.42, .25), (.48, .6), (0, .62)], mat('ice', .05, alpha=.4, coat=1))
    lathe([(0, -.55), (.4, -.55), (.3, -.35), (0, -.22)], mat('gold', .5)); lathe([(0, .02), (.26, .22), (.3, .34), (0, .34)], mat('gold', .5))
    for z in (-.75, .75): cyl((0, 0, z), .62, .2, mat('wood', .35), .06)
def i_clover():
    g = mat('leaf', .3)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        c = (.4 * math.cos(a), .4 * math.sin(a) + .1)
        for s in (-1, 1): ball((c[0] + .17 * math.cos(a + s * 1.57), 0, c[1] + .17 * math.sin(a + s * 1.57)), .29, g, (1, .35, 1))
        ball((c[0] * .6, 0, (c[1] - .1) * .6 + .1), .24, g, (1, .4, 1))
    tube([(0, 0, 0), (.08, 0, -.45), (.25, 0, -.88)], .07, mat('deep', .4))
def i_coin():
    m = mat('gold', .15, .6)
    group([cyl((0, 0, 0), .8, .22, m, .06, (math.pi / 2, 0, 0)), torus((0, -.12, 0), .66, .05, m), shape(star_pts(.42, .22), .08, mat('amber', .2, .4), .04, (0, -.16, 0))], rot=(0, 0, .35))
def i_dice():
    g = [box((0, 0, 0), (1.1, 1.1, 1.1), mat('cream', .2, coat=1), .16)]
    k = mat('red', .3)
    for x, z in ((-.28, .28), (.28, -.28), (0, 0), (.28, .28), (-.28, -.28)): g.append(ball((x, -.55, z), .11, k, (1, .3, 1)))
    for y, z in ((0, 0),): g.append(ball((.55, y, z), .13, k, (.3, 1, 1)))
    for x, y in ((-.25, -.25), (.25, .25)): g.append(ball((x, y, .55), .11, k, (1, 1, .3)))
    group(g, rot=(.45, 0, -.6))
def i_frog():
    m = mat('leaf', .15, coat=1)
    ball((0, 0, -.1), .78, m, (1.05, .8, .75))
    for s in (-1, 1):
        ball((s * .42, -.1, .5), .3, m); ball((s * .42, -.32, .54), .2, mat('white', .1), (1, .5, 1)); ball((s * .42, -.44, .54), .1, mat('black', .1), (1, .5, 1.3))
    tube([(-.5, -.68, -.12), (0, -.78, -.28), (.5, -.68, -.12)], .035, mat('deep', .4)); tube([(.1, -.75, -.28), (.25, -.9, -.6), (.6, -.9, -.72)], .11, mat('pink', .15, coat=1), taper=[.7, 1, 1.5])
def i_book():
    g = [box((0, .1, 0), (1.15, .34, 1.45), mat('purple', .3), .06), box((.06, .1, 0), (1.12, .24, 1.33), mat('cream', .6), .02), shape(star_pts(.34, .17), .06, mat('gold', .2), .04, (0, -.12, .1))]
    group(g, rot=(.15, 0, .45))
def i_tag():
    pts = [(-.45, .8), (.45, .8), (.62, .55), (.62, -.8), (-.62, -.8), (-.62, .55)]
    group([shape(pts, .12, mat('amber', .25, coat=1), .06), torus((0, -.08, .5), .13, .05, mat('steel', .2, .7)), text('%', .95, .1, mat('white', .3), (0, -.14, -.2), .03)], rot=(0, .3, .1))
def i_flag():
    tube([(-.5, 0, -.9), (-.5, 0, 0), (-.5, 0, .95)], .07, mat('wood', .4)); pts = []
    for y in range(2):
        for x in range(4):
            c = 'white' if (x + y) % 2 else 'black'; box((-.28 + x * .32, .03 * math.sin(x * 1.6), .68 - y * .34), (.33, .08, .35), mat(c, .4), .02)
def i_cards():
    for k, c in ((-1, 'blue'), (0, 'purple'), (1, 'gold')):
        o = box((k * .42, k * -.12, -.02 * abs(k)), (.72, .08, 1.15), mat(c, .2, coat=1), .09, (0, k * .28, 0))
    shape(star_pts(.2, .1), .06, mat('white', .2), .03, (.46, -.25, 0))
def i_jelly():
    m = mat('purple', .06, coat=1, sss=.2, emit=.05)
    lathe([(0, .62), (.34, .6), (.46, .48), (.5, .2), (.62, .08), (.66, -.2), (.8, -.35), (.84, -.62), (0, -.66)], m, sub=1)
    ball((0, 0, .72), .17, mat('red', .1, coat=1)); ball((-.3, -.42, .38), .09, mat('white', .1, emit=1), (.7, .4, 1.6)); cyl((0, 0, -.74), 1.0, .1, mat('white', .15, coat=1), .04)
def i_heart():
    m = mat('red', .1, coat=1)
    pts = []
    for i in range(1, 40):
        t = TAU * i / 40
        if i == 20: continue
        pts.append((.047 * 16 * math.sin(t) ** 3, .047 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) + .05))
    shape(pts, .3, m, .1); ball((-.42, -.3, .38), .12, mat('white', .1, emit=1), (1.2, .4, .8))
def i_fence():
    w = mat('gold', .2, coat=1)
    for x in (-.6, 0, .6): shape([(x - .19, -.8), (x + .19, -.8), (x + .19, .45), (x, .75), (x - .19, .45)], .1, w, .05)
    for z in (-.35, .2): box((0, .14, z), (1.7, .1, .17), mat('amber', .25), .04)
def i_chili():
    m = mat('red', .1, coat=1)
    tube([(-.55, 0, .5), (-.25, 0, .25), (.1, 0, -.15), (.6, 0, -.5), (.95, 0, -.45)], .36, m, taper=[.75, 1, .92, .55, .06])
    tube([(-.6, 0, .55), (-.72, 0, .7), (-.66, 0, .88)], .08, mat('leaf', .3)); ball((-.58, 0, .53), .29, mat('leaf', .3), (1, 1, .55)); ball((-.35, -.35, .4), .08, mat('white', .1, emit=1), (2, .5, .8))
def i_bomb():
    ball((0, 0, -.15), .72, mat('dark', .12, coat=1)); cyl((.36, 0, .5), .2, .24, mat('steel', .3, .5), .03, (0, .6, 0))
    tube([(.42, 0, .58), (.6, 0, .85), (.85, 0, .8)], .05, mat('cream', .6)); ball((.88, 0, .8), .13, mat('gold', .2, emit=3)); ball((-.28, -.58, .15), .13, mat('white', .1, emit=1), (1.2, .5, .8))
def i_fly(a=0.5):
    k = mat('dark', .25, coat=1)
    ball((0, 0, -.1), .5, k, (1.15, .9, .85)); ball((0, -.35, .12), .36, k)
    for s in (-1, 1):
        ball((s * .24, -.55, .2), .22, mat('red', .1, coat=1)); w = ball((0, 0, 0), .5, mat('ice', .1, alpha=.6), (.95, .08, .42)); w.location = (s * .62, .1, .38 + a * .25); w.rotation_euler = (0, -s * a, 0)
        tube([(s * .2, -.2, -.45), (s * .32, -.2, -.65), (s * .42, -.2, -.72)], .035, k)
def i_meatball():
    import random; random.seed(4); m = mat('brown', .45, coat=.6)
    o = ball((0, 0, 0), .8, m)
    t = bpy.data.textures.new('n', 'CLOUDS'); t.noise_scale = .35; d = o.modifiers.new('d', 'DISPLACE'); d.texture = t; d.strength = .16
    for k in range(16):
        v = Vector((random.gauss(0, 1), random.gauss(-.6, 1), random.gauss(0, 1))).normalized() * .8; ball(tuple(v), .06, mat('leaf' if k % 2 else 'cream', .5))
def i_butter():
    group([box((0, 0, -.1), (1.3, .8, .6), mat('FFE27A', .3, sss=.3), .08), box((-.2, -.05, .24), (.45, .5, .1), mat('FFF0A8', .3), .05), box((0, 0, -.48), (1.7, 1.1, .1), mat('white', .15, coat=1), .05)], rot=(.35, 0, .5))
def i_apple():
    lathe([(0, .5), (.2, .58), (.5, .56), (.72, .3), (.7, -.15), (.45, -.62), (.2, -.72), (0, -.66)], mat('red', .12, coat=1), sub=1); tube([(0, 0, .5), (.05, 0, .72), (.15, 0, .9)], .05, mat('brown', .5)); ball((.35, 0, .82), .22, mat('leaf', .3), (1.2, .4, .5)); ball((-.35, -.52, .25), .1, mat('white', .1, emit=1), (.8, .4, 1.4))
def i_candle():
    cyl((0, 0, -.35), .34, .95, mat('cream', .4, sss=.4), .06); cyl((0, 0, -.85), .66, .12, mat('gold', .2, .5), .05); lathe([(0, .85), (.1, .6), (.2, .35), (.14, .2), (0, .16)], mat('gold', .3, emit=4), sub=1); lathe([(0, .55), (.07, .4), (.09, .28), (0, .2)], mat('white', .3, emit=6), loc=(0, -.2, 0))
def i_moon():
    pts = [(.85 * math.cos(t), .85 * math.sin(t)) for t in [math.pi * .35 + 1.55 * math.pi * i / 30 for i in range(31)]]
    q = [(.3 + .66 * math.cos(t), .2 + .66 * math.sin(t)) for t in [math.pi * 1.72 - 1.32 * math.pi * i / 24 for i in range(25)]]
    shape(pts + q, .2, mat('FFE9A0', .3, emit=.15), .08)
def i_map():
    group([box((0, 0, 0), (1.25, .06, 1.1), mat('F3D9A0', .6), .03), cyl((-.66, 0, 0), .11, 1.25, mat('wood', .4), .03), cyl((.66, 0, 0), .11, 1.25, mat('wood', .4), .03), tube([(-.4, -.06, -.3), (-.1, -.06, -.05), (.05, -.06, .2), (.25, -.06, .15)], .035, mat('red', .4)), text('x', .6, .04, mat('red', .4), (.33, -.08, .25), .03)], rot=(0, .15, .1))
def i_wind():
    m = mat('ice', .2, emit=.3)
    for z, L, r in ((.45, .5, .26), (0, .85, .3), (-.42, .3, .22)): tube([(-.9, 0, z), (0, 0, z), (L - .2, 0, z), (L, 0, z + r), (L - .25, 0, z + r * 1.6), (L - .42, 0, z + r)], .085, m, taper=[.3, 1, 1, 1, .9, .5])
# hats: base of the hat at z = -0.6
def h_party():
    lathe([(0, .95), (.05, .9), (.58, -.6), (0, -.6)], mat('pink', .25, coat=1)); ball((0, 0, .98), .17, mat('gold', .3))
    for z, r in ((-.3, .48), (.1, .34), (.45, .22)): torus((0, 0, z), r, .035, mat('white', .3), (0, 0, 0))
def h_cherry():
    ball((0, 0, -.2), .5, mat('red', .06, coat=1)); tube([(0, 0, .2), (.12, 0, .6), (.4, 0, .9)], .045, mat('leaf', .4)); ball((-.2, -.4, .02), .09, mat('white', .1, emit=1), (1.2, .4, .8)); ball((.55, 0, .82), .2, mat('leaf', .3), (1.2, .4, .5))
def h_bow():
    m = mat('red', .25, coat=.6)
    for s in (-1, 1): ball((s * .48, 0, -.2), .42, m, (1, .5, .85)); 
    ball((0, -.12, -.2), .19, mat('pink', .25))
def h_chef(): group(chefhat(.05, .95))
def h_top():
    k = mat('dark', .25, coat=.6); cyl((0, 0, -.56), .92, .1, k, .04); cyl((0, 0, .08), .52, 1.2, k, .05, r2=.58); cyl((0, 0, -.38), .56, .22, mat('red', .3), .02)
def h_halo(): group([torus((0, 0, 0), .62, .09, mat('gold', .2, emit=1.2), (0, 0, 0))], loc=(0, 0, .1), rot=(.45, 0, 0))
def h_crown():
    g = mat('gold', .15, .55); n = 5; vs = []
    cyl((0, 0, -.42), .64, .34, g, .04)
    for k in range(10):
        a = TAU * k / 10 + .314
        cyl((.6 * math.cos(a), .6 * math.sin(a), .08), .19, .7, g, .0, r2=.02); ball((.6 * math.cos(a), .6 * math.sin(a), .45), .09, mat('red' if k % 2 else 'blue', .1, coat=1))
def p_frozen(): pass


def main():
    names = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    g = globals()
    allf = [n for n in g if n[:2] in ('i_', 'h_')]
    for n in allf:
        if names and n not in names: continue
        reset(192, 192, 2.35, tilt=12)
        studio()
        g[n]()
        render(('hats/' if n[0] == 'h' else 'icons/') + n[2:])
    if not names or 'fly' in names:
        for k, a in enumerate((.7, .1)):
            reset(192, 192, 2.35, tilt=12); studio(); i_fly(a); render('icons/fly%d' % k)

main()
