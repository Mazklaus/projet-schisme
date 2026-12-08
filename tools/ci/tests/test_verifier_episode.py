"""Tests de tools/ci/verifier_episode.py : python3 -m unittest discover -s tools/ci/tests"""
import json
import os
import sys
import tempfile
import unittest

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import verifier_episode as ve  # noqa: E402


def png(chemin, plat=True, taille=(64, 64)):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    if plat:
        a = np.zeros((*taille[::-1], 4), np.uint8); a[...] = (90, 80, 70, 255)
    else:
        a = (np.random.default_rng(1).random((*taille[::-1], 4)) * 255).astype(np.uint8); a[..., 3] = 255
    Image.fromarray(a, "RGBA").save(chemin)


def ecrire(chemin, texte):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    with open(chemin, "w", encoding="utf-8") as f:
        f.write(texte if isinstance(texte, str) else json.dumps(texte))


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.r = self.tmp.name
        ecrire(f"{self.r}/data/personnages.json", {"personnages": {
            "vaskar": {"affiliation": "Luna Wolves"}, "sefa": {"affiliation": "Remembrancers (civile)"}}})
        ecrire(f"{self.r}/data/decors_alias.json", {"salle": {"decor": "salle_reelle"}})
        ecrire(f"{self.r}/data/dialogues/ep09/ch01.dlg", "\n".join([
            "=== debut", "@decor salle", "@ambiance bord 2", "VASKAR: Bonjour.", "-> suite",
            "=== suite", "@decor hangar", "@plan serre:vaskar", "SEFA (ecoute): Oui.", "@plan serre:sefa"]))
        d = f"{self.r}/assets/decors/salle_reelle"
        ecrire(f"{d}/salle_reelle.json", {"cadre_px": [64, 64], "calques": [
            "00_ciel", "10_salle (+normal, +ombre)", "20_table (+normal)", "30_mur", "gabarit_40_personnages"]})
        png(f"{d}/calques/00_ciel.png"); png(f"{d}/calques/10_salle.png"); png(f"{d}/calques/10_salle_normal.png")
        png(f"{d}/calques/20_table.png", plat=False)
        png(f"{d}/calques/gabarit_40_personnages.png")

    def tearDown(self):
        self.tmp.cleanup()

    def analyser(self, **k):
        return ve.analyser("ep09", self.r, **k)


class TestDecors(Base):
    def test_absent_incomplet_alias(self):
        r = self.analyser()
        self.assertEqual([x["nom"] for x in r["absents"]], ["hangar"])
        pts = r["incomplets"][0]["points"]
        self.assertIn("10_salle.png : _ombre annoncée mais absente", pts)
        self.assertIn("20_table.png : _normal annoncé mais absent", pts)
        self.assertIn("30_mur.png : introuvable", pts)
        self.assertFalse(any("gabarit" in p for p in pts))

    def test_a_importer(self):
        ext = f"{self.r}/livraisons"
        ecrire(f"{ext}/hangar/hangar.json", {"cadre_px": [64, 64], "calques": [{"fichier": "calques/10_h.png"}]})
        png(f"{ext}/hangar/calques/10_h.png")
        r = self.analyser(decors_ext=[ext])
        self.assertEqual(r["a_importer"][0]["nom"], "hangar")
        self.assertIn("aucune couche _ombre", r["a_importer"][0]["points"])

    def test_formats_de_calques(self):
        self.assertEqual(ve.calques_declares({"calques": {"a": ["v/10_x (+ombre)"], "b": {"normal": "n"}}}),
                         [("calques/v/10_x.png", False, True), ("calques/b.png", True, False)])

    def test_normale_partagee_par_chemin(self):
        # format planche : une variante d'état donne le chemin de la normale du calque de base
        d = os.path.join(self.tmp.name, "planche")
        os.makedirs(os.path.join(d, "calques"))
        for f in ("30_mur.png", "30_mur_nuit.png", "30_mur_normal.png", "35_x_ombre.png"):
            open(os.path.join(d, "calques", f), "wb").close()
        json.dump({"resolution": [1920, 1080], "calques": [
            {"fichier": "calques/30_mur_nuit.png", "normal": "calques/30_mur_normal.png", "ombre": "calques/35_x_ombre.png"},
            {"fichier": "calques/30_mur.png", "normal": "calques/30_mur_normal.png"}]},
            open(os.path.join(d, "planche.json"), "w"))
        self.assertEqual(ve.verifier_decor(d), [])


