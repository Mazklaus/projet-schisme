extends GutTest
## Figurants avec pose (forme objet) et alias de décor avec etat_selon (audit texte-image, LD).

const CJ := preload("res://src/core/chapitre_jouable.gd")


func test_spec_figure_texte_et_objet() -> void:
	assert_eq(CJ.spec_figure("krenn").nom, "krenn")
	# Frère générique (sans vue gauche peinte) : le miroir reste ; Krenn a sa vue gauche depuis le 02/12.
	var s := CJ.spec_figure({"nom": "frere_1", "geste": "assis_nettoyer", "miroir": true, "decalage": [4, -2], "echelle": 0.8})
	assert_eq(s.geste, "assis_nettoyer")
	assert_true(s.miroir)
	assert_eq(s.decalage, [4, -2])
	assert_almost_eq(s.echelle, 0.8, 0.001)


func test_poser_figure_sprite() -> void:
	var f := Sprite2D.new()
	f.position = Vector2(100, 100)
	CJ.poser_figure(f, CJ.spec_figure({"nom": "x", "miroir": true, "decalage": [10, 0], "echelle": 2.0, "geste": "inconnu"}))
	assert_eq(f.position, Vector2(110, 100))
	assert_almost_eq(f.scale.x, -2.0, 0.001)
	assert_almost_eq(f.scale.y, 2.0, 0.001)
	f.free()


func test_alias_etat_selon() -> void:
	var r := CJ.resoudre_decor("archive_fin")
	assert_eq(r.decor, "archive")
	assert_eq(CJ.etat_selon(r.etat_selon, {"choix_ep01_orvane": 1}), "fin_longue")
	assert_eq(CJ.etat_selon(r.etat_selon, {"choix_ep01_orvane": 2}), "fin_courte")
	assert_eq(CJ.resoudre_decor("archive_ch2_fin").etat, "ch2_fin")
	assert_true(CJ.resoudre_decor("orvane_matin").etat_selon.is_empty())


func test_condition_de_zone() -> void:
	var cfg := {"conditions": {"a": "vivant_ilse", "b": "vivant_ilse == true and choix_ep01_orvane == 1",
		"c": "vivant_ilse == true and choix_ep01_orvane != 1"}}
	var dr := {"vivant_ilse": true, "choix_ep01_orvane": 1}
	assert_true(CJ.condition_de_zone(cfg, "a", dr))
	assert_true(CJ.condition_de_zone(cfg, "b", dr))
	assert_false(CJ.condition_de_zone(cfg, "c", dr))
	assert_true(CJ.condition_de_zone(cfg, "sans", dr))
	assert_false(CJ.condition_de_zone(cfg, "a", {}))


func test_gabarit_ne_compte_pas_comme_peint() -> void:
	var d := Node2D.new()
	var c := Node2D.new()
	c.name = "Calque_40_personnages"
	c.set_meta("gabarit", true)
	d.add_child(c)
	assert_false(CJ.personnages_peints(d))
	c.set_meta("gabarit", false)
	assert_true(CJ.personnages_peints(d))
	d.free()


func test_spec_figure_vue() -> void:
	assert_eq(CJ.spec_figure("frere_3").vue, "", "trois quarts par défaut")
	assert_eq(CJ.spec_figure({"nom": "frere_3", "vue": "dos"}).vue, "dos")
	assert_null(RigPersonnage.charger_frere("frere_3", "dos"), "vue de dos pas encore livrée")


func test_regard_gauche() -> void:
	# Sans vue pied_gauche livrée : miroir du trois-quarts. Avec : la vue gauche, sans miroir.
	# Dremm a sa vue pied_gauche depuis le 01/12, Vaskar et Krenn depuis le 02/12 ; Ilse pas encore.
	var s := CJ.spec_figure({"nom": "dremm", "regard": "gauche"})
	assert_true(CJ.a_vue("dremm", "gauche"))
	assert_false(s.miroir, "vue gauche livrée : jamais de miroir")
	assert_eq(s.vue, "gauche")
	assert_false(CJ.spec_figure({"nom": "dremm"}).miroir, "regard droite par défaut")
	assert_eq(CJ.spec_figure({"nom": "dremm"}).vue, "")
	var k := CJ.spec_figure({"nom": "krenn", "regard": "gauche"})
	assert_eq(k.vue, "gauche" if CJ.a_vue("krenn", "gauche") else "")
	assert_eq(k.miroir, not CJ.a_vue("krenn", "gauche"), "sans vue gauche : miroir")
	var spec := CJ.resoudre_regard({"nom": "ilse", "miroir": true, "vue": ""})
	assert_eq(spec.vue, "gauche" if CJ.a_vue("ilse", "gauche") else "")


