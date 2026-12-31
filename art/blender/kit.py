"""Small modelling kit for the game's sprites. Everything is built from code, so any sprite can be re-rendered.

Scene convention: camera looks along +Y at the XZ plane, 1 Blender unit = `ortho` / pixels.
"""
import bpy, math, os, sys
from mathutils import Vector, Matrix

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'art')
TAU = math.tau

# Palette shared with src/view/look.gd
PAL = dict(green='5BE37D', deep='1FA36B', gold='FFC23D', amber='FF9A2E', red='FF4D5E', pink='FF8FB8', purple='A66BFF',
           blue='4FB3FF', ice='BFEAFF', cream='FFF3DD', wood='B5713C', dark='3A2B52', steel='AEBBD0', white='FFFFFF', black='1D1730',
           brown='7A4526', leaf='3FBF5A', teal='35D0C0')


def rgb(h):
    h = PAL.get(h, h)
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1.0,)


def reset(w, h, ortho, tilt=0.0, samples=32, transparent=True, exposure=0.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    for e in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            sc.render.engine = e
            break
        except TypeError:
            pass
    sc.eevee.taa_render_samples = samples
    for k, v in (('use_raytracing', True), ('use_shadows', True)):
        if hasattr(sc.eevee, k):
            setattr(sc.eevee, k, v)
    r = sc.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = w, h, 100
    r.film_transparent = transparent
    r.image_settings.file_format = 'PNG'
    r.image_settings.color_mode = 'RGBA'
    r.image_settings.compression = 60
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.exposure = exposure
    cam = bpy.data.cameras.new('cam')
    cam.type = 'ORTHO'
    cam.ortho_scale = ortho
    co = bpy.data.objects.new('cam', cam)
    a = math.radians(tilt)
    co.location = (0, -20 * math.cos(a), 20 * math.sin(a))
    co.rotation_euler = (math.pi / 2 - a, 0, 0)
    sc.collection.objects.link(co)
    sc.camera = co
    w_ = bpy.data.worlds.new('w')
    sc.world = w_
    w_.use_nodes = True
    w_.node_tree.nodes['Background'].inputs[0].default_value = (0.42, 0.40, 0.62, 1)
    w_.node_tree.nodes['Background'].inputs[1].default_value = 0.75
    return sc


def light(loc, energy, size=4.0, color=(1, 1, 1), kind='AREA'):
    d = bpy.data.lights.new('l', kind)
    d.energy = energy
    d.color = color
    if kind == 'AREA':
        d.size = size
    o = bpy.data.objects.new('l', d)
    o.location = loc
    o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(o)
    return o


def studio(k=1.0):
    light((-4, -6, 6), 700 * k, 4, (1, .95, .86))
    light((5, -5, 1), 180 * k, 5, (.75, .8, 1))
    light((3, 5, 5), 700 * k, 3, (1, .8, .95))
    light((-5, 4, -1), 260 * k, 3, (.6, .8, 1))


def mat(color, rough=0.3, metal=0.0, emit=0.0, alpha=1.0, coat=0.4, sss=0.0, trans=0.0):
    m = bpy.data.materials.new('m')
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    c = rgb(color)
    def put(name, v):
        if name in b.inputs:
            b.inputs[name].default_value = v
    put('Base Color', c)
    put('Roughness', rough)
    put('Metallic', metal)
    put('Coat Weight', coat)
    put('Coat Roughness', 0.1)
    put('Alpha', alpha)
    put('Subsurface Weight', sss)
    put('Subsurface Radius', (0.3, 0.3, 0.3))
    put('Transmission Weight', trans)
    if emit:
        put('Emission Color', c)
        put('Emission Strength', emit)
    if alpha < 1:
        m.surface_render_method = 'BLENDED'
    return m


def finish(o, m=None, bevel=0.0, sub=0, smooth=True):
    if m:
        o.data.materials.clear()
        o.data.materials.append(m)
    if bevel:
        b = o.modifiers.new('b', 'BEVEL')
        b.width = bevel
        b.segments = 5
        b.limit_method = 'ANGLE'
    if sub:
        s = o.modifiers.new('s', 'SUBSURF')
        s.levels = s.render_levels = sub
    if smooth and hasattr(o.data, 'polygons'):
        for p in o.data.polygons:
            p.use_smooth = True
    return o


def ball(loc=(0, 0, 0), r=1.0, m=None, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r, location=loc)
    o = bpy.context.object
    o.scale = scale
    return finish(o, m)


def box(loc=(0, 0, 0), size=(1, 1, 1), m=None, bevel=0.06, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, m, bevel)


def cyl(loc=(0, 0, 0), r=1.0, h=1.0, m=None, bevel=0.04, rot=(0, 0, 0), r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=64, radius1=r, radius2=r if r2 is None else r2, depth=h, location=loc, rotation=rot)
    return finish(bpy.context.object, m, bevel)


def torus(loc=(0, 0, 0), R=1.0, r=0.25, m=None, rot=(math.pi / 2, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=64, minor_segments=24, location=loc, rotation=rot)
    return finish(bpy.context.object, m)


def lathe(profile, m=None, loc=(0, 0, 0), steps=96, sub=0):
    """Profile: list of (radius, z). Spun around Z."""
    vs, fs = [], []
    n = len(profile)
    for i in range(steps):
        a = TAU * i / steps
        for r, z in profile:
            vs.append((r * math.cos(a), r * math.sin(a), z))
    for i in range(steps):
        for j in range(n - 1):
            a, b = i * n + j, ((i + 1) % steps) * n + j
            fs.append((a, b, b + 1, a + 1))
    me = bpy.data.meshes.new('lathe')
    me.from_pydata(vs, [], fs)
    o = bpy.data.objects.new('lathe', me)
    o.location = loc
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    finish(o, m, 0, sub)
    return o


def tube(points, r, m=None, cyclic=False, taper=None, res=12):
    c = bpy.data.curves.new('t', 'CURVE')
    c.dimensions = '3D'
    c.bevel_depth = r
    c.bevel_resolution = 6
    c.use_fill_caps = True
    c.resolution_u = res
    s = c.splines.new('BEZIER')
    s.bezier_points.add(len(points) - 1)
    for i, p in enumerate(points):
        bp = s.bezier_points[i]
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
        if taper:
            bp.radius = taper[i]
    s.use_cyclic_u = cyclic
    o = bpy.data.objects.new('t', c)
    if m:
        c.materials.append(m)
    bpy.context.scene.collection.objects.link(o)
    return o


def shape(points, depth, m=None, bevel=0.08, loc=(0, 0, 0)):
    """Flat outline in XZ, extruded along Y, with round edges."""
    c = bpy.data.curves.new('s', 'CURVE')
    c.dimensions = '2D'
    c.fill_mode = 'BOTH'
    c.extrude = depth / 2
    c.bevel_depth = bevel
    c.bevel_resolution = 5
    s = c.splines.new('POLY')
    s.points.add(len(points) - 1)
    for i, (x, z) in enumerate(points):
        s.points[i].co = (x, z, 0, 1)
    s.use_cyclic_u = True
    o = bpy.data.objects.new('s', c)
    o.rotation_euler = (math.pi / 2, 0, 0)
    o.location = loc
    if m:
        c.materials.append(m)
    bpy.context.scene.collection.objects.link(o)
    return o


def text(body, size, depth, m, loc=(0, 0, 0), bevel=0.05, spacing=1.0):
    c = bpy.data.curves.new('txt', 'FONT')
    c.body = body
    c.size = size
    c.extrude = depth / 2
    c.bevel_depth = bevel
    c.bevel_resolution = 5
    c.align_x, c.align_y = 'CENTER', 'CENTER'
    c.offset = size * 0.02
    c.space_character = spacing
    o = bpy.data.objects.new('txt', c)
    o.rotation_euler = (math.pi / 2, 0, 0)
    o.location = loc
    c.materials.append(m)
    bpy.context.scene.collection.objects.link(o)
    return o


def meta(balls, m, res=0.05):
    """Gooey union of balls: list of (x, y, z, r)."""
    mb = bpy.data.metaballs.new('g')
    mb.resolution = mb.render_resolution = res
    mb.threshold = 0.35
    for x, y, z, r in balls:
        e = mb.elements.new()
        e.co = (x, y, z)
        e.radius = r * 1.55
    o = bpy.data.objects.new('g', mb)
    mb.materials.append(m)
    bpy.context.scene.collection.objects.link(o)
    return o


def group(objs, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    e = bpy.data.objects.new('grp', None)
    bpy.context.scene.collection.objects.link(e)
    for o in objs:
        if o.parent is None:
            o.parent = e
    e.location, e.rotation_euler, e.scale = loc, rot, (scale,) * 3
    return e


def eyes(z=0.1, y=-0.9, gap=0.32, r=0.17, look=(0, 0)):
    w, b = mat('white', .15), mat('black', .1)
    out = []
    for s in (-1, 1):
        out.append(ball((s * gap, y, z), r, w, (1, .6, 1.15)))
        out.append(ball((s * gap + look[0], y - r * .5, z + look[1]), r * .55, b, (1, .6, 1.1)))
        out.append(ball((s * gap + look[0] - r * .2, y - r * .85, z + look[1] + r * .25), r * .17, mat('white', .2, emit=1)))
    return out


def render(name):
    path = os.path.join(OUT, name + '.png')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def sheet(frames, name, cols=None):
    """Packs rendered frames (paths) into one horizontal sheet and removes them."""
    import numpy as np
    ims = [bpy.data.images.load(f) for f in frames]
    w, h = ims[0].size
    cols = cols or len(ims)
    rows = -(-len(ims) // cols)
    out = np.zeros((h * rows, w * cols, 4), dtype=np.float32)
    for i, im in enumerate(ims):
        a = np.empty(w * h * 4, dtype=np.float32)
        im.pixels.foreach_get(a)
        r, c = rows - 1 - i // cols, i % cols
        out[r * h:(r + 1) * h, c * w:(c + 1) * w] = a.reshape(h, w, 4)
    res = bpy.data.images.new('sheet', w * cols, h * rows, alpha=True)
    res.pixels.foreach_set(out.ravel())
    res.filepath_raw = os.path.join(OUT, name + '.png')
    res.file_format = 'PNG'
    res.save()
    for f in frames:
        os.remove(f)
