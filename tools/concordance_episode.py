#!/usr/bin/env python3
"""Concordance image-narration d'un épisode : une capture en jeu à l'instant de chaque ligne, ligne affichée,
en planches par décor (QA et DA : une ligne qui décrit ce que l'image ne montre pas se voit d'un coup d'œil).

    python3 tools/concordance_episode.py ep01 --sortie /mnt/project-files/etude-heresie/qa-suivi/concordance
        [--godot ~/godot/godot] [--chapitres c02,c04] [--passes 4]

Seconde partie, ajoutée à la concordance existante (mêmes planches, même index) :
    python3 tools/concordance_episode.py ep01 --sortie … --partie B --inverse --choix choix=0
--inverse : la QTE est réussie d'abord et chaque choix prend sa dernière option d'abord ; --choix <nœud>=<rang>
impose une option à toutes les passes (ex. choix=0 : sortir Ilse à Ullanor) ; --relance attend les relances au vox. Les drapeaux suivent la partie,
d'où des branches que la première (état par défaut) n'atteint pas. Seules les lignes nouvelles sont ajoutées.

Le banc tools/ci/concordance_episode.gd joue chaque chapitre avec le moteur du jeu (xvfb-run, opengl3) :
répliques, narration (>), choix et cartons, gros plans de la régie, exploration (chaque point d'intérêt,
puis la sortie de la zone). Les branches des choix sont couvertes par des passes en accéléré qui ne
capturent que les lignes nouvelles.

Sortie dans <sortie>/<ep>/ :
  index.md                       la page à lire : planches par décor, lignes, nœuds non atteints
  <décor>_NN.jpg                 planches (8 lignes par page) : image, chapitre › nœud, locuteur et ligne
  images/<chapitre>_NNN.jpg      chaque capture (1280×720)
  lignes.json                    tout, pour les outils
"""
import argparse
import datetime
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import textwrap
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ICI = Path(__file__).resolve().parent
RACINE = ICI.parent
BANC = "res://tools/ci/concordance_episode.gd"
TUILE = (800, 450)
COLONNES = 2
PAR_PLANCHE = 8
LEGENDE_H = 128
MARGE = 18
FOND = (18, 17, 20)
GRIS = (150, 146, 140)
OR = (214, 180, 110)
TEXTE = (236, 230, 218)
NARRATION = (196, 184, 166)


def journal(msg):
    print(f"[concordance] {msg}", flush=True)


def sur(nom):
    return re.sub(r"[^a-z0-9_]+", "_", str(nom).lower()).strip("_") or "sans_decor"


def police(racine, taille, italique=False):
    nom = "EBGaramond-Italic-Variable.ttf" if italique else "EBGaramond-Variable.ttf"
    try:
        return ImageFont.truetype(str(Path(racine) / "assets" / "ui" / "polices" / nom), taille)
    except OSError:
        return ImageFont.load_default(size=taille)


def noeuds_dlg(racine, ep):
    """{chapitre: [nœuds dans l'ordre]} des .dlg de l'épisode (chapitre = fichier de dialogue du chapitre)."""
    episode = json.loads((Path(racine) / "data" / "episodes" / ep / "episode.json").read_text(encoding="utf-8"))
    r = {}
    for c in episode.get("chapitres", []):
        f = Path(racine) / str(c.get("dialogue", "")).replace("res://", "")
        if f.is_file():
            r[c["id"]] = re.findall(r"^===\s*(\S+)", f.read_text(encoding="utf-8"), re.M)
    return r


def trouver_godot(choix=None):
    for c in [choix, os.environ.get("GODOT"), shutil.which("godot"), os.path.expanduser("~/godot/godot")]:
        if c and os.path.isfile(c) and os.access(c, os.X_OK):
            return c
    sys.exit("Godot introuvable : --godot <binaire> ou variable GODOT")


