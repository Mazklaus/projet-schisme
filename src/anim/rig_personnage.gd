class_name RigPersonnage
extends Node2D
## Personnage découpé en pièces (contrat de découpe v1, animation/contrat-rig-personnages.md) :
## un Skeleton2D d'os (Bone2D) bâti depuis rig.json, et les pièces peintes à plat sous la racine,
## dans l'ordre z du contrat, chacune suivant son os par un RemoteTransform2D. Pas de z_index :
## la figure se trie dans le monde (y_sort) comme un seul sprite, origine aux pieds.
## Animations procédurales : respiration, clignement, marche, tête, gestes de data/anim/gestes.json.
## Les gestes se lancent depuis les dialogues : « @geste <perso> <geste> » (voir jouer_geste).

## Événements pour le son et la mise en scène : &"pas" à chaque appui, &"geste_<nom>" au début
## d'un geste. perso : l'identifiant du personnage (rig.json « perso »).
signal evenement_anim(nom: StringName, perso: StringName)
signal geste_termine(nom: StringName)

const GESTES := "res://data/anim/gestes.json"
## Balancement de foule par défaut d'un frère de kit (degrés du torse).
const BALANCEMENT_FRERE := 0.8
## Ordre z du contrat, du fond vers l'avant (les variantes suivent leur pièce de base).
const ORDRE := [
	"bras_tendu_arriere", "bras_arriere", "avant_bras_arriere", "main_arriere", "epauliere_arriere", "cuisse_arriere",
	"jambe_arriere", "pied_arriere", "cape", "arme_dos", "bassin", "arme_fourreau", "torse", "tete", "tete_face", "tete_casque",
	"yeux_fermes", "yeux_fermes_face", "cuisse_avant", "jambe_avant", "pied_avant", "bras_avant",
	"avant_bras_avant", "main_avant", "main_avant_pointe", "main_avant_poing", "main_avant_pommeau", "casque_main", "bras_croises", "bras_livre", "livre_main", "mains_graver", "bras_tendu", "arme_levee", "arme_main",
	"epauliere_avant",
]
## Variantes : même os que leur pièce de base pour les angles, une seule visible à la fois.
const VARIANTES := {"main_avant_pointe": "main_avant", "main_avant_poing": "main_avant",
	"main_avant_pommeau": "main_avant", "tete_face": "tete", "tete_casque": "tete",
	"tete_regard_avant": "tete", "bras_tendu_arriere_stylo": "bras_tendu_arriere"}
## Part de la rotation du bras que suit l'épaulière (une épaulière d'Astartes ne se lève pas
## avec le bras comme une aile : elle pivote bien moins que lui).
const EPAULIERE_SUIT := 0.35
## Têtes d'un geste (« tete »: "regard_avant"), cachées hors de lui.
const TETES_AUTRES := ["tete_regard_avant"]
const MAINS := ["main_avant", "main_avant_pointe", "main_avant_poing", "main_avant_pommeau"]
## Profil de mouvement par défaut (humain) ; gestes.json « profils » le précise par type de rig.
## Un Astartes (2,45 m, armure énergétique) marche plus lentement, avec moins d'amplitude et plus
## de poids, et ses gestes sont plus économes.
const PROFIL_HUMAIN := {"pas_rad_s": 9.0, "marche": 1.0, "poids_px": 8.0, "entree_s": 0.6,
	"sortie_s": 0.65, "gestes": 1.0, "souffle_s": 4.2, "souffle": 0.012}

var perso: StringName = &""
var type_rig := "humain"
## Réglages du type de rig (voir PROFIL_HUMAIN).
var profil: Dictionary = PROFIL_HUMAIN.duplicate()
## Casque porté (Astartes, pièce tete_casque) ; un geste « casque »: "main" le met sous le bras.
## Règle GD/DA (30/11) : un héros nommé (Dremm, Vaskar) est toujours tête nue ; seuls les frères
## d'un kit portent le casque (freres.json « casque », vrai par défaut). rig.json « casque_porte ».
var casque_porte := false
## Gorgerin peint au bas des pièces de tête (rig.json « gorgerin » : pièce -> début de la bande,
## en part de la hauteur) : traité comme de l'armure par IntegrationFigure, pas comme de la peau.
var gorgerin: Dictionary = {}
var squelette: Skeleton2D
var os: Dictionary = {}       # nom -> Bone2D
var pieces: Dictionary = {}   # nom -> Sprite2D
var repos: Dictionary = {}    # nom -> position de repos de l'os
## Posture de fond (geste « tenir » : assis, croiser_bras…) : un geste passager se pose par-dessus
## (ses os remplacent ceux de la posture, les autres la gardent) et la figure y revient ensuite au
## lieu du repos debout. "" : pas de posture. Voir prendre_posture().
var posture := ""
## Gestes passagers rejoués en boucle, rarement et lentement (figurants : dés, hocher…), tirés au
## hasard toutes les boucle_s[0] à boucle_s[1] secondes. Vide : aucun.
var boucle: Array = []
var boucle_s := Vector2(9.0, 18.0)
## Balancement de foule (degrés du torse, période en s) : faible, déphasé par figure, pour qu'un
## groupe de frères immobiles ne respire pas d'un bloc (GD 30/11). 0 : aucun.
var balancement := 0.0
var balancement_s := 6.5
var _phase_balancement := 0.0
var _prochaine_boucle := 0.0
var _rng_boucle := RandomNumberGenerator.new()
## Vitesse de marche normalisée (0 : arrêt, 1 : pas normal). Posée par le joueur ou un script.
var marche := 0.0
## Vitesse de marche imposée par un geste « marche » (courir) ; rendue à 0 à la fin du geste.
var _marche_geste := 0.0
## Tête : rotation supplémentaire (degrés) et vue de face.
var regard_deg := 0.0
## Sens des angles : 1 pour une vue qui regarde à droite (contrat), -1 pour une vue pied_gauche
## peinte (l'avant est à gauche : gestes, marche et regard tournent dans l'autre sens).
var sens := 1.0

