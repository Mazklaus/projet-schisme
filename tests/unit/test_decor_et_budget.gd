extends GutTest


func _decor(id: String) -> Decor25D:
	var d := Decor25D.new()
	d.id_decor = id
	add_child_autofree(d)
	return d


func test_decor_demo_construit() -> void:
	var d := _decor("demo")
	assert_eq(d.calques.size(), 5)
	assert_eq(d.taille, Vector2(2560, 1080))
	var ciel := d.calques[0]
	assert_almost_eq(ciel.scroll_scale.x, 0.05, 0.001)
	assert_eq((ciel.get_node("Image") as Sprite2D).light_mask & Decor25D.MASQUE_LUMIERE, 0, "le ciel n'est pas éclairé par les lumières du plan")
	var colonne := d.calques[4]
	assert_eq((colonne.get_node("Image") as Sprite2D).position, Vector2(1700, 380))
	var tex := (colonne.get_node("Image") as Sprite2D).texture as CanvasTexture
	assert_not_null(tex.normal_texture)


func test_validation_decor() -> void:
	assert_eq(Decor25D.valider({"version": 1, "taille": [10, 10], "calques": [{"fichier": "a.png"}]}), PackedStringArray())
	assert_gt(Decor25D.valider({"version": 2, "taille": [10, 10], "calques": [{"fichier": "a.png"}]}).size(), 0)
	assert_gt(Decor25D.valider({"version": 1, "taille": [10, 10], "calques": [{"fichier": "a.png", "profondeur": 5}]}).size(), 0)
	assert_gt(Decor25D.valider({"version": 1, "taille": [10, 10], "calques": []}).size(), 0)


func test_tous_les_decors_respectent_le_budget() -> void:
	var dir := DirAccess.open(Decor25D.DOSSIER)
	assert_not_null(dir)
	var n := 0
	for id in dir.get_directories():
		var d := _decor(id)
		assert_gt(d.calques.size(), 0, id)
		assert_eq(BudgetPerf.verifier_decor(d), PackedStringArray(), id)
		n += 1
	assert_gt(n, 0)


func test_scene_demo_se_charge() -> void:
	var s := load("res://scenes/demo/chapitre_demo.tscn") as PackedScene
	assert_not_null(s)
	var st := s.get_state()
	var noms := []
	for i in st.get_node_count():
		noms.append(st.get_node_name(i))
	for n in ["Decor", "Soleil", "Camera", "Boite"]:
		assert_has(noms, n)


func test_calques_alignes_dans_le_cadre_de_reference() -> void:
	# Parallax2D place le calque à (1 - p) × coin_caméra + scroll_offset : avec la caméra
	# centrée sur le décor, ce décalage doit être nul pour toutes les profondeurs.
	var d := _decor("demo")
	var coin := d.taille / 2.0 - Decor25D.taille_ecran() / 2.0
	for c in d.calques:
		var decalage := (Vector2.ONE - c.scroll_scale) * coin + c.scroll_offset
		assert_almost_eq(decalage.length(), 0.0, 0.01, c.name)


func test_blanc_os_par_decor_recouvre_les_reglages_communs() -> void:
	# DA 01/12 : Astartes du pont peints sombres (blancs vers 0,3) : seuil abaissé, accord coupé.
	var b := Decor25D.blanc_os_du_decor("barge_pont_embarquement")
	assert_eq(b.get("decor"), "barge_pont_embarquement")
	assert_lt(float(b.seuil_blanc[1]), 0.65)
	assert_eq(float(b.accord_force), 0.0)
	assert_eq((b.exclure_px as Array).size(), 4)
	assert_lte(float(b.sat_max), 0.30, "DA : sat p99 ≤ 0,30 sur l'armure")
	var commun := Decor25D.blanc_os_du_decor("decor_sans_bloc")
	assert_false(commun.has("decor"))
	assert_eq(float(commun.accord_force), float(Decor25D.blanc_os().accord_force))


func test_blanc_os_par_etat_et_porteur_peint_d_orvane() -> void:
	# DA 02/12 : le frère porteur du vox (calque 52) passe en os ; réglages par état du soleil.
	assert_true(Decor25D.est_astartes_peint({"fichier": "calques/52_frere_porteur_vox.png"}))
	var heure := Decor25D.blanc_os_du_decor("orvane_aube", "a_l_heure")
	var retard := Decor25D.blanc_os_du_decor("orvane_aube", "en_retard")
	assert_false(heure.has("etats"))
	assert_ne(heure.teinte, retard.teinte, "chaque état a sa teinte")
	assert_gt(float(heure.gain), 1.0)
	assert_eq((heure.sat_blanc as Array).size(), 2)

