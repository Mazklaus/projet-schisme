#!/usr/bin/env python3
"""Rig provisoire d'un nouveau personnage Astartes, tiré d'un rig 5b livré (commande GD 02/12, ép. 2).

Le Lead peut ainsi poser le personnage dans l'épisode jouable avant que CA1 et TP2 peignent ses
vraies pièces. Le rig copié garde ses pièces, ses pivots et ses normales, avec trois changements :
- casque porté (rig.json « casque_porte ») : le visage du rig source ne doit jamais apparaître sous
  un autre nom. Les têtes nues (tete, tete_face, yeux_fermes*) deviennent transparentes, et
  casque_main est retiré (sans lui, le moteur garde le casque sur la tête pendant un geste
  « casque »: "main") ;
- couleur de l'armure en option (« --armure #rrggbb ») : l'os (pixels peu saturés, teinte 15–75° ou presque gris)
  prend cette teinte et cette saturation, à valeur proportionnelle, et rig.json reçoit
  « armure_os »: false (pas d'accord os en jeu) ;
- rig.json marqué « provisoire » (perso, source, date) ; l'arrivée des vraies pièces le remplace.

Usage :
  python3 tools/sprites/rig_provisoire.py --perso venn --source krenn
  python3 tools/sprites/rig_provisoire.py --perso akhenet --source dremm --armure "#8E2420"
Les vues pied et pied_gauche du rig source sont copiées si elles existent.
"""
import argparse
import colorsys
import datetime
import json
import shutil
from pathlib import Path

import numpy as np
from PIL import Image

RACINE = Path(__file__).resolve().parents[2]
PERSOS = RACINE / "assets" / "personnages"
TETES_NUES = ["tete", "tete_face", "yeux_fermes", "yeux_fermes_face"]
RETIREES = ["casque_main"]
VUES = ["pied", "pied_gauche"]


def recolorer(chemin: Path, teinte: tuple, valeur: float) -> None:
    im = Image.open(chemin).convert("RGBA")
    a = np.asarray(im).astype(np.float32) / 255.0
    rgb = a[..., :3]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-4)
    # Teinte en degrés (formule HSV), seulement pour le masque os.
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    d = np.maximum(mx - mn, 1e-4)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    os_ = (sat < 0.45) & (mx > 0.12) & (((h > 15) & (h < 75)) | (sat < 0.15)) & (a[..., 3] > 0)
    th, ts, tv = teinte
    # Valeur proportionnelle : l'os du rig source (p90 ≈ 0,66) va vers tv.
    v = np.clip(mx * (tv / 0.66) * valeur, 0, 1)
    # Couleur cible : teinte et saturation fixes, valeur v.
    tr, tg, tb = colorsys.hsv_to_rgb(th / 360.0, ts, 1.0)
    nouv = np.stack([v * tr, v * tg, v * tb], -1)
    rgb2 = np.where(os_[..., None], nouv, rgb)
    out = np.concatenate([rgb2, a[..., 3:]], -1)
    Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(chemin)


def vider(chemin: Path) -> None:
    im = Image.open(chemin)
    Image.new("RGBA", im.size, (0, 0, 0, 0)).save(chemin)


def copier_vue(perso: str, source: str, vue: str, armure: str, valeur: float) -> bool:
    src = PERSOS / source / vue
    if not (src / "rig.json").exists():
        return False
    dst = PERSOS / perso / vue
    dst.mkdir(parents=True, exist_ok=True)
    rig = json.loads((src / "rig.json").read_text())
    for n in RETIREES:
        rig["pieces"].pop(n, None)
    garder = {p["fichier"] for p in rig["pieces"].values()}
    garder |= {f.replace(".png", "_normal.png") for f in garder}
    if isinstance(rig.get("ombre"), dict):
        garder.add(rig["ombre"]["fichier"])
    for f in sorted(src.glob("*.png")):
        if f.name in garder:
            shutil.copyfile(f, dst / f.name)
    for n in TETES_NUES:
        p = rig["pieces"].get(n)
        if p and (dst / p["fichier"]).exists():
            vider(dst / p["fichier"])
            normale = dst / p["fichier"].replace(".png", "_normal.png")
            if normale.exists():
                normale.unlink()
    if armure:
        col = armure.lstrip("#")
        rr, gg, bb = (int(col[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
        th, ts, tv = colorsys.rgb_to_hsv(rr, gg, bb)
        for n, p in rig["pieces"].items():
            if n in TETES_NUES:
                continue
            f = dst / p["fichier"]
            if f.exists():
                recolorer(f, (th * 360.0, ts, tv), valeur)
    rig["perso"] = perso
    rig["casque_porte"] = True
    if armure:
        # Autre légion : pas d'accord os ni de plafond de saturation en jeu (IntegrationFigure).
        rig["armure_os"] = False
    rig["provisoire"] = {
        "source": f"{source}/{vue}",
        "date": datetime.date.today().isoformat(),
        "armure": armure or "inchangée",
        "_doc": "Rig provisoire (tools/sprites/rig_provisoire.py, commande GD 02/12) : casque porté, "
                "têtes nues vides. À remplacer par les pièces peintes de CA1 et TP2.",
    }
    (dst / "rig.json").write_text(json.dumps(rig, ensure_ascii=False, indent=1) + "\n")
    return True


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--perso", required=True)
    ap.add_argument("--source", required=True, help="rig 5b livré (dremm, krenn, vaskar)")
    ap.add_argument("--armure", default="", help="#rrggbb : couleur de l'os de l'armure")
    ap.add_argument("--valeur", type=float, default=1.0, help="facteur de valeur de l'armure recolorée")
    a = ap.parse_args()
    for vue in VUES:
        if copier_vue(a.perso, a.source, vue, a.armure, a.valeur):
            print(f"{a.perso}/{vue} <- {a.source}/{vue}")


if __name__ == "__main__":
    main()
