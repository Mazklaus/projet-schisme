extends GutTest
## Geste tenu par « @geste » : posture de fond du rig (GD 02/12, ép. 1 assaut_ilse_scene).


func test_geste_tenu_devient_posture() -> void:
	# Ép. 1 assaut_ilse_scene (GD 02/12) : « @geste ilse accroupi » puis « @geste ilse tete_levee »
	# : Ilse lève la tête sans se relever, et revient accroupie ensuite.
	var ch: ChapitreJouable = load("res://scenes/chapitres/chapitre_jouable.tscn").instantiate()
	add_child_autofree(ch)
	await wait_frames(2)
	var r := RigPersonnage.charger("res://assets/personnages/ilse/pied")
	add_child_autofree(r)
	ch.props["ilse"] = r
	ch.jouer_geste(["ilse", "accroupi"])
	assert_eq(r.posture, "accroupi")
	ch.jouer_geste(["ilse", "tete_levee"])
	assert_eq(r.posture, "accroupi", "le geste passager garde la posture")
	assert_eq(r._geste, "tete_levee")
	ch.jouer_geste(["ilse", "repos"])
	assert_eq(r.posture, "", "repos relève la figure")
	ch.props.erase("ilse")
