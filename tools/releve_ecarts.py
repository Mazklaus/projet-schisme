#!/usr/bin/env python3
"""Relevé des écarts probables d'une concordance image-narration : les narrations qui citent un personnage
ou un groupe (un nom propre, l'Armée, les frères…) alors qu'aucune figure ni aucun rig de ce personnage ou
de ce groupe n'est dans le cadre au même instant. C'est une liste à vérifier à l'œil (DA), pas un verdict :
une figure peinte dans le décor, un hors-champ voulu ou un souvenir ne se voient pas dans les données.

    python3 tools/releve_ecarts.py /mnt/project-files/etude-heresie/qa-suivi/concordance/ep01

Lit <dossier>/lignes.json (écrit par tools/concordance_episode.py, champs « figures », « gros_plan »,
« peints » relevés par le banc à l'instant de chaque ligne). Écrit <dossier>/ecarts.md et les planches
<dossier>/ecarts_NN.jpg (mêmes tuiles que les planches par décor, absents en tête de légende).

Faux positifs écartés par la DA : qa/ecarts_ignores.json, {"<ep>": [{"noeud", "cite", "raison"}]} ; ils
sortent de la liste et passent dans une section à part (ils ne reviennent pas à chaque relevé).

Aussi : les répliques dont le locuteur n'est ni à l'écran ni en gros plan (hors vox), en seconde liste.
"""
import argparse
import json
import re
import sys
import unicodedata
from pathlib import Path

ICI = Path(__file__).resolve().parent
sys.path.insert(0, str(ICI))
import concordance_episode as conc  # noqa: E402

# Groupes : motif cité dans la narration → préfixes de figures qui le montrent.
ASTARTES = ("frere", "dremm", "vaskar", "krenn", "venn", "horus", "varo", "astartes")
GROUPES = [
    ("les frères", r"\bfr[eè]res?\b|\bastartes\b|\bla 27e\b|\bla compagnie\b|\bluna wolves\b|\bg[ée]ants\b|"
                   r"\bescouade\b", ASTARTES),
    ("l'Armée", r"\bl'arm[ée]e\b|\bsoldat(e|s|es)?\b|\bauxiliaires?\b|\b4e de kalthar\b|\bmiliciens?\b|"
                r"\bgardes?\b|\btroupes?\b", ("ilse", "casse", "soldat", "milicien", "auxiliaire", "garde",
                                                "armee")),
    ("des civils", r"\bcivils?\b|\bfoule\b|\bhabitants?\b|\bremembrancers?\b|\bserviteurs?\b",
     ("sefa", "civil", "peintre", "poete", "serviteur", "habitant", "foule", "mireille")),
]
# Mots des noms du registre qui ne désignent pas une personne seule.
VIDES = {"frère", "luna", "wolf", "wolves", "générique", "l'émissaire", "d'orvane", "le", "la", "l'empereur"}
# Décors et types où une mention ne demande pas de figure : l'archive raconte après coup.
DECORS_SANS_FIGURE = {"archive"}


def sans_accents(s):
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn").lower()


def noms_du_registre(racine):
    """[(motif, clé)] : chaque mot significatif du nom d'un personnage du registre."""
    reg = json.loads((Path(racine) / "data" / "personnages.json").read_text(encoding="utf-8"))
    r = []
    for cle, p in reg.get("personnages", {}).items():
        if not isinstance(p, dict) or p.get("generique"):
            continue
        mots = {m for m in re.split(r"[\s(),]+", str(p.get("nom", ""))) if len(m) > 2 and m.lower() not in VIDES}
        mots.add(cle.capitalize())
        if cle == "empereur":
            mots = {"Empereur"}
        if cle == "emissaire":
            mots = {"émissaire"}
        for m in mots:
            r.append((re.compile(r"\b" + re.escape(sans_accents(m)) + r"\b"), cle))
    return r


def present(prefixes, figures):
    return any(f.startswith(p) for f in figures for p in prefixes)


def ecarts_de(l, noms):
    """Personnages et groupes cités par une narration et absents du cadre ; [] si rien ne manque."""
    texte = sans_accents(l["texte"])
    figures = [sans_accents(f) for f in l.get("figures", [])]
    absents = []
    for motif, cle in noms:
        if motif.search(texte) and not present((cle,), figures) and cle not in absents:
            absents.append(cle)
    for nom, motif, prefixes in GROUPES:
        if re.search(sans_accents(motif), texte) and not present(prefixes, figures):
            absents.append(nom)
    return absents


