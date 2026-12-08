extends SceneTree
## Banc de concordance image-narration : joue les chapitres d'un épisode avec le moteur du jeu et
## capture l'écran à l'instant de chaque ligne (réplique, narration, choix, carton), ligne affichée.
## Lancé par tools/concordance_episode.py, qui écrit la commande :
##   xvfb-run -a godot --rendering-driver opengl3 -s res://tools/ci/concordance_episode.gd -- <travail.json>
## travail.json : {"episode": "ep01", "sortie": "/chemin/absolu", "chapitres": ["c01", …] (vide : tous),
##                 "passes": 4}
## Sortie : <sortie>/<chapitre>_<NNN>.png et <sortie>/lignes.json ({"lignes": […], "noeuds_vus": {…},
## "echecs": […]}). Une ligne « LIGNE <image> » ou « ECHEC … » par événement.
##
## Pilotage, comme un joueur pressé mais complet :
##   - chaque réplique : la machine à écrire va au bout, puis on laisse le temps de lecture (la caméra
##     et les gestes continuent pendant ce temps), et l'image est prise ;
##   - exploration (@jeu) : le joueur va à chaque point d'intérêt, puis franchit la zone (déclencheurs) ;
##   - choix : à chaque passe, l'option la moins prise à ce choix. Les passes suivantes rejouent le
##     chapitre en accéléré et ne capturent que les lignes nouvelles (branches), jusqu'à ne plus en
##     trouver ;
##   - QTE d'Ullanor (phase « libre ») : la première passe laisse faire le silence (obéir), les
##     suivantes soulèvent la poutre (le choix minuté qui suit est alors couvert comme les autres).
## Seconde partie (« inverse » : true) : la première passe soulève la poutre, et chaque choix prend
## l'option la moins prise de plus grand rang (la dernière d'abord) ; « choix » : {"<nœud>": rang}
## impose l'option d'un nœud à toutes les passes (ex. {"choix": 0} : sortir Ilse), les autres choix
## varient. Les drapeaux de la première passe passent au chapitre suivant : la partie suit donc ces
## décisions. « relance » : true laisse le joueur inactif au début de chaque exploration qui a une
## relance (réplique au vox après N s sans bouger), pour la capturer.

## Temps de lecture d'une réplique (s) : au moins LECTURE_MIN, au plus LECTURE_MAX.
const LECTURE_MIN := 0.9
const LECTURE_MAX := 2.6
const CARACTERES_PAR_SECONDE := 45.0
## Accéléré des passages déjà capturés.
const ACCELERE := 6.0
## Abandon d'une passe : aucun événement pendant ce temps (s, temps réel).
const SANS_EVENEMENT_S := 240.0
## Exploration : attente (s de jeu) avant de pousser le joueur au bout de la zone, puis au début.
const POUSSEE_S := 2.5

var _travail: Dictionary = {}
var _sortie := ""
var _jeu: Node
var _lignes: Array = []
var _vues := {}
var _noeuds_vus := {}
var _choix_pris := {}
var _echecs: Array = []
var _qte_essayee := {}
## Événement en attente de traitement (émis par la boîte pendant son _suivant()).
var _evenement: Dictionary = {}
var _decor := ""
var _plan := ""
var _fin_chapitre := false
var _scene: Node = null
var _chapitre := ""
var _passe := 0
var _dernier_evenement := 0
var _nouvelles := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not FileAccess.file_exists(args[0]):
		printerr("ECHEC : travail introuvable (%s)" % [args])
		quit(2)
		return
	_travail = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	_sortie = String(_travail.get("sortie", "user://concordance"))
	DirAccess.make_dir_recursive_absolute(_sortie)
	if OS.get_environment("SCHISME_SANS_DEBUG") == "1":
		var m := root.get_node_or_null(^"MoniteurPerf")
		if m:
			m.set("visible", false)
			m.process_mode = Node.PROCESS_MODE_DISABLED
	_executer.call_deferred()


