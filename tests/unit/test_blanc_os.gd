extends GutTest
## Blanc os des Astartes en essai (décision GD 30/11) : data/blanc_os.json.


func test_reglages_actifs() -> void:
	var b := Decor25D.blanc_os()
	assert_false(b.is_empty(), "data/blanc_os.json actif")
	assert_eq(String(b.teinte), "#DCD5C6")


func test_figurant_astartes_seulement() -> void:
	assert_not_null(Decor25D.materiau_os_sprite("frere_1"))
	assert_null(Decor25D.materiau_os_sprite("ilse"), "une civile garde ses couleurs")


func test_calque_vaskar_peint_mais_pas_son_lisere() -> void:
	assert_true(Decor25D.est_astartes_peint({"fichier": "calques/47_vaskar.png"}))
	assert_false(Decor25D.est_astartes_peint({"fichier": "calques/48_vaskar_lisere.png"}))
	assert_false(Decor25D.est_astartes_peint({"fichier": "calques/20_salle.png"}))


func test_foule_recoit_le_blanc_os() -> void:
	var m := Decor25D.materiau_foule(null)
	assert_eq(float(m.get_shader_parameter("os_force")), 1.0)
