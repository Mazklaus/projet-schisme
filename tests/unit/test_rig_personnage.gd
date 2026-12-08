extends GutTest
## Rig de personnage découpé (contrat v1) : construction, gestes, marche, clignement.
## Pièces de test : Ilse v0 de CA1 (maquette non peinte, découpage et pivots définitifs).

const DOSSIER := "res://tests/fixtures/rigs/ilse/pied"


func _rig() -> RigPersonnage:
	var r := RigPersonnage.charger(DOSSIER)
	assert_not_null(r)
	add_child_autofree(r)
	return r


func _avancer(r: RigPersonnage, secondes: float) -> void:
	var n := int(secondes * 60.0)
	for i in n:
		r.avancer(1.0 / 60.0)


func test_sans_rig_json() -> void:
	assert_null(RigPersonnage.charger("res://tests/fixtures/rigs/personne/pied"))


func test_construction() -> void:
	var r := _rig()
	assert_eq(r.perso, &"ilse")
	assert_eq(r.pieces.size(), 20)
	assert_eq(r.os.size(), 20)
	assert_eq(r.os.main_avant.get_parent(), r.os.avant_bras_avant, "hiérarchie du rig.json")
	assert_eq(r.os.bassin.get_parent(), r.squelette, "le bassin est la racine")
	# Pivot du bassin dans la planche (4 + 42, 148 + 28), relatif aux pieds (51, 347).
	assert_eq(r.os.bassin.position, Vector2(-5, -171))
	assert_almost_eq(r.hauteur(), 343.0, 0.5)
	# Ordre z du contrat : bras arrière au fond, torse avant le bras avant.
	var ordre := r.get_children().map(func(n): return String(n.name)).filter(func(n): return n.begins_with("Piece_"))
	assert_eq(ordre[0], "Piece_bras_arriere")
	assert_lt(ordre.find("Piece_torse"), ordre.find("Piece_bras_avant"))
	assert_lt(ordre.find("Piece_cuisse_arriere"), ordre.find("Piece_bassin"))
	assert_not_null((r.pieces.torse.texture as CanvasTexture).normal_texture, "normales chargées")


func test_variantes_au_repos() -> void:
	var r := _rig()
	r.avancer(0.016)
	assert_true(r.pieces.main_avant.visible)
	assert_false(r.pieces.main_avant_pointe.visible)
	assert_true(r.pieces.tete.visible)
	assert_false(r.pieces.tete_face.visible)


func test_geste_montrer() -> void:
	var r := _rig()
	watch_signals(r)
	assert_true(r.jouer_geste("montrer"))
	assert_signal_emitted_with_parameters(r, "evenement_anim", [&"geste_montrer", &"ilse"])
	_avancer(r, 1.2)
	assert_almost_eq(rad_to_deg(r.os.bras_avant.rotation), -80.0, 3.0, "bras tendu")
	assert_true(r.pieces.main_avant_pointe.visible, "main qui pointe")
	assert_false(r.pieces.main_avant.visible)
	_avancer(r, 3.0)
	assert_almost_eq(rad_to_deg(r.os.bras_avant.rotation), 0.0, 1.0, "retour au repos")
	assert_signal_emitted(r, "geste_termine")
	assert_eq(r.geste_en_cours(), "")


func test_geste_tenu_puis_repos() -> void:
	var r := _rig()
	r.jouer_geste("agenouiller")
	_avancer(r, 5.0)
	assert_gt(r.os.bassin.position.y, -171.0 + 70.0, "le bassin descend")
	assert_eq(r.geste_en_cours(), "agenouiller", "tenu")
	r.jouer_geste("repos")
	_avancer(r, 3.0)
	assert_almost_eq(r.os.bassin.position.y, -171.0, 1.5)
	assert_eq(r.geste_en_cours(), "")


func test_enchainement_sans_saut() -> void:
	var r := _rig()
	r.jouer_geste("montrer")
	_avancer(r, 1.0)
	var avant: float = r.os.bras_avant.rotation
	r.jouer_geste("saluer")
	r.avancer(1.0 / 60.0)
	assert_almost_eq(r.os.bras_avant.rotation, avant, deg_to_rad(12.0), "pas de retour brutal au repos")


