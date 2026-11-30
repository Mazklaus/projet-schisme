"""Échelle des Astartes : les JSON de décors suivent docs/echelle-personnages.md (GD 30/11)."""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import verifier_decors as v  # noqa: E402


class TestEchelle(unittest.TestCase):
    def test_doc_du_depot(self):
        racine = os.path.join(os.path.dirname(__file__), "..", "..", "..")
        self.assertEqual(v.taille_astartes_doc(racine), 2.45)

    def test_ecart_signale(self):
        with tempfile.TemporaryDirectory() as d:
            json.dump({"echelle": {"astartes_m": 2.3}}, open(os.path.join(d, "x.json"), "w"))
            self.assertEqual(len(v.verifier_echelle(d, 2.45)), 1)
            json.dump({"echelle": {"astartes_m": 2.45}}, open(os.path.join(d, "x.json"), "w"))
            self.assertEqual(v.verifier_echelle(d, 2.45), [])


if __name__ == "__main__":
    unittest.main()
