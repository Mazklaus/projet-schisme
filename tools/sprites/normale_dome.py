# usage : normale_dome.py piece.png piece_normal.png [rayon_px=10]
# Normale en dôme recalculée sur l'alpha d'une pièce (tête détourée) : l'ancienne normale suivait
# l'ancien contour et posait une arête dure à l'intérieur de la nouvelle silhouette.
import sys, numpy as np
from PIL import Image
src, sortie = sys.argv[1], sys.argv[2]; R = float(sys.argv[3]) if len(sys.argv) > 3 else 10.0
t = np.asarray(Image.open(src).convert('RGBA')).astype(float)
a = t[..., 3] / 255.0
m = a > 0.5
mp = np.pad(m, 1)
dehors = np.argwhere(~mp).astype(float)
Y, X = np.mgrid[0:mp.shape[0], 0:mp.shape[1]]
d = np.full(mp.shape, 0.0)
pts = np.argwhere(mp)
for (y, x) in pts:
    d[y, x] = np.sqrt(((dehors - (y, x)) ** 2).sum(1)).min()
d = d[1:-1, 1:-1]
u = np.clip(d / R, 0, 1)
h = np.sqrt(1 - (1 - u) ** 2) * R
k = np.array([1, 4, 6, 4, 1], float); k /= k.sum()
for ax in (0, 1):
    h = np.apply_along_axis(lambda v: np.convolve(np.pad(v, 2, mode='edge'), k, 'valid'), ax, h)
gy, gx = np.gradient(h)
n = np.dstack([-gx, gy, np.ones_like(h)])
n /= np.linalg.norm(n, axis=2, keepdims=True)
out = np.zeros(t.shape, np.uint8)
out[..., :3] = np.clip(128 + 127 * n, 0, 255).astype(np.uint8)
out[..., 3] = t[..., 3].astype(np.uint8)
out[a == 0, :3] = (128, 128, 255)
Image.fromarray(out, 'RGBA').save(sortie)