func test_geste_inconnu() -> void:
	var r := _rig()
	assert_false(r.jouer_geste("danser"))
	assert_true("montrer" in r.gestes_connus())


func test_marche_et_pas() -> void:
	var r := _rig()
	watch_signals(r)
	r.marche = 1.0
	_avancer(r, 1.4)
	var pas: int = get_signal_emit_count(r, "evenement_anim")
	assert_between(pas, 3, 5, "un appui toutes les 0,35 s environ")
	r.marche = 0.0
	_avancer(r, 1.0)
	assert_almost_eq(r.os.cuisse_avant.rotation, 0.0, 0.01, "à l'arrêt, jambes au repos")


func test_clignement() -> void:
	var r := _rig()
	var vu := false
	for i in 60 * 8:
		r.avancer(1.0 / 60.0)
		vu = vu or r.pieces.yeux_fermes.visible
	assert_true(vu, "clignement en 8 s")
	assert_false(r.pieces.yeux_fermes_face.visible)


func test_gestes_json() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(RigPersonnage.GESTES))
	assert_typeof(d, TYPE_DICTIONARY)
	for nom in d.gestes:
		var g: Dictionary = d.gestes[nom]
		for o in g.get("os", {}):
			assert_true(o in RigPersonnage.ORDRE, "%s : pièce %s hors contrat" % [nom, o])
		if g.has("main"):
			assert_true(g.main in ["pointe", "poing", "pommeau"], nom)
	for nom in ["montrer", "croiser_bras", "main_epaule", "saluer", "degainer", "agenouiller",
			"casque_sous_bras", "main_pommeau"]:
		assert_true(d.gestes.has(nom), "geste demandé par le GD : " + nom)
	for nom in ["graver", "accroupi"]:
		assert_true(d.gestes.has(nom), "geste demandé par le LD (ép. 1) : " + nom)


func test_courbe_anticipation_et_depassement() -> void:
	assert_almost_eq(RigPersonnage.courbe_geste(0.0), 0.0, 0.0001)
	assert_almost_eq(RigPersonnage.courbe_geste(1.0), 1.0, 0.0001)
	var bas := INF
	var haut := -INF
	for i in 101:
		var v := RigPersonnage.courbe_geste(i / 100.0)
		bas = minf(bas, v)
		haut = maxf(haut, v)
	assert_between(bas, -0.08, -0.02, "léger contre-mouvement au départ")
	assert_between(haut, 1.02, 1.08, "petit dépassement à l'arrivée")


func test_poids_de_la_marche() -> void:
	assert_gt(RigPersonnage.poids_marche(PI / 2.0), RigPersonnage.poids_marche(0.0) + 6.0, "bassin plus bas au contact")
	var m := RigPersonnage.angles_marche(PI / 2.0)
	assert_lt(signf(m.bassin) * signf(m.torse), 0.0, "épaules en opposition du bassin")


func test_main_epaule_distincte_de_montrer() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(RigPersonnage.GESTES))
	var montrer: float = d.gestes.montrer.os.bras_avant
	var epaule: float = d.gestes.main_epaule.os.bras_avant
	assert_gt(epaule - montrer, 30.0, "main sur l'épaule : bras nettement plus bas")
	assert_eq(d.gestes.croiser_bras.montre, ["bras_croises"], "pièce dédiée demandée à CA1")



## Ilse v0 montée comme un Astartes : seul le profil de mouvement change.
func _rig_astartes() -> RigPersonnage:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d.type = "astartes"
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	return r


func test_astartes_plus_lourd_et_plus_lent() -> void:
	var h := _rig()
	var a := _rig_astartes()
	assert_eq(a.type_rig, "astartes")
	assert_lt(float(a.profil.pas_rad_s), float(h.profil.pas_rad_s), "pas plus lent")
	assert_gt(float(a.profil.poids_px), float(h.profil.poids_px), "plus de poids")
	watch_signals(h)
	watch_signals(a)
	h.marche = 1.0
	a.marche = 1.0
	_avancer(h, 1.4)
	_avancer(a, 1.4)
	assert_lt(get_signal_emit_count(a, "evenement_anim"), get_signal_emit_count(h, "evenement_anim"), "moins d'appuis")
	# Gestes économes : même geste, moins d'amplitude, entrée plus longue.
	a.jouer_geste("montrer")
	_avancer(a, 1.5)
	assert_almost_eq(rad_to_deg(a.os.torse.rotation), -3.0, 1.0, "bloc propre : le bras arrière tendu montre")
	assert_gt(a.duree_visible("montrer"), h.duree_visible("montrer"))