func test_vie_calques_du_jeu_appliquee() -> void:
	# data/vie_calques.json (GD 01/12, cthonia) : le JSON du décor est synchronisé, la vie vient du jeu.
	var calques := [{"fichier": "calques/40_personnages.png"}, {"fichier": "calques/46_halo_lampe.png"},
		{"fichier": "calques/20_galerie.png"}]
	Decor25D.appliquer_vie_calques(calques, "cthonia_tunnel")
	assert_true(calques[0].has("vie"), "respiration de Dremm enfant")
	assert_true(bool(calques[1].get("suivre_lumiere", false)), "halo qui suit la lampe")
	assert_false(calques[2].has("vie"))


func test_vaisseau_qui_derive_freine_avant_l_obstacle_et_rentre_par_la_gauche() -> void:
	# Flotte d'orvane_aube (DA 02/12) : pas de saut, arrêt avant l'obstacle, sortie complète.
	var v := {"coin_px": [436, 258], "vitesse_px_s": 7.0, "arret_x": 615, "tangage_px": 2.0, "periode_s": 9.0}
	var a := Decor25D.position_vol(v, 10.0, Vector2(199, 60), 1920.0)
	var b := Decor25D.position_vol(v, 10.1, Vector2(199, 60), 1920.0)
	assert_almost_eq(b.x - a.x, 0.7, 0.05, "avance à vitesse constante")
	assert_true(Decor25D.position_vol(v, 600.0, Vector2(199, 60), 1920.0).x <= 615.0, "ne dépasse jamais l'arrêt")
	assert_almost_eq(Decor25D.position_vol(v, 600.0, Vector2(199, 60), 1920.0).x, 615.0, 0.5)
	var w := {"coin_px": [1429, 329], "vitesse_px_s": 3.5, "retour_x": 524, "pause_s": 6.0}
	var sortie := (1920.0 - 1429.0) / 3.5
	assert_eq(Decor25D.position_vol(w, sortie + 3.0, Vector2(143, 43), 1920.0).x, 1920.0, "hors cadre pendant la pause")
	assert_almost_eq(Decor25D.position_vol(w, sortie + 6.0, Vector2(143, 43), 1920.0).x, -143.0, 0.01, "rentre entièrement hors cadre à gauche")
	assert_almost_eq(Decor25D.position_vol(w, 2000.0, Vector2(143, 43), 1920.0).x, 524.0, 0.5)


func test_figurants_en_plus_du_decor() -> void:
	# DA 02/12 : krenn_assis prend le blanc os du bloc vs_quartiers_27 (braseros), pas ailleurs.
	var b := Decor25D.blanc_os_du_decor("vs_quartiers_27")
	assert_true("krenn_assis" in b.get("figurants_en_plus", []))
	assert_false("krenn_assis" in Decor25D.blanc_os_du_decor("barge_bivouac").get("figurants_en_plus", []))
	assert_null(Decor25D.materiau_os_sprite("krenn_assis"), "hors liste commune : pas de matériau d'office")
	assert_not_null(Decor25D.materiau_os_sprite("krenn_assis", true))


func test_sprite_en_plus_liseré_et_ombres() -> void:
	# DA 02/12 (v2) : Krenn assis prend le liseré à l'échelle de l'écran, l'ombre d'assise sur le
	# coffre et une ombre de contact au sol, et son masque blanc est ouvert (sprite déjà teinté).
	var b := Decor25D.blanc_os_du_decor("vs_quartiers_27")
	var s := Sprite2D.new()
	s.name = "krenn_assis"
	s.texture = load(ChapitreJouable.PROPS + "krenn_assis.png")
	s.scale = Vector2.ONE * 0.5
	add_child_autofree(s)
	s.material = Decor25D.materiau_os_sprite("krenn_assis", true)
	Decor25D._poser_sprite_en_plus(s, b)
	assert_almost_eq(float(s.material.get_shader_parameter("echelle_ecran")), 0.5, 0.001)
	assert_gt(float(s.material.get_shader_parameter("ombre_force")), 0.0)
	assert_eq(s.material.get_shader_parameter("blanc_sat"), Vector2(0.26, 0.42))
	var o := s.get_node_or_null(^"OmbreContact") as Sprite2D
	assert_not_null(o, "ombre de contact posée")
	assert_true(o.show_behind_parent)
	Decor25D._poser_sprite_en_plus(s, b)
	assert_eq(s.get_children().size(), 1, "pas de seconde ombre à un nouvel accord")
