extends GutTest
## Règle GD (30/11) : les « figures » d'une mise en scène sont des points de rig. Un personnage
## sans rig ni sprite peint n'est pas posé (jamais de silhouette provisoire) ; il apparaîtra seul
## à la livraison de son rig.


func _chapitre() -> ChapitreJouable:
	var c05: Dictionary = Catalogue.chapitre("ep01", "c05").duplicate(true)
	c05.erase("dialogue")
	Catalogue.episodes["test_points_rig"] = {"id": "test_points_rig", "numero": 99, "chapitres": [c05]}
	Jeu.etat.episode = "test_points_rig"
	Jeu.etat.chapitre = c05.id
	var ch: ChapitreJouable = load("res://scenes/chapitres/chapitre_jouable.tscn").instantiate()
	add_child_autofree(ch)
	await wait_frames(2)
	if ch.zones.is_empty():
		ch.zones = JSON.parse_string(FileAccess.get_file_as_string(c05.jeu))
	await ch._commencer_jeu("graver")
	return ch


func test_point_sans_rig_reste_vide_et_sprite_peint_pose() -> void:
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var ch := await _chapitre()
	var d := ch.decor_par_id(ch.decor_courant)
	var n := ch.poser_figures_de_plan([
		{"id": "inconnu_test", "perso": "perso_sans_rig_test", "de": [500, 900]},
		{"id": "empereur_test", "perso": "empereur", "de": [700, 900], "echelle": 0.9},
		{"id": "geste_seul", "geste": "vox"},
	], d)
	assert_eq(n, 1, "seul le personnage peint est posé")
	assert_false(ch.props.has("inconnu_test"), "pas de silhouette provisoire")
	assert_true(ch.props.has("empereur_test"))
	assert_eq(ch.props.empereur_test.position, Vector2(700, 900))
	assert_true(ch.props.empereur_test.is_in_group("props_de_plan"), "retiré au changement de décor")
	assert_eq(ch.poser_figures_de_plan([{"id": "empereur_test", "perso": "empereur", "de": [1, 1]}], d), 0,
		"un point déjà en scène n'est pas doublé")
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]


func test_personnage_deja_peint_pas_double() -> void:
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var ch := await _chapitre()
	var d := ch.decor_par_id(ch.decor_courant)
	assert_true(ChapitreJouable.calque_peint_present(d, "46_feu"), "calque livré du décor")
	var n := ch.poser_figures_de_plan([
		{"id": "empereur_peint", "perso": "empereur", "de": [700, 900], "peint": "46_feu"},
		{"id": "empereur_libre", "perso": "empereur", "de": [900, 900], "peint": "99_absent"},
	], d)
	assert_eq(n, 1, "seul le personnage absent de la peinture est posé")
	assert_false(ch.props.has("empereur_peint"))
	assert_true(ch.props.has("empereur_libre"))
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]


func test_prop_de_plan_conditionnel() -> void:
	# Règle GD (30/11) : « si » sur un prop de plan, même syntaxe que les figures.
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var ch := await _chapitre()
	Jeu.etat.drapeaux["choix_ep01_plaque"] = 2
	await ch._preparer_plan({"props": {
		"empereur": {"position": [600, 900], "si": "choix_ep01_plaque == 1"},
		"ilse_plaque": {"position": [800, 900], "si": "choix_ep01_plaque == 2"},
	}})
	assert_false(ch.props.has("empereur"), "condition fausse : pas posé")
	assert_true(ch.props.has("ilse_plaque"), "condition vraie : posé")
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]


func test_point_du_personnage_joue_en_cine() -> void:
	# Bug LD (30/11) : le rig de Vaskar n'apparaissait pas dans « bloc » ni « emissaire » (ch. 4),
	# le personnage joué restant « visible » après sa zone de jeu.
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var ch := await _chapitre()
	var d := ch.decor_par_id(ch.decor_courant)
	var perso := String(ch.joueur.sprite.name)
	var point := [{"id": "joue_test", "perso": perso, "de": [600, 900]}]
	assert_eq(ch.poser_figures_de_plan(point, d), 0, "en jeu : pas de double du personnage joué")
	ch._quitter_jeu()
	assert_eq(ch.poser_figures_de_plan(point, d), 1, "en ciné : le point est posé")
	assert_false(ch.joueur.visible, "le personnage joué cède la place au point")
	ch._placer_joueur(d)
	assert_true(ch.joueur.visible)
	assert_false(ch.props.has("joue_test"), "rendu au retour en jeu")
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]