var _gestes: Dictionary = {}
var _entree := 0.35
var _sortie := 0.45
var _geste := ""
var _poids := 0.0
var _temps_geste := 0.0
var _pose_geste: Dictionary = {}
var _bassin_y := 0.0
var _depart_geste: Dictionary = {}
var _cible_geste: Dictionary = {}
var _depart_bassin := 0.0
var _cible_bassin := 0.0
var _depart_poids := 0.0
var _t_transition := 1.0
## Cible de la transition en cours : "geste", "posture" (retour dans la posture) ou "repos".
var _cible_etat := "repos"
var _relancer := false
## Pièces dédiées à un geste (« montre » dans gestes.json) : cachées hors de leur geste.
var _pieces_de_geste: Array = []
var _pieces_cachees: Array = []
## Ombre de contact (Sprite2D « Ombre ») et CanvasModulate de la scène, à compenser.
var ombre: Sprite2D
## Poses peintes d'un bloc (rig.json « poses_image » : {geste: {fichier, sol_px, px_par_m,
## fondu_s}}), Sefa à genoux : le geste ne plie pas le squelette, on passe du rig à l'image par un
## fondu court (pas de mi-descente, DA 02/12), et le geste suivant (repos) fait le fondu inverse.
const TAILLE_HUMAIN_M := 1.70
var images_pose: Dictionary = {}
var _pose_image := ""
var _fondu_duree := 0.35
var _ambiance: CanvasModulate
var _hauteur := 0.0
## Marques héraldiques (rig.json « heraldique » : fichiers de calques) : jamais en miroir (règle GD
## 30/11). Chacune vit dans un nœud à part qui se contre-retourne quand le rig est retourné, et qui
## passe sur l'épaulière opposée : le croissant reste sur l'épaulière gauche anatomique, le chevron
## à l'endroit. [{noeud: Node2D, piece: String, centre_uv: Vector2}]
var _heraldiques: Array = []
var _miroir_heraldique := false
const PAIRES_HERALDIQUE := {"epauliere_avant": "epauliere_arriere", "epauliere_arriere": "epauliere_avant"}
## Hauteur de hanche rapportée à celle d'Ilse (165 px source) : la descente du bassin d'un
## geste (agenouiller) suit la taille du personnage.
var echelle_hanche := 1.0
var _phase_marche := 0.0
var _poids_marche := 0.0
var _temps := 0.0
var _souffle_phase := 0.0
var _prochain_clignement := 2.0
var _fin_clignement := -1.0


## Registre des figurants tirés d'un kit générique (les douze frères Luna Wolves) :
## { "<perso>": {"kit": "<dossier du kit>", "tete": "nue_2", "arme": "epee", …} }.
const FRERES := "res://data/anim/freres.json"
const DOSSIER_KITS := "res://assets/personnages/%s/pied"

## Construit le rig depuis un dossier « pied » (rig.json + pièces). null si rig.json manque.
## choix : variantes d'un kit (voir appliquer_choix), plus « perso » et « teinte ».
static func charger(dossier: String, choix: Dictionary = {}) -> RigPersonnage:
	var chemin := dossier.path_join("rig.json")
	if not FileAccess.file_exists(chemin):
		return null
	var donnees = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if typeof(donnees) != TYPE_DICTIONARY or not donnees.has("pieces"):
		push_error("Rig : %s illisible" % chemin)
		return null
	var r := RigPersonnage.new()
	r.construire(appliquer_choix(donnees, choix), dossier)
	return r


## Figurant tiré d'un kit (data/anim/freres.json). null s'il n'est pas inscrit ou si son kit
## n'est pas encore livré : l'appelant garde alors la silhouette actuelle. vue : "face" ou
## "dos" (dossier pied_face / pied_dos du kit, mêmes options).
static func charger_frere(nom: String, vue := "") -> RigPersonnage:
	if not FileAccess.file_exists(FRERES):
		return null
	var registre = JSON.parse_string(FileAccess.get_file_as_string(FRERES))
	if typeof(registre) != TYPE_DICTIONARY or typeof(registre.get("freres")) != TYPE_DICTIONARY:
		return null
	var entree = registre.freres.get(nom)
	if typeof(entree) != TYPE_DICTIONARY or not entree.has("kit"):
		return null
	var choix: Dictionary = entree.duplicate()
	choix["perso"] = nom
	var r := charger((DOSSIER_KITS % String(entree.kit)) + ("_" + vue if not vue.is_empty() else ""), choix)
	if r:
		# Casque : « casque » explicite, sinon déduit de l'option de tête (nue_* : tête nue).
		r.casque_porte = bool(entree.get("casque", not String(entree.get("tete", "casque")).begins_with("nue")))
		r.actualiser_casque()
		# Foule de frères : léger balancement déphasé (freres.json « balancement », degrés).
		r.balancement = float(entree.get("balancement", BALANCEMENT_FRERE))
	return r


## Variantes d'un kit générique (rig.json « options ») : des jeux (tete, arme, decalcomanie…),
## chacun avec ses options. Une option remplace ou ajoute des pièces (« pieces » : nom ->
## définition complète, ou seulement les champs à changer ; null retire la pièce) et pose des
## calques (« calques » : pièce -> image de même taille, dessinée par-dessus, sans teinte).
## Le jeu prend choix[jeu], sinon son « _defaut ». « teinte » : modulation de la couleur des
## pièces (sauf rig.json « sans_teinte »), sinon une variation tirée du nom (« teinte_variation »).
static func appliquer_choix(d: Dictionary, choix: Dictionary) -> Dictionary:
	var r: Dictionary = d.duplicate(true)
	if choix.has("perso"):
		r["perso"] = String(choix.perso)
	var calques: Dictionary = {}
	var options: Dictionary = r.get("options", {})
	for jeu in options:
		if String(jeu).begins_with("_"):
			continue
		var jeu_options: Dictionary = options[jeu]
		var nom := String(choix.get(jeu, jeu_options.get("_defaut", "")))
		if nom.is_empty():
			continue
		if not jeu_options.has(nom):
			push_warning("Rig %s : option %s inconnue pour %s" % [r.get("perso", ""), nom, jeu])
			continue
		var opt: Dictionary = jeu_options[nom]
		var remplacees: Dictionary = opt.get("pieces", {})
		for p in remplacees:
			if remplacees[p] == null:
				r.pieces.erase(p)
			else:
				var piece: Dictionary = r.pieces.get(p, {}).duplicate()
				piece.merge(remplacees[p], true)
				r.pieces[p] = piece
		var poses: Dictionary = opt.get("calques", {})
		for p in poses:
			var liste: Array = calques.get(p, [])
			liste.append(String(poses[p]))
			calques[p] = liste
	r["calques"] = calques
	if choix.has("teinte"):
		r["teinte"] = String(choix.teinte)
	elif r.has("teinte_variation"):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(String(r.get("perso", "")) + "#teinte")
		var v := float(r.teinte_variation)
		var k := 1.0 + rng.randf_range(-v, v)
		var chaud := rng.randf_range(-v, v) * 0.5
		r["teinte"] = Color(clampf(k + chaud, 0.0, 1.0), clampf(k, 0.0, 1.0), clampf(k - chaud, 0.0, 1.0)).to_html(false)
	return r


