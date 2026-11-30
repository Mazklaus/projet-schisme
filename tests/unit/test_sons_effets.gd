extends GutTest
## Sons portés par les effets visibles (Sound Designer, 30/11) : explosions, ricochets, gravats,
## braseros (une boucle par décor), lampe sodium d'orvane_bloc.


func test_boucles_deduites_une_par_nom() -> void:
	var d := {"lumieres": [{"nom": "brasero_1", "scintillement": 0.1}, {"nom": "brasero_2", "scintillement": 0.1},
		{"nom": "soleil"}], "particules": [{"type": "braises"}]}
	assert_eq(Decor25D.boucles_sonores(d), PackedStringArray(["brasero_boucle"]), "deux braseros, une boucle")
	assert_eq(Decor25D.boucles_sonores({"lumieres": [{"nom": "brasero_1"}]}).size(), 0, "brasero éteint : muet")
	assert_eq(Decor25D.boucles_sonores({"boucles": [], "particules": [{"type": "braises"}]}).size(), 0, "« boucles » du JSON prime")


func test_decors_d_orvane() -> void:
	for cas in [["orvane_soir", "brasero_boucle"], ["orvane_bloc", "lampe_sodium_boucle"]]:
		var d := Decor25D.lire(cas[0])
		assert_true(Decor25D.boucles_sonores(d).has(cas[1]), "%s : %s" % cas)


func test_sons_des_particules() -> void:
	assert_eq(MiseEnScene.son_des_particules({"type": "gravats"}), {"coup": "gravats"})
	assert_eq(MiseEnScene.son_des_particules({"type": "gravats", "son": ""}), {}, "gravats d'une explosion : muets")
	assert_eq(MiseEnScene.son_des_particules({"type": "braises"}), {"boucle": "brasero_boucle"})