func test_geste_propre_au_type() -> void:
	var a := _rig_astartes()
	var g := {"os": {"bras_avant": -80}, "astartes": {"os": {"bras_avant": -50}}}
	assert_eq(a.os_du_geste(g), {"bras_avant": -50})
	assert_eq(_rig().os_du_geste(g), {"bras_avant": -80.0})


func test_casque_sans_piece() -> void:
	# Sans tete_casque ni casque_main (Ilse), le geste se joue sans erreur et la tête reste visible.
	var r := _rig()
	assert_true(r.jouer_geste("casque_sous_bras"))
	_avancer(r, 1.5)
	assert_true(r.pieces.tete.visible)
	assert_true(r.jouer_geste("main_pommeau"))
	_avancer(r, 1.5)
	assert_true(r.pieces.main_avant.visible, "pas de main_avant_pommeau livrée : main ordinaire")



func test_epauliere_suit_peu_le_bras() -> void:
	# Pièce d'épaulière ajoutée à Ilse pour le test (le contrat la réserve aux Astartes).
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d.pieces["epauliere_avant"] = {"fichier": "bras_avant.png", "pose": [6, 61], "pivot": [17, 18], "parent": "bras_avant"}
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	r.jouer_geste("montrer")
	_avancer(r, 1.5)
	var bras := rad_to_deg(r.os.bras_avant.rotation)
	var globale := bras + rad_to_deg(r.os.epauliere_avant.rotation)
	assert_almost_eq(globale, bras * RigPersonnage.EPAULIERE_SUIT, 1.0, "l'épaulière ne se lève pas comme une aile")


func test_bassin_a_l_echelle_de_la_hanche() -> void:
	var r := _rig()
	assert_almost_eq(r.echelle_hanche, 1.0, 0.01, "Ilse sert de référence")
	r.echelle_hanche = 1.2
	assert_almost_eq(r.bassin_du_geste({"bassin_y": 85}), 102.0, 0.01)
	assert_eq(r.bassin_du_geste({"bassin_y": 85, "humain": {"bassin_y": 40}}), 40.0)



func test_piece_de_remplacement_a_mi_geste() -> void:
	# bras_tendu ajouté pour le test : invisible au repos, montré à mi-geste à la place du bras.
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d.pieces["bras_tendu"] = {"fichier": "bras_avant.png", "pose": [6, 61], "pivot": [17, 18], "parent": "torse"}
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	r.avancer(0.016)
	assert_false(r.pieces.bras_tendu.visible)
	r.jouer_geste("montrer")
	r.avancer(0.1)
	assert_false(r.pieces.bras_tendu.visible, "pas encore : début du mouvement")
	_avancer(r, 1.0)
	assert_true(r.pieces.bras_tendu.visible)
	assert_false(r.pieces.bras_avant.visible)
	assert_false(r.pieces.main_avant_pointe.visible)
	_avancer(r, 3.0)
	assert_false(r.pieces.bras_tendu.visible, "rendue au repos")
	assert_true(r.pieces.bras_avant.visible)



func test_astartes_montre_avec_le_bras_arriere() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d.type = "astartes"
	d.pieces["bras_tendu_arriere"] = {"fichier": "bras_arriere.png", "pose": [46, 61], "pivot": [23, 18], "parent": "torse"}
	d.pieces["bras_tendu"] = {"fichier": "bras_avant.png", "pose": [6, 61], "pivot": [17, 18], "parent": "torse"}
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	r.avancer(0.016)
	assert_false(r.pieces.bras_tendu.visible, "pièce dédiée d'un autre type : cachée au repos")
	r.jouer_geste("montrer")
	_avancer(r, 1.5)
	assert_true(r.pieces.bras_tendu_arriere.visible)
	assert_false(r.pieces.bras_arriere.visible)
	assert_true(r.pieces.bras_avant.visible, "le bras avant reste en place")
	_avancer(r, 4.0)
	assert_false(r.pieces.bras_tendu_arriere.visible)
	assert_true(r.pieces.bras_arriere.visible)