func construire(d: Dictionary, dossier: String) -> void:
	perso = StringName(d.get("perso", ""))
	# Côté vers lequel regarde tete_face (« g » / « d ») : figures { "regard": … } des fiches LD.
	set_meta("vue_rig", String(d.get("vue", "")))
	# Armure d'une autre légion que l'os des Luna Wolves (rig.json « armure_os »: false, Akhenet des
	# Thousand Sons) : ni accord os ni plafond de saturation (IntegrationFigure).
	set_meta("armure_os", bool(d.get("armure_os", true)))
	if d.has("regard_tete_face"):
		set_meta("regard_tete_face", String(d.regard_tete_face))
	# Lumière de la scène déjà peinte dans les pièces : IntegrationFigure ne fait pas l'accord de
	# valeur au décor (valeur = part du gain des Light2D gardée, true = 0).
	var ep = d.get("eclairage_peint", false)
	if typeof(ep) == TYPE_BOOL and ep:
		set_meta("eclairage_peint", 0.0)
	elif typeof(ep) in [TYPE_FLOAT, TYPE_INT]:
		set_meta("eclairage_peint", float(ep))
	name = String(perso) if perso != &"" else "Rig"
	type_rig = String(d.get("type", "humain"))
	sens = -1.0 if String(d.get("vue", "")).ends_with("gauche") else 1.0
	# Pièces peintes en x2 et réduites en jeu (une Astartes à 2,45 m fait environ 200 px) :
	# sans mipmaps, le filtrage linéaire crénelait hanches et cuisses (DA 30/11). Les .import des
	# pièces génèrent leurs mipmaps ; les enfants héritent du filtre.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	casque_porte = bool(d.get("casque_porte", false))
	gorgerin = d.get("gorgerin", {}) if typeof(d.get("gorgerin")) == TYPE_DICTIONARY else {}
	var pieds := _vec(d.get("pieds", [0, 0]))
	var P: Dictionary = d.pieces
	_hauteur = 0.0
	for n in P:
		_hauteur = maxf(_hauteur, pieds.y - float(P[n].pose[1]))
	echelle_hanche = (pieds.y - _pivot_planche(P.cuisse_avant).y) / 165.0 if P.has("cuisse_avant") else 1.0
	squelette = Skeleton2D.new()
	squelette.name = "Squelette"
	add_child(squelette)
	# Os : position du pivot dans la planche, relative à l'os parent (aux pieds pour la racine).
	var restants := P.keys()
	while not restants.is_empty():
		var avance := false
		for n in restants.duplicate():
			var parent = P[n].get("parent")
			if parent != null and not os.has(parent):
				if not P.has(parent):
					push_warning("Rig %s : parent inconnu %s pour %s" % [perso, parent, n])
					P[n].parent = null
				continue
			var b := Bone2D.new()
			b.name = n
			b.set_autocalculate_length_and_angle(false)
			b.set_length(8.0)
			var pos := _pivot_planche(P[n])
			b.position = pos - (_pivot_planche(P[parent]) if parent != null else pieds)
			b.rest = b.transform
			(os[parent] if parent != null else squelette).add_child(b)
			os[n] = b
			repos[n] = b.position
			restants.erase(n)
			avance = true
		if not avance:
			push_error("Rig %s : boucle de parents" % perso)
			break
	# Ombre de contact (outil preparer_sprite.py) : « ombre » {fichier, pose}, posée sous tout
	# le reste, en multiplication comme les ombres des décors ; elle ne suit pas les os.
	# Hors des Light2D (light_mask 0) : en multiplication, une lampe l'éclairait comme un
	# rectangle. Le CanvasModulate, lui, s'applique quand même : compenser_ambiance().
	if typeof(d.get("ombre")) == TYPE_DICTIONARY and d.ombre.has("fichier"):
		var o := Sprite2D.new()
		o.name = "Ombre"
		o.centered = false
		o.texture = _texture(dossier.path_join(String(d.ombre.fichier)))
		o.position = _vec(d.ombre.get("pose", [0, 0])) - pieds
		o.material = Decor25D.materiau_ombre()
		o.light_mask = 0
		add_child(o)
		ombre = o
	# Pièces à plat dans l'ordre z (celles hors contrat à la fin, dans l'ordre du fichier).
	var noms: Array = ORDRE.filter(func(n): return P.has(n))
	for n in P:
		if not n in noms:
			noms.append(n)
	for n in noms:
		var s := Sprite2D.new()
		s.name = "Piece_" + n
		s.centered = false
		s.offset = -_vec(P[n].pivot)
		var tex := CanvasTexture.new()
		var f := dossier.path_join(String(P[n].fichier))
		tex.diffuse_texture = _texture(f)
		var fn := f.get_basename() + "_normal.png"
		if ResourceLoader.exists(fn) or FileAccess.file_exists(fn):
			tex.normal_texture = _texture(fn)
		s.texture = tex
		add_child(s)
		var rt := RemoteTransform2D.new()
		rt.name = "Suivi"
		rt.update_scale = true
		os[n].add_child(rt)
		s.set_meta("suivi", rt)
		pieces[n] = s
	# Variantes de kit : teinte par instance (self_modulate : les calques n'en héritent pas),
	# décalcomanies en calques enfants de leur pièce (même transformation, même visibilité).
	var teinte := Color(String(d.get("teinte", "#FFFFFF")))
	var sans_teinte: Array = d.get("sans_teinte", [])
	for n in pieces:
		if not n in sans_teinte:
			pieces[n].self_modulate = teinte
	var poses = d.get("poses_image", {})
	if typeof(poses) == TYPE_DICTIONARY:
		for g in poses:
			var pd: Dictionary = poses[g]
			var chemin := dossier.path_join(String(pd.fichier))
			if not (ResourceLoader.exists(chemin) or FileAccess.file_exists(chemin)):
				continue
			var im := Sprite2D.new()
			im.name = "Pose_" + String(g)
			im.texture = _texture(chemin)
			im.centered = false
			# Échelle du rig (px de planche par mètre, la figure faisant TAILLE_HUMAIN_M) sur celle
			# de l'image ; l'ancre au sol de l'image tombe aux pieds du rig.
			var k := (_hauteur / float(pd.get("taille_m", TAILLE_HUMAIN_M))) / float(pd.get("px_par_m", 400.0))
			var sol := _vec(pd.get("sol_px", [0, 0]))
			im.scale = Vector2(k, k)
			im.position = -sol * k
			im.visible = false
			im.set_meta("fondu_s", float(pd.get("fondu_s", 0.35)))
			var visage := _visage_de_pose(im.texture, dossier, pd)
			if visage:
				im.add_child(visage)
			add_child(im)
			images_pose[String(g)] = im
	var calques: Dictionary = d.get("calques", {})
	var heraldiques: Array = d.get("heraldique", [])
	_heraldiques.clear()
	for n in calques:
		if not pieces.has(n):
			continue
		for fichier in calques[n]:
			var c := Sprite2D.new()
			c.name = "Calque_" + String(fichier).get_basename().get_file()
			c.centered = false
			c.offset = pieces[n].offset
			var tc := CanvasTexture.new()
			var fc := dossier.path_join(String(fichier))
			tc.diffuse_texture = _texture(fc)
			var fcn := fc.get_basename() + "_normal.png"
			if ResourceLoader.exists(fcn) or FileAccess.file_exists(fcn):
				tc.normal_texture = _texture(fcn)
			c.texture = tc
			if String(fichier) in heraldiques or String(fichier).get_file() in heraldiques:
				_poser_heraldique(c, n)
			else:
				pieces[n].add_child(c)
	_gestes = _lire_gestes()
	profil = PROFIL_HUMAIN.duplicate()
	profil.merge(_gestes.get("profils", {}).get(type_rig, {}), true)
	# rig.json « profil » : réglages propres au personnage (robe longue de l'émissaire : pas courts,
	# sinon les souliers sortent sur les côtés de la robe).
	if typeof(d.get("profil")) == TYPE_DICTIONARY:
		profil.merge(d.profil, true)
	_entree = float(profil.entree_s)
	_sortie = float(profil.sortie_s)
	for g0 in _gestes.get("gestes", {}).values():
		var g := _geste_du_type(g0)
		# Toute pièce dédiée, d'un type ou d'un autre, reste cachée hors de son geste.
		for n in g0.get("montre", []) + g.get("montre", []):
			if not n in _pieces_de_geste:
				_pieces_de_geste.append(n)
		# Pièces ordinaires qu'un geste cache : à rendre visibles ensuite (les mains et la tête
		# sont reposées à chaque image par _variantes).
		for n in g.get("cache", []):
			if not n in _pieces_cachees and not n in MAINS and not VARIANTES.has(n):
				_pieces_cachees.append(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(perso))
	_souffle_phase = rng.randf() * TAU
	_phase_balancement = rng.randf() * TAU
	_rng_boucle.seed = rng.randi()
	_prochain_clignement = rng.randf_range(1.5, 4.0)
	_variantes("", "", false)
	_pieces_geste({})
	_clignement(false)