class TestSonEtBustes(Base):
    def test_ambiance(self):
        r = self.analyser()
        self.assertEqual([x["nom"] for x in r["sans_ambiance"]], ["hangar"])
        self.assertEqual(r["ambiances_absentes"][0]["fichier"], "assets/audio/amb_bord.ogg")
        ecrire(f"{self.r}/assets/audio/amb_bord.ogg", "ogg")
        self.assertEqual(self.analyser()["ambiances_absentes"], [])

    def test_bustes(self):
        r = self.analyser()
        self.assertEqual(sorted(x["perso"] for x in r["sans_buste"]), ["sefa", "vaskar"])
        png(f"{self.r}/assets/personnages/vaskar/buste_gauche_neutre.png")
        png(f"{self.r}/assets/personnages/sefa/buste.png")
        r = self.analyser()
        self.assertEqual([(x["perso"], x["livre"]) for x in r["un_seul_cote"]], [("vaskar", "gauche")])
        os.remove(f"{self.r}/assets/personnages/vaskar/buste_gauche_neutre.png")
        png(f"{self.r}/assets/personnages/vaskar/buste.png")
        self.assertEqual(self.analyser()["un_seul_cote"][0]["livre"], "buste unique (miroir interdit)")

    def test_sequencier(self):
        ecrire(f"{self.r}/seq.md", "## Chapitre 1 « a »\n## Chapitre 2 « b »\n")
        self.assertEqual(self.analyser(sequencier=f"{self.r}/seq.md")["chapitres_sans_dlg"], [2])