func test_ombre_de_contact() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d["ombre"] = {"fichier": "pied_avant.png", "pose": [20, 340]}
	d["source"] = {"kit": "kit_civil", "version": 1}
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	var o := r.get_node("Ombre") as Sprite2D
	assert_not_null(o)
	assert_eq(r.get_child(1), o, "sous toutes les pièces (juste après le squelette)")
	assert_eq(o.position, Vector2(20 - 51, 340 - 347), "pose relative aux pieds")
	assert_string_contains((o.material as ShaderMaterial).shader.code, "blend_mul")
	assert_eq(o.light_mask, 0, "hors des Light2D : sinon la lampe l'éclaire en rectangle")


func test_ombre_compense_l_ambiance() -> void:
	var cm := CanvasModulate.new()
	cm.color = Color(0.5, 0.25, 1.0)
	add_child_autofree(cm)
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d["ombre"] = {"fichier": "pied_avant.png", "pose": [20, 340]}
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	r.compenser_ambiance()
	var m: Color = r.ombre.self_modulate
	assert_almost_eq(m.r, 2.0, 0.001)
	assert_almost_eq(m.g, 4.0, 0.001)
	assert_almost_eq(m.b, 1.0, 0.001)
	cm.visible = false
	r.compenser_ambiance()
	assert_eq(r.ombre.self_modulate, Color.WHITE)


func test_arme_dos_derriere_le_corps() -> void:
	assert_lt(RigPersonnage.ORDRE.find("arme_dos"), RigPersonnage.ORDRE.find("bassin"), "fusil sur le dos : derrière le corps")
	assert_gt(RigPersonnage.ORDRE.find("arme_dos"), RigPersonnage.ORDRE.find("cape"))


func test_graver_lent_avec_mains_dediees() -> void:
	# mains_graver ajoutée pour le test : entrée lente de 2 s (fiche 16), bascule à mi-geste.
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d.pieces["mains_graver"] = {"fichier": "avant_bras_avant.png", "pose": [6, 100], "pivot": [10, 5], "parent": "torse"}
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	assert_almost_eq(r.duree_visible("graver"), 2.0, 0.001, "entrée propre au geste")
	r.avancer(0.016)
	assert_false(r.pieces.mains_graver.visible)
	r.jouer_geste("graver")
	_avancer(r, 0.6)
	assert_false(r.pieces.mains_graver.visible, "geste lent : pas encore à mi-chemin")
	_avancer(r, 1.8)
	assert_true(r.pieces.mains_graver.visible)
	assert_false(r.pieces.avant_bras_avant.visible)
	assert_false(r.pieces.main_arriere.visible)
	assert_eq(r.geste_en_cours(), "graver", "tenu")
	r.jouer_geste("repos")
	_avancer(r, 3.0)
	assert_false(r.pieces.mains_graver.visible)
	assert_true(r.pieces.avant_bras_avant.visible)


func test_accroupi_baisse_le_bassin() -> void:
	var r := _rig()
	r.jouer_geste("accroupi")
	_avancer(r, 2.0)
	assert_gt(r._bassin_y, 60.0)
	assert_eq(r.geste_en_cours(), "accroupi", "tenu derrière le muret")


func _kit() -> Dictionary:
	# Kit générique fabriqué depuis la fixture : deux têtes, deux armes, une décalcomanie.
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d["sans_teinte"] = ["tete", "tete_face", "yeux_fermes"]
	d["teinte_variation"] = 0.04
	d["options"] = {
		"tete": {"_defaut": "casque",
			"casque": {"pieces": {"tete_casque": {"fichier": "tete.png", "pose": [30, 0], "pivot": [20, 50], "parent": "torse"}}},
			"nue_1": {"pieces": {"tete": {"fichier": "tete_face.png"}}}},
		"arme": {"_defaut": "bolter",
			"bolter": {"pieces": {"arme_dos": {"fichier": "bassin.png", "pose": [40, 60], "pivot": [10, 10], "parent": "torse"}}},
			"epee": {"pieces": {"arme_fourreau": {"fichier": "bassin.png", "pose": [40, 160], "pivot": [10, 10], "parent": "bassin"}}}},
		"decalcomanie": {"cie_2": {"calques": {"torse": "yeux_fermes.png"}}},
	}
	return d