func _ready() -> void:
	# Les chemins des RemoteTransform2D ne se résolvent qu'une fois dans l'arbre.
	for n in pieces:
		var rt: RemoteTransform2D = pieces[n].get_meta("suivi")
		rt.remote_path = rt.get_path_to(pieces[n])
	if ombre:
		for c in get_tree().root.find_children("*", "CanvasModulate", true, false):
			if (c as CanvasModulate).get_canvas() == get_canvas():
				_ambiance = c as CanvasModulate
				break


## Ombre en multiplication : le CanvasModulate s'applique aussi à sa sortie, donc deux fois au
## fond ; on le compense (comme Decor25D.appliquer_rebond) pour que blanc reste neutre.
func compenser_ambiance() -> void:
	if ombre == null:
		return
	var amb := Color.WHITE
	if is_instance_valid(_ambiance) and _ambiance.visible:
		amb = _ambiance.color
	ombre.self_modulate = Color(1.0 / maxf(amb.r, 0.05), 1.0 / maxf(amb.g, 0.05), 1.0 / maxf(amb.b, 0.05))


static func _vec(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


static func _pivot_planche(p: Dictionary) -> Vector2:
	return _vec(p.pose) + _vec(p.pivot)


## Texture importée si possible, sinon lue à la volée (pièces hors res:// : aperçus, tests).
static func _texture(chemin: String) -> Texture2D:
	if ResourceLoader.exists(chemin):
		return load(chemin)
	var img := Image.load_from_file(chemin)
	return ImageTexture.create_from_image(img) if img else null


static func _lire_gestes() -> Dictionary:
	if not FileAccess.file_exists(GESTES):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(GESTES))
	return d if typeof(d) == TYPE_DICTIONARY else {}


func gestes_connus() -> Array:
	return _gestes.get("gestes", {}).keys()


