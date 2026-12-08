extends SceneTree
## Rig d'un personnage posé dans un décor peint, rendu par le moteur du jeu, image par image :
## pour vérifier un rig (respiration, clignement, gestes) dans sa scène sans jouer le chapitre.
##   xvfb-run -a godot --rendering-driver opengl3 -s res://tools/ci/capture_rig.gd -- <travail.json>
## travail.json : {"decor": "orvane_soir", "etat": "soir", "sortie": "/dossier/absolu",
##   "figures": [{"nom": "ilse", "position": [1260, 910], "miroir": false, "vue": ""}],
##   "sprites": [{"nom": "krenn_assis", "position": [x, y], "echelle": 1.8}],  (props de zone)
##   "gestes": [[0.8, "ilse", "graver"], [4.0, "ilse", "repos"]],
##   "duree": 6.0, "ips": 12, "camera": {"position": [x, y], "zoom": z} | null}
## Sortie : <sortie>/image_0000.png… (une image tous les 1/ips s de temps de jeu simulé).
## Comme ChapitreJouable : ambiance du décor, rebond, PostSoleil, Monde y-trié, IntegrationFigure
## (échelle par la perspective du décor, ambiance locale, ombres).

const AMBIANCE_CHAPITRE := Color(0.8, 0.76, 0.74, 1)
const IMAGES_ATTENTE := 12

var _t: Dictionary = {}
var _figures: Dictionary = {}
var _cj: GDScript
var _attente := 0
var _temps := 0.0
var _n := 0
var _pas := 1.0 / 12.0
var _gestes: Array = []


func _initialize() -> void:
	# Hasard fixé (phases de scintillement des bougies…) : deux captures du même job se comparent.
	seed(1130)
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not FileAccess.file_exists(args[0]):
		printerr("ECHEC : travail introuvable (%s)" % [args])
		quit(2)
		return
	_t = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	_cj = load("res://src/core/chapitre_jouable.gd")
	_preparer.call_deferred()


