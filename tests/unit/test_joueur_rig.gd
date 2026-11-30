extends GutTest
## Le joueur incarné par un rig découpé (Vaskar, astartes) : la marche anime le rig et rythme les pas.


func test_vaskar_joueur_marche_et_pas_armure() -> void:
	var rig := RigPersonnage.charger("res://assets/personnages/vaskar/pied")
	assert_not_null(rig, "rig pied de Vaskar livré")
	if rig == null:
		return
	assert_eq(rig.type_rig, "astartes", "pas d'armure attendus")
	var j := PersonnageJoue.new()
	j.sprite = rig
	j.add_child(rig)
	add_child_autofree(j)
	j.actif = true
	watch_signals(rig)
	Input.action_press("droite")
	for i in 60:
		j._process(1.0 / 60.0)
		rig.avancer(1.0 / 60.0)
	Input.action_release("droite")
	assert_eq(rig.marche, 1.0, "le joueur en mouvement fait marcher le rig")
	assert_gt(get_signal_emit_count(rig, "evenement_anim"), 0, "au moins un appui (pas_armure) en 1 s")
	j.actif = false
	j._process(1.0 / 60.0)
	assert_eq(rig.marche, 0.0, "à l'arrêt, le rig cesse de marcher")