## Lance un geste (nom de data/anim/gestes.json). « repos » relâche un geste tenu.
## Renvoie false si le geste est inconnu.
func jouer_geste(nom: String) -> bool:
	if images_pose.has(nom):
		_vers_pose_image(nom)
		evenement_anim.emit(StringName("geste_" + nom), perso)
		var gi: Dictionary = _gestes.get("gestes", {}).get(nom, {})
		_son_geste(nom, String(gi.get("son", "")))
		return true
	if not _pose_image.is_empty():
		_vers_pose_image("")
	var g: Dictionary = _gestes.get("gestes", {}).get(nom, {})
	if g.is_empty():
		push_warning("Rig %s : geste inconnu « %s »" % [perso, nom])
		return false
	_geste = nom
	_temps_geste = 0.0
	# Geste de déplacement (courir) : impose sa foulée, rendue au repos à la fin du geste.
	if g.has("marche"):
		_marche_geste = float(g.marche)
		marche = _marche_geste
	elif _marche_geste > 0.0:
		marche = 0.0
		_marche_geste = 0.0
	# Un nouveau geste (ou « repos ») repart de la pose courante, même si un autre était posé.
	_relancer = true
	evenement_anim.emit(StringName("geste_" + nom), perso)
	_son_geste(nom, String(g.get("son", "")))
	return true


## Fondu du rig vers l'image de pose « nom » ("" : retour au rig), avancé dans avancer() (pas
## fixe des captures compris). L'image n'est jamais retournée : sur un rig en miroir, elle
## compense le signe de l'échelle.
func _vers_pose_image(nom: String) -> void:
	if nom == _pose_image:
		return
	var nouvelle: Sprite2D = images_pose.get(nom)
	var ancienne: Sprite2D = images_pose.get(_pose_image)
	_fondu_duree = float((nouvelle if nouvelle else ancienne).get_meta("fondu_s", 0.35))
	_pose_image = nom
	if nouvelle:
		var sx := signf(scale.x if scale.x != 0.0 else 1.0)
		nouvelle.scale.x = absf(nouvelle.scale.x) * sx
		nouvelle.position.x = -absf(nouvelle.position.x) * sx
		if not nouvelle.visible:
			nouvelle.modulate.a = 0.0
			nouvelle.visible = true


func _avancer_fondu_pose(delta: float) -> void:
	if images_pose.is_empty():
		return
	var pas := delta / maxf(_fondu_duree, 0.01)
	var corps_cible := 0.0 if images_pose.has(_pose_image) else 1.0
	for g in images_pose:
		var im: Sprite2D = images_pose[g]
		if not im.visible:
			continue
		im.modulate.a = move_toward(im.modulate.a, 1.0 if g == _pose_image else 0.0, pas)
		if im.modulate.a <= 0.0 and g != _pose_image:
			im.visible = false
	for c in pieces.values():
		c.modulate.a = move_toward(c.modulate.a, corps_cible, pas)
	if ombre:
		ombre.modulate.a = move_toward(ombre.modulate.a, corps_cible, pas)


## Pose une posture de fond (nom d'un geste, de préférence « tenir ») et la prend tout de suite.
## "" ou « repos » : la figure se relève (revient au repos debout).
func prendre_posture(nom: String) -> bool:
	if nom.is_empty() or nom == "repos":
		posture = ""
		return jouer_geste("repos")
	if not _gestes.get("gestes", {}).has(nom):
		push_warning("Rig %s : posture inconnue « %s »" % [perso, nom])
		return false
	posture = nom
	return jouer_geste(nom)


## Gestes passagers en boucle (voir « boucle »), le premier après un délai tiré au hasard (déphasé
## d'une figure à l'autre).
func boucler(gestes: Array, intervalle := Vector2(9.0, 18.0)) -> void:
	boucle = gestes.filter(func(n): return _gestes.get("gestes", {}).has(String(n)))
	boucle_s = intervalle
	_prochaine_boucle = _temps + _rng_boucle.randf_range(0.3, 1.0) * boucle_s.y


## Temps avant que le geste soit lisible (posé) : l'entrée, plus la durée s'il ne se tient pas.
func duree_visible(nom: String) -> float:
	var g: Dictionary = _gestes.get("gestes", {}).get(nom, {})
	return _entree_du_geste(g) + (0.0 if g.get("tenir", false) else _duree_du_geste(g, 0.0))


## Durée tenue d'un geste : celle de son bloc propre au type (« astartes »: {"duree": …}) si
## elle existe (geste plus long à lire sur une armure), sinon celle du geste.
func _duree_du_geste(g: Dictionary, defaut := 1.0) -> float:
	var propre: Dictionary = g.get(type_rig, {})
	return float(propre.get("duree", g.get("duree", defaut)))


## Durée d'entrée : celle du profil, sauf si le geste en fixe une (« entree_s », geste lent).
func _entree_du_geste(g: Dictionary) -> float:
	return float(g.get("entree_s", _entree))


func geste_en_cours() -> String:
	return _geste


## Bruitage du geste, lancé au début (le contact tombe à la fin de l'entrée du profil) : le son
## propre au geste (Sound Designer, 30/11 : sfx_geste_<nom>, ou sfx_geste_<nom>_civil pour un
## humain) s'il existe ; sinon le repli par ampleur (céramite ample, servo fin).
func _son_geste(nom: String, ampleur: String) -> void:
	# Hors de l'arbre (joueur retiré pendant une ciné), pas de chemin absolu : pas de son.
	var son: Node = get_node_or_null(^"/root/Son") if is_inside_tree() else null
	if son == null or nom == "repos":
		return
	var specifique := nom_son_geste(nom, type_rig)
	if son.existe("sfx_" + specifique):
		son.bruitage(specifique)
		return
	if ampleur.is_empty():
		return
	if type_rig == "astartes":
		son.bruitage("geste_armure" if ampleur == "ample" else "servo")
	elif ampleur == "ample":
		son.bruitage("geste_armure")


## Nom du bruitage propre à un geste pour ce type de rig (sans le préfixe sfx_).
static func nom_son_geste(nom: String, type: String) -> String:
	return "geste_%s%s" % [nom, "" if type == "astartes" else "_civil"]


func _process(delta: float) -> void:
	avancer(delta)
	compenser_ambiance()