func _executer() -> void:
	root.get_node(^"Sauvegarde").isoler_pour_tests()
	_jeu = root.get_node(^"Jeu")
	_jeu.changer_de_scene = false
	_jeu.chapitre_change.connect(func(_e, _c): _fin_chapitre = true)
	var id_ep := String(_travail.get("episode", "ep01"))
	var ep: Dictionary = root.get_node(^"Catalogue").episode(id_ep)
	if ep.is_empty():
		printerr("ECHEC : épisode inconnu %s" % id_ep)
		quit(2)
		return
	var voulus: Array = _travail.get("chapitres", [])
	var passes := int(_travail.get("passes", 4))
	var drapeaux: Dictionary = _jeu.etat_defaut(id_ep)
	for c in ep.get("chapitres", []):
		if not voulus.is_empty() and not voulus.has(c.id):
			continue
		var depart := drapeaux.duplicate(true)
		var fin := {}
		for p in passes:
			_passe = p
			_nouvelles = 0
			var d := await _jouer_chapitre(id_ep, c, depart.duplicate(true))
			if p == 0:
				fin = d
			print("PASSE %s %d : %d lignes nouvelles" % [c.id, p, _nouvelles])
			if p > 0 and _nouvelles == 0:
				break
			if not _reste_a_explorer(c.id):
				break
		drapeaux = fin if not fin.is_empty() else depart
	var f := FileAccess.open(_sortie.path_join("lignes.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"episode": id_ep, "lignes": _lignes, "noeuds_vus": _noeuds_vus,
		"echecs": _echecs}, " "))
	f.close()
	print("Concordance : %d lignes, %d échecs" % [_lignes.size(), _echecs.size()])
	quit(0)


## Une option d'un choix déjà vu n'a pas encore été prise, ou la QTE n'a pas été tentée.
func _reste_a_explorer(id_chapitre: String) -> bool:
	for cle in _choix_pris:
		if String(cle).begins_with(id_chapitre + "|"):
			for n in _choix_pris[cle]:
				if int(n) == 0:
					return true
	return _qte_essayee.get(id_chapitre, 0) == 1


func _jouer_chapitre(id_ep: String, c: Dictionary, drapeaux: Dictionary) -> Dictionary:
	_chapitre = c.id
	_fin_chapitre = false
	_evenement = {}
	_decor = ""
	_plan = ""
	Engine.time_scale = 1.0 if _passe == 0 else ACCELERE
	var etat: Dictionary = root.get_node(^"Sauvegarde").etat_vierge()
	etat.drapeaux = drapeaux
	etat.episode = id_ep
	etat.chapitre = c.id
	_jeu.etat = etat
	_scene = load(c.scene).instantiate()
	# Branché avant _ready : sans carton, le premier événement part dès l'entrée dans l'arbre.
	var boite: Node = _scene.get("boite")
	boite.evenement.connect(func(e): _evenement = e)
	boite.commande.connect(_sur_commande)
	root.add_child(_scene)
	var lecteur = _scene.get("lecteur")
	if lecteur:
		_noeuds_vus.get_or_add(_chapitre, {})[lecteur.noeud] = true
		lecteur.noeud_entre.connect(func(n): _noeuds_vus.get_or_add(_chapitre, {})[n] = true)
	_dernier_evenement = Time.get_ticks_msec()
	var affiche_depuis := 0
	while not _fin_chapitre and is_instance_valid(_scene):
		await process_frame
		if String(_scene.get("phase")) == "ecran_fin":
			break
		if not _evenement.is_empty():
			_dernier_evenement = Time.get_ticks_msec()
			affiche_depuis = 0
			await _traiter(boite)
			continue
		# Filet : réplique affichée sans événement reçu (ne devrait pas arriver) : on avance.
		var t := boite.get("_texte") as RichTextLabel
		if boite.visible and not boite.get("_en_attente") and (boite.get("_choix") as Node).get_child_count() == 0 \
				and t and not t.text.is_empty():
			affiche_depuis += 1
			if affiche_depuis > 300:
				affiche_depuis = 0
				boite.call("_suivant")
		else:
			affiche_depuis = 0
		if Time.get_ticks_msec() - _dernier_evenement > SANS_EVENEMENT_S * 1000.0:
			_echecs.append("%s passe %d : bloqué (aucune ligne depuis %d s, phase %s, nœud %s)" % [
				c.id, _passe, int(SANS_EVENEMENT_S), _scene.get("phase"), _scene.get("lecteur").noeud])
			printerr("ECHEC " + _echecs[-1])
			break
		if boite.visible:
			continue
		var phase := String(_scene.get("phase"))
		if phase == "jeu" or phase == "libre":
			await _explorer(phase)
	var fin: Dictionary = _jeu.etat.drapeaux.duplicate(true)
	Engine.time_scale = 1.0
	if is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null
	await process_frame
	await process_frame
	return fin


