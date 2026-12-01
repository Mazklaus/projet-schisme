extends GutTest
## Gestes des cinés de l'ép. 1 (LD) : rire, tendre_main, donner, courir.

const DOSSIER := "res://tests/fixtures/rigs/ilse/pied"


func _rig() -> RigPersonnage:
	var r := RigPersonnage.charger(DOSSIER)
	add_child_autofree(r)
	return r


func _avancer(r: RigPersonnage, s: float) -> void:
	for i in int(s * 60.0):
		r.avancer(1.0 / 60.0)


func test_quatre_gestes_connus() -> void:
	var r := _rig()
	for n in ["rire", "tendre_main", "donner", "courir"]:
		assert_has(r.gestes_connus(), n)


func test_courir_impose_la_foulee_puis_la_rend() -> void:
	var r := _rig()
	watch_signals(r)
	r.jouer_geste("courir")
	assert_gt(r.marche, 1.0, "foulée rapide")
	_avancer(r, 1.5)
	assert_gt(get_signal_emit_count(r, "evenement_anim"), 3, "des appuis pendant la course")
	r.jouer_geste("repos")
	assert_eq(r.marche, 0.0, "au repos, la figure ne court plus")


func test_rire_secoue() -> void:
	var r := _rig()
	r.jouer_geste("rire")
	_avancer(r, 0.6)
	var a: float = r.os.torse.rotation
	_avancer(r, 0.05)
	assert_ne(snappedf(r.os.torse.rotation, 0.001), snappedf(a, 0.001), "le torse bouge pendant le rire")
