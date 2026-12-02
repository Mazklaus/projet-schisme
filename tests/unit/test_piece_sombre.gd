extends GutTest
## Régime « pièce sombre » des rigs (GD/DA 30/11) : accord vers la teinte du lieu.


func _sat(v: Vector3) -> float:
	return (maxf(v.x, maxf(v.y, v.z)) - minf(v.x, minf(v.y, v.z))) / maxf(v.x, maxf(v.y, v.z))


func test_accord_plus_fort_en_piece_sombre() -> void:
	var feu := Vector3(1.0, 0.66, 0.27)
	var clair := IntegrationFigure.teinte_accordee(feu, true, 1.0, 0.0)
	var sombre := IntegrationFigure.teinte_accordee(feu, true, 1.0, 1.0)
	assert_gt(_sat(sombre), _sat(clair) + 0.05, "l'armure prend davantage la teinte du feu")
	assert_lte(sombre.y, sombre.x, "jamais plus vert que rouge")


func test_salle_claire_inchangee() -> void:
	var t := Vector3(1.0, 0.8, 0.55)
	assert_eq(IntegrationFigure.teinte_accordee(t, true, 1.0), IntegrationFigure.teinte_accordee(t, true, 1.0, 0.0),
		"sans régime sombre, l'accord validé (bq27) ne bouge pas")


func test_plafond_saturation_armure() -> void:
	assert_almost_eq(IntegrationFigure.sat_max_armure(0.0), 0.28, 0.001, "salle claire : os et lune, jamais kaki")
	assert_eq(IntegrationFigure.sat_max_armure(1.0), 1.0, "pièce sombre : l'ambre de la lampe reste libre")


func test_peau_seulement_sur_la_tete_des_astartes() -> void:
	# L'ivoire saturé de la vue gauche de Dremm passait pour de la peau (DA 01/12).
	assert_true(IntegrationFigure.peut_porter_peau("astartes", "tete"))
	assert_true(IntegrationFigure.peut_porter_peau("astartes", "tete_face"))
	assert_false(IntegrationFigure.peut_porter_peau("astartes", "torse"))
	assert_false(IntegrationFigure.peut_porter_peau("astartes", "main_avant"))
	assert_true(IntegrationFigure.peut_porter_peau("humain", "main_avant"))
