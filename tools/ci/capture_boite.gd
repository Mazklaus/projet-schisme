extends SceneTree
## Captures des dispositions de la boîte de dialogue (GD 02/12) sur les décors réels :
##   xvfb-run godot --rendering-driver opengl3 -s res://tools/ci/capture_boite.gd -- <dossier>
## Ullanor : narration nue, réplique sur plaque, ciné discrète. Pont d'embarquement : choix en
## bas (avant) et en haut (après), narration en haut.

var _dossier := ""
var _etapes: Array = []
var _attente := 0
var _scene: Node

const DLG := """=== a
> La flotte blanche s'arrache à Ullanor. Derrière elle, le ciel brûle encore des feux du Triomphe.
DREMM (assurance): Vers ses tours et ses conseils. Nous, on part vers tout le reste ! Et toi ?
VASKAR: Je reste avec le rang.
DREMM (vox): Vingt-septième, rassemblement au pont d'embarquement.
=== pont
> Une remembrancer trébuche. Ses plaques glissent sur le pont, entre les bottes des Astartes.
* Ramasser les plaques -> fin
* Ne pas bouger -> fin
*! 60 -> fin
=== fin
VASKAR: Le rang."""


func _initialize() -> void:
	_dossier = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://captures_boite"
	DirAccess.make_dir_recursive_absolute(_dossier)
	_preparer.call_deferred()


func _preparer() -> void:
	var dlg: Dictionary = load("res://src/dialogue/format_dialogue.gd").analyser(DLG)
	_etapes = [
		["ullanor_narration_nue", func(): _fond_et_boite(dlg, "ullanor", "a", "bas"), 120],
		["ullanor_replique_plaque", func(): _avancer(), 30],
		["ullanor_discrete_replique", func(): _relancer(dlg, "a", "discrete", 1), 30],
		["ullanor_discrete_vox", func(): _avancer(); _avancer(), 30],
		["pont_avant_choix_bas", func(): _fond_et_boite(dlg, "barge_pont_embarquement", "pont", "bas"); _avancer(), 120],
		["pont_choix_haut", func(): _relancer(dlg, "pont", "haut", 1), 30],
		["pont_narration_haut", func(): _relancer(dlg, "pont", "haut", 0), 30],
		["pont_narration_nue_bas", func(): _relancer(dlg, "pont", "bas", 0), 30],
	]
	_suivante()


func _boite() -> Node:
	return _scene.boite


func _avancer() -> void:
	_boite()._texte.visible_ratio = 1.0
	_boite()._suivant()
	_boite()._texte.visible_ratio = 1.0


func _relancer(dlg: Dictionary, noeud: String, dispo: String, pas: int) -> void:
	_boite().disposition = dispo
	_boite().lancer(load("res://src/dialogue/lecteur_dialogue.gd").new(dlg), noeud)
	for i in pas:
		_avancer()
	_boite()._texte.visible_ratio = 1.0
	if _boite()._choix.get_child_count() > 0:
		for i in 15:
			_boite()._process(0.1)


func _fond_et_boite(dlg: Dictionary, decor: String, noeud: String, dispo: String) -> void:
	var jeu := root.get_node("Jeu")
	jeu.changer_de_scene = false
	jeu.etat.episode = ""
	jeu.etat.chapitre = ""
	var s = load("res://src/core/chapitre.gd").new()
	var d = load("res://src/decor/decor_25d.gd").new()
	d.id_decor = decor
	s.add_child(d)
	s.decor = d
	var cam := Camera2D.new()
	cam.position = Vector2(960, 540)
	s.add_child(cam)
	var ui := CanvasLayer.new()
	ui.layer = 20
	s.add_child(ui)
	var b = load("res://src/ui/boite_dialogue.gd").new()
	ui.add_child(b)
	s.boite = b
	if _scene:
		_scene.queue_free()
	_scene = s
	root.add_child(s)
	var soleil = load("res://src/decor/post_soleil.gd").new()
	s.add_child(soleil)
	soleil.suivre(d)
	b.disposition = dispo
	b.lancer(load("res://src/dialogue/lecteur_dialogue.gd").new(dlg), noeud)
	b._texte.visible_ratio = 1.0
	# Hors d'une scène .tscn, la boîte n'a pas de taille : on la cale sur le cadre 1080p.
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b.position = Vector2.ZERO
	b.size = Vector2(1920, 1080)


func _suivante() -> void:
	if _etapes.is_empty():
		quit()
		return
	_etapes[0][1].call()
	_attente = _etapes[0][2]


func _process(_d: float) -> bool:
	if _etapes.is_empty():
		return false
	_attente -= 1
	if _attente <= 0:
		var e: Array = _etapes.pop_front()
		var chemin := _dossier.path_join("%s.png" % e[0])
		root.get_texture().get_image().save_png(chemin)
		print("Capture : ", chemin)
		_suivante()
	return false