func _preparer() -> void:
	var id := String(_t.get("decor", ""))
	var decor := Decor25D.new()
	decor.name = id
	decor.id_decor = id
	root.add_child(decor)
	var etat := String(_t.get("etat", ""))
	if not etat.is_empty():
		decor.appliquer_etat(etat, 0.0)
	var amb := CanvasModulate.new()
	amb.color = _cj.ambiance_du_decor(decor, AMBIANCE_CHAPITRE)
	root.add_child(amb)
	var monde := decor.get_node_or_null("Monde") as Node2D
	if monde == null:
		monde = Node2D.new()
		monde.name = "Monde"
		monde.y_sort_enabled = true
		monde.z_index = 10
		decor.add_child(monde)
	for f in _t.get("figures", []):
		var nom := String(f.get("nom", ""))
		var vue := String(f.get("vue", ""))
		var rig: RigPersonnage = null
		if not vue.is_empty():
			rig = RigPersonnage.charger("res://assets/personnages/%s/pied_%s" % [nom, vue])
		if rig == null:
			rig = RigPersonnage.charger("res://assets/personnages/%s/pied" % nom)
		if rig == null:
			rig = RigPersonnage.charger_frere(nom, vue)
		if rig == null:
			printerr("ECHEC : pas de rig pour %s" % nom)
			quit(3)
			return
		rig.scale = Vector2(-0.5 if f.get("miroir", false) else 0.5, 0.5)
		rig.position = Vector2(f.position[0], f.position[1])
		rig.process_mode = Node.PROCESS_MODE_DISABLED  # avancé à pas fixe ci-dessous
		monde.add_child(rig)
		var integ := IntegrationFigure.integrer(rig, decor)
		# « echelle » : le facteur posé par le LD dans le chapitre (ex. Vaskar enfant 0.55 dans cthonia).
		if integ and f.has("echelle"):
			integ.facteur = float(f.echelle)
		_figures[nom] = rig
	# « sprites » : accessoires ou figures peintes posés comme les props de zone du chapitre
	# ({"nom": "krenn_assis", "position": [x, y], "echelle": 1.8}), accordés comme en jeu.
	for p in _t.get("sprites", []):
		var nom_p := String(p.get("nom", ""))
		var chemin: String = _cj.PROPS + nom_p + ".png"
		if not ResourceLoader.exists(chemin):
			printerr("ECHEC : pas de sprite pour %s" % nom_p)
			quit(3)
			return
		var sp := Sprite2D.new()
		sp.name = nom_p
		var tex := CanvasTexture.new()
		tex.diffuse_texture = load(chemin)
		if ResourceLoader.exists(_cj.PROPS + nom_p + "_normal.png"):
			tex.normal_texture = load(_cj.PROPS + nom_p + "_normal.png")
		sp.texture = tex
		sp.material = Decor25D.materiau_os_sprite(nom_p)
		sp.offset = Vector2(0, -tex.diffuse_texture.get_height() / 2.0)
		sp.scale = Vector2.ONE * _cj.echelle_prop(nom_p) * float(p.get("echelle", 1.0))
		sp.position = Vector2(p.position[0], p.position[1])
		monde.add_child(sp)
		Decor25D.accorder_sprite(sp)
	decor.appliquer_rebond(amb.color)
	# « mise_en_scene » : effets d'une mise en scène de fiche (particules…) joués sur le décor,
	# par exemple {"fiche": "res://data/episodes/ep01/c04_jeu.json", "nom": "retombee_rues"}.
	# Script chargé à l'exécution : MiseEnScene dépend de l'autoload Son, absent à la compilation.
	var mes = _t.get("mise_en_scene")
	if typeof(mes) == TYPE_DICTIONARY:
		var m: Dictionary = mes
		if mes.has("fiche"):
			var fiche = JSON.parse_string(FileAccess.get_file_as_string(String(mes.fiche)))
			m = fiche.get("mises_en_scene", {}).get(String(mes.nom), {})
		var ms: Node = load("res://src/core/mise_en_scene.gd").new()
		root.add_child(ms)
		ms.jouer(m, decor)
		# Les particules partent déjà pleines (pas de montée en régime sur une capture courte).
		for n in ms.effets():
			if n is CPUParticles2D:
				n.preprocess = n.lifetime
	var soleil := PostSoleil.new()
	root.add_child(soleil)
	soleil.suivre(decor)
	var cam := Camera2D.new()
	var c = _t.get("camera")
	if typeof(c) == TYPE_DICTIONARY:
		cam.position = Vector2(c.position[0], c.position[1])
		cam.zoom = Vector2.ONE * float(c.get("zoom", 1.0))
	else:
		cam.position = decor.taille / 2.0
		cam.zoom = Vector2.ONE * (Decor25D.taille_ecran().x / maxf(decor.taille.x, 1.0))
	root.add_child(cam)
	cam.make_current()
	_pas = 1.0 / float(_t.get("ips", 12))
	_gestes = _t.get("gestes", []).duplicate()
	DirAccess.make_dir_recursive_absolute(String(_t.sortie))


func _process(_d: float) -> bool:
	if _figures.is_empty():
		return false
	_attente += 1
	if _attente < IMAGES_ATTENTE:
		return false
	if _attente > IMAGES_ATTENTE:
		root.get_texture().get_image().save_png("%s/image_%04d.png" % [_t.sortie, _n])
		_n += 1
		if _temps >= float(_t.get("duree", 4.0)):
			for nom in _figures:
				var i := IntegrationFigure.de(_figures[nom])
				if i:
					print("INTEGRATION %s : échelle %.3f, ambiance %s, soleil %.2f, ombre portée %s, contre-jour %.2f, accord cj %.2f" % [nom,
						absf(_figures[nom].scale.y), i.materiau.get_shader_parameter("ambiance"), float(i.materiau.get_shader_parameter("soleil")),
						i.ombre_portee.visible, float(i.materiau.get_shader_parameter("contre_jour")),
						float(i.materiau.get_shader_parameter("cj_accord")) if i.materiau.get_shader_parameter("cj_accord") != null else 0.0])
			print("CAPTURE %d images dans %s" % [_n, _t.sortie])
			quit()
			return true
	while not _gestes.is_empty() and float(_gestes[0][0]) <= _temps:
		var g: Array = _gestes.pop_front()
		var r: RigPersonnage = _figures.get(String(g[1]))
		if r:
			# « posture:assis » : posture de fond (gardée sous les gestes passagers suivants).
			var nom_geste := String(g[2])
			if nom_geste.begins_with("posture:"):
				r.prendre_posture(nom_geste.trim_prefix("posture:"))
			else:
				r.jouer_geste(nom_geste)
	for r in _figures.values():
		(r as RigPersonnage).avancer(_pas)
		(r as RigPersonnage).compenser_ambiance()
		var integ := IntegrationFigure.de(r)
		if integ:
			integ.actualiser()
	_temps += _pas
	return false
