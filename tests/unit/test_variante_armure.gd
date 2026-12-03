extends GutTest
## Variante d'armure vert d'eau (data/vert_eau.json, GD 03/12) : interrupteur par épisode, coupée
## par défaut ; l'épaulière de Krenn garde le blanc os.

const V := {"actif": true, "episodes": ["ep03"], "teinte": "#9DBFAF",
	"exceptions": {"krenn": {"epauliere_avant": "blanc_os", "note": "texte"}}}


func test_interrupteur_par_episode() -> void:
	assert_eq(Decor25D.variante_pour(V, "ep03"), V)
	assert_true(Decor25D.variante_pour(V, "ep01").is_empty(), "hors des épisodes listés")
	var coupee := V.duplicate()
	coupee.actif = false
	assert_true(Decor25D.variante_pour(coupee, "ep03").is_empty(), "actif faux")
	var tous := V.duplicate()
	tous.erase("episodes")
	assert_false(Decor25D.variante_pour(tous, "ep01").is_empty(), "sans liste : tous les épisodes")
	assert_true(Decor25D.variante_pour({}, "ep03").is_empty())


func test_exceptions_blanc_os() -> void:
	assert_eq(IntegrationFigure.pieces_blanc_os(V, "krenn"), ["epauliere_avant"])
	assert_eq(IntegrationFigure.pieces_blanc_os(V, "dremm"), [])
	assert_eq(IntegrationFigure.pieces_blanc_os({}, "krenn"), [])


func test_coupee_par_defaut_en_jeu() -> void:
	# Tant que data/vert_eau.json n'est pas activé, aucun épisode ne change d'armure.
	for ep in ["ep01", "ep02", "ep03", "ep04"]:
		assert_true(Decor25D.variante_armure(ep).is_empty(), ep)
