"""Six kitchens, one per zone: the same room with other light, colours and things on the shelf.
blender -b --factory-startup -P kitchens.py -- 0 1 2 3 4 5"""
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

# wall, tile, counter, window sky, sun colour, energy, ambient
Z = [
    ('5C7FB8', '6E93CC', 'C98A5A', 'BFE8FF', (1, .9, .7), 1.0, (.35, .42, .6)),
    ('3E8E8A', '4FA8A0', 'B97A4C', '9FE0FF', (1, .95, .85), 1.05, (.3, .45, .45)),
    ('9A6BA8', 'B282BE', 'A8694A', 'FFD3A8', (1, .75, .6), .95, (.45, .33, .5)),
    ('8A4A52', 'A45C60', '7E4630', 'FF9A62', (1, .55, .35), .9, (.42, .25, .3)),
    ('343A78', '424A92', '5B3C5C', '1B2358', (.55, .65, 1), .75, (.2, .22, .48)),
    ('5A2F86', '7440A6', '8C5A22', '3A1460', (1, .8, .45), .95, (.36, .2, .5)),
]


def room(k):
    wall, tile, counter, sky, sun, e, amb = Z[k]
    random.seed(k + 3)
    sc = reset(1920, 1080, 10, samples=48, transparent=False)
    sc.render.image_settings.file_format = 'PNG'
    cam = sc.camera
    cam.data.type = 'PERSP'; cam.data.lens = 33; cam.location = (0, -15, .7); cam.rotation_euler = (math.radians(90), 0, 0)
    cam.data.dof.use_dof = True; cam.data.dof.focus_distance = 13; cam.data.dof.aperture_fstop = .8
    sc.world.node_tree.nodes['Background'].inputs[0].default_value = amb + (1,)
    sc.world.node_tree.nodes['Background'].inputs[1].default_value = .55
    W, T = mat(wall, .7, coat=0), mat(tile, .35, coat=.3)
    box((0, 4.2, 3), (30, .3, 16), W, 0)
    for r in range(4):
        for c in range(-9, 10):
            box((c * 1.02 + (.51 if r % 2 else 0), 4.0, -1.7 + r * .74), (.96, .1, .68), T, .04)
    box((0, 0.6, -3.45), (30, 7.4, .5), mat(counter, .3, coat=.6), .08)
    box((0, 0.9, -5.2), (30, 6.8, 3), mat(wall, .6), .05)
    # window
    fr = mat('cream' if k < 4 else 'gold', .4)
    box((-4.6, 3.95, 3.6), (4.2, .12, 3.6), mat(sky, .5, emit=1.0 if k != 4 else .8), 0)
    for x in (-6.7, -4.6, -2.5): box((x, 3.8, 3.6), (.2, .3, 3.9), fr, .04)
    for z in (1.75, 3.6, 5.45): box((-4.6, 3.8, z), (4.4, .3, .2), fr, .04)
    if k in (4, 5): ball((-5.5, 3.75, 4.6), .42, mat('FFF4C8', .5, emit=2.5), (1, .1, 1))
    else:
        for i in range(5): ball((-6.2 + i * .8, 3.8, 2.4 + .12 * (i % 3)), .5, mat('leaf' if k < 2 else 'FF9E7A', .8, emit=.2), (1.1, .1, .8))
    # shelves with jars and bowls
    sh = mat('wood', .5)
    cols = ['pink', 'gold', 'teal', 'red', 'purple', 'blue', 'cream', 'green']
    for z, x0, n in ((4.6, 2.2, 6), (2.5, 2.6, 5)):
        box((x0 + 2.4, 3.6, z - .1), (6.2, .9, .14), sh, .04)
        for i in range(n):
            x = x0 + i * 1.0 + random.uniform(-.1, .1); c = random.choice(cols); t = random.random()
            if t < .45:
                h = random.uniform(.6, 1.0); cyl((x, 3.6, z + h / 2), .33, h, mat(c, .2, coat=1), .06); cyl((x, 3.6, z + h + .06), .28, .14, mat('wood', .4), .03)
            elif t < .75: lathe([(0, 0), (.2, 0), (.42, .3), (.46, .45), (.4, .43), (0, .12)], mat(c, .2, coat=1), (x, 3.6, z))
            else: ball((x, 3.6, z + .32), .33, mat(c, .3, coat=.6))
    # hanging lamps and things on the counter
    for x in (-.4, 7.4):
        tube([(x, 2.4, 9), (x, 2.4, 7.5), (x, 2.4, 6.4)], .03, mat('black', .5)); lathe([(.12, .5), (.25, .4), (.75, -.1), (.7, -.12), (0, .3)], mat(['red', 'teal', 'pink', 'gold', 'blue', 'gold'][k], .2, coat=1), (x, 2.4, 6.0)); ball((x, 2.4, 5.95), .22, mat('FFF0B8', .5, emit=5))
        light((x, 2.2, 5.6), 160 if k > 2 else 70, .6, (1, .85, .6))
    lathe([(0, 0), (.55, 0), (.62, .1), (.62, 1.1), (.66, 1.15), (.6, 1.18), (0, 1.18)], mat('steel', .2, .8), (-6.6, 1.8, -3.2)); tube([(-6.0, 1.8, -2.35), (-5.2, 1.8, -2.25), (-4.7, 1.8, -2.25)], .09, mat('black', .4))
    for i, c in enumerate(('red', 'gold', 'leaf')): ball((5.6 + i * .8, 1.9 - .4 * (i % 2), -2.85), .4, mat(c, .2, coat=1))
    box((7.9, 2.4, -2.2), (.9, .7, 1.9), mat(cols[k], .3), .1)
    light((-6, -3, 8), 1500 * e, 5, sun); light((7, -6, 4), 420 * e, 7, (.8, .85, 1)); light((-4.6, 3.2, 3.6), 260 * e, 3.4, sun)
    if k == 5:
        for i in range(12): 
            x = -9 + i * 1.65; tr = shape([(-.42, 0), (.42, 0), (0, -.8)], .04, mat(cols[i % 8], .5), .02, (x, 2.0, 6.2 - .35 * math.sin((i % 4) / 3 * math.pi)))
        for i in range(60): ball((random.uniform(-9, 9), random.uniform(1, 3.5), random.uniform(-2, 7)), .05, mat(random.choice(cols), .4, emit=.8))
    render('kitchen%d' % k)
    im = bpy.data.images.load(os.path.join(OUT, 'kitchen%d.png' % k))
    sc.render.image_settings.file_format = 'WEBP'; sc.render.image_settings.quality = 88
    im.save_render(os.path.join(OUT, 'kitchen%d.webp' % k)); os.remove(os.path.join(OUT, 'kitchen%d.png' % k))


for a in sys.argv[sys.argv.index('--') + 1:]:
    room(int(a))