func _sur_commande(nom: String, args: Array) -> void:
	match nom:
		"decor":
			_decor = String(args[0]) if not args.is_empty() else _decor
			_plan = ""
		"plan":
			_plan = String(args[0]) if not args.is_empty() else ""
		"carton", "titre":
			if args.size() >= 2:
				_capturer_carton(nom, args)


func _capturer_carton(nom: String, args: Array) -> void:
	var lecteur = _scene.get("lecteur")
	var cle := "%s|%s|%d|carton" % [_chapitre, lecteur.noeud, lecteur._index]
	if _vues.has(cle):
		return
	_vues[cle] = true
	Engine.time_scale = 1.0
	# Au milieu du carton : texte posé, fondus finis.
	await create_timer(clampf(float(args[0]) * 0.55, 0.8, 3.0)).timeout
	if not is_instance_valid(_scene):
		return
	_enregistrer({"type": nom, "noeud": lecteur.noeud, "personnage": "", "humeur": "",
		"texte": " ".join(args.slice(1))})


func _traiter(boite: Node) -> void:
	var e := _evenement
	_evenement = {}
	var lecteur = _scene.get("lecteur")
	var cle := "%s|%s|%d" % [_chapitre, lecteur.noeud, lecteur._index]
	var nouveau := not _vues.has(cle)
	if nouveau:
		Engine.time_scale = 1.0
		_vues[cle] = true
	await process_frame
	match String(e.type):
		"replique":
			if nouveau:
				var n := String(e.texte).length()
				await create_timer(clampf(n / CARACTERES_PAR_SECONDE + 0.5, LECTURE_MIN, LECTURE_MAX)).timeout
				if not is_instance_valid(_scene):
					return
				var t := boite.get("_texte") as RichTextLabel
				if t:
					t.visible_ratio = 1.0
				await process_frame
				await process_frame
				_enregistrer({"type": "replique", "noeud": lecteur.noeud, "personnage": e.personnage,
					"humeur": e.humeur, "texte": e.texte})
			else:
				await process_frame
			if is_instance_valid(_scene) and boite.visible and _evenement.is_empty():
				Engine.time_scale = 1.0 if _passe == 0 else ACCELERE
				boite.call("_suivant")
		"choix":
			var options: Array = e.options
			if nouveau:
				await create_timer(0.8).timeout
				if not is_instance_valid(_scene):
					return
				_enregistrer({"type": "choix", "noeud": lecteur.noeud, "personnage": "", "humeur": "",
					"texte": " / ".join(options.map(func(o): return String(o.texte)))})
			var pris: Array = _choix_pris.get_or_add(cle, [])
			while pris.size() < options.size():
				pris.append(0)
			var i := 0
			var impose = _travail.get("choix", {}).get(String(lecteur.noeud))
			if impose != null and int(impose) < options.size():
				i = int(impose)
			elif bool(_travail.get("inverse", false)):
				i = options.size() - 1
				for k in range(options.size() - 1, -1, -1):
					if int(pris[k]) < int(pris[i]):
						i = k
			else:
				for k in options.size():
					if int(pris[k]) < int(pris[i]):
						i = k
			pris[i] = int(pris[i]) + 1
			Engine.time_scale = 1.0 if _passe == 0 else ACCELERE
			if is_instance_valid(_scene) and boite.visible:
				boite.call("_choisir", int(options[i].index))


