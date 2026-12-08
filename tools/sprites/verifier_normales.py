#!/usr/bin/env python3
"""Contrôle (et correction) du sens des normales des rigs de personnages.

Convention du moteur (Godot 2D, OpenGL, DA 08/12) : une normale pointe vers l'extérieur de la
pièce, dans l'espace de l'image : canal ROUGE > 128 sur le bord DROIT d'une pièce, canal VERT
> 128 sur son bord HAUT, quelle que soit la vue (pied, pied_gauche, pied_dos, pied_face).
Une normale inversée fait éclairer par une lampe le côté qui lui tourne le dos : le personnage
change de valeur au demi-tour (X) ou prend la lumière par en dessous (Y).

Chaque pièce est jugée sur son contenu, axe par axe : pour X, sur chaque ligne, moyenne de
(2R-1) sur le quart extérieur droit de la silhouette moins celle du quart extérieur gauche ;
pour Y, même mesure par colonne avec (2G-1), haut moins bas. Score < -SEUIL : inversé ;
|score| < SEUIL (pièce trop petite ou plate) : on suit la majorité du rig. La correction est
donc idempotente : un axe déjà dans le bon sens n'est jamais retourné une seconde fois.

  python3 tools/sprites/verifier_normales.py [dossier_rig ...]          # contrôle, code 1 si défaut
  python3 tools/sprites/verifier_normales.py --corriger [dossier_rig ...]
Sans dossier : tous les assets/personnages/*/pied*. Signale aussi les normales dont la taille
diffère de leur pièce (le moteur les étire) ; --corriger les remet au cadre de la pièce.
"""
import glob
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SEUIL = 0.1
MIN_PIXELS = 30
AXES = {"X": 0, "Y": 1}


def _score_axe(a: np.ndarray, c: np.ndarray) -> float | None:
    """a : masque opaque, c : composante (2C-1). Bords de la silhouette, ligne par ligne,
    pondérés par le côté (+1 à droite). Robuste aux pièces fines ou penchées."""
    total = 0.0
    compte = 0
    for y in range(a.shape[0]):
        xs = np.flatnonzero(a[y])
        if xs.size < 4:
            continue
        mi, demi = (xs[0] + xs[-1]) / 2.0, max((xs[-1] - xs[0]) / 2.0, 1.0)
        t = (xs - mi) / demi
        bord = np.abs(t) > 0.5
        total += float((c[y, xs[bord]] * np.sign(t[bord])).sum())
        compte += int(bord.sum())
    return total / compte if compte >= MIN_PIXELS else None


def scores(piece: Path, normale: Path):
    """{"X": s, "Y": s} (None si non mesurable), ou "taille" si les cadres diffèrent."""
    a = np.asarray(Image.open(piece).convert("RGBA"))[..., 3] > 200
    n = np.asarray(Image.open(normale).convert("RGBA")).astype(float) / 255.0
    if n.shape[:2] != a.shape:
        return "taille"
    x = n[..., 0] * 2.0 - 1.0
    # Y : par colonne, + vers le haut de l'image (transposée, ligne 0 = haut => signe inversé).
    y = n[..., 1] * 2.0 - 1.0
    sy = _score_axe(a.T, y.T)
    return {"X": _score_axe(a, x), "Y": -sy if sy is not None else None}


def retourner(normale: Path, axes):
    a = np.asarray(Image.open(normale).convert("RGBA")).copy()
    for ax in axes:
        a[..., AXES[ax]] = 255 - a[..., AXES[ax]]
    Image.fromarray(a, "RGBA").save(normale)


def recadrer(piece: Path, normale: Path):
    Image.open(normale).convert("RGBA").resize(Image.open(piece).size, Image.LANCZOS).save(normale)


def verifier(dossier: Path, corriger: bool) -> list:
    defauts = []
    mesures = {}
    for normale in sorted(dossier.glob("*_normal.png")):
        piece = normale.with_name(normale.name[: -len("_normal.png")] + ".png")
        if not piece.exists():
            continue
        s = scores(piece, normale)
        if s == "taille":
            defauts.append(f"{normale} : taille {Image.open(normale).size} ≠ pièce {Image.open(piece).size}")
            if not corriger:
                continue
            recadrer(piece, normale)
            s = scores(piece, normale)
        mesures[normale] = s
    for ax in AXES:
        nets = [s[ax] for s in mesures.values() if s[ax] is not None and abs(s[ax]) >= SEUIL]
        majorite = sum(1 for v in nets if v < 0) > len(nets) / 2
        for normale, s in mesures.items():
            v = s[ax]
            if (v is not None and v <= -SEUIL) or ((v is None or abs(v) < SEUIL) and majorite):
                defauts.append(f"{normale} : {ax} inversé (score {v if v is None else round(v, 2)})")
                if corriger:
                    retourner(normale, [ax])
    return defauts


def main(args):
    corriger = "--corriger" in args
    dossiers = [Path(a) for a in args if not a.startswith("--")]
    if not dossiers:
        dossiers = [Path(d) for d in sorted(glob.glob("assets/personnages/*/pied*")) if Path(d, "rig.json").exists()]
    tous = []
    for d in dossiers:
        defauts = verifier(d, corriger)
        if defauts:
            print(f"{d} : {len(defauts)} défaut(s){' corrigé(s)' if corriger else ''}")
            for x in defauts:
                print("   ", x)
        tous += defauts
    if not tous:
        print(f"Normales conformes ({len(dossiers)} rig(s)).")
    return 1 if tous and not corriger else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
