#!/usr/bin/env python3
"""Remplace les étincelles et grains de poussière peints en croix « + » (ou en carrés) d'un
calque de particules par des points ronds doux, sans branches (règle DA 08/12 : pas de croix).

v2 (retour DA/Gameplay 08/12 : la v1 laissait des croix de 1-2 px et des carrés creusés dans le
voile) :
- un point est une petite tache qui dépasse le voile LOCAL (médiane 9 px du calque) d'au moins
  DELTA, et non un seuil absolu ; les grandes taches (halos, nappes) ne bougent pas ;
- sa boîte élargie est remplacée par le voile local lissé (aucun trou, aucun carré) ;
- il est redessiné en disque anticrénelé (suréchantillonnage x4) d'au moins DIAM_MIN px de
  diamètre à la résolution 1080 (x2 en 4k, voir --echelle), avec une chute radiale douce, à
  l'opacité de crête et à la couleur du point d'origine.
À lancer sur les ORIGINAUX (avant v1), pas sur une sortie v1.

  python3 tools/decors/etincelles_rondes.py [--echelle 2] <calque.png> [sortie.png]  # sans sortie : en place
  python3 tools/decors/etincelles_rondes.py --compter <calque.png> ...               # croix détectées
"""
import sys
from collections import deque

import numpy as np
from PIL import Image
from scipy import ndimage

SEUIL = 15        # pour le compteur de croix
DELTA = 12        # un point dépasse le voile local d'au moins DELTA
MAX_PX = 40       # au-delà (en 1080), tache = halo ou nappe : inchangée
DIAM_MIN = 4.0    # diamètre minimal d'un point en 1080
SS = 4            # suréchantillonnage du disque


def compter_croix(a: np.ndarray) -> int:
    """Croix : centre visible, quatre branches presque aussi opaques, diagonales nettement plus
    faibles (comptées au-dessus du voile local)."""
    m = a[..., 3].astype(np.float64)
    m = m - ndimage.median_filter(m, size=9)
    c, up, dn, l, r = m[1:-1, 1:-1], m[:-2, 1:-1], m[2:, 1:-1], m[1:-1, :-2], m[1:-1, 2:]
    diag = np.maximum.reduce([m[:-2, :-2], m[:-2, 2:], m[2:, :-2], m[2:, 2:]])
    bras = np.minimum.reduce([up, dn, l, r])
    return int(((c > SEUIL) & (bras >= 0.45 * c) & (diag < 0.6 * bras)).sum())


def disque(rayon: float, cy: float, cx: float, y0: int, x0: int, h: int, w: int) -> np.ndarray:
    """Couverture 0..1 d'un disque plein à bord anticrénelé (1,2 px de fondu), légèrement plus clair
    au centre (1 - 0,35 (d/R)^2), suréchantillonné x4."""
    yy, xx = np.mgrid[0:h * SS, 0:w * SS]
    yy = y0 + (yy + 0.5) / SS - 0.5
    xx = x0 + (xx + 0.5) / SS - 0.5
    d = np.sqrt((yy - cy) ** 2 + (xx - cx) ** 2)
    p = np.clip((rayon - d) / 1.2 + 0.5, 0.0, 1.0) * np.clip(1 - 0.35 * (d / rayon) ** 2, 0, 1)
    return p.reshape(h, SS, w, SS).mean(axis=(1, 3))


def arrondir(a: np.ndarray, echelle: float = 1.0) -> tuple[np.ndarray, int]:
    out = a.astype(np.float64).copy()
    alpha = out[..., 3]
    taille = int(round(9 * echelle)) | 1
    voile = ndimage.median_filter(alpha, size=taille)
    voile = ndimage.gaussian_filter(voile, 1.5 * echelle)
    rgb_voile = np.stack([ndimage.gaussian_filter(out[..., k] * (alpha > 0), 3 * echelle) /
                          np.maximum(ndimage.gaussian_filter((alpha > 0) * 1.0, 3 * echelle), 1e-6)
                          for k in range(3)], -1)
    masque = (alpha - voile) > DELTA
    lab, n = ndimage.label(masque, structure=np.ones((3, 3)))
    max_px = MAX_PX * echelle * echelle
    taches = []
    h, w = alpha.shape
    marge = int(np.ceil(2 * echelle))
    for i, sl in enumerate(ndimage.find_objects(lab), start=1):
        sel = lab[sl] == i
        surf = int(sel.sum())
        if surf > max_px:
            continue
        ys, xs = np.nonzero(sel)
        ys = ys + sl[0].start
        xs = xs + sl[1].start
        exc = np.maximum(alpha[ys, xs] - voile[ys, xs], 0)
        tot = exc.sum()
        if tot <= 0:
            continue
        couleur = (out[ys, xs, :3] * exc[:, None]).sum(0) / tot
        cy, cx = (ys * exc).sum() / tot, (xs * exc).sum() / tot
        crete = float(alpha[ys, xs].max())
        taches.append((cy, cx, crete, couleur, surf))
        y0, y1 = max(ys.min() - marge, 0), min(ys.max() + marge + 1, h)
        x0, x1 = max(xs.min() - marge, 0), min(xs.max() + marge + 1, w)
        bloc = (slice(y0, y1), slice(x0, x1))
        out[bloc][..., 3] = voile[bloc]
        out[bloc][..., :3] = rgb_voile[bloc]
    for cy, cx, crete, couleur, surf in taches:
        rayon = max(DIAM_MIN * echelle / 2, np.sqrt(surf / np.pi) + 0.4 * echelle)
        r = int(np.ceil(rayon)) + 1
        y0, y1 = max(int(round(cy)) - r, 0), min(int(round(cy)) + r + 1, h)
        x0, x1 = max(int(round(cx)) - r, 0), min(int(round(cx)) + r + 1, w)
        g = disque(rayon, cy, cx, y0, x0, y1 - y0, x1 - x0) * crete
        a_old = out[y0:y1, x0:x1, 3]
        a_new = g + a_old * (1 - g / 255.0)
        mix = np.where(a_new > 0, g / np.maximum(a_new, 1e-6), 0)[..., None]
        out[y0:y1, x0:x1, :3] = out[y0:y1, x0:x1, :3] * (1 - mix) + couleur * mix
        out[y0:y1, x0:x1, 3] = a_new
    return np.clip(out + 0.5, 0, 255).astype(np.uint8), len(taches)


def main(args):
    if args and args[0] == "--compter":
        for f in args[1:]:
            print(f, compter_croix(np.asarray(Image.open(f).convert("RGBA"))))
        return 0
    echelle = 1.0
    if args[:1] == ["--echelle"]:
        echelle = float(args[1])
        args = args[2:]
    if not args:
        print(__doc__)
        return 2
    src = args[0]
    dst = args[1] if len(args) > 1 else src
    a = np.asarray(Image.open(src).convert("RGBA"))
    avant = compter_croix(a)
    b, n = arrondir(a, echelle)
    Image.fromarray(b, "RGBA").save(dst)
    print(f"{src} : {n} points arrondis, croix {avant} -> {compter_croix(b)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