class TestFinition(Base):
    def test_maquette_puis_peint(self):
        r = self.analyser()
        f = r["scenes"][0]["f"]
        self.assertTrue(f["maquette"])
        self.assertTrue(any(a.startswith("10_salle") for a in f["aplats"]))
        self.assertFalse(any(a.startswith("00_ciel") for a in f["aplats"]))
        ret = f"{self.r}/assets/decors/salle_reelle/calques/10_salle.retouche.json"
        ecrire(ret, {"sortie": "x.png", "date": "2026-11-27T05:00:00", "reglages": {"force": 0.5}})
        f = self.analyser()["scenes"][0]["f"]
        self.assertTrue(f["maquette"])                           # force < 0,65 : reste maquette
        self.assertGreater(f["pct_ancien"], 0)                   # ancienne courbe : comptée peinte
        ecrire(ret, {"sortie": "x.png", "date": "2026-11-27T05:00:00", "reglages": {"force": 0.7}})
        f = self.analyser()["scenes"][0]["f"]
        self.assertFalse(f["maquette"])
        self.assertGreater(f["pct"], 0)

    def test_methode_a(self):
        ret = f"{self.r}/assets/decors/salle_reelle/calques/10_salle.retouche.json"
        fiche = {"sortie": "x.png", "date": "2020-01-01T00:00:00", "methode": "A (GD 29/11)",
                 "reglages": {"force": 0.5, "profondeur": "10_salle_profondeur.png"}}
        ecrire(ret, fiche)
        self.assertTrue(self.analyser()["scenes"][0]["f"]["maquette"])          # base_blender manquante
        fiche["base_blender"] = "base3d/rendu.png"
        ecrire(ret, fiche)
        self.assertFalse(self.analyser()["scenes"][0]["f"]["maquette"])         # complète : peinte (force libre)

    def test_fini_sans_fiche(self):
        p = f"{self.r}/assets/decors/salle_reelle/salle_reelle.json"
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
        d["pret_jeu"] = True; ecrire(p, d)
        err = self.analyser()["erreurs"]
        self.assertTrue(any("pret_jeu : calques/10_salle.png sans fiche" in e for e in err))
        self.assertFalse(any("00_ciel" in e for e in err))                       # ciel : lissé, exempté
        for c in ("10_salle", "20_table", "30_mur"):
            ecrire(f"{self.r}/assets/decors/salle_reelle/calques/{c}.retouche.json",
                   {"sortie": "x.png", "date": "2020-01-01T00:00:00", "methode": "A", "reglages": {"force": 0.7}})
        err = self.analyser()["erreurs"]
        self.assertTrue(any("10_salle.png incomplète (manque profondeur, base_blender)" in e for e in err))

    def test_decor_fini_figures(self):
        png(f"{self.r}/assets/decors/salle_reelle/calques/30_mur.png", plat=False)
        p = f"{self.r}/assets/decors/salle_reelle/salle_reelle.json"
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
        for c in ("10_salle", "20_table"):
            ecrire(f"{self.r}/assets/decors/salle_reelle/calques/{c}.retouche.json",
                   {"sortie": "x.png", "date": "2020-01-01T00:00:00", "methode": "main", "auteur": "CA2"})
        cal = d["calques"]
        i = next(n for n, c in enumerate(cal) if "30_mur" in (c["fichier"] if isinstance(c, dict) else c))
        cal[i] = dict(cal[i], figure=True) if isinstance(cal[i], dict) else {"fichier": cal[i], "figure": True}
        d["statut"] = "decor_fini (figures v4c à venir)"; ecrire(p, d)
        err = self.analyser()["erreurs"]
        self.assertFalse(any("30_mur.png sans fiche" in e for e in err))        # figure : ligne figures v4c
        d["statut"] = "fini"; ecrire(p, d)
        err = self.analyser()["erreurs"]
        self.assertTrue(any("fini : calques/30_mur.png sans fiche" in e for e in err))   # fini : fiche exigée
        cal[i].pop("figure"); d["statut"] = "decor_fini"; ecrire(p, d)
        err = self.analyser()["erreurs"]
        self.assertTrue(any("decor_fini : calques/30_mur.png sans fiche" in e for e in err))  # sans la clé

    def test_methodes_retouche_et_main(self):
        ret = f"{self.r}/assets/decors/salle_reelle/calques/10_salle.retouche.json"
        ecrire(ret, {"sortie": "x.png", "date": "2020-01-01T00:00:00", "methode": "main"})
        self.assertTrue(self.analyser()["scenes"][0]["f"]["maquette"])          # main sans auteur
        ecrire(ret, {"sortie": "x.png", "date": "2020-01-01T00:00:00", "methode": "main", "auteur": "CA2"})
        self.assertFalse(self.analyser()["scenes"][0]["f"]["maquette"])
        ecrire(ret, {"sortie": "x.png", "date": "2020-01-01T00:00:00", "methode": "retouche", "force": 0.7})
        p = f"{self.r}/assets/decors/salle_reelle/salle_reelle.json"
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
        d["pret_jeu"] = True; ecrire(p, d)
        ecrire(ret, {"sortie": "x.png", "date": "2020-01-01T00:00:00", "methode": "retouche"})
        self.assertTrue(any("méthode retouche de calques/10_salle.png incomplète (manque force)" in e
                            for e in self.analyser()["erreurs"]))

    def test_style_verifie_sur_la_capture(self):
        cap = f"{self.r}/qa/captures/build"
        ecrire(f"{self.r}/assets/decors/salle_reelle/calques/20_table.retouche.json",
               {"sortie": "x.png", "date": "2026-11-27T05:00:00", "reglages": {"force": 0.7}})
        try:
            ve.CAPTURES = cap
            png(f"{cap}/salle_reelle.png", plat=True, taille=(960, 540))        # en jeu : encore en aplats
            f = self.analyser()["scenes"][0]["f"]
            self.assertTrue(f["maquette"])
            self.assertTrue(any(x.startswith("20_table") for x in f["refuses"]))
            a = np.random.default_rng(2).integers(40, 220, (540, 960, 3)).astype(np.uint8)
            Image.fromarray(a).save(f"{cap}/salle_reelle.png")                 # en jeu : texture partout
            f = self.analyser()["scenes"][0]["f"]
            self.assertEqual(f["refuses"], [])
            self.assertIn("20_table", f["peints_jeu"])
        finally:
            ve.CAPTURES = None

    def test_4k_plus_ancien_que_la_retouche(self):
        d = f"{self.r}/assets/decors/salle_reelle/calques"
        png(f"{d}/4k/10_salle.png")
        os.utime(f"{d}/4k/10_salle.png", (1.7e9, 1.7e9))                       # 2023 : avant la retouche
        ecrire(f"{d}/10_salle.retouche.json", {"sortie": "x.png", "date": "2026-11-27T05:00:00"})
        r = self.analyser()
        self.assertTrue(any("4k/10_salle.png plus ancien" in e for e in r["erreurs"]))
        self.assertEqual(ve.main(["ep09", "--racine", self.r, "--sortie", f"{self.r}/r.md"]), 1)

    def test_4k_resté_en_maquette(self):
        d = f"{self.r}/assets/decors/salle_reelle/calques"
        png(f"{d}/4k/10_salle.png", plat=False, taille=(128, 128))           # 4k différent du 1080
        ecrire(f"{d}/10_salle.retouche.json", {"sortie": "x.png", "date": "2020-01-01T00:00:00"})
        self.assertTrue(any("ne correspond pas" in e for e in self.analyser()["erreurs"]))
        png(f"{d}/4k/10_salle.png", plat=True, taille=(128, 128))            # 4k = 1080 agrandi
        self.assertEqual(self.analyser()["erreurs"], [])

    def test_fini_sans_capture(self):
        p = f"{self.r}/assets/decors/salle_reelle/salle_reelle.json"
        d = json.load(open(p)); d["statut"] = "fini"; ecrire(p, d)
        self.assertTrue(any("sans capture" in e for e in self.analyser()["erreurs"]))
        png(f"{self.r}/qa/captures/salle_reelle_build.png")
        self.assertFalse(any("sans capture" in e for e in self.analyser()["erreurs"]))

    def test_historique(self):
        h = f"{self.r}/qa/historique_ep09.csv"
        ve.main(["ep09", "--racine", self.r, "--sortie", f"{self.r}/r.md", "--historique", h])
        ve.main(["ep09", "--racine", self.r, "--sortie", f"{self.r}/r.md", "--historique", h])
        lignes = open(h, encoding="utf-8").read().strip().splitlines()
        self.assertEqual(len(lignes), 2)                         # en-tête + une ligne (même build, même jour)
        self.assertIn("| Date | Commit | Peint |", open(f"{self.r}/r.md", encoding="utf-8").read())

    def test_rapport(self):
        md = ve.rapport_md(self.analyser())
        for titre in ("## 1. Décors", "## 2. Ambiances", "## 3. Bustes", "## 4. Finition", "Avancement par scène"):
            self.assertIn(titre, md)