## Exploration : chaque point d'intérêt, puis la sortie de la zone.
func _explorer(phase: String) -> void:
	var sc := _scene
	var joueur: Node2D = sc.get("joueur")
	if phase == "libre":
		# QTE d'Ullanor : une passe laisse le silence décider, la suivante soulève la poutre.
		# Soulever : le joueur tient « interagir » au pied de la poutre jusqu'au choix (la jauge
		# redescend sans la touche : poser qte à 1 ne suffisait pas, la QTE n'était jamais réussie).
		var lever: bool = "qte" in sc and _passe != (1 if bool(_travail.get("inverse", false)) else 0)
		_qte_essayee[_chapitre] = 2 if lever else maxi(int(_qte_essayee.get(_chapitre, 0)), 1)
		if lever:
			var poutre = sc.get_script().get_script_constant_map().get("POUTRE")
			if poutre is Vector2:
				var lim: Rect2 = joueur.limites
				joueur.position = Vector2(poutre.x, clampf(poutre.y, lim.position.y, lim.end.y))
			Input.action_press("interagir")
			var t0 := Time.get_ticks_msec()
			while is_instance_valid(sc) and sc.get("phase") == "libre" and Time.get_ticks_msec() - t0 < 8000:
				await process_frame
			Input.action_release("interagir")
		else:
			joueur.position.x = joueur.limites.end.x
			await create_timer(1.0).timeout
		return
	if bool(_travail.get("relance", false)) and "relance_faite" in sc and not sc.get("relance_faite") \
			and not Dictionary(sc.get("config")).get("relance", {}).is_empty():
		# La relance passe par le bandeau vox (jouer_vox : lecteur à part, ni boîte ni noeud_entre) :
		# attendre qu'elle parte, puis capturer le bandeau comme une ligne et marquer le nœud vu.
		var r: Dictionary = Dictionary(sc.get("config")).get("relance", {})
		sc.set("inactif", 1.0e6)
		var t0 := Time.get_ticks_msec()
		while is_instance_valid(sc) and not bool(sc.get("relance_faite")) and Time.get_ticks_msec() - t0 < 3000:
			await process_frame
		var vox = sc.get("_vox") if is_instance_valid(sc) else null
		if vox is Control and (vox as Control).visible:
			Engine.time_scale = 1.0
			await create_timer(1.0).timeout
			if is_instance_valid(sc) and (vox as Control).visible:
				var texte := String(vox.get("text"))
				var noeud := String(r.get("noeud", ""))
				_noeuds_vus.get_or_add(_chapitre, {})[noeud] = true
				var perso := texte.get_slice("\u00A0:", 0).get_slice(" ", 0).rstrip(",").to_lower() if texte.contains("\u00A0:") else ""
				_enregistrer({"type": "replique", "noeud": noeud, "personnage": perso, "humeur": "vox",
					"texte": texte.get_slice("\u00A0: ", 1) if texte.contains("\u00A0: ") else texte})
		else:
			await create_timer(0.5).timeout
		return
	var pois: Dictionary = sc.get("pois")
	var vus: Dictionary = sc.get("pois_vus")
	for poi in pois:
		if vus.has(poi) or not sc.poi_disponible(poi):
			continue
		await create_timer(0.4).timeout
		if not is_instance_valid(sc) or String(sc.get("phase")) != "jeu" or sc.get("boite").visible:
			return
		# Déplacement et nœud dans la même image : un déclencheur de zone au pied du point
		# (poi_rayonnages, sous codicier_pupitre) partait avant lui.
		var l: Rect2 = joueur.limites
		var p: Vector2 = pois[poi] + Vector2(-90.0, 0.0)
		joueur.position = Vector2(clampf(p.x, l.position.x, l.end.x), clampf(p.y, l.position.y, l.end.y))
		var cam = sc.get("camera")
		if cam and cam.has_method("caler_sur_cible"):
			cam.caler_sur_cible()
		vus[poi] = true
		joueur.set("actif", false)
		sc.set("inactif", 0.0)
		sc.jouer_noeud(poi)
		return
	# Tout vu : la scène décide (tout vu, max_s) ; sinon le joueur franchit la zone, à droite puis à gauche.
	await create_timer(POUSSEE_S).timeout
	if not _en_exploration(sc):
		return
	joueur.position.x = joueur.limites.end.x
	await create_timer(POUSSEE_S).timeout
	if not _en_exploration(sc):
		return
	joueur.position.x = joueur.limites.position.x
	await create_timer(POUSSEE_S).timeout
	if not _en_exploration(sc):
		return
	# Filet : premier déclencheur restant, comme ChapitreJouable._suivre_declencheurs.
	var config: Dictionary = sc.get("config")
	var dec: Dictionary = sc.get("_declenches")
	var liste: Array = config.get("declencheurs", [])
	for i in liste.size():
		if not dec.has(i):
			dec[i] = true
			sc.call("_quitter_jeu")
			sc.jouer_noeud(liste[i].noeud)
			return
	_echecs.append("%s passe %d : exploration « %s » sans sortie" % [_chapitre, _passe, sc.get("zone")])
	printerr("ECHEC " + _echecs[-1])
	_fin_chapitre = true