## Avance l'animation de delta secondes (appelée chaque image, et par les tests).
func avancer(delta: float) -> void:
	_avancer_fondu_pose(delta)
	_temps += delta
	if not _heraldiques.is_empty():
		actualiser_heraldique()
	var angles := {}
	# Respiration : le torse s'étire un peu (bras et tête suivent, portés par lui).
	var s := 0.5 + 0.5 * sin(TAU * _temps / float(profil.souffle_s) + _souffle_phase)
	s = s * s * (3.0 - 2.0 * s)
	if os.has("torse"):
		os.torse.scale = Vector2(1.0, 1.0 + float(profil.souffle) * s)
	if balancement > 0.0:
		var b := sin(TAU * _temps / maxf(balancement_s, 0.5) + _phase_balancement)
		angles["torse"] = float(angles.get("torse", 0.0)) + balancement * b
		angles["tete"] = float(angles.get("tete", 0.0)) - 0.5 * balancement * b
	# Gestes passagers en boucle, seulement au repos ou dans la posture (jamais par-dessus un autre).
	if not boucle.is_empty() and _temps >= _prochaine_boucle and marche <= 0.05:
		_prochaine_boucle = _temps + _rng_boucle.randf_range(boucle_s.x, boucle_s.y)
		if _geste == "" or _geste == posture:
			jouer_geste(String(boucle[_rng_boucle.randi() % boucle.size()]))
	# Marche : cycle des jambes et des bras, appui à chaque extrême.
	_poids_marche = move_toward(_poids_marche, 1.0 if marche > 0.05 else 0.0, delta * 5.0)
	var bob := 0.0
	if _poids_marche > 0.0:
		var avant := cos(_phase_marche)
		_phase_marche += delta * float(profil.pas_rad_s) * clampf(marche, 0.5, 1.6) * (1.0 if marche > 0.05 else 0.6)
		if signf(cos(_phase_marche)) != signf(avant) and marche > 0.05:
			_appui()
		var m := angles_marche(_phase_marche)
		for k in m:
			angles[k] = float(m[k]) * _poids_marche * float(profil.marche)
		bob = poids_marche(_phase_marche) * _poids_marche * float(profil.poids_px) / 8.0
	# Geste : la pose part de la pose courante vers celle du geste (entrée), y reste (durée, ou
	# tant qu'un geste « tenir » n'est pas relâché), puis revient au repos (sortie). Chaque
	# transition suit une courbe avec anticipation (léger contre-mouvement), dépassement à
	# l'arrivée et ease-in-out : jamais de saut, même d'un geste à l'autre.
	var g: Dictionary = _gestes.get("gestes", {}).get(_geste, {})
	_temps_geste += delta
	var actif: bool = not g.is_empty() and _geste != "repos" \
		and (g.get("tenir", false) or _temps_geste < _entree_du_geste(g) + _duree_du_geste(g))
	# Posture de fond : sous un geste passager, et cible du retour une fois le geste fini.
	var gp: Dictionary = _gestes.get("gestes", {}).get(posture, {}) if not posture.is_empty() else {}
	var sur_posture: bool = not gp.is_empty() and _geste != posture and _geste != "repos"
	var etat := "geste" if actif else ("posture" if sur_posture else "repos")
	if etat != _cible_etat or _relancer:
		_relancer = false
		var cible: Dictionary = os_du_geste(g) if actif else {}
		var bassin := bassin_du_geste(g) if actif else 0.0
		if sur_posture:
			var fond := os_du_geste(gp)
			fond.merge(cible, true)
			cible = fond
			if not (actif and (g.has("bassin_y") or g.get(type_rig, {}).has("bassin_y"))):
				bassin = bassin_du_geste(gp)
		_lancer_transition(cible, bassin, etat)
	_t_transition = minf(1.0, _t_transition + delta / (_entree_du_geste(g) if actif else _sortie))
	var f := courbe_geste(_t_transition)
	for n in _cible_geste:
		_pose_geste[n] = lerpf(float(_depart_geste.get(n, 0.0)), float(_cible_geste[n]), f)
	_bassin_y = lerpf(_depart_bassin, _cible_bassin, f)
	_poids = clampf(lerpf(_depart_poids, 1.0 if actif or sur_posture else 0.0, f), 0.0, 1.0)
	if not actif and _geste != "" and _t_transition >= 1.0:
		var fini := _geste
		if sur_posture:
			# Retour posé dans la posture : elle redevient le geste courant, sans nouvelle transition.
			_geste = posture
			_temps_geste = 0.0
			_cible_etat = "geste"
			g = gp
			actif = true
		else:
			_geste = ""
			_pose_geste.clear()
		geste_termine.emit(StringName(fini))
	for n in _pose_geste:
		angles[n] = float(angles.get(n, 0.0)) * (1.0 - _poids) + _pose_geste[n]
	# Oscillation d'un geste (rire : épaules secouées), pondérée par la présence du geste.
	# [amplitude, fréquence] ou plusieurs paires à la suite : des fréquences sans rapport simple
	# donnent un mouvement irrégulier (graver à la main).
	# Le bloc propre au type peut porter la sienne (viser : bras tendus de l'Astartes).
	var osc: Dictionary = (g.get(type_rig, {}).get("oscillation", g.get("oscillation", {})) if g.get(type_rig) is Dictionary else g.get("oscillation", {})) if actif else {}
	for n in osc:
		var o: Array = osc[n]
		var v := 0.0
		for i in range(0, o.size() - 1, 2):
			v += float(o[i]) * sin(TAU * float(o[i + 1]) * _temps_geste)
		angles[n] = float(angles.get(n, 0.0)) + v * _poids
	angles["tete"] = float(angles.get("tete", 0.0)) + regard_deg
	for c in ["avant", "arriere"]:
		angles["epauliere_" + c] = -float(angles.get("bras_" + c, 0.0)) * (1.0 - EPAULIERE_SUIT)
	for n in os:
		var base: String = VARIANTES.get(n, n)
		os[n].rotation = deg_to_rad(float(angles.get(base, 0.0))) * sens
		os[n].position = repos[n]
	for racine in squelette.get_children():
		racine.position = repos[String(racine.name)] + Vector2(0, bob + _bassin_y)
	# Pièces et variantes : celles du geste, ou de la posture pendant le retour vers elle.
	var gv: Dictionary = g if actif else (gp if sur_posture else {})
	var montre: bool = not gv.is_empty() and _poids > 0.5
	_variantes(String(gv.get("main", "")) if montre else "", String(gv.get("tete", "")) if montre else "",
		montre and gv.get("casque", "") == "main")
	_pieces_geste(_geste_du_type(gv) if montre else {})
	# Clignement : 0,12 s toutes les 2 à 6 s.
	if _temps >= _prochain_clignement and _fin_clignement < 0.0:
		_fin_clignement = _temps + 0.12
		_clignement(true)
	elif _fin_clignement >= 0.0 and _temps >= _fin_clignement:
		_fin_clignement = -1.0
		_prochain_clignement = _temps + randf_range(2.0, 6.0)
		_clignement(false)