def releve(dossier, racine):
    d = json.loads((Path(dossier) / "lignes.json").read_text(encoding="utf-8"))
    lignes = d.get("lignes", [])
    if lignes and "figures" not in lignes[0]:
        sys.exit("lignes.json sans « figures » : rejouer la concordance avec le banc à jour")
    noms = noms_du_registre(racine)
    f = Path(racine) / "qa" / "ecarts_ignores.json"
    ign = json.loads(f.read_text(encoding="utf-8")).get(d.get("episode", ""), []) if f.is_file() else []
    ignores = {(i["noeud"], i["cite"]): i.get("raison", "") for i in ign}
    narr, hors, ecartes = [], [], []
    for l in lignes:
        if l.get("type") != "replique" or (l.get("decor") or "") in DECORS_SANS_FIGURE:
            continue
        if not l.get("personnage"):
            a = ecarts_de(l, noms)
            vus = [x for x in a if (l["noeud"], x) in ignores]
            if vus:
                ecartes.append((l, vus, "; ".join(ignores[(l["noeud"], x)] for x in vus)))
            a = [x for x in a if x not in vus]
            if a:
                narr.append((l, a))
        elif l.get("humeur") != "vox" and not l.get("gros_plan"):
            qui = sans_accents(l["personnage"]).split()[0].lower()
            figures = [sans_accents(f) for f in l.get("figures", [])]
            if not re.match(r"vox|voix", qui) and not present((qui,), figures):
                hors.append(l)
    return d, narr, hors, ecartes


def ecrire(dossier, racine, d, narr, hors, ecartes=()):
    dossier = Path(dossier)
    for f in dossier.glob("ecarts_*.jpg"):
        f.unlink()
    tuiles = []
    for l, a in narr:
        t = dict(l, decor="ecarts", texte=f"[absent : {', '.join(a)}] {l['texte']}")
        tuiles.append(t)
    fichiers = conc.planches(racine, tuiles, dossier / "images", dossier).get("ecarts", []) if tuiles else []
    L = ["# Écarts probables texte-image " + d.get("episode", ""), "",
         "Relevé automatique sur la concordance (lignes.json) : chaque narration qui cite un personnage ou un "
         "groupe alors qu'aucune figure ni aucun rig de ce personnage ou de ce groupe n'est dans le cadre au même "
         "instant. **Liste à vérifier à l'œil, pas un verdict** : une figure peinte dans le décor, un hors-champ "
         "voulu ou un souvenir ne se lisent pas dans les données. La colonne « Décor peint » dit si le décor a "
         "des personnages peints (alors la figure peut y être).", "",
         f"{len(narr)} narrations à vérifier, sur {len(fichiers)} planche(s) : " + ", ".join(fichiers) + ".", "",
         "## Narrations qui citent un absent", "",
         "| Image | Décor | Chapitre › nœud | Cité, absent du cadre | Dans le cadre | Décor peint | Narration |",
         "|---|---|---|---|---|---|---|"]
    for l, a in narr:
        ou = f"{l['chapitre']} › {l['noeud']}" + (f" · partie {l['partie']}" if l.get("partie", "A") != "A" else "")
        L.append(f"| images/{Path(l['image']).stem}.jpg | {l.get('decor') or ''} | {ou} | {', '.join(a)} | "
                 f"{', '.join(l.get('figures', [])) or '(personne)'} | {'oui' if l.get('peints') else 'non'} | "
                 + l["texte"].replace("|", "/") + " |")
    if ecartes:
        L += ["", "## Faux positifs écartés par la DA (qa/ecarts_ignores.json)", "",
              "| Image | Chapitre › nœud | Cité | Raison | Narration |", "|---|---|---|---|---|"]
        for l, a, raison in ecartes:
            L.append(f"| images/{Path(l['image']).stem}.jpg | {l['chapitre']} › {l['noeud']} | {', '.join(a)} | "
                     f"{raison} | " + l["texte"].replace("|", "/") + " |")
    L += ["", "## Répliques dont le locuteur n'est pas à l'écran", "",
          "Ni figure dans le cadre ni gros plan, hors vox : souvent un hors-champ voulu, parfois une figure "
          "manquante (ou peinte dans le décor : colonne « Décor peint »).", "",
          "| Image | Décor | Chapitre › nœud | Locuteur | Dans le cadre | Décor peint | Réplique |",
          "|---|---|---|---|---|---|---|"]
    for l in hors:
        L.append(f"| images/{Path(l['image']).stem}.jpg | {l.get('decor') or ''} | {l['chapitre']} › {l['noeud']} | "
                 f"{l['personnage']} | {', '.join(l.get('figures', [])) or '(personne)'} | "
                 f"{'oui' if l.get('peints') else 'non'} | " + l["texte"].replace("|", "/") + " |")
    (dossier / "ecarts.md").write_text("\n".join(L) + "\n", encoding="utf-8")
    return fichiers


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("dossier", help="dossier d'une concordance (contient lignes.json et images/)")
    ap.add_argument("--racine", default=str(ICI.parent))
    a = ap.parse_args(argv)
    d, narr, hors, ecartes = releve(a.dossier, a.racine)
    fichiers = ecrire(a.dossier, a.racine, d, narr, hors, ecartes)
    print(f"[ecarts] {len(narr)} narrations à vérifier ({len(ecartes)} faux positifs écartés), "
          f"{len(hors)} locuteurs hors cadre, "
          f"{len(fichiers)} planche(s) → {Path(a.dossier) / 'ecarts.md'}")


if __name__ == "__main__":
    main()
