extends GutTest

func test_etats_du_calque_guide() -> void:
	var g := {"plan": "essai", "cadre_px": [1920, 1080], "calques": [
		{"fichier": "calques/20_baie_aube.png", "distance_m": 5.25, "etats": ["aube", "vs"]},
		{"fichier": "calques/20_baie_nuit.png", "distance_m": 5.25, "etats": ["nuit"]},
	]}
	var d := Decor25D.depuis_guide(g, "res://assets/decors/barge_galerie")
	var par_nom := {}
	for c in d.calques:
		par_nom[String(c.fichier).get_file().get_basename()] = c
	assert_true(par_nom.has("20_baie_aube"), "20_baie_aube chargé")
	assert_eq(par_nom["20_baie_aube"].get("etat"), ["aube", "vs"])
	assert_eq(par_nom["20_baie_nuit"].get("etat"), "nuit")
