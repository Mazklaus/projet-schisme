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


func test_figure_en_trajet_entree_differee_et_boucle_sonore() -> void:
	# Demande LD (30/11) : civils qui sortent un à un (debut_s, son), Stormbirds en trajet bouclé
	# qui portent leur boucle sonore tant qu'ils sont là.
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var ch := await _chapitre()
	var d := ch.decor_par_id(ch.decor_courant)
	var son := get_tree().root.get_node_or_null("Son")
	var actif_avant: bool = son.actif
	son.actif = true
	if ch.mise_en_scene == null:
		ch.mise_en_scene = MiseEnScene.new()
		ch.add_child(ch.mise_en_scene)
	ch.mise_en_scene.jouer({}, d)
	var n := ch.poser_figures_de_plan([
		{"id": "sortant", "perso": "empereur", "chemin": [[600, 900], [300, 950], [100, 950]], "duree": 0.4, "debut_s": 0.2},
		{"id": "volant", "perso": "empereur", "trajet": [[500, 300], [900, 300]], "duree": 0.3, "boucle": true,
			"son_boucle": "fumee_boucle"},
		{"id": "marcheur", "perso": "empereur", "de": [700, 900], "vers": [800, 900], "duree": 0.2, "echelle": [0.5, 1.0]},
	], d)
	assert_eq(n, 3, "les figures sans « de » mais avec un chemin sont posées")
	assert_eq(ch.props.sortant.position, Vector2(600, 900), "posée au premier point")
	assert_false(ch.props.sortant.visible, "cachée jusqu'à son debut_s")
	assert_eq(ch.mise_en_scene.boucles_actives().get("fumee_boucle", 0), 1, "boucle portée par la figure")
	await wait_seconds(0.3)
	assert_true(ch.props.sortant.visible, "entrée à son debut_s")
	assert_eq(ch.props.marcheur.position, Vector2(800, 900), "arrivée au bout de « vers »")
	await wait_seconds(0.5)
	assert_almost_eq(ch.props.sortant.position.x, 100.0, 1.0, "au bout du chemin")
	assert_true(ch.props.volant.position.x >= 500.0 and ch.props.volant.position.x <= 900.0, "trajet bouclé")
	ch.props.volant.free()
	assert_eq(ch.mise_en_scene.boucles_actives().get("fumee_boucle", 0), 0, "boucle éteinte avec la figure")
	son.actif = actif_avant
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]


func test_chemin_avec_courbe_et_rotation() -> void:
	# LD (ciné 1.5, la chute) : « rotation_deg » suit la durée et la courbe du chemin ; le centre
	# de la figure reste sur le chemin.
	assert_eq(ChapitreJouable.point_du_trajet([Vector2(0, 0), Vector2(0, 100), Vector2(100, 100)], 0.75), Vector2(50, 100))
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var ch := await _chapitre()
	var d := ch.decor_par_id(ch.decor_courant)
	var n := ch.poser_figures_de_plan([{"id": "chute_test", "perso": "empereur",
		"chemin": [[790, 180], [800, 300], [830, 560]], "duree": 0.4, "courbe": "entree", "rotation_deg": 90}], d)
	assert_eq(n, 1)
	var f: Node2D = ch.props.chute_test
	await wait_seconds(0.12)
	var mi := f.rotation_degrees
	assert_true(mi > 0.0 and mi < 45.0, "courbe « entree » : lente au début (%s°)" % mi)
	await wait_seconds(0.5)
	assert_almost_eq(f.rotation_degrees, 90.0, 0.01)
	var centre := f.get_meta("pivot_rotation") as Vector2
	var centre_ecran := f.position + (centre * f.scale).rotated(f.rotation)
	var attendu := Vector2(830, 560) + centre * f.scale
	assert_almost_eq(centre_ecran.distance_to(attendu), 0.0, 0.5, "le centre suit le chemin")
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]


func test_disparait_s_retire_la_figure_au_bout_du_chemin() -> void:
	# LD (chute de la ciné 1.5, ép. 2) : le faux Empereur (sprite) s'efface au bout de sa chute.
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var ch := await _chapitre()
	var d := ch.decor_par_id(ch.decor_courant)
	var n := ch.poser_figures_de_plan([{"id": "chute_fin", "perso": "empereur",
		"chemin": [[790, 180], [830, 560]], "duree": 0.2, "disparait_s": 0.2}], d)
	assert_eq(n, 1)
	var f: Node2D = ch.props.chute_fin
	await wait_seconds(0.3)
	assert_true(is_instance_valid(f) and f.modulate.a < 1.0, "en fondu après le chemin")
	await wait_seconds(0.3)
	assert_false(is_instance_valid(f), "retirée")
	assert_false(ch.props.has("chute_fin"), "plus dans les props")
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]