func test_vaskar_vue_gauche() -> void:
	# CA1 02/12 (validée DA) : Vaskar a sa vue pied_gauche, mêmes pièces que Dremm gauche.
	assert_true(CJ.a_vue("vaskar", "gauche"))
	var s := CJ.spec_figure({"nom": "vaskar", "regard": "gauche"})
	assert_eq(s.vue, "gauche")
	assert_false(s.miroir, "un nommé n'est jamais retourné")
	var r := RigPersonnage.charger("res://assets/personnages/vaskar/pied_gauche")
	assert_not_null(r)
	if r == null:
		return
	assert_eq(r.sens, -1.0)
	var d := RigPersonnage.charger("res://assets/personnages/dremm/pied_gauche")
	assert_eq(r.pieces.keys().size(), d.pieces.keys().size(), "même jeu de pièces que Dremm gauche")
	for p in d.pieces:
		assert_true(r.pieces.has(p), "pièce %s" % p)
	r.free()
	d.free()


func test_krenn_vue_gauche() -> void:
	# CA1 02/12 (validée DA) : Krenn a sa vue pied_gauche, même jeu de pièces que Dremm gauche.
	assert_true(CJ.a_vue("krenn", "gauche"))
	var r := RigPersonnage.charger("res://assets/personnages/krenn/pied_gauche")
	assert_not_null(r)
	if r == null:
		return
	assert_eq(r.sens, -1.0)
	var d := RigPersonnage.charger("res://assets/personnages/dremm/pied_gauche")
	for p in d.pieces:
		assert_true(r.pieces.has(p), "pièce %s" % p)
	r.free()
	d.free()


func test_doublure_provisoire() -> void:
	# Sans entrée : pas de doublure (Vaskar a son pied depuis le 30/11).
	assert_eq(CJ.doublure("sefa"), "")
	assert_eq(CJ.doublure("vaskar"), "")


func test_vue_gauche_inverse_les_angles() -> void:
	# Vue pied_gauche peinte (Dremm, 01/12) : l'avant est à gauche, les angles tournent à l'envers.
	var r := RigPersonnage.charger("res://assets/personnages/dremm/pied_gauche")
	if r == null:
		pass_test("vue gauche de Dremm absente")
		return
	assert_eq(r.sens, -1.0)
	var d := RigPersonnage.charger("res://assets/personnages/dremm/pied")
	assert_eq(d.sens, 1.0)
	r.free()
	d.free()


func test_de_dos_donne_la_vue_dos() -> void:
	# « de_dos »: true (LD, c04 émissaire et briefing) : vue de dos si elle est livrée.
	assert_eq(CJ.spec_figure({"nom": "vaskar", "de_dos": true}).vue, "dos")
	assert_eq(CJ.spec_figure({"nom": "vaskar", "de_dos": true, "vue": "face"}).vue, "face", "« vue » explicite d'abord")
	assert_eq(CJ.spec_figure({"nom": "vaskar"}).vue, "")


func test_de_dos_regard_droite_tourne_la_tete() -> void:
	# Briefing (CA1 01/12) : de dos, « regard »: "d" = tete_face de la vue dos, en posture.
	assert_eq(CJ.spec_figure({"nom": "vaskar", "de_dos": true, "regard": "d"}).posture, "tete_face")
	assert_eq(CJ.spec_figure({"nom": "vaskar", "de_dos": true}).posture, "")
	assert_eq(CJ.spec_figure({"nom": "vaskar", "regard": "d"}).posture, "", "trois-quarts : inchangé")
	assert_eq(CJ.spec_figure({"nom": "vaskar", "de_dos": true, "regard": "d", "posture": "assis"}).posture, "assis")


func test_main_epaule_vue_gauche_prend_le_bras_arriere() -> void:
	# Galerie de fin (DA 01/12) : en vue gauche, le bras vers Vaskar est bras_arriere.
	var r := RigPersonnage.charger("res://assets/personnages/dremm/pied_gauche")
	var d := RigPersonnage.charger("res://assets/personnages/dremm/pied")
	if r == null or d == null:
		pass_test("vues de Dremm absentes")
		return
	var g: Dictionary = r._gestes.gestes.main_epaule
	assert_true(r.os_du_geste(g).has("bras_arriere"), "vue gauche : bloc astartes_gauche")
	assert_false(d.os_du_geste(g).has("bras_arriere"), "vue droite : geste habituel")
	r.free()
	d.free()


