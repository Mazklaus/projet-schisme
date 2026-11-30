#!/usr/bin/env python3
"""Éclairs de bouche : remplace les repères en croix d'un calque de tirs par de vraies gerbes.

Le calque 46_tirs d'un décor (fusion additive) marque chaque fenêtre de tir par une petite
croix blanche. Sur une image fixe, ces croix se lisent comme des étoiles ou des artefacts
(refus GD/DA du 30/11). Cet outil garde les positions et dessine à leur place une gerbe de
bouche : noyau blanc-jaune, trois à cinq dards orange effilés dans un cône, et un halo chaud
bref qui déborde sur le tableau de la fenêtre. Sans croix.

    python3 tools/eclairs_bouche.py calques/46_tirs_croix.png calques/46_tirs.png [--graine 46]
    python3 tools/eclairs_bouche.py positions.json calques/46_tirs.png --taille 1920x1080

Entrée : soit un PNG de repères (chaque amas de pixels opaques = un tir, centre = pixel le plus
lumineux), soit un JSON [[x, y], …] ou {"tirs": [[x, y], …]}. Sortie : PNG RGBA à fond
transparent, plus <sortie>.positions.json pour retrouver les tirs après une refonte du décor.
L'animation par fenêtre reste celle de mise_en_scene (« anim »: « eclairs », cellule_px 60).
"""
import argparse
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SUR = 4  # suréchantillonnage pour l'anticrénelage


def centres_depuis_png(chemin, seuil=20):
    a = np.asarray(Image.open(chemin).convert("RGBA")).astype(int)
    masque = a[..., 3] > seuil
    lum = a[..., :3].sum(axis=2) * a[..., 3]
    vu = np.zeros_like(masque)
    h, w = masque.shape
    centres = []
    for y0, x0 in zip(*np.nonzero(masque)):
        if vu[y0, x0]:
            continue
        pile, amas = [(y0, x0)], []
        vu[y0, x0] = True
        while pile:
            y, x = pile.pop()
            amas.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < h and 0 <= xx < w and masque[yy, xx] and not vu[yy, xx]:
                        vu[yy, xx] = True
                        pile.append((yy, xx))
        if len(amas) < 3:
            continue
        y, x = max(amas, key=lambda p: lum[p])
        centres.append([int(x), int(y)])
    return sorted(centres, key=lambda p: (p[1], p[0])), (w, h)


def gerbe(img_rgb, img_a, cx, cy, rnd):
    """Dessine un tir sur des calques suréchantillonnés (couleur et alpha séparés)."""
    d_rgb, d_a = ImageDraw.Draw(img_rgb), ImageDraw.Draw(img_a)
    cx, cy = cx * SUR, cy * SUR
    axe = rnd.uniform(0, 2 * math.pi)
    for _ in range(rnd.randint(3, 5)):
        ang = axe + rnd.uniform(-0.7, 0.7)
        long_ = rnd.uniform(14, 26) * SUR
        larg = rnd.uniform(2.8, 4.2) * SUR
        bout = (cx + math.cos(ang) * long_, cy + math.sin(ang) * long_)
        n = (-math.sin(ang) * larg, math.cos(ang) * larg)
        poly = [(cx + n[0], cy + n[1]), bout, (cx - n[0], cy - n[1])]
        d_rgb.polygon(poly, fill=(255, 150, 60))
        d_a.polygon(poly, fill=200)
    # petite contre-gerbe (recul des gaz), plus courte
    ang = axe + math.pi + rnd.uniform(-0.4, 0.4)
    long_ = rnd.uniform(5, 9) * SUR
    n = (-math.sin(ang) * 2.2 * SUR, math.cos(ang) * 2.2 * SUR)
    poly = [(cx + n[0], cy + n[1]), (cx + math.cos(ang) * long_, cy + math.sin(ang) * long_), (cx - n[0], cy - n[1])]
    d_rgb.polygon(poly, fill=(255, 170, 90))
    d_a.polygon(poly, fill=150)
    r = rnd.uniform(4.0, 5.5) * SUR
    d_rgb.ellipse([cx - r, cy - r * 0.8, cx + r, cy + r * 0.8], fill=(255, 244, 214))
    d_a.ellipse([cx - r, cy - r * 0.8, cx + r, cy + r * 0.8], fill=255)


def halo(alpha, rgb, cx, cy, rnd):
    h, w = alpha.shape
    rayon = rnd.uniform(16, 24)
    x0, x1 = max(0, int(cx - rayon * 3)), min(w, int(cx + rayon * 3))
    y0, y1 = max(0, int(cy - rayon * 3)), min(h, int(cy + rayon * 3))
    yy, xx = np.mgrid[y0:y1, x0:x1]
    g = np.exp(-((xx - cx) ** 2 + (yy - cy) ** 2) / (2 * rayon ** 2)) * rnd.uniform(0.45, 0.6)
    zone = alpha[y0:y1, x0:x1]
    plus = g * (1 - zone)
    rgb[y0:y1, x0:x1] = (rgb[y0:y1, x0:x1] * zone[..., None] + np.array([255, 140, 55]) * plus[..., None]) / np.maximum(zone + plus, 1e-6)[..., None]
    alpha[y0:y1, x0:x1] = zone + plus


def generer(centres, taille, graine=46):
    w, h = taille
    rnd = random.Random(graine)
    alpha = np.zeros((h, w))
    rgb = np.zeros((h, w, 3))
    graines = [rnd.random() for _ in centres]
    for (x, y), gr in zip(centres, graines):
        halo(alpha, rgb, x, y, random.Random(gr))
    grand_rgb = Image.new("RGB", (w * SUR, h * SUR))
    grand_a = Image.new("L", (w * SUR, h * SUR))
    for (x, y), gr in zip(centres, graines):
        gerbe(grand_rgb, grand_a, x, y, random.Random(gr + 1))
    g_a = np.asarray(grand_a.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.4))).astype(float) / 255
    g_rgb = np.asarray(grand_rgb.resize((w, h), Image.LANCZOS)).astype(float)
    # la gerbe recouvre le halo
    rgb = np.where(g_a[..., None] > 0, (g_rgb * g_a[..., None] + rgb * alpha[..., None] * (1 - g_a[..., None]))
                   / np.maximum(g_a + alpha * (1 - g_a), 1e-6)[..., None], rgb)
    alpha = g_a + alpha * (1 - g_a)
    out = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("entree")
    ap.add_argument("sortie")
    ap.add_argument("--graine", type=int, default=46)
    ap.add_argument("--taille", default="1920x1080", help="pour une entrée JSON")
    a = ap.parse_args(argv)
    if a.entree.endswith(".json"):
        j = json.loads(Path(a.entree).read_text(encoding="utf-8"))
        centres = j["tirs"] if isinstance(j, dict) else j
        taille = tuple(int(v) for v in a.taille.split("x"))
    else:
        centres, taille = centres_depuis_png(a.entree)
    generer(centres, taille, a.graine).save(a.sortie)
    Path(a.sortie + ".positions.json").write_text(json.dumps({"tirs": centres, "taille": list(taille)}, indent=1), encoding="utf-8")
    print(f"{len(centres)} tir(s) -> {a.sortie}")


if __name__ == "__main__":
    main()
