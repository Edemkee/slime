"""Contact sheet of a folder of sprites, for a quick look. python contact.py <out.png> <cols> <files...> (run with Blender: -b -P contact.py -- ...)"""
import bpy, sys, numpy as np
out, cols, *files = sys.argv[sys.argv.index('--') + 1:]
import os; files = [os.path.abspath(f) for f in files]
cols = int(cols); S = 192
rows = -(-len(files) // cols)
sheet = np.zeros((rows * S, cols * S, 4), dtype=np.float32); sheet[..., :3] = (0.16, 0.13, 0.26); sheet[..., 3] = 1
for i, f in enumerate(files):
    im = bpy.data.images.load(f); w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32); im.pixels.foreach_get(a); a = a.reshape(h, w, 4)
    st = max(1, int(np.ceil(max(w, h) / S))); a = a[::st, ::st][:S, :S]
    r, c = rows - 1 - i // cols, i % cols
    t = sheet[r * S:r * S + a.shape[0], c * S:c * S + a.shape[1]]
    t[..., :3] = t[..., :3] * (1 - a[..., 3:]) + a[..., :3] * a[..., 3:]
im = bpy.data.images.new('s', cols * S, rows * S, alpha=True); im.pixels.foreach_set(sheet.ravel()); im.filepath_raw = out; im.file_format = 'PNG'; im.save()
