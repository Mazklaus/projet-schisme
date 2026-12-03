extends GutTest
## IntegrationFigure : un rig tient dans l'image d'un décor peint (échelle, lumière, ombres).

const DOSSIER := "res://tests/fixtures/rigs/ilse/pied"


func _rig() -> RigPersonnage:
	var r := RigPersonnage.charger(DOSSIER)
	add_child_autofree(r)
	return r


func test_hauteur_en_perspective() -> void:
	var cam := {"hauteur_m": 1.7, "horizon": 600.0}
	assert_almost_eq(IntegrationFigure.hauteur_px(cam, 980.0, 1.7), 380.0, 0.01, "à hauteur d'œil : tête sur l'horizon")
	assert_almost_eq(IntegrationFigure.hauteur_px(cam, 980.0, 2.3), 380.0 * 2.3 / 1.7, 0.01)
	assert_almost_eq(IntegrationFigure.hauteur_px(cam, 790.0, 1.7), 190.0, 0.01, "deux fois plus loin, deux fois plus petit")
	assert_eq(IntegrationFigure.hauteur_px({}, 980.0, 1.7), 0.0, "sans caméra : pas de perspective")


func test_camera_du_decor_peint() -> void:
	var d := Decor25D.new()
	d.id_decor = "orvane_rues"
	add_child_autofree(d)
	var cam := IntegrationFigure.camera_du_decor(d)
	assert_almost_eq(float(cam.hauteur_m), 1.7, 0.001)
	assert_almost_eq(float(cam.horizon), 600.0 * d.taille.y / 1080.0, 0.5)


func test_camera_par_defaut_depuis_horizon_y() -> void:
	# ullanor_nuit n'a que horizon_y (620) : caméra à hauteur d'homme supposée.
	var d := Decor25D.new()
	d.id_decor = "ullanor_nuit"
	add_child_autofree(d)
	var cam := IntegrationFigure.camera_du_decor(d)
	assert_almost_eq(float(cam.hauteur_m), IntegrationFigure.HAUTEUR_CAMERA_DEFAUT_M, 0.001)
	assert_almost_eq(float(cam.horizon), 620.0 * d.taille.y / 1080.0, 0.5)


func test_echelle_ombres_et_materiau() -> void:
	var r := _rig()
	r.position = Vector2(950, 980)
	var i := IntegrationFigure.integrer(r, null)
	i._camera = {"hauteur_m": 1.7, "horizon": 600.0}
	r.scale = Vector2(-0.5, 0.5)
	i.actualiser()
	assert_almost_eq(absf(r.scale.y), 380.0 / r.hauteur(), 0.001, "1,70 m à 980 px")
	assert_lt(r.scale.x, 0.0, "le miroir est gardé")
	assert_not_null(r.ombre, "tache de contact de secours sans ombre dans rig.json")
	assert_eq(r.ombre.light_mask, 0)
	assert_not_null(r.get_node_or_null(^"OmbreNoyau"), "noyau de contact sous les pieds")
	assert_eq(r.pieces.torse.material, i.materiau, "pièces éclairées par le matériau d'intégration")
	assert_ne(r.pieces.torse.light_mask & Decor25D.MASQUE_PERSONNAGES, 0, "reçoit la clé des personnages")
	i.facteur = 0.8
	i.actualiser()
	assert_almost_eq(absf(r.scale.y), 0.8 * 380.0 / r.hauteur(), 0.001, "« echelle » du LD en facteur")
	assert_eq(IntegrationFigure.de(r), i)


func test_ombre_portee_source_derriere() -> void:
	var r := _rig()
	r.position = Vector2(950, 980)
	var i := IntegrationFigure.integrer(r, null)
	var l := PointLight2D.new()
	l.texture = IntegrationFigure.tache()
	l.texture_scale = 8.0
	l.energy = 1.0
	l.position = Vector2(700, 640)
	add_child_autofree(l)
	i._lumieres = [l]
	i.actualiser()
	assert_true(i.ombre_portee.visible, "source derrière et à portée")
	assert_gt(i.ombre_portee.position.y, 0.0, "allongée vers la caméra")
	l.position = Vector2(950, 1060)
	i.actualiser()
	assert_false(i.ombre_portee.visible, "source devant : pas d'ombre portée vers la caméra")