func _en_exploration(sc: Node) -> bool:
	return is_instance_valid(sc) and not sc.get("boite").visible \
		and String(sc.get("phase")) == "jeu" and not _fin_chapitre and _evenement.is_empty()


func _enregistrer(l: Dictionary) -> void:
	var image := "%s_%03d.png" % [_chapitre, _lignes.size() + 1]
	var img := root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	img.save_png(_sortie.path_join(image))
	var decor := _decor
	if is_instance_valid(_scene) and not String(_scene.get("decor_courant")).is_empty():
		decor = String(_scene.get("decor_courant"))
	l.merge({"chapitre": _chapitre, "decor": decor, "plan": _plan, "image": image, "passe": _passe,
		"ordre": _lignes.size()}, true)
	l.merge(_dans_le_cadre(), true)
	_lignes.append(l)
	_nouvelles += 1
	print("LIGNE %s %s %s" % [image, decor, l.noeud])


## Ce que le cadre montre au même instant, pour le relevé des écarts probables (une narration qui
## nomme quelqu'un que rien ne montre) : figures et rigs à l'écran (props de la scène, joueur),
## gros plan affiché, personnages peints dans le décor (calque 40_personnages ou figurants).
func _dans_le_cadre() -> Dictionary:
	var r := {"figures": [], "gros_plan": false, "peints": false}
	var sc := _scene
	if not is_instance_valid(sc):
		return r
	var ecran := Rect2(Vector2(-60, -60), root.get_visible_rect().size + Vector2(120, 120))
	var vus := {}
	var cand: Array = []
	var props = sc.get("props")
	if typeof(props) == TYPE_DICTIONARY:
		for k in props:
			cand.append([String(k), props[k]])
	var j = sc.get("joueur")
	if j is Node2D:
		var sp = j.get("sprite")
		cand.append([String(sp.name) if sp is Node else "joueur", j])
	for c in cand:
		var f = c[1]
		if not (f is CanvasItem) or not is_instance_valid(f) or not f.is_visible_in_tree():
			continue
		if f.modulate.a < 0.05 or f.self_modulate.a < 0.05:
			continue
		if not ecran.has_point((f as Node2D).get_global_transform_with_canvas().origin):
			continue
		var nom := String(f.get_meta("perso", c[0])).to_lower()
		if not vus.has(nom):
			vus[nom] = true
			r.figures.append(nom)
	var cb = sc.get("_couche_buste")
	r.gros_plan = cb is CanvasLayer and is_instance_valid(cb) and cb.visible
	var ds = sc.get("decors")
	var d = ds.get(String(sc.get("decor_courant"))) if typeof(ds) == TYPE_DICTIONARY else null
	if d is Node and is_instance_valid(d):
		r.peints = _cj_peints(d)
		for c in d.get_children():
			var n := String(c.name).to_lower()
			if c is CanvasItem and c.visible and ("figurant" in n or "personnage" in n) \
					and not bool(c.get_meta("gabarit", false)):
				r.peints = true
	return r


func _cj_peints(d: Node) -> bool:
	var c := d.get_node_or_null(^"Calque_40_personnages")
	return c != null and not bool(c.get_meta("gabarit", false))
