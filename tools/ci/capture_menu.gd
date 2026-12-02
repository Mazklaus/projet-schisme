extends SceneTree
## Captures du menu principal (brief DA du 02/12) : au début de la poussée (zoom 1) et au plus près
## (zoom maximal), puis après 3 min de jeu, pour vérifier que rien n'entre dans le titre ni le menu.
##   xvfb-run godot --rendering-driver opengl3 -s res://tools/ci/capture_menu.gd -- <dossier>

var _dossier := ""
var _menu: Node
var _image := 0
var _phase := 0
var _temps := 0.0


func _initialize() -> void:
	_dossier = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://captures_menu"
	DirAccess.make_dir_recursive_absolute(_dossier)
	_lancer.call_deferred()


func _lancer() -> void:
	_menu = load("res://scenes/ui/menu_principal.tscn").instantiate()
	root.add_child(_menu)


func _sauver(nom: String) -> void:
	var chemin := _dossier.path_join(nom + ".png")
	root.get_texture().get_image().save_png(chemin)
	print("Capture : ", chemin, " (zoom %.3f)" % _menu.camera.zoom.x)


func _process(d: float) -> bool:
	_temps += d
	if _menu == null or not _menu.is_node_ready():
		return false
	_image += 1
	if _phase == 0 and _image >= 90:
		_sauver("menu_zoom1")
		Engine.time_scale = 25.0
		_phase = 1
	elif _phase == 1 and _menu.camera.zoom.x >= _menu.POUSSEE_ZOOM - 0.002:
		Engine.time_scale = 1.0
		_phase = 2
		_image = 0
	elif _phase == 2 and _image >= 10:
		_sauver("menu_zoom_max")
		# Puis 3 min de jeu : les transports arrêtés ne doivent pas rester derrière le titre.
		Engine.time_scale = 25.0
		_phase = 3
		_temps = 0.0
	elif _phase == 3 and _temps >= 180.0:
		Engine.time_scale = 1.0
		_phase = 4
		_image = 0
	elif _phase == 4 and _image >= 10:
		_sauver("menu_3min")
		for v in _menu.decor.find_children("Vaisseau_*", "Sprite2D", true, false):
			if v.is_visible_in_tree():
				print("%s : x %.0f, arrêt %s, retour %s" % [v.name, v.position.x, v.get_meta("vol").get("arret_x"), v.get_meta("vol").get("retour_x")])
		quit()
	return false
