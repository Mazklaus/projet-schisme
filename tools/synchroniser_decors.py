#!/usr/bin/env python3
"""Synchronise les décors prêts des dossiers du projet (etude-heresie/episode-*/<id>/) vers
assets/decors/<id>/ du dépôt, et tient le verrou data/decors_sync.json.

Un décor est synchronisé s'il est « prêt » :
  - son JSON source a un « statut » qui commence par « figé » ou contient « validé DA », ou
    « pret_jeu »: true ;
  - ou son id est listé dans data/decors_prets.json (« prets »), tenu par le Lead sur l'avis de la DA.
Ce qui est copié : <id>.json, calques/*.png en 1080 et leurs fiches *.retouche.json / *.peint.json (pas calques/4k/, base_plate/, apercus ni
gabarits : gabarit_*.png sont des repères de composition, jamais affichés).

Le JSON source fait foi, sauf :
  - data/decors_prets.json « garder_json » : ids dont le JSON du dépôt est gardé tel quel
    (format converti à la main pour le moteur) ; seuls les calques sont copiés ;
  - data/decors_prets.json « surcharges » {id: {clé: valeur}} : réglages moteur du Lead
    (reglage_moteur, appoints calés en jeu…) réappliqués par-dessus le JSON source.

Usage :
  python3 tools/synchroniser_decors.py <etude-heresie> [id …]     synchronise (tous les prêts)
  python3 tools/synchroniser_decors.py <etude-heresie> --verifier  écarts dépôt / projet, code 1 s'il y en a
  python3 tools/synchroniser_decors.py <etude-heresie> --fiches    ne copie que les fiches de retouche
Le verrou (md5 de chaque fichier copié) est contrôlé en CI par tools/ci/verifier_sync_decors.py.
"""
import hashlib
import json
import pathlib
import shutil
import sys

DEPOT = pathlib.Path(__file__).resolve().parent.parent
MANIFESTE = DEPOT / "data/decors_prets.json"
VERROU = DEPOT / "data/decors_sync.json"
VARIANTES = ["", "_normal", "_ombre", "_plat", "_plat_normal", "_prof"]


def md5(p: pathlib.Path) -> str:
    return hashlib.md5(p.read_bytes()).hexdigest()


def manifeste() -> dict:
    return json.loads(MANIFESTE.read_text(encoding="utf-8")) if MANIFESTE.exists() else {}


def source_de(etude: pathlib.Path, ident: str):
    for ep in sorted(etude.glob("episode-*")):
        if (ep / ident / f"{ident}.json").exists():
            return ep / ident
    return None


def est_pret(src: pathlib.Path, ident: str, m: dict) -> bool:
    if ident in m.get("prets", []):
        return True
    j = json.loads((src / f"{ident}.json").read_text(encoding="utf-8"))
    statut = str(j.get("statut", "")).lower()
    return bool(j.get("pret_jeu")) or statut.startswith("figé") or "validé da" in statut


def calques_source(src: pathlib.Path) -> list:
    """Calques 1080 (*.png hors gabarits) et leurs fiches de traçabilité (*.retouche.json, *.peint.json)."""
    c = src / "calques"
    pngs = [f for f in sorted(c.glob("*.png")) if not f.name.startswith("gabarit_")]
    noms = {f.stem for f in pngs}
    # calques qui pointent vers un autre lieu (« ../../tranche-verticale/… ») : leur fiche est rangée ici
    try:
        plan = json.loads((src / f"{src.name}.json").read_text(encoding="utf-8"))
        noms |= {pathlib.Path(c["fichier"]).stem for c in plan.get("calques", [])
                 if isinstance(c, dict) and str(c.get("fichier", "")).startswith("..")}
    except (OSError, ValueError, KeyError):
        pass
    fiches = [f for motif in ("*.retouche.json", "*.peint.json") for f in sorted(c.glob(motif))
              if f.name.split(".")[0] in noms]
    # décor à plusieurs cadrages (« plans » : {nom: {"calques": "calques/<sous-dossier>/"}}, vs_grand_hangar) :
    # les calques 1080 de chaque sous-dossier déclaré, jamais les sauvegardes calques/avant_*.
    try:
        for p in (plan.get("plans") or {}).values():
            sous = str(p.get("calques", "")) if isinstance(p, dict) else ""
            if sous.startswith("calques/") and sous.strip("/") != "calques" and ".." not in sous:
                pngs += [f for f in sorted((src / sous).glob("*.png")) if not f.name.startswith("gabarit_")]
    except (NameError, AttributeError):
        pass
    return pngs + fiches


def fusion(base, sur):
    if isinstance(base, dict) and isinstance(sur, dict):
        out = dict(base)
        for k, v in sur.items():
            out[k] = fusion(base.get(k), v)
        return out
    return sur