if __name__ == "__main__":
    unittest.main()


class SpritesRig(unittest.TestCase):
    """Un rig RigPersonnage (pied/rig.json, ou kit de data/anim/freres.json) compte comme animé."""

    def test_rig_en_pied_et_frere_de_kit(self):
        with tempfile.TemporaryDirectory() as r:
            ecrire(f"{r}/assets/personnages/ilse/pied/rig.json", {"pieces": {}})
            ecrire(f"{r}/assets/personnages/vaskar/pied_dos/rig.json", {"pieces": {}})
            ecrire(f"{r}/data/anim/freres.json", {"freres": {"frere_1": {"kit": "kit_lw"}, "frere_2": {"kit": "absent"}}})
            ecrire(f"{r}/assets/personnages/kit_lw/pied/rig.json", {"pieces": {}})
            self.assertEqual(ve.sprites(r, "ilse"), "animé")
            self.assertEqual(ve.sprites(r, "vaskar"), "animé")
            self.assertEqual(ve.sprites(r, "frere_1"), "animé")
            self.assertEqual(ve.sprites(r, "frere_2"), "provisoire", "kit pas encore livré")
            self.assertEqual(ve.sprites(r, "dremm"), "provisoire")

    def test_rig_provisoire_ne_compte_pas(self):
        # GD 02/12 : rig marqué « provisoire » (tools/sprites/rig_provisoire.py) : pas animé.
        with tempfile.TemporaryDirectory() as r:
            ecrire(f"{r}/assets/personnages/venn/pied/rig.json", {"pieces": {}, "provisoire": {"source": "krenn/pied"}})
            ecrire(f"{r}/assets/personnages/venn/pied_gauche/rig.json", {"pieces": {}, "provisoire": {"source": "krenn/pied_gauche"}})
            ecrire(f"{r}/assets/personnages/krenn/pied/rig.json", {"pieces": {}})
            self.assertEqual(ve.sprites(r, "venn"), "rig provisoire")
            self.assertEqual(ve.sprites(r, "krenn"), "animé")

