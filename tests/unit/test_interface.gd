extends GutTest
## Interface (UI/UX) : noms affichés, typographie française, carton de lieu, chiffres romains.

const NBSP := " "


func test_nom_sans_numero_et_vox() -> void:
	assert_eq(BoiteDialogue.nom_affiche({"personnage": "FRÈRE 1", "humeur": ""}), "Frère")
	assert_eq(BoiteDialogue.nom_affiche({"personnage": "DREMM", "humeur": "vox"}), "Dremm, au vox")
	assert_eq(BoiteDialogue.nom_affiche({"personnage": "", "humeur": ""}), "")


func test_espaces_insecables() -> void:
	assert_eq(BoiteDialogue.typographie("Tu triches ?"), "Tu triches" + NBSP + "?")
	assert_eq(BoiteDialogue.typographie("Regarde. Là!"), "Regarde. Là" + NBSP + "!")
	assert_eq(BoiteDialogue.typographie("« Cela suffit. »"), "«" + NBSP + "Cela suffit." + NBSP + "»")
	assert_eq(BoiteDialogue.typographie("Vraiment ?!"), "Vraiment" + NBSP + "?!")


func test_lieu_decoupe() -> void:
	assert_eq(Chapitre.decouper_lieu("Ullanor. 000.M31."), PackedStringArray(["ULLANOR", "000.M31"]))
	assert_eq(Chapitre.decouper_lieu("017.M31."), PackedStringArray(["017.M31", ""]))


func test_chiffres_romains() -> void:
	assert_eq(StyleSchisme.romain(2), "II")
	assert_eq(StyleSchisme.romain(14), "XIV")


func test_choix_garde_la_derniere_replique() -> void:
	var d := FormatDialogue.analyser("=== a\nDREMM: Et maintenant ?\n* x -> b\n* y -> b\n=== b\nA: b")
	var boite := BoiteDialogue.new()
	add_child_autofree(boite)
	boite.lancer(LecteurDialogue.new(d), "a")
	boite._texte.visible_ratio = 1.0
	boite._suivant()
	assert_eq(boite._choix.get_child_count(), 2)
	assert_string_contains(boite._texte.text, "Et maintenant")
	assert_eq(boite._nom.text, "Dremm")


func test_rappel_de_fin_par_cle_et_defaut() -> void:
	var c := {"ecran_fin": {"rappel": {
		"ordre": ["a", "b", "c"],
		"lignes": {"a": {"1": "Un.", "2": "Deux ?"}, "b": {"3": "Trois."}, "c": {"1": "Absent."}},
		"defauts": {"b": "3"}}}}
	var r := ChapitreJouable.rappel_depuis(c, {"a": 2.0})
	assert_eq(r, "Deux" + NBSP + "?\nTrois.", "valeur flottante, défaut, clé sans valeur ignorée")
	assert_eq(ChapitreJouable.rappel_depuis({}, {}), "")


func test_annonce_de_l_episode_suivant() -> void:
	var fin := {"annonce": {"numero": 2, "titre": "Le nom"}}
	var a := ChapitreJouable.annonce_suivante(fin, 1, {})
	assert_eq(a.texte, "ÉPISODE 2 · LE NOM · À VENIR")
	assert_false(a.jouable)
	var b := ChapitreJouable.annonce_suivante(fin, 1, {"episode": "ep01", "chapitre": "c01"})
	assert_true(b.jouable, "épisode suivant au catalogue : bouton")
	assert_eq(b.texte, "ÉPISODE 2 · LE NOM")
	assert_eq(ChapitreJouable.annonce_suivante({}, 1, {}), {}, "rien à annoncer")


func test_narration_nue_et_dispositions() -> void:
	var d := FormatDialogue.analyser("=== a\n> Le pont.\nDREMM: Le rang.\n* x -> b\n* y -> b\n=== b\nA: b")
	var boite := BoiteDialogue.new()
	add_child_autofree(boite)
	boite.lancer(LecteurDialogue.new(d), "a")
	assert_true(boite._nu, "narration sans plaque")
	assert_true(boite._panneau.nue)
	boite._texte.visible_ratio = 1.0
	boite._suivant()
	assert_false(boite._nu, "réplique sur la plaque")
	assert_true(boite._cartouche.visible)
	boite.disposition = "discrete"
	boite.lancer(LecteurDialogue.new(d), "a")
	boite._texte.visible_ratio = 1.0
	boite._suivant()
	assert_true(boite._nu, "ciné discrète : réplique nue")
	assert_false(boite._cartouche.visible)
	assert_string_contains(boite._texte.text, "DREMM")
	boite._texte.visible_ratio = 1.0
	boite._suivant()
	assert_false(boite._nu, "le choix garde la plaque")
	boite.disposition = "haut"
	assert_eq(boite._panneau.anchor_top, 0.0, "plaque en haut")
	boite.disposition = "nimporte"
	assert_eq(boite.disposition, "bas")


func test_quart_bas_des_inserts_sous_texte() -> void:
	var r := MiseEnScene.degrade_bas(MiseEnScene.QUART_BAS_ALPHA)
	autofree(r)
	assert_eq(r.anchor_top, 0.75, "quart bas de l'écran")
	var g: Gradient = (r.texture as GradientTexture2D).gradient
	assert_almost_eq(g.colors[1].a, 0.2, 0.001, "20 % au plus (DA 08/12)")
	assert_eq(g.colors[0].a, 0.0)