## Fige la pose courante comme départ d'une transition vers « cible » (os -> degrés).
func _lancer_transition(cible: Dictionary, bassin_y: float, etat: String) -> void:
	_depart_geste = _pose_geste.duplicate()
	_cible_geste = {}
	for n in _pose_geste:
		_cible_geste[n] = 0.0
	for n in cible:
		_cible_geste[n] = float(cible[n])
		if not _pose_geste.has(n):
			_pose_geste[n] = 0.0
	_depart_bassin = _bassin_y
	_cible_bassin = bassin_y
	_depart_poids = _poids
	_t_transition = 0.0
	_cible_etat = etat


## Courbe des gestes (« back » ease-in-out adouci) : part en arrière d'environ 4 %, dépasse
## d'environ 4 % avant de se poser. u et le résultat vont de 0 à 1.
static func courbe_geste(u: float) -> float:
	const C2 := 1.0 * 1.525
	var x := clampf(u, 0.0, 1.0) * 2.0
	if x < 1.0:
		return x * x * ((C2 + 1.0) * x - C2) / 2.0
	x -= 2.0
	return (x * x * ((C2 + 1.0) * x + C2) + 2.0) / 2.0


## Angles de la marche à la phase phi (degrés, négatif = vers l'avant).
static func angles_marche(phi: float) -> Dictionary:
	var s := sin(phi)
	var c := cos(phi)
	var a := {
		"cuisse_avant": -22.0 * s, "cuisse_arriere": 22.0 * s,
		"jambe_avant": 32.0 * maxf(0.0, c), "jambe_arriere": 32.0 * maxf(0.0, -c),
		"bras_avant": 15.0 * s, "bras_arriere": -15.0 * s,
		"avant_bras_avant": -8.0 - 6.0 * maxf(0.0, -s), "avant_bras_arriere": -8.0 - 6.0 * maxf(0.0, s),
		# Épaules en opposition du bassin : le bassin suit la jambe avant, le torse contre.
		"bassin": 2.5 * s, "torse": -2.0 - 4.5 * s, "tete": 2.0 * s,
	}
	a["pied_avant"] = -0.6 * (a.cuisse_avant + a.jambe_avant)
	a["pied_arriere"] = -0.6 * (a.cuisse_arriere + a.jambe_arriere)
	return a


## Poids de la marche : le bassin descend au contact du pied (px source, + = vers le bas),
## remonte au passage de la jambe.
static func poids_marche(phi: float) -> float:
	var s := absf(sin(phi))
	return 8.0 * s * s * s - 3.0


## Voile noir de la scène (ChapitreJouable) : les pas s'éteignent avec l'image pendant un fondu au
## noir, et se taisent sous le noir complet (QA 01/12 : pas de Vaskar entendus jusqu'au carton).
static var voile: CanvasItem


## Gain (0 à 1) des pas selon le voile noir : 1 sans voile, 0 sous le noir.
static func gain_pas() -> float:
	if not is_instance_valid(voile) or not voile.is_visible_in_tree():
		return 1.0
	return clampf(1.0 - voile.modulate.a, 0.0, 1.0)


func _appui() -> void:
	evenement_anim.emit(&"pas", perso)
	# Hors de l'arbre (joueur retiré pendant une ciné), pas de chemin absolu : pas de son.
	var son: Node = get_node_or_null(^"/root/Son") if is_inside_tree() else null
	var g := gain_pas()
	if son and g > 0.05:
		son.bruitage("pas_armure" if type_rig == "astartes" else "pas_civil", linear_to_db(g))


## Angles d'un geste pour ce rig : ceux du geste, remplacés par son bloc propre au type
## (« astartes »: {"os": …}) s'il existe, sinon réduits par l'ampleur du profil.
func os_du_geste(g: Dictionary) -> Dictionary:
	var propre: Dictionary = g.get(type_rig, {})
	# Vue gauche : bloc « <type>_gauche » (main_epaule : le bras vers le voisin est bras_arriere,
	# celui de devant passe derrière le torse). Angles dans la convention des autres vues.
	if sens < 0.0:
		var gauche: Dictionary = g.get(type_rig + "_gauche", {})
		if gauche.has("os"):
			return gauche.os
	if propre.has("os"):
		return propre.os
	var k := float(profil.gestes)
	var r := {}
	for n in g.get("os", {}):
		r[n] = float(g.os[n]) * k
	return r


## Geste vu par ce type de rig : son bloc propre (« astartes ») peut remplacer les pièces
## montrées et cachées (Astartes : « montrer » avec le bras arrière, bras_tendu_arriere).
func _geste_du_type(g: Dictionary) -> Dictionary:
	var propre: Dictionary = g.get(type_rig, {})
	if not propre.has("montre") and not propre.has("cache"):
		return g
	var r := g.duplicate()
	for cle in ["montre", "cache"]:
		if propre.has(cle):
			r[cle] = propre[cle]
	return r


## Descente du bassin d'un geste : celle du bloc propre au type, sinon celle du geste à
## l'échelle de la hanche du personnage.
func bassin_du_geste(g: Dictionary) -> float:
	var propre: Dictionary = g.get(type_rig, {})
	if propre.has("bassin_y"):
		return float(propre.bassin_y)
	return float(g.get("bassin_y", 0.0)) * echelle_hanche


