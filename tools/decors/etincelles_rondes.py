#!/usr/bin/env python3
"""Remplace les étincelles et grains de poussière peints en croix « + » (ou en carrés) d'un
calque de particules par des points ronds doux, sans branches (règle DA 08/12 : pas de croix).

Chaque tache isolée (composante de pixels d'alpha > SEUIL, au plus MAX_PX pixels) est effacée
et redessinée comme une tache gaussienne ronde centrée au même endroit, de même couleur moyenne
et de même quantité de lumière (somme des alphas conservée), rayon tiré de sa surface. Les
grandes taches (halos peints, nappes de poussière) ne bougent pas.

  python3 tools/decors/etincelles_rondes.py <calque.png> [sortie.png]   # sans sortie : en place
  python3 tools/decors/etincelles_rondes.py --compter <calque.png> ...  # croix détectées
"""
import sys
from collections import deque

import numpy as np
from PIL import Image

SEUIL = 15
MAX_PX = 40


def composantes(masque: np.ndarray):
    vu = np.zeros_like(masque, dtype=bool)
    h, w = masque.shape
    for y0, x0 in zip(*np.nonzero(masque)):
        if vu[y0, x0]:
            continue
        pile = deque([(y0, x0)])
        vu[y0, x0] = True
        pts = []
        while pile:
            y, x = pile.popleft()
            pts.append((y, x))
            if len(pts) > MAX_PX:
                # grande tache : on la parcourt quand même pour la marquer, sans la garder
                pass
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                yy, xx = y + dy, x + dx
                if 0 <= yy < h and 0 <= xx < w and masque[yy, xx] and not vu[yy, xx]:
                    vu[yy, xx] = True
                    pile.append((yy, xx))
        yield pts


def compter_croix(a: np.ndarray) -> int:
    """Croix dures : centre visible, quatre branches presque aussi opaques, diagonales vides."""
    m = a[..., 3].astype(np.float64)
    c, up, dn, l, r = m[1:-1, 1:-1], m[:-2, 1:-1], m[2:, 1:-1], m[1:-1, :-2], m[1:-1, 2:]
    diag = np.maximum.reduce([m[:-2, :-2], m[:-2, 2:], m[2:, :-2], m[2:, 2:]])
    bras = np.minimum.reduce([up, dn, l, r])
    return int(((c > SEUIL) & (bras >= 0.7 * c) & (diag < 0.3 * c)).sum())


def arrondir(a: np.ndarray) -> tuple[np.ndarray, int]:
    out = a.astype(np.float64).copy()
    alpha = a[..., 3].astype(np.float64)
    masque = a[..., 3] > SEUIL
    n = 0
    taches = []
    for pts in composantes(masque):
        if len(pts) > MAX_PX:
            continue
        ys = np.array([p[0] for p in pts])
        xs = np.array([p[1] for p in pts])
        poids = alpha[ys, xs]
        total = poids.sum()
        if total <= 0:
            continue
        couleur = (a[ys, xs, :3].astype(np.float64) * poids[:, None]).sum(0) / total
        cy, cx = (ys * poids).sum() / total, (xs * poids).sum() / total
        taches.append((cy, cx, total, couleur, len(pts)))
        # efface la tache et son liseré d'alpha faible (voisinage 1 px)
        y0, y1, x0, x1 = ys.min() - 1, ys.max() + 2, xs.min() - 1, xs.max() + 2
        y0, x0 = max(y0, 0), max(x0, 0)
        bloc = out[y0:y1, x0:x1, 3]
        bloc[bloc <= SEUIL * 1.5] = 0
        out[ys, xs, 3] = 0
        n += 1
    h, w = alpha.shape
    for cy, cx, total, couleur, surface in taches:
        sigma = max(0.55, 0.42 * np.sqrt(surface))
        r = int(np.ceil(sigma * 3))
        y0, y1 = max(int(cy) - r, 0), min(int(cy) + r + 2, h)
        x0, x1 = max(int(cx) - r, 0), min(int(cx) + r + 2, w)
        yy, xx = np.mgrid[y0:y1, x0:x1]
        g = np.exp(-((yy - cy) ** 2 + (xx - cx) ** 2) / (2 * sigma * sigma))
        g *= total / g.sum()
        g = np.minimum(g, 255.0)
        a_old = out[y0:y1, x0:x1, 3]
        a_new = a_old + g * (1 - a_old / 255.0)
        mix = np.where(a_new > 0, g / np.maximum(a_new, 1e-6), 0)[..., None]
        out[y0:y1, x0:x1, :3] = out[y0:y1, x0:x1, :3] * (1 - mix) + couleur * mix
        out[y0:y1, x0:x1, 3] = a_new
    return np.clip(out + 0.5, 0, 255).astype(np.uint8), n


def main(args):
    if args and args[0] == "--compter":
        for f in args[1:]:
            print(f, compter_croix(np.asarray(Image.open(f).convert("RGBA"))))
        return 0
    if not args:
        print(__doc__)
        return 2
    src = args[0]
    dst = args[1] if len(args) > 1 else src
    a = np.asarray(Image.open(src).convert("RGBA"))
    avant = compter_croix(a)
    b, n = arrondir(a)
    Image.fromarray(b, "RGBA").save(dst)
    print(f"{src} : {n} taches arrondies, croix {avant} -> {compter_croix(b)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
