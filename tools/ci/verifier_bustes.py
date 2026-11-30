#!/usr/bin/env python3
"""Bustes des gros plans (règle GD 27/11) : pas de miroir sur un personnage asymétrique.

Les bustes de CA1 sont peints d'un seul côté ; l'autre côté livré est un miroir rééclairé
(relevé QA v2). data/bustes_peints.json donne les côtés peints de chaque personnage. Pour chaque
personnage placé dans data/episodes/*/gros_plans.json et qui a des bustes
(assets/personnages/<perso>/), le côté choisi doit exister et être peint ; un personnage à bustes
non déclaré est une erreur. « miroir_tolere » (liste de la DA) lève la règle pour un personnage. Un personnage sans buste reste en plan large (régie) : non contrôlé.
Champ-contrechamp (GD 30/11, relevé QA) : dans les nœuds d'une scène, deux répliques qui se
suivent, de deux personnages à bustes, ne peuvent pas être du même côté (ils regarderaient
dans la même direction).
Code 1 s'il y a une erreur.
"""
import fnmatch
import json
import pathlib
import re
import sys

DEPOT = pathlib.Path(__file__).resolve().parents[2]


def main() -> int:
    erreurs = []
    peints = json.loads((DEPOT / "data/bustes_peints.json").read_text(encoding="utf-8"))
    for f in sorted(DEPOT.glob("data/episodes/*/gros_plans.json")):
        for s in json.loads(f.read_text(encoding="utf-8")).get("scenes", []):
            for perso, cote in s.get("cotes", {}).items():
                dossier = DEPOT / "assets/personnages" / perso.lower()
                if not dossier.is_dir() or not any(dossier.glob("buste*.png")):
                    continue
                autre = "droite" if cote == "gauche" else "gauche"
                b = dossier / f"buste_{cote}_neutre.png"
                lieu = f"{f.relative_to(DEPOT)} {s.get('chapitre')} {s.get('decor')}"
                if not b.exists():
                    erreurs.append(f"{lieu} : {perso} à {cote}, mais {b.relative_to(DEPOT)} n'existe pas")
                    continue
                cotes = peints.get(perso.lower())
                if cotes is None:
                    erreurs.append(f"{lieu} : déclarer les côtés peints de {perso} dans data/bustes_peints.json")
                elif cote not in cotes and perso.lower() not in peints.get("miroir_tolere", []):
                    erreurs.append(f"{lieu} : {perso} à {cote} utilise un buste non peint (miroir) ; "
                                   f"côté peint : {', '.join(cotes)}")
    erreurs += champ_contrechamp()
    for e in erreurs:
        print(f"::error::{e}")
    print(f"{len(erreurs)} erreur(s) de bustes")
    return 1 if erreurs else 0


REPLIQUE = re.compile(r"^([A-ZÀ-Ý][A-ZÀ-Ý_' -]*?)(?: \(([^)]*)\))?:\s")
HUMEURS_SANS_BUSTE = {"enfant", "vox"}


def a_bustes(perso):
    dossier = DEPOT / "assets/personnages" / perso.lower()
    return dossier.is_dir() and any(dossier.glob("buste*.png"))


def noeuds_dlg(chemin, vus=None):
    """{nœud: [lignes]} d'un .dlg, « @inclure » compris (les nœuds du fichier priment)."""
    vus = vus or set()
    if chemin in vus or not chemin.exists():
        return {}
    vus.add(chemin)
    noeuds, courant = {}, None
    inclus = {}
    for ligne in chemin.read_text(encoding="utf-8").splitlines():
        l = ligne.strip()
        if l.startswith("@inclure "):
            inclus.update(noeuds_dlg(chemin.parent / l.split(None, 1)[1].strip(), vus))
        elif l.startswith("=== "):
            courant = l[4:].strip()
            noeuds[courant] = []
        elif courant is not None:
            noeuds[courant].append(l)
    inclus.update(noeuds)
    return inclus


def champ_contrechamp():
    erreurs = []
    for f in sorted(DEPOT.glob("data/episodes/*/gros_plans.json")):
        ep = json.loads((f.parent / "episode.json").read_text(encoding="utf-8")) if (f.parent / "episode.json").exists() else {}
        dlg = {c.get("id"): DEPOT / str(c.get("dialogue", "")).replace("res://", "") for c in ep.get("chapitres", [])}
        for s in json.loads(f.read_text(encoding="utf-8")).get("scenes", []):
            cotes = {p.upper(): c for p, c in s.get("cotes", {}).items() if a_bustes(p)}
            chemin = dlg.get(s.get("chapitre"))
            if len(cotes) < 2 or chemin is None:
                continue
            for nom, lignes in noeuds_dlg(chemin).items():
                if not any(fnmatch.fnmatchcase(nom, m) for m in s.get("noeuds", [])):
                    continue
                avant = None
                for l in lignes:
                    m = REPLIQUE.match(l)
                    if not m:
                        if l.startswith(">") or l.startswith("@plan"):
                            avant = None  # narration ou plan imposé : la régie repart
                        continue
                    perso, humeur = m.group(1).strip(), (m.group(2) or "").strip().lower()
                    if perso not in cotes or humeur in HUMEURS_SANS_BUSTE:
                        avant = None
                        continue
                    if avant and avant != perso and cotes[avant] == cotes[perso]:
                        erreurs.append(f"{f.relative_to(DEPOT)} {s.get('chapitre')} {s.get('decor')} : "
                                       f"{avant} puis {perso} tous deux à {cotes[perso]} (nœud {nom})")
                    avant = perso
    return erreurs


if __name__ == "__main__":
    sys.exit(main())
