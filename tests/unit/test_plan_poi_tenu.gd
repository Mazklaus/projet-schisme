extends GutTest
## « @plan <nom> » dans un nœud de point d'intérêt (zone jouable, LD 02/12 : le milicien
## d'orvane_rues) : le plan tient jusqu'à la fin du nœud, puis la caméra reprend le joueur.


func test_plan_nomme_tient_jusqu_a_la_fin_du_noeud() -> void:
	var sauve: Array = [Jeu.etat.duplicate(true), Catalogue.episodes.duplicate(true)]
	var c05: Dictionary = Catalogue.chapitre("ep01", "c05").duplicate(true)
	c05.erase("dialogue")
	Catalogue.episodes["test_plan_tenu"] = {"id": "test_plan_tenu", "numero": 99, "chapitres": [c05]}
	Jeu.etat.episode = "test_plan_tenu"
	Jeu.etat.chapitre = c05.id
	var ch: ChapitreJouable = load("res://scenes/chapitres/chapitre_jouable.tscn").instantiate()
	add_child_autofree(ch)
	await wait_frames(2)
	if ch.zones.is_empty():
		ch.zones = JSON.parse_string(FileAccess.get_file_as_string(c05.jeu))
	await ch._commencer_jeu("graver")
	assert_eq(ch.phase, "jeu")
	assert_eq(ch.camera.cible, ch.joueur)
	ch.plans["essai_serre"] = [{"position": [400, 500], "zoom": 2.0, "duree": 0.05}]
	await ch.executer_commande("plan", ["essai_serre"])
	assert_false(ch.camera.en_cours, "séquence finie")
	assert_null(ch.camera.cible, "le plan tient après la séquence")
	await wait_frames(5)
	assert_almost_eq(ch.camera.zoom.x, 2.0, 0.01, "pas de retour au suivi pendant le nœud")
	ch._dialogue_fini()
	assert_eq(ch.camera.cible, ch.joueur, "fin du nœud : la caméra reprend le joueur")
	Jeu.etat = sauve[0]
	Catalogue.episodes = sauve[1]