def jouer(racine, ep, chapitres, passes, godot, dossier_png, inverse=False, choix=None, relance=False):
    travail = Path(dossier_png) / "travail.json"
    travail.write_text(json.dumps({"episode": ep, "sortie": str(Path(dossier_png).resolve()),
                                   "chapitres": chapitres, "passes": passes, "inverse": inverse,
                                   "choix": choix or {}, "relance": relance}), encoding="utf-8")
    journal("import du projet")
    for _ in range(2):  # deux passes : voir capturer_episode.rendre
        subprocess.run([godot, "--headless", "--path", str(racine), "--import"], check=False,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    cmd = [godot, "--rendering-driver", "opengl3", "--path", str(racine), "-s", BANC, "--", str(travail)]
    if shutil.which("xvfb-run") and not os.environ.get("DISPLAY"):
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24"] + cmd
    journal(f"partie jouée par le banc ({', '.join(chapitres) or 'tous les chapitres'}, {passes} passe(s) au plus)")
    p = subprocess.run(cmd, capture_output=True, text=True,
                       env=dict(os.environ, SCHISME_SANS_DEBUG=os.environ.get("SCHISME_SANS_DEBUG", "1")))
    sortie = p.stdout + p.stderr
    erreurs = [l for l in sortie.splitlines() if l.startswith("ECHEC") or "SCRIPT ERROR" in l]
    for l in sortie.splitlines():
        if l.startswith("PASSE"):
            journal(l)
    f = Path(dossier_png) / "lignes.json"
    if not f.is_file():
        sys.exit("le banc n'a rien produit :\n" + "\n".join(sortie.splitlines()[-30:]))
    return json.loads(f.read_text(encoding="utf-8")), erreurs


def legende(l):
    """(ligne grise, texte principal, est narration) d'une ligne capturée."""
    ou = f"{l['chapitre']} › {l['noeud']}" + (f" · plan {l['plan']}" if l.get("plan") else "") \
        + (f" · partie {l['partie']}" if l.get("partie", "A") != "A" else "")
    if l["type"] == "choix":
        return ou, "CHOIX : " + l["texte"], False
    if l["type"] in ("carton", "titre"):
        return ou, "CARTON : " + l["texte"], True
    if not l.get("personnage"):
        return ou, l["texte"], True
    nom = l["personnage"] + (" (vox)" if l.get("humeur") == "vox" else "")
    return ou, f"{nom} : {l['texte']}", False


def planches(racine, lignes, dossier_images, sortie):
    """Planches par décor, dans l'ordre de jeu ; renvoie {décor: [fichiers]}."""
    par_decor = {}
    for l in lignes:
        par_decor.setdefault(l.get("decor") or "", []).append(l)
    p_ou, p_txt, p_ital, p_titre = police(racine, 22), police(racine, 27), police(racine, 27, True), police(racine, 34)
    w, h = TUILE
    resultat = {}
    for decor, ls in par_decor.items():
        fichiers = []
        for n in range(0, len(ls), PAR_PLANCHE):
            lot = ls[n:n + PAR_PLANCHE]
            rangs = (len(lot) + COLONNES - 1) // COLONNES
            titre_h = 64
            img = Image.new("RGB", (COLONNES * w + (COLONNES + 1) * MARGE,
                                    titre_h + rangs * (h + LEGENDE_H + MARGE) + MARGE), FOND)
            dr = ImageDraw.Draw(img)
            chap = sorted({x["chapitre"] for x in ls})
            dr.text((MARGE, 16), f"{decor or '(sans décor)'} · {', '.join(chap)} · lignes {n + 1} à {n + len(lot)} "
                                 f"sur {len(ls)}", fill=OR, font=p_titre)
            for k, l in enumerate(lot):
                x = MARGE + (k % COLONNES) * (w + MARGE)
                y = titre_h + (k // COLONNES) * (h + LEGENDE_H + MARGE)
                src = Path(dossier_images) / (Path(l["image"]).stem + ".jpg")  # images converties en JPEG
                if src.is_file():
                    img.paste(Image.open(src).convert("RGB").resize(TUILE), (x, y))
                ou, txt, narr = legende(l)
                dr.text((x, y + h + 6), ou, fill=GRIS, font=p_ou)
                lignes_txt = textwrap.wrap(txt, 62)[:3]
                if len(textwrap.wrap(txt, 62)) > 3:
                    lignes_txt[-1] += " …"
                for i, t in enumerate(lignes_txt):
                    dr.text((x, y + h + 34 + i * 31), t, fill=NARRATION if narr else TEXTE,
                            font=p_ital if narr else p_txt)
            nom = f"{sur(decor)}_{n // PAR_PLANCHE + 1:02d}.jpg"
            img.save(Path(sortie) / nom, quality=84)
            fichiers.append(nom)
        resultat[decor] = fichiers
    return resultat


def page(sortie, ep, sha, lignes, fichiers, noeuds, vus, erreurs, echecs, parties=None):
    parties = parties or [{"partie": "A", "date": f"{datetime.datetime.now():%d/%m/%Y à %H:%M}", "sha": sha,
                           "regles": "état par défaut, QTE laissée au silence, premières options d'abord"}]
    L = [f"# Concordance image-narration {ep}", "",
         f"{len(lignes)} lignes capturées par le moteur, chacune à l'instant où le joueur la lit (réplique "
         "entière affichée, caméra et gestes en cours).", ""]
    for p in parties:
        n = sum(1 for l in lignes if l.get("partie", "A") == p["partie"])
        L.append(f"- Partie {p['partie']} ({p['date']} UTC, main @ {p['sha']}) : {p['regles']}, {n} lignes.")
    L += ["",
         "À lire décor par décor : chaque ligne doit décrire ce que montre son image (lieu, personnages présents, "
         "posture, objets nommés). Les lignes de narration (>) et les cartons sont en italique sous l'image.", "",
         "## Planches par décor", "", "| Décor | Chapitres | Lignes | Planches |", "|---|---|---|---|"]
    for decor, fs in fichiers.items():
        ls = [l for l in lignes if (l.get("decor") or "") == decor]
        L.append(f"| `{decor or '(sans décor)'}` | {', '.join(sorted({l['chapitre'] for l in ls}))} | {len(ls)} | "
                 + ", ".join(fs) + " |")
    L += [""]
    manques = {c: [n for n in ns if n not in vus.get(c, {})] for c, ns in noeuds.items()}
    manques = {c: ns for c, ns in manques.items() if ns}
    L += ["## Nœuds non atteints", ""]
    if manques:
        L += ["Branches que le banc n'a pas jouées (condition jamais vraie avec l'état par défaut, relance au vox, "
              "nœud orphelin) : leurs lignes ne sont pas dans les planches.", ""]
        for c, ns in manques.items():
            L.append(f"- {c} : " + ", ".join(f"`{n}`" for n in ns))
    else:
        L.append("Aucun : tous les nœuds des .dlg ont été joués.")
    L += [""]
    if erreurs or echecs:
        L += ["## Incidents du banc", ""] + [f"- {e}" for e in dict.fromkeys(list(echecs) + erreurs)] + [""]
    L += ["## Toutes les lignes, dans l'ordre de jeu", "", "| Image | Décor | Chapitre › nœud | Ligne |",
          "|---|---|---|---|"]
    for l in lignes:
        ou, txt, _ = legende(l)
        L.append(f"| images/{Path(l['image']).stem}.jpg | {l.get('decor') or ''} | {ou} | "
                 + txt.replace("|", "/") + " |")
    (Path(sortie) / "index.md").write_text("\n".join(L) + "\n", encoding="utf-8")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("episode")
    ap.add_argument("--racine", default=str(RACINE))
    ap.add_argument("--sortie", help="dossier des concordances (défaut : <racine>/qa/concordance)")
    ap.add_argument("--godot")
    ap.add_argument("--chapitres", default="", help="ids séparés par des virgules (défaut : tous)")
    ap.add_argument("--passes", type=int, default=4, help="passes par chapitre au plus (branches des choix)")
    ap.add_argument("--partie", help="nom d'une partie ajoutée à la concordance existante (ex. B)")
    ap.add_argument("--inverse", action="store_true", help="QTE réussie et dernières options d'abord")
    ap.add_argument("--hors-main", action="store_true", help="accepte un clone qui n'est pas à origin/main (essai)")
    ap.add_argument("--relance", action="store_true", help="attendre la relance au vox de chaque exploration")
    ap.add_argument("--choix", action="append", default=[], metavar="NŒUD=RANG",
                    help="option imposée à toutes les passes (répétable)")
    a = ap.parse_args(argv)
    racine = Path(a.racine).resolve()
    sortie = Path(a.sortie or racine / "qa" / "concordance") / a.episode
    sha = subprocess.run(["git", "-C", str(racine), "rev-parse", "--short", "HEAD"],
                         capture_output=True, text=True).stdout.strip() or "local"
    # La concordance juge main : un clone sur une branche en retard rend d'anciens décors (02/12,
    # partie A rendue sur une branche sans #319 ni #274). Refus, sauf --hors-main pour un essai.
    subprocess.run(["git", "-C", str(racine), "fetch", "-q", "origin", "main"], check=False)
    principal = subprocess.run(["git", "-C", str(racine), "rev-parse", "--short", "origin/main"],
                               capture_output=True, text=True).stdout.strip()
    if principal and principal != sha and not a.hors_main:
        sys.exit(f"le clone est à {sha}, main à {principal} : lancer depuis un clone à jour de main "
                 "(git checkout --detach origin/main) ou ajouter --hors-main pour un essai")
    if principal != sha:
        sha += " (hors main)"
    chapitres = [c for c in a.chapitres.split(",") if c]
    choix = {k: int(v) for k, v in (x.split("=", 1) for x in a.choix)}
    partie = a.partie or "A"
    regles = ("QTE réussie d'abord, dernières options d'abord" if a.inverse
              else "état par défaut, QTE laissée au silence, premières options d'abord")
    if a.relance:
        regles += ", relances au vox attendues"
    if choix:
        regles += ", imposé : " + ", ".join(f"{k}={v}" for k, v in choix.items())
    with tempfile.TemporaryDirectory() as tmp:
        d, erreurs = jouer(racine, a.episode, chapitres, a.passes, trouver_godot(a.godot), tmp, a.inverse, choix, a.relance)
        sortie.parent.mkdir(parents=True, exist_ok=True)
        neuf = Path(tempfile.mkdtemp(prefix=f".{a.episode}_", dir=sortie.parent))
        (neuf / "images").mkdir()
        prefixe = "" if partie == "A" else f"{sur(partie)}_"
        nouvelles = []
        for l in d.get("lignes", []):
            src = Path(tmp) / l["image"]
            l["partie"] = partie
            l["image"] = prefixe + src.name
            if src.is_file():
                Image.open(src).convert("RGB").resize((1280, 720), Image.LANCZOS).save(
                    neuf / "images" / (prefixe + src.stem + ".jpg"), quality=86)
            nouvelles.append(l)
        parties = [{"partie": partie, "date": f"{datetime.datetime.now():%d/%m/%Y à %H:%M}", "sha": sha,
                    "regles": regles}]
        lignes = nouvelles
        if a.partie and (sortie / "lignes.json").is_file():
            # ajout à la concordance existante : ses lignes et images restent, seules les nouvelles s'ajoutent
            ancien = json.loads((sortie / "lignes.json").read_text(encoding="utf-8"))
            for f in (sortie / "images").glob("*.jpg"):
                if not f.name.startswith(prefixe or "\0"):
                    shutil.copy2(f, neuf / "images" / f.name)
            gardees = [l for l in ancien.get("lignes", []) if l.get("partie", "A") != partie]
            connues = {(l["chapitre"], l["noeud"], l["type"], l["texte"]) for l in gardees}
            lignes = gardees + [l for l in nouvelles
                                if (l["chapitre"], l["noeud"], l["type"], l["texte"]) not in connues]
            rang = {p["partie"]: i for i, p in enumerate(ancien.get("parties", [{"partie": "A"}]))}
            rang.setdefault(partie, len(rang))
            lignes = [l for _, l in sorted(enumerate(lignes), key=lambda il: (
                il[1]["chapitre"], rang.get(il[1].get("partie", "A"), 0), il[0]))]
            parties = [p for p in ancien.get("parties", []) if p["partie"] != partie] or \
                [{"partie": "A", "date": "(première)", "sha": "?",
                  "regles": "état par défaut, QTE laissée au silence, premières options d'abord"}]
            parties.append({"partie": partie, "date": f"{datetime.datetime.now():%d/%m/%Y à %H:%M}", "sha": sha,
                            "regles": regles})
            for c, ns in ancien.get("noeuds_vus", {}).items():
                d.setdefault("noeuds_vus", {}).setdefault(c, {}).update(ns)
            d["echecs"] = ancien.get("echecs", []) + d.get("echecs", [])
        d["lignes"], d["parties"] = lignes, parties
        fichiers = planches(racine, lignes, neuf / "images", neuf)
    noeuds = noeuds_dlg(racine, a.episode)
    if chapitres and not a.partie:
        noeuds = {c: n for c, n in noeuds.items() if c in chapitres}
    page(neuf, a.episode, sha, lignes, fichiers, noeuds, d.get("noeuds_vus", {}), erreurs, d.get("echecs", []),
         d.get("parties"))
    (neuf / "lignes.json").write_text(json.dumps(d, ensure_ascii=False, indent=1), encoding="utf-8")
    # remplacement d'un bloc : jamais de dossier à moitié écrit pour qui lit pendant la génération
    if sortie.exists():
        ancien = sortie.with_name(sortie.name + ".ancien")
        shutil.rmtree(ancien, ignore_errors=True)
        sortie.rename(ancien)
        neuf.rename(sortie)
        shutil.rmtree(ancien, ignore_errors=True)
    else:
        neuf.rename(sortie)
    journal(f"{len(lignes)} lignes, {sum(len(f) for f in fichiers.values())} planches → {sortie / 'index.md'}")
    return 1 if erreurs or d.get("echecs") else 0


if __name__ == "__main__":
    sys.exit(main())
