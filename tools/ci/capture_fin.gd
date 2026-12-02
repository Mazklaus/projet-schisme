extends SceneTree
## Écran de fin « Ce que l'archive a gardé » pour des drapeaux donnés (UI/UX, GD 02/12) :
##   xvfb-run godot --rendering-driver opengl3 -s res://tools/ci/capture_fin.gd -- <dossier> <nom> <drapeaux.json> [episode]
## Le fichier JSON est le dictionnaire des drapeaux (celui qu'imprime parcours_episode.gd).

var _chemin := ""
var _attente := 40


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	_chemin = a[0].path_join(a[1] + ".png")
	var drapeaux: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[2]))
	var episode := a[3] if a.size() > 3 else "ep01"
	_preparer.call_deferred(drapeaux, episode)


func _preparer(drapeaux: Dictionary, episode: String) -> void:
	var jeu := root.get_node("Jeu")
	jeu.changer_de_scene = false
	jeu.etat.episode = episode
	var chapitres: Array = root.get_node("Catalogue").episode(episode).get("chapitres", [])
	jeu.etat.chapitre = chapitres[-1].id if not chapitres.is_empty() else ""
	jeu.etat.drapeaux = drapeaux
	var c = load("res://src/core/chapitre_jouable.gd").new()
	var cartons: Dictionary = load("res://src/core/chapitre.gd").cartons(episode)
	var rappel: String = c.rappel_depuis(cartons, drapeaux)
	var ui := CanvasLayer.new()
	root.add_child(ui)
	var fond := ColorRect.new()
	fond.color = Color("#0B0A09")
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fond)
	var titre: String = root.get_node("Catalogue").episode(episode).get("titre", "")
	var e: Control = c._construire_ecran_fin(titre, rappel)
	ui.add_child(e)
	print("Rappel (%d lignes) :\n%s" % [rappel.count("\n") + 1, rappel])


func _process(_d: float) -> bool:
	_attente -= 1
	if _attente == 0:
		root.get_texture().get_image().save_png(_chemin)
		print("Capture : ", _chemin)
		quit()
	return false
