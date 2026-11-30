extends GutTest
## Postures de fond et gestes en boucle des figurants (GD 30/11 : frères assis, dés, conversation).

const DOSSIER := "res://tests/fixtures/rigs/ilse/pied"


func _rig() -> RigPersonnage:
	var r := RigPersonnage.charger(DOSSIER)
	add_child_autofree(r)
	return r


func _avancer(r: RigPersonnage, s: float) -> void:
	for i in int(s * 60.0):
		r.avancer(1.0 / 60.0)


func test_posture_assise_tenue() -> void:
	var r := _rig()
	assert_true(r.prendre_posture("assis"))
	_avancer(r, 3.0)
	assert_almost_eq(rad_to_deg(r.os.cuisse_avant.rotation), -88.0, 3.0, "cuisse à l'horizontale")
	assert_gt(r.squelette.get_child(0).position.y, r.repos[String(r.squelette.get_child(0).name)].y + 30.0,
		"le bassin descend sur le siège")


func test_geste_passager_par_dessus_la_posture() -> void:
	var r := _rig()
	r.prendre_posture("assis")
	_avancer(r, 3.0)
	r.jouer_geste("hocher")
	_avancer(r, 0.5)
	assert_almost_eq(rad_to_deg(r.os.cuisse_avant.rotation), -88.0, 4.0, "assis pendant le hochement")
	assert_gt(rad_to_deg(r.os.tete.rotation), 6.0, "la tête hoche")
	_avancer(r, 3.0)
	assert_eq(r._geste, "assis", "retour dans la posture, pas debout")
	assert_almost_eq(rad_to_deg(r.os.cuisse_avant.rotation), -88.0, 3.0, "toujours assis")


func test_se_relever() -> void:
	var r := _rig()
	r.prendre_posture("assis")
	_avancer(r, 3.0)
	r.prendre_posture("")
	_avancer(r, 3.0)
	assert_almost_eq(rad_to_deg(r.os.cuisse_avant.rotation), 0.0, 3.0, "debout")


func test_boucle_rare_et_dephasee() -> void:
	var a := _rig()
	watch_signals(a)
	a.boucler(["hocher"], Vector2(2.0, 3.0))
	_avancer(a, 12.0)
	var n: int = get_signal_emit_count(a, "evenement_anim")
	assert_between(n, 3, 7, "un hochement toutes les 2 à 3 s")
	var b := RigPersonnage.new()
	assert_eq(b.boucle.size(), 0, "aucune boucle par défaut")
	b.free()