func test_emissaire_installe_sans_miroir_eclairage_peint() -> void:
	# CA1 01/12 : vue face (pied_gauche) par défaut, vue de dos, éclairage nuit déjà peint.
	var r := RigPersonnage.charger("res://assets/personnages/emissaire/pied")
	assert_not_null(r)
	assert_eq(r.sens, -1.0, "vue pied_gauche : l'avant est à gauche")
	assert_eq(String(r.get_meta("regard_tete_face", "")), "g")
	assert_true(r.has_meta("eclairage_peint"))
	assert_lt(float(r.profil.marche), 1.0, "pas courts sous la robe")
	assert_true(r.pieces.has("tete_face"))
	r.free()
	var dos := RigPersonnage.charger("res://assets/personnages/emissaire/pied_dos")
	assert_not_null(dos)
	dos.free()
	assert_true(ChapitreJouable.a_vue("emissaire", "dos"))


func test_sefa_agenouiller_fondu_vers_l_image_peinte() -> void:
	# DA 02/12 : pas de mi-descente, fondu court du rig debout vers l'image à genoux, et retour.
	var r := RigPersonnage.charger("res://assets/personnages/sefa/pied")
	assert_not_null(r)
	add_child_autofree(r)
	assert_true(r.images_pose.has("agenouiller"))
	var im: Sprite2D = r.images_pose.agenouiller
	assert_true(r.jouer_geste("agenouiller"))
	r.avancer(1.0)
	assert_almost_eq(im.modulate.a, 1.0, 0.01)
	assert_almost_eq(r.pieces.torse.modulate.a, 0.0, 0.01)
	assert_true(r.jouer_geste("repos"))
	r.avancer(1.0)
	assert_false(im.visible)
	assert_almost_eq(r.pieces.torse.modulate.a, 1.0, 0.01)
	# Sur un rig en miroir, l'image garde son sens peint.
	r.scale.x = -1.0
	r.jouer_geste("agenouiller")
	assert_lt(im.scale.x, 0.0)


func test_vaskar_accroupir_image_a_l_echelle_du_rig() -> void:
	# GD 02/12 (pont, « Vaskar sort du rang et s'accroupit ») : image de CA1 à la hauteur du rig.
	# x0,455 sur le rig 5b v1 ; x0,476 sur le rig v4c (08/12), plus haut de 21 px dans sa planche.
	var r := RigPersonnage.charger("res://assets/personnages/vaskar/pied")
	assert_not_null(r)
	add_child_autofree(r)
	assert_true(r.images_pose.has("accroupir"))
	var im: Sprite2D = r.images_pose.accroupir
	assert_almost_eq(absf(im.scale.x), 0.476, 0.01)
	var v := im.get_node_or_null("Visage") as Sprite2D
	assert_not_null(v, "DA 02/12 : calque visage tiré du masque, hors accord os")
	assert_true(v.has_meta("visage"))
	assert_true(r.jouer_geste("accroupir"))
	r.avancer(1.0)
	assert_almost_eq(im.modulate.a, 1.0, 0.01)


func test_rigs_provisoires_ep02() -> void:
	# GD 02/12 : Akhenet et Venn en rigs provisoires (kit 5b), casque porté, jamais le visage du
	# rig source ; Akhenet (Thousand Sons) hors de l'accord os.
	for nom in ["venn", "akhenet"]:
		var r := RigPersonnage.charger("res://assets/personnages/%s/pied" % nom)
		assert_not_null(r, nom)
		if r == null:
			continue
		assert_true(r.casque_porte, "%s : casque porté" % nom)
		assert_false(r.pieces.has("casque_main"), "%s : pas de casque sous le bras" % nom)
		r.jouer_geste("casque_sous_bras")
		r._variantes("", "", true)
		assert_true(r.pieces.tete_casque.visible, "%s : sans casque_main, le casque reste" % nom)
		assert_false(r.pieces.tete.visible)
		assert_true(CJ.a_vue(nom, "gauche"), "%s : vue gauche" % nom)
		r.free()
	var a := RigPersonnage.charger("res://assets/personnages/akhenet/pied")
	assert_false(IntegrationFigure.armure_os(a), "Akhenet : armure rouge, pas d'accord os")
	a.free()
	var v := RigPersonnage.charger("res://assets/personnages/venn/pied")
	assert_true(IntegrationFigure.armure_os(v))
	v.free()


func test_gestes_ep02() -> void:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anim/gestes.json")).gestes
	assert_true(g.has("viser"), "venn_crise : Venn lève son bolter")
	assert_true(g.viser.astartes.has("oscillation"), "ses mains tremblent")
	assert_true(g.has("ouvrir_main"), "choix_akhenet : la paume ouverte")


func test_tendre_main_astartes() -> void:
	# LD 02/12 (loge_entrer) : sur le 5b, tendre_main montre le bras tendu (main ouverte), pas le
	# bras humain qui partait vers le haut.
	var r := RigPersonnage.charger("res://assets/personnages/vaskar/pied")
	add_child_autofree(r)
	assert_true(r.jouer_geste("tendre_main"))
	r.avancer(2.0)
	assert_true(r.pieces.bras_tendu_arriere.visible)
	assert_false(r.pieces.bras_arriere.visible)