func test_teinte_astartes_jamais_kaki() -> void:
	# Ombre verdâtre : l'humain la prend telle quelle, l'Astartes à 50 % et sans dominante verte.
	var olive := Vector3(0.8, 1.0, 0.55)
	var h := IntegrationFigure.teinte_accordee(olive, false, 0.0)
	assert_true(h.z > olive.z and h.z < 1.0, "humain : teinte de scène à 75 %% : %s" % h)
	var t := IntegrationFigure.teinte_accordee(olive, true)
	assert_true(t.y <= maxf(t.x, t.z) + 0.0001, "pas de vert dominant : %s" % t)
	var bleu := IntegrationFigure.teinte_accordee(Vector3(0.6, 0.75, 1.0), true)
	assert_true(absf(bleu.x - bleu.z) < 0.1 and bleu.y <= maxf(bleu.x, bleu.z) + 0.0001, "ombre bleue = gris neutre, ni bleu franc ni kaki : %s" % bleu)



func test_humain_accord_75_ombre_50_source_chaude() -> void:
	# DA 30/11 (figurants) : humain 75 % de la teinte de scène, 50 % sous une source chaude.
	var t := Vector3(0.6, 0.8, 1.0)
	var attendu := func(k: float) -> Vector3:
		var v := Vector3.ONE.lerp(t, k)
		return v / maxf(v.x, maxf(v.y, v.z))
	assert_true(IntegrationFigure.teinte_accordee(t, false, 0.0).is_equal_approx(attendu.call(0.75)), "ombre : 75 %%")
	assert_true(IntegrationFigure.teinte_accordee(t, false, 1.0).is_equal_approx(attendu.call(0.5)), "source chaude : 50 %%")


func test_ivoire_froid_sans_source_chaude() -> void:
	# Aube bleue sans source chaude (DA 30/11) : sur l'ivoire, bleu final >= rouge, jamais kaki ;
	# sous une source chaude, l'accord chaud est inchangé.
	var aube := Vector3(0.6, 0.65, 1.0)
	var os := IntegrationFigure.OS_TEINTE_RIG
	var f := IntegrationFigure.teinte_accordee(aube, true, 0.0)
	var fin := Vector3(f.x * os.r, f.y * os.g, f.z * os.b)
	assert_true(fin.z >= fin.x - 0.001, "ombre froide : B >= R sur l'ivoire : %s" % fin)
	assert_true(fin.y <= fin.x + 0.001, "ombre froide : jamais G > R : %s" % fin)
	var c := IntegrationFigure.teinte_accordee(aube, true, 1.0)
	assert_eq(c, IntegrationFigure.teinte_accordee(aube, true), "source chaude : accord chaud")
	var luma := func(v: Vector3) -> float: return 0.2126 * v.x + 0.7152 * v.y + 0.0722 * v.z
	assert_almost_eq(luma.call(f), luma.call(c), 0.01, "le froid n'assombrit pas la figure")

func test_camera_inclinee() -> void:
	var d := Decor25D.new()
	d.id_decor = "orvane_bloc"
	add_child_autofree(d)
	var c := IntegrationFigure.camera_du_decor(d)
	assert_almost_eq(float(c.get("horizon", 0.0)) / d.taille.y * 1080.0, 540.0 + 1000.0 * tan(deg_to_rad(16.0)), 0.5)


func test_teinte_des_bustes_suit_l_accord_des_figures() -> void:
	# Retour DA 30/11 : le buste prend la teinte du fond comme une figure en pied.
	var sarcelle := {"chroma": Color(0.55, 1.0, 1.1), "teinte": Color.WHITE}
	var t := ChapitreJouable.teinte_buste(sarcelle, "vaskar")
	assert_gt(t.b, t.r, "fond sarcelle sans source chaude : l'ivoire bleuit (%s)" % t)
	assert_true(t.g <= maxf(t.r, t.b) + 0.0001, "pas de dominante verte")
	var ambre := {"chroma": Color(1.3, 0.95, 0.6), "teinte": Color.WHITE}
	var a := ChapitreJouable.teinte_buste(ambre, "vaskar")
	assert_gt(a.r, a.b, "fond chaud : ivoire réchauffé")
	assert_true(a.g <= a.r, "jamais kaki")
	assert_eq(ChapitreJouable.teinte_buste({"chroma": Color.RED, "teinte": Color.GREEN, "force_teinte_reglee": true}, "ilse"),
		Color.GREEN, "dosage réglé par la DA gardé")
	assert_true(ChapitreJouable.buste_astartes("krenn"))
	assert_false(ChapitreJouable.buste_astartes("ilse"))


func test_contre_jour_du_decor() -> void:
	# vs_galerie : baie peinte dans un calque opaque, contre-jour imposé par son JSON (DA 30/11).
	var d := Decor25D.new()
	d.id_decor = "vs_galerie"
	add_child_autofree(d)
	assert_almost_eq(IntegrationFigure.contre_jour_du_decor(d), 0.3, 0.001)
	var o := Decor25D.new()
	o.id_decor = "orvane_bloc"
	add_child_autofree(o)
	assert_eq(IntegrationFigure.contre_jour_du_decor(o), 1.0, "sans clé : pas de contre-jour imposé")


