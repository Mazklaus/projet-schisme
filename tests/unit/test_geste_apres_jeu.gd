extends GutTest
## « @jeu » puis « @geste <joueur de la zone> … » (ép. 2 ch05, LD) : le joueur de la zone n'est
## posé qu'à la fin du dialogue. Le geste est gardé et joué une fois la zone en place, au lieu
## d'être ignoré avec « n'est pas en scène ».


func test_geste_du_joueur_de_la_zone_joue_apres_la_pose() -> void:
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var c05: Dictionary = Catalogue.chapitre("ep01", "c05").duplicate(true)
	c05.erase("dialogue")
	Catalogue.episodes["test_geste_jeu"] = {"id": "test_geste_jeu", "numero": 99, "chapitres": [c05]}
	Jeu.etat.episode = "test_geste_jeu"
	Jeu.etat.chapitre = c05.id
	var ch: ChapitreJouable = load("res://scenes/chapitres/chapitre_jouable.tscn").instantiate()
	add_child_autofree(ch)
	await wait_frames(2)
	if ch.zones.is_empty():
		ch.zones = JSON.parse_string(FileAccess.get_file_as_string(c05.jeu))
	var z: Dictionary = ch.zones["graver"].duplicate(true)
	z["personnage"] = "akhenet"
	ch.zones["arrivee_test"] = z
	await ch._commande_specifique("jeu", ["arrivee_test"])
	assert_eq(ch.phase, "vers_jeu")
	ch.jouer_geste(["akhenet", "tete_levee"])
	ch.jouer_geste(["personne", "tete_levee"])
	assert_eq(ch._gestes_apres_jeu.size(), 1, "seul le joueur de la zone est gardé")
	await ch._commencer_jeu("arrivee_test")
	assert_eq(String(ch.joueur.sprite.name), "akhenet")
	assert_eq(ch.joueur.sprite._geste, "tete_levee", "geste joué une fois Akhenet posé")
	assert_true(ch._gestes_apres_jeu.is_empty())
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]
