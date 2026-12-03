extends GutTest
## « figures » sans point qui visent le personnage joué (ép. 2 ateliers_frere : « Vaskar prend le
## pinceau ») : geste et « face » s'appliquent au joueur, sans trajet ni changement de vue.


func test_geste_et_face_du_personnage_joue() -> void:
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var c05: Dictionary = Catalogue.chapitre("ep01", "c05").duplicate(true)
	c05.erase("dialogue")
	Catalogue.episodes["test_figure_joueur"] = {"id": "test_figure_joueur", "numero": 99, "chapitres": [c05]}
	Jeu.etat.episode = "test_figure_joueur"
	Jeu.etat.chapitre = c05.id
	var ch: ChapitreJouable = load("res://scenes/chapitres/chapitre_jouable.tscn").instantiate()
	add_child_autofree(ch)
	await wait_frames(2)
	if ch.zones.is_empty():
		ch.zones = JSON.parse_string(FileAccess.get_file_as_string(c05.jeu))
	var z: Dictionary = ch.zones["graver"].duplicate(true)
	z["personnage"] = "vaskar"
	ch.zones["atelier_test"] = z
	await ch._commencer_jeu("atelier_test")
	var rig := ch.joueur.sprite as RigPersonnage
	assert_not_null(rig, "Vaskar joué en rig")
	var avant := rig.position
	ch.modifier_figure("vaskar", {"id": "vaskar", "geste": "peindre", "face": "gauche", "vers": [100, 100]})
	assert_eq(rig._geste, "peindre", "geste joué sur le personnage joué")
	assert_lt(rig.scale.x, 0.0, "tourné vers la gauche")
	await wait_seconds(1.2)
	assert_true(rig.pieces.has("pinceau") and rig.pieces.pinceau.visible, "pinceau en main")
	assert_true(rig.pieces.tete_regard_avant.visible and not rig.pieces.tete.visible, "tête au regard avant pendant le geste")
	assert_eq(rig.position, avant, "pas de trajet pour le joueur")
	ch.modifier_figure("vaskar", {"id": "vaskar", "face": "droite"})
	assert_gt(rig.scale.x, 0.0)
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]