func test_cle_figures_lue_du_decor() -> void:
	var d := Decor25D.new()
	d.id_decor = "cthonia_tunnel"
	add_child_autofree(d)
	var c := IntegrationFigure.cle_figures(d)
	assert_false(c.is_empty(), "cthonia_tunnel demande la lumière clé latérale (DA 01/12)")
	assert_almost_eq(float(c.ombre), 0.35, 0.001)
	assert_lt(float(c.ombre_contact), 1.0)
	assert_gt((c.position as Vector2).x, 900.0, "lanterne à droite de Vaskar enfant")
	var d2 := Decor25D.new()
	d2.id_decor = "decor_absent_du_fichier"
	add_child_autofree(d2)
	assert_true(IntegrationFigure.cle_figures(d2).is_empty(), "absent de data/cle_figures.json, rien ne change")


func test_cle_reservee_a_une_figure() -> void:
	# orvane_rues de nuit (DA 03/12) : liseré et valeur pour Ilse seule ; Vaskar ne change pas.
	var cle := {"rim": 1.2, "seulement": ["ilse"]}
	assert_eq(IntegrationFigure.cle_pour(cle, "ilse"), cle)
	assert_true(IntegrationFigure.cle_pour(cle, "vaskar").is_empty())
	assert_eq(IntegrationFigure.cle_pour({"rim": 1.0, "seulement": []}, "vaskar").get("rim"), 1.0, "sans liste : toutes")


func test_cle_figures_accord_os_sans_source() -> void:
	# orvane_barricade n'a pas de « cle.position_px » : accord d'armure oui, liseré non (DA 01/12).
	var d := Decor25D.new()
	d.id_decor = "orvane_barricade"
	add_child_autofree(d)
	var c := IntegrationFigure.cle_figures(d)
	assert_false(c.is_empty())
	assert_gt(float(c.accord), 0.0)
	assert_lte(float(c.sat_max), 0.28)
	assert_eq(float(c.rim), 0.0, "sans source, pas de liseré")


func test_cle_figures_par_etat_et_source_du_soleil() -> void:
	# DA 02/12 : orvane_aube sans cle.position_px ; le soleil peint de chaque état sert de source.
	var d := Decor25D.new()
	d.id_decor = "orvane_aube"
	d.etat = "a_l_heure"
	var c := IntegrationFigure.cle_figures(d)
	assert_gt(float(c.rim), 0.0)
	assert_gt(float(c.plancher), 0.0)
	assert_lte(float(c.sat_max), 0.24)
	var p_heure: Vector2 = c.position
	d.etat = "en_retard"
	var c2 := IntegrationFigure.cle_figures(d)
	assert_ne(c2.position, p_heure, "chaque état a son soleil")
	assert_gt(float(c2.rim_seuil), 0.0, "DA 02/12 : pas de liseré sur les pièces arrière sombres")
	d.free()


func test_cle_pont_accord_et_peau_valeur() -> void:
	# LD/DA 02/12 : au pont, Vaskar en rig sortait plus blanc que les Astartes peints, visage pâle.
	var d := Decor25D.new()
	d.id_decor = "barge_pont_embarquement"
	var c := IntegrationFigure.cle_figures(d)
	assert_gt(float(c.accord), 0.0, "armure accordée à l'os des Astartes peints")
	assert_lt(float(c.peau_valeur), 1.0, "visage moins relevé en salle sombre")
	d.id_decor = "orvane_barricade"
	d.remove_meta("cle_figures")
	assert_eq(float(IntegrationFigure.cle_figures(d).peau_valeur), 1.0, "ailleurs inchangé")
	d.free()


func test_visage_astartes_hors_accord_os() -> void:
	# DA 02/12 (Dremm vue gauche) : le visage sortait gris sous l'accord os ; le casque reste accordé.
	assert_true(IntegrationFigure.est_visage_astartes("astartes", "tete"))
	assert_true(IntegrationFigure.est_visage_astartes("astartes", "tete_face"))
	assert_true(IntegrationFigure.est_visage_astartes("astartes", "yeux_fermes_face"))
	assert_false(IntegrationFigure.est_visage_astartes("astartes", "tete_casque"))
	assert_false(IntegrationFigure.est_visage_astartes("astartes", "torse"))
	assert_false(IntegrationFigure.est_visage_astartes("humain", "tete"))
	assert_false(IntegrationFigure.est_visage_astartes("astartes", "tete", "pied_dos"), "de dos : nuque accordée")
	assert_true(IntegrationFigure.est_visage_astartes("astartes", "tete_face", "pied_dos"))