class TestRolesGeneriques(Base):
    """Locuteurs sans fiche propre (« FRÈRE 3 ») rattachés à une fiche générique : un seul buste partagé,
    pas de plan large propre (le thermomètre animé ne bouge pas)."""

    def setUp(self):
        super().setUp()
        ecrire(f"{self.r}/data/personnages.json", {"personnages": {
            "vaskar": {"affiliation": "Luna Wolves"},
            "frere": {"affiliation": "Luna Wolves", "generique": True, "buste": "frere",
                      "locuteurs": ["FRÈRE", "FRÈRE 3", "FRÈRE DE LA LOGE"]}}})
        ecrire(f"{self.r}/data/episodes/ep09/gros_plans.json", {"scenes": [
            {"chapitre": "c01", "decor": "salle_gros_plan",
             "cotes": {"FRÈRE 3": "gauche", "FRÈRE DE LA LOGE": "gauche", "INCONNU": "gauche"}}]})

    def test_resolution(self):
        reg = json.load(open(f"{self.r}/data/personnages.json", encoding="utf-8"))["personnages"]
        idx = ve.index_locuteurs(reg)
        self.assertEqual(ve.dossier_buste(reg, idx, "FRÈRE 3"), "frere")
        self.assertEqual(ve.dossier_buste(reg, idx, "Vaskar"), "vaskar")
        self.assertEqual(ve.dossier_buste(reg, idx, "INCONNU"), "inconnu")

    def test_un_buste_par_fiche(self):
        r = self.analyser()
        par = {x["perso"]: x for x in r["sans_buste"]}
        self.assertTrue({"frere", "inconnu"} <= set(par))
        self.assertFalse({"frère 3", "frère de la loge"} & set(par))
        self.assertTrue(par["frere"]["generique"] and par["frere"]["registre"])
        self.assertEqual(par["frere"]["locuteurs"], ["frère 3", "frère de la loge"])
        self.assertFalse(par["inconnu"]["registre"])
        png(f"{self.r}/assets/personnages/frere/buste_gauche_A_neutre.png")
        png(f"{self.r}/assets/personnages/frere/buste_droite_A_neutre.png")
        restants = {x["perso"] for x in self.analyser()["sans_buste"]}
        self.assertIn("inconnu", restants)
        self.assertNotIn("frere", restants)


class DecorFini(unittest.TestCase):
    """Colonne decor_fini du tableau (GD 08/12) : statut posé « fini » par le Lead, pas les essais."""

    def test_statuts(self):
        for st in ("fini", "Fini", "fini (accord GD 30/11)", " fini, validé DA", "decor_fini",
                   "decor_fini (figures v4c manquantes)", "décor_fini"):
            self.assertTrue(ve.decor_fini(st), st)
        for st in ("fini_sans_peindre_plan", "essai (méthode A, fini_sans_peindre_plan)", "pret_jeu", "", "decor_fini_v2", "essai decor_fini",
                   None, "validé DA (v2 TP2, fini_sans_peindre_plan)", "finition en cours"):
            self.assertFalse(ve.decor_fini(st), st)

    def test_indicateurs(self):
        r = {"scenes": [], "sprites": [], "finition": [{"decor": "b", "statut": "fini (GD)"},
                                                        {"decor": "a", "statut": "fini_sans_peindre_plan"},
                                                        {"decor": "c", "statut": "decor_fini"}]}
        r.update({k: [] for k in ("absents", "incomplets", "a_importer", "sans_ambiance", "ambiances_absentes",
                                  "sans_buste", "un_seul_cote", "chapitres_sans_dlg")})
        i = ve.indicateurs(r)
        self.assertEqual((i["fini"], i["decor_fini"], i["decors"]), (67, 2, 3))