def json_cible(src: pathlib.Path, ident: str, m: dict, extras: list) -> dict:
    plan = json.loads((src / f"{ident}.json").read_text(encoding="utf-8"))
    # Calque qui pointe vers un autre lieu (« ../../tranche-verticale/… ») : copié dans calques/.
    for c in plan.get("calques", []):
        f = c.get("fichier", "") if isinstance(c, dict) else ""
        if f.startswith(".."):
            orig = (src / f).resolve()
            for v in VARIANTES:
                alt = orig.with_name(orig.stem + v + orig.suffix)
                if alt.exists():
                    extras.append(alt)
            c["fichier"] = f"calques/{orig.name}"
    # Règle GD (30/11) : aucun gabarit dans une scène. Les fiches de CA2 qui en listent encore
    # (décors de l'ép. 2) les voient rangés dans « calques_retires » au passage dans le dépôt.
    if isinstance(plan.get("calques"), list):
        gabarits = [c for c in plan["calques"] if isinstance(c, dict)
                    and pathlib.PurePosixPath(str(c.get("fichier", ""))).name.startswith("gabarit_")]
        if gabarits:
            plan["calques"] = [c for c in plan["calques"] if c not in gabarits]
            retires = plan.get("calques_retires") if isinstance(plan.get("calques_retires"), list) else []
            plan["calques_retires"] = retires + [dict(c, retrait="gabarit (règle GD 30/11), retiré à la synchro") for c in gabarits]
    sur = dict(m.get("surcharges", {}).get(ident, {}))
    # « calques_par_fichier » : {fichier: {clé: valeur}} fusionné dans le calque de ce fichier
    # (les listes ne se fusionnent pas ; ex. derriere_figures sur orvane_rues, LD 02/12).
    par_fichier = sur.pop("calques_par_fichier", {})
    plan = fusion(plan, sur)
    for c in plan.get("calques", []):
        if isinstance(c, dict) and c.get("fichier") in par_fichier:
            c.update(par_fichier[c["fichier"]])
    return plan


def rel_calque(src: pathlib.Path, f: pathlib.Path) -> str:
    """Chemin du calque dans le dépôt : calques/<nom>, ou calques/<sous-dossier>/<nom> d'un cadrage."""
    try:
        r = f.relative_to(src / "calques")
        if len(r.parts) == 2:
            return f"calques/{r.as_posix()}"
    except ValueError:
        pass
    return f"calques/{f.name}"


def est_fiche(f: pathlib.Path) -> bool:
    return f.name.endswith((".retouche.json", ".peint.json"))


def synchroniser(etude: pathlib.Path, ident: str, m: dict, verrou: dict, fiches_seules: bool = False) -> list:
    src = source_de(etude, ident)
    cible = DEPOT / "assets/decors" / ident
    (cible / "calques").mkdir(parents=True, exist_ok=True)
    extras: list = []
    plan = json_cible(src, ident, m, extras)
    changes = []
    for f in calques_source(src) + extras:
        if fiches_seules and not est_fiche(f):
            continue
        d = cible / rel_calque(src, f)
        if not d.exists() or md5(d) != md5(f):
            d.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(f, d)
            changes.append(rel_calque(src, f))
    jc = cible / f"{ident}.json"
    if ident not in m.get("garder_json", []) and not fiches_seules:
        texte = json.dumps(plan, ensure_ascii=False, indent=2) + "\n"
        if not jc.exists() or jc.read_text(encoding="utf-8") != texte:
            jc.write_text(texte, encoding="utf-8")
            changes.append(jc.name)
    verrou[ident] = {"source": str(src.relative_to(etude)),
                     "fichiers": {str(p.relative_to(cible)): md5(p) for p in sorted(cible.rglob("*"))
                                  if p.is_file() and p.suffix in (".png", ".json")}}
    return changes


def ecarts(etude: pathlib.Path, ident: str, m: dict) -> list:
    src = source_de(etude, ident)
    cible = DEPOT / "assets/decors" / ident
    extras: list = []
    plan = json_cible(src, ident, m, extras)
    out = []
    for f in calques_source(src) + extras:
        d = cible / rel_calque(src, f)
        if not d.exists():
            out.append(f"manquant : {rel_calque(src, f)}")
        elif md5(d) != md5(f):
            out.append(f"périmé : {rel_calque(src, f)}")
    jc = cible / f"{ident}.json"
    if ident not in m.get("garder_json", []) and (
            not jc.exists() or json.loads(jc.read_text(encoding="utf-8")) != plan):
        out.append(f"périmé : {jc.name}")
    return out


def main() -> int:
    etude = pathlib.Path(sys.argv[1])
    args = sys.argv[2:]
    verifier = "--verifier" in args
    fiches_seules = "--fiches" in args
    ids = [a for a in args if not a.startswith("--")]
    m = manifeste()
    if not ids:
        ids = sorted(p.name for p in (DEPOT / "assets/decors").iterdir() if p.is_dir())
        ids += [i for i in m.get("prets", []) if i not in ids]
    verrou = json.loads(VERROU.read_text(encoding="utf-8")) if VERROU.exists() else {}
    total = 0
    for ident in ids:
        src = source_de(etude, ident)
        if src is None:
            continue
        if not est_pret(src, ident, m):
            print(f"{ident} : pas marqué prêt, ignoré")
            continue
        if verifier:
            e = ecarts(etude, ident, m)
            for x in e:
                print(f"::error::{ident} : {x}")
            total += len(e)
        else:
            c = synchroniser(etude, ident, m, verrou, fiches_seules)
            if c:
                print(f"{ident} : {len(c)} fichier(s) mis à jour : {', '.join(c[:6])}{' …' if len(c) > 6 else ''}")
            total += len(c)
    if not verifier:
        VERROU.write_text(json.dumps(verrou, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
        print(f"{total} fichier(s) mis à jour ; verrou : {VERROU.relative_to(DEPOT)}")
        return 0
    print(f"{total} écart(s) entre le dépôt et les décors prêts du projet")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