func test_kit_options_par_defaut() -> void:
	var d := RigPersonnage.appliquer_choix(_kit(), {"perso": "frere_7"})
	assert_eq(d.perso, "frere_7")
	assert_true(d.pieces.has("tete_casque"), "casque par défaut")
	assert_true(d.pieces.has("arme_dos"), "bolter par défaut")
	assert_false(d.pieces.has("arme_fourreau"))
	assert_eq(d.calques, {}, "pas de décalcomanie sans choix ni défaut")
	assert_true(d.has("teinte"), "variation tirée du nom")
	var autre := RigPersonnage.appliquer_choix(_kit(), {"perso": "frere_8"})
	assert_ne(d.teinte, autre.teinte, "deux frères, deux ivoires")
	assert_eq(RigPersonnage.appliquer_choix(_kit(), {"perso": "frere_7"}).teinte, d.teinte, "stable")


func test_kit_tete_nue_epee_decalcomanie() -> void:
	var r := RigPersonnage.new()
	r.construire(RigPersonnage.appliquer_choix(_kit(), {"perso": "frere_3", "tete": "nue_1",
		"arme": "epee", "decalcomanie": "cie_2", "teinte": "#e0d8c8"}), DOSSIER)
	add_child_autofree(r)
	r.avancer(0.016)
	assert_false(r.pieces.has("tete_casque"), "tête nue : pas de casque")
	assert_true(r.pieces.tete.visible)
	assert_true(r.pieces.has("arme_fourreau"))
	assert_false(r.pieces.has("arme_dos"))
	assert_eq(r.pieces.torse.self_modulate, Color("#e0d8c8"), "teinte de l'armure")
	assert_eq(r.pieces.tete.self_modulate, Color.WHITE, "la peau n'est pas teintée")
	var c := r.pieces.torse.get_node("Calque_yeux_fermes") as Sprite2D
	assert_not_null(c, "décalcomanie posée sur sa pièce")
	assert_eq(c.offset, r.pieces.torse.offset, "même cadrage que la pièce")
	assert_eq(c.self_modulate, Color.WHITE, "la décalcomanie garde ses couleurs")


func test_kit_option_inconnue_garde_le_defaut_du_kit() -> void:
	var d := RigPersonnage.appliquer_choix(_kit(), {"tete": "inconnue"})
	assert_false(d.pieces.has("tete_casque"), "option ignorée, aucune pièce ajoutée")
	assert_true(d.pieces.has("arme_dos"))


func test_frere_du_kit_livre() -> void:
	# Kit astartes_lw v4c (TP2, 08/12) : frere_1 casqué, bolter, cie_1, sergent.
	var r := RigPersonnage.charger_frere("frere_1")
	assert_not_null(r, "kit astartes_lw livré")
	add_child_autofree(r)
	r.avancer(0.016)
	assert_true(r.casque_porte, "casque par défaut")
	assert_true(r.pieces.has("arme_dos"), "bolter au dos")
	assert_false(r.pieces.has("arme_fourreau"))
	assert_not_null(r.pieces.jambe_avant.get_node_or_null("Calque_genou_sergent_avant"), "liseré de sergent")
	var nu := RigPersonnage.charger_frere("frere_6")
	add_child_autofree(nu)
	assert_false(nu.casque_porte, "tête nue")
	assert_true(nu.pieces.has("arme_fourreau"), "épée au fourreau")
	assert_null(RigPersonnage.charger_frere("personne"))


func test_kit_tetes_nues_livrees() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/personnages/astartes_lw/pied/rig.json"))
	for n in ["nue_1", "nue_2", "nue_3"]:
		for piece in d.options.tete[n].pieces.values():
			assert_true(FileAccess.file_exists("res://assets/personnages/astartes_lw/pied/" + piece.fichier), piece.fichier)
	var f = JSON.parse_string(FileAccess.get_file_as_string(RigPersonnage.FRERES))
	for nom in f.freres:
		assert_true(d.options.tete.has(String(f.freres[nom].get("tete", "casque"))), nom + " : tête livrée")