## Calque héraldique : un nœud porteur centré sur la marque (centre de ses pixels opaques), qui se
## retourne seul ; la position de la marque est gardée en coordonnées relatives à sa pièce.
func _poser_heraldique(c: Sprite2D, piece: String) -> void:
	var img: Image = null
	var diffuse: Texture2D = c.texture
	if c.texture is CanvasTexture:
		diffuse = (c.texture as CanvasTexture).diffuse_texture
	if diffuse:
		img = diffuse.get_image()
	var zone := img.get_used_rect() if img else Rect2i()
	var taille := Vector2(img.get_size()) if img else Vector2.ONE
	var centre := Vector2(zone.position) + Vector2(zone.size) / 2.0
	var porteur := Node2D.new()
	porteur.name = "Heraldique_" + c.name.trim_prefix("Calque_")
	c.offset = Vector2.ZERO
	c.position = -centre
	porteur.add_child(c)
	var h := {"noeud": porteur, "piece": piece, "centre_uv": centre / taille, "taille": taille}
	_heraldiques.append(h)
	_placer_heraldique(h, piece, false)


func _placer_heraldique(h: Dictionary, piece: String, miroir: bool) -> void:
	var hote: Sprite2D = pieces.get(piece)
	if hote == null:
		return
	var porteur: Node2D = h.noeud
	if porteur.get_parent() != hote:
		if porteur.get_parent():
			porteur.get_parent().remove_child(porteur)
		hote.add_child(porteur)
	var t_hote := hote.texture.get_size() if hote.texture else Vector2(h.taille)
	var uv: Vector2 = h.centre_uv
	# Sur l'épaulière opposée, la marque prend la place symétrique (le corps est retourné).
	if piece != h.piece:
		uv.x = 1.0 - uv.x
	porteur.position = hote.offset + uv * t_hote
	porteur.scale = Vector2(-1.0 if miroir else 1.0, 1.0)


## Contre-retourne les marques quand le rig est vu en miroir (échelle globale négative en x).
func actualiser_heraldique() -> void:
	var miroir := get_global_transform().determinant() < 0.0
	if miroir == _miroir_heraldique:
		return
	_miroir_heraldique = miroir
	for h in _heraldiques:
		var cible: String = PAIRES_HERALDIQUE.get(h.piece, h.piece) if miroir else String(h.piece)
		_placer_heraldique(h, cible, miroir)


## Réaffiche la tête selon casque_porte (au repos).
func actualiser_casque() -> void:
	_variantes("", "", false)


func _variantes(main: String, tete: String, casque_tenu: bool) -> void:
	var voulu := "main_avant" + ("_" + main if not main.is_empty() else "")
	if not pieces.has(voulu):
		voulu = "main_avant"
	for n in MAINS:
		if pieces.has(n):
			pieces[n].visible = n == voulu
	# Sans casque_main (rigs provisoires de l'ép. 2), le casque reste sur la tête : la tête nue
	# d'un autre personnage ne doit jamais apparaître.
	casque_tenu = casque_tenu and pieces.has("casque_main")
	var casque := casque_porte and not casque_tenu and pieces.has("tete_casque")
	var face: bool = tete == "face" and pieces.has("tete_face") and not casque
	# Autre tête du geste (« tete »: "regard_avant" → pièce tete_regard_avant), à la place de tete.
	var autre := "tete_" + tete if not tete.is_empty() and not face and not casque \
			and pieces.has("tete_" + tete) else ""
	if pieces.has("tete"):
		pieces.tete.visible = not face and not casque and autre.is_empty()
	for n in TETES_AUTRES:
		if pieces.has(n):
			pieces[n].visible = n == autre
	if pieces.has("tete_face"):
		pieces.tete_face.visible = face
	if pieces.has("tete_casque"):
		pieces.tete_casque.visible = casque
	_clignement(_fin_clignement >= 0.0)


## Pièces dédiées (bras croisés, bras tendu, arme levée) : montrées pendant leur geste, à la
## place des pièces « cache ». La bascule se fait à mi-transition, là où la courbe du geste va
## le plus vite : le changement de pièce passe inaperçu. Sans la pièce livrée, le geste garde
## le rig ordinaire.
func _pieces_geste(g: Dictionary) -> void:
	var montre: Array = g.get("montre", []).filter(func(n): return pieces.has(n))
	for n in _pieces_cachees:
		if pieces.has(n):
			pieces[n].visible = true
	for n in _pieces_de_geste:
		if pieces.has(n):
			pieces[n].visible = n in montre
	if not montre.is_empty():
		for n in g.get("cache", []):
			if pieces.has(n):
				pieces[n].visible = false


func _clignement(ferme: bool) -> void:
	var face: bool = pieces.has("tete_face") and pieces.tete_face.visible
	var nue: bool = not pieces.has("tete_casque") or not pieces.tete_casque.visible
	ferme = ferme and nue
	if pieces.has("yeux_fermes"):
		pieces.yeux_fermes.visible = ferme and not face
	if pieces.has("yeux_fermes_face"):
		pieces.yeux_fermes_face.visible = ferme and face


## Hauteur de la figure au repos (px source), pour l'échelle en jeu.
func hauteur() -> float:
	return _hauteur


## « masque_visage » d'une image de pose (même cadre, blanc = visage) : calque du visage seul,
## posé sur l'image, que l'intégration sort de l'accord os comme la pièce tête (DA 02/12, Vaskar
## accroupi ; pas d'exclusion par teinte, qui prendrait les ors et le cuir).
static func _visage_de_pose(tex: Texture2D, dossier: String, pd: Dictionary) -> Sprite2D:
	if not pd.has("masque_visage") or tex == null:
		return null
	var chemin := dossier.path_join(String(pd.masque_visage))
	if not (ResourceLoader.exists(chemin) or FileAccess.file_exists(chemin)):
		return null
	var img := tex.get_image()
	var m := (_texture(chemin) as Texture2D).get_image()
	if img == null or m == null:
		return null
	img = img.duplicate()
	m = m.duplicate()
	for im in [img, m]:
		if im.is_compressed():
			im.decompress()
		im.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	if m.get_size() != img.get_size():
		m.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_BILINEAR)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var k := m.get_pixel(x, y)
			c.a *= k.r * k.a
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var v := Sprite2D.new()
	v.name = "Visage"
	v.texture = ImageTexture.create_from_image(img)
	v.centered = false
	v.set_meta("visage", true)
	return v
