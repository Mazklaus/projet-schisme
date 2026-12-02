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


func test_une_boucle_par_son_et_coupure() -> void:
	# Relevé QA 30/11 : trois fumées = une seule boucle ; plus rien après couper().
	var son := get_tree().root.get_node_or_null(^"Son")
	if son == null:
		pass_test("sans autoload Son : pas de boucle à compter")
		return
	var actif_avant: bool = son.actif
	son.actif = true
	var m := MiseEnScene.new()
	add_child_autofree(m)
	var d := Node2D.new()
	add_child_autofree(d)
	m.jouer({"particules": [
		{"type": "fumee", "zone_px": [0, 0, 10, 10]},
		{"type": "fumee", "zone_px": [50, 0, 10, 10]},
		{"type": "fumee", "zone_px": [90, 0, 10, 10]}]}, d)
	assert_eq(m.boucles_actives().size(), 1, "une seule boucle de fumée")
	assert_eq(int(m.boucles_actives().get("fumee_boucle", 0)), 3, "comptée par émetteur")
	m.couper()
	assert_true(m.boucles_actives().is_empty(), "couper() éteint les boucles")
	son.actif = actif_avant


func test_trace_d_hololithe_muette() -> void:
	assert_eq(MiseEnScene.son_du_tir({"type": "trace"}), "", "la trace d'hololithe ne sonne pas")
	assert_eq(MiseEnScene.son_du_tir({"type": "bolter"}), "tir_bolter")
	assert_false(MiseEnScene.TIRS_ARMES.has("trace"), "pas de ricochet sur la trace")


func test_decor_muet_tant_que_coupe() -> void:
	var d := Decor25D.new()
	d.id_decor = "orvane_soir"
	d.sons_coupes = true
	add_child_autofree(d)
	await get_tree().process_frame
	d._maj_boucles()
	assert_true(d._lecteurs_boucles.is_empty(), "décor coupé : muet")


func test_braises_muettes_si_le_decor_joue_deja_le_brasero() -> void:
	# Relevé QA 01/12 : orvane_rues joue brasero_boucle, les braises de la mise en scène
	# n'en ajoutent pas une seconde.
	var son := get_tree().root.get_node_or_null(^"Son")
	if son == null:
		pass_test("sans autoload Son : pas de boucle à compter")
		return
	var actif_avant: bool = son.actif
	son.actif = true
	var m := MiseEnScene.new()
	add_child_autofree(m)
	var d := Decor25D.new()
	d.boucles = PackedStringArray(["brasero_boucle"])
	add_child_autofree(d)
	m.jouer({"particules": [{"type": "braises", "zone_px": [0, 0, 10, 10]},
		{"type": "fumee", "zone_px": [0, 0, 10, 10]}]}, d)
	assert_false(m.boucles_actives().has("brasero_boucle"), "le décor la joue déjà")
	assert_true(m.boucles_actives().has("fumee_boucle"), "les autres boucles restent")
	m.couper()
	son.actif = actif_avant


func test_sources_visibles_de_l_episode_2() -> void:
	# Méthode A (Sound Designer 02/12) : les sources visibles des décors de l'ép. 2 portent leur boucle.
	var attendu := {"vs_grand_hangar": "champ_boucle", "vs_ateliers": "e2_peinture_boucle", "nikaea_feu": "brasero_boucle"}
	for id in attendu:
		assert_true(Array(Decor25D.boucles_sonores(Decor25D.lire(id))).has(attendu[id]), id)
		assert_true(ResourceLoader.exists("res://assets/audio/sfx_%s.ogg" % attendu[id]), attendu[id])