func test_registre_des_freres() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(RigPersonnage.FRERES))
	assert_eq(d.freres.size(), 12, "douze frères Luna Wolves")
	for nom in d.freres:
		assert_eq(d.freres[nom].kit, "astartes_lw")


func test_degainer_sort_l_arme_du_fourreau() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d.pieces["arme_fourreau"] = {"fichier": "bassin.png", "pose": [40, 160], "pivot": [10, 10], "parent": "bassin"}
	d.pieces["arme_main"] = {"fichier": "bassin.png", "pose": [30, 200], "pivot": [10, 10], "parent": "main_avant_poing"}
	var r := RigPersonnage.new()
	r.construire(d, DOSSIER)
	add_child_autofree(r)
	r.avancer(0.016)
	assert_true(r.pieces.arme_fourreau.visible)
	assert_false(r.pieces.arme_main.visible, "arme rangée au repos")
	r.jouer_geste("degainer")
	_avancer(r, 1.5)
	assert_true(r.pieces.arme_main.visible, "en main")
	assert_false(r.pieces.arme_fourreau.visible, "fourreau vide")
	r.jouer_geste("repos")
	_avancer(r, 3.0)
	assert_true(r.pieces.arme_fourreau.visible)
	assert_false(r.pieces.arme_main.visible)


func test_heros_tete_nue_frere_casque() -> void:
	# Règle GD/DA (30/11) : un héros nommé ne porte jamais le casque ; un frère de kit, si.
	var d = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "/rig.json"))
	d.type = "astartes"
	d.pieces["tete_casque"] = {"fichier": "tete.png", "pose": [30, 0], "pivot": [20, 50], "parent": "torse"}
	var h := RigPersonnage.new()
	h.construire(d, DOSSIER)
	add_child_autofree(h)
	h.avancer(0.1)
	assert_false(h.pieces.tete_casque.visible, "héros : casque jamais porté")
	assert_true(h.pieces.tete.visible, "héros : tête nue")
	d["casque_porte"] = true
	var f := RigPersonnage.new()
	f.construire(d, DOSSIER)
	add_child_autofree(f)
	f.avancer(0.1)
	assert_true(f.pieces.tete_casque.visible, "frère : casque porté")


func test_heraldique_jamais_en_miroir() -> void:
	# Règle GD 30/11 : au flip, la marque se contre-retourne et passe sur l'épaulière opposée.
	var d := _kit()
	d.pieces["epauliere_avant"] = {"fichier": "bras_avant.png", "pose": [6, 61], "pivot": [17, 18], "parent": "torse"}
	d.pieces["epauliere_arriere"] = {"fichier": "bras_avant.png", "pose": [60, 61], "pivot": [17, 18], "parent": "torse"}
	d.options["decalcomanie"] = {"cie_2": {"calques": {"epauliere_avant": "yeux_fermes.png"}}}
	d["heraldique"] = ["yeux_fermes.png"]
	var r := RigPersonnage.new()
	r.construire(RigPersonnage.appliquer_choix(d, {"decalcomanie": "cie_2"}), DOSSIER)
	add_child_autofree(r)
	r.avancer(0.016)
	var h := r.pieces.epauliere_avant.get_node_or_null("Heraldique_yeux_fermes") as Node2D
	assert_not_null(h, "marque dans son porteur, sur sa pièce")
	assert_eq(h.scale.x, 1.0)
	r.scale = Vector2(-0.5, 0.5)
	r.avancer(0.016)
	assert_eq(h.get_parent(), r.pieces.epauliere_arriere, "flip : passe sur l'épaulière opposée")
	assert_eq(h.scale.x, -1.0, "flip : contre-retournée, donc lue à l'endroit")
	r.scale = Vector2(0.5, 0.5)
	r.avancer(0.016)
	assert_eq(h.get_parent(), r.pieces.epauliere_avant, "retour à sa place")
	assert_eq(h.scale.x, 1.0)


func test_nom_son_geste() -> void:
	assert_eq(RigPersonnage.nom_son_geste("saluer", "astartes"), "geste_saluer")
	assert_eq(RigPersonnage.nom_son_geste("saluer", "humain"), "geste_saluer_civil")
