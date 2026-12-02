class_name BoiteDialogue
extends Control
## Affiche un LecteurDialogue : nom, réplique en machine à écrire, menu de choix.
##
## La boîte ne sait rien des cinés : chaque commande (@…) est émise par le signal `commande`.
## La scène l'exécute puis appelle reprendre().

signal commande(nom: String, args: Array)
signal fini
## Chaque réplique ou choix affiché (régie des gros plans).
signal evenement(e: Dictionary)
## Choix minuté : émis à l'ouverture (secondes entières restantes) puis à chaque seconde
## écoulée, jusqu'à 1. Sert au son (tic) et à tout effet calé sur la barre de temps.
signal delai_seconde(restant: int)
## Choix minuté : émis quand le temps est écoulé sans réponse (le silence).
signal delai_expire
## Choix minuté : une pulsation du battement sourd (son et trait de temps). Les pulsations
## accélèrent de BATTEMENT_LENT à BATTEMENT_RAPIDE (s) ; intensite va de 0 (début) à 1 (fin).
signal battement(intensite: float)

const BATTEMENT_LENT := 1.0
const BATTEMENT_RAPIDE := 0.35
## Plaque : marges latérales et bas (1080p), hauteur ; le cartouche du nom chevauche le bord haut.
const MARGE_X := 160.0
const MARGE_BAS := 40.0
## Hauteur minimale : deux lignes (aucune réplique de l'ép. 1 ne dépasse 100 caractères, relecture
## Narrative v2) ; la plaque grandit vers le haut au besoin (choix).
const HAUTEUR := 168.0
const CHEVAUCHEMENT := 24.0
## Disposition « haut » : la plaque se pose en haut de l'écran (le cartouche reste à cheval).
const MARGE_HAUT := 56.0
## Mode nu (narration, disposition « discrete ») : pas de plaque, texte centré sur un voile bas,
## sous un filet — losange — filet. Largeur du texte : 1920 − 2 × MARGE_X_NUE.
const MARGE_X_NUE := 330.0
const VOILE := 470.0
const VOILE_NU := 300.0
const DISPOSITIONS := ["bas", "haut", "discrete"]

## Disposition de la scène (clé « boite » d'une mise en scène du fichier jeu, GD 02/12) :
##   bas      : plaque en bas (défaut) ; la narration seule passe en mode nu ;
##   haut     : plaque en haut de l'écran, quand le bas de l'image porte l'action ;
##   discrete : cinés dirigées, toutes les répliques en mode nu (nom en tête, en or).
## Les choix gardent toujours la plaque.
var disposition := "bas":
	set(v):
		disposition = v if v in DISPOSITIONS else "bas"
		if is_node_ready():
			_disposer()

@export var caracteres_par_seconde := 45.0

var lecteur: LecteurDialogue
var _nom: Label
var _vox: Label
var _cartouche: PlaqueSchisme
var _texte: RichTextLabel
var _choix: VBoxContainer
var _panneau: PlaqueSchisme
## Voile sombre derrière la boîte (lisibilité sur les fonds clairs, retour DA du 27/11).
var _voile: TextureRect
var _en_attente := false
## Choix minuté : temps restant (s) ; la barre se vide, puis le lecteur expire.
var _delai_restant := 0.0
var _delai_total := 0.0
var _trait: TraitTemps
var _prochain_battement := 0.0
## Indicateur « continuer » (chevron d'or qui descend en boucle) quand la réplique est affichée.
var _suite: Chevron
var _clignote := 0.0
## Type de l'événement précédent : un choix qui suit une réplique la garde au-dessus des options.
var _precedent := ""
## Ligne affichée sans plaque (mode nu).
var _nu := false
var _degrade_voile: GradientTexture2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile = TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.04, 0.035, 0.03, 0.62)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 128
	_voile.texture = gt
	_degrade_voile = gt
	_voile.stretch_mode = TextureRect.STRETCH_SCALE
	_voile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_voile.offset_top = -470
	add_child(_voile)
	_panneau = PlaqueSchisme.new(PlaqueSchisme.Forme.PLAQUE, Vector4(64, 40, 64, 26))
	_panneau.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panneau.offset_top = -(MARGE_BAS + HAUTEUR)
	_panneau.offset_left = MARGE_X
	_panneau.offset_right = -MARGE_X
	_panneau.offset_bottom = -MARGE_BAS
	# Un choix à quatre options (et son fil de temps) dépasse la hauteur : la plaque grandit vers le haut.
	_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Plaque presque opaque : le décor (silhouettes du premier plan) ne doit pas transparaître.
	_panneau.opacite = 0.94
	add_child(_panneau)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	_panneau.add_child(vb)
	_texte = RichTextLabel.new()
	_texte.fit_content = true
	_texte.bbcode_enabled = true
	_texte.scroll_active = false
	_texte.add_theme_font_override("normal_font", StyleSchisme.texte())
	_texte.add_theme_font_override("italics_font", StyleSchisme.italique())
	_texte.add_theme_font_size_override("normal_font_size", 33)
	_texte.add_theme_font_size_override("italics_font_size", 33)
	_texte.add_theme_font_size_override("bold_font_size", 33)
	_texte.add_theme_font_size_override("bold_italics_font_size", 33)
	_texte.add_theme_color_override("default_color", StyleSchisme.TEXTE)
	_texte.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_texte.add_theme_constant_override("shadow_offset_y", 1)
	_texte.add_theme_constant_override("shadow_offset_x", 0)
	_texte.add_theme_constant_override("line_separation", 4)
	# Les lignes sont coupées sur le texte entier : un mot ne saute pas de ligne en s'écrivant.
	_texte.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_texte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_texte)
	_choix = VBoxContainer.new()
	_choix.add_theme_constant_override("separation", 0)
	vb.add_child(_choix)
	_trait = TraitTemps.new()
	_trait.custom_minimum_size.y = 16
	_trait.hide()
	vb.add_child(_trait)
	_suite = Chevron.new()
	# Dans le coin bas droit de la plaque, à l'intérieur du double filet (placé dans _process).
	_suite.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_suite.size = Vector2(28, 26)
	_suite.hide()
	add_child(_suite)
	# Cartouche du locuteur, à cheval sur le bord haut de la plaque.
	_cartouche = PlaqueSchisme.new(PlaqueSchisme.Forme.CARTOUCHE, Vector4(26, 4, 30, 4))
	_cartouche.opacite = 1.0
	_cartouche.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_cartouche.offset_left = MARGE_X + 60.0
	_cartouche.offset_bottom = -(MARGE_BAS + HAUTEUR - CHEVAUCHEMENT)
	_cartouche.offset_top = _cartouche.offset_bottom - 46.0
	_cartouche.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cartouche.custom_minimum_size.y = 46
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	_cartouche.add_child(hb)
	var los := StyleSchisme.Losange.new()
	los.plein = true
	hb.add_child(los)
	_nom = StyleSchisme.label("", StyleSchisme.titre(600), 25, StyleSchisme.OR_CLAIR, 0.14)
	_nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(_nom)
	_vox = StyleSchisme.label("VOX", StyleSchisme.titre(500), 17, StyleSchisme.OR_TERNI, 0.2)
	_vox.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vox.hide()
	hb.add_child(_vox)
	_cartouche.hide()
	add_child(_cartouche)
	_disposer()
	hide()


func lancer(l: LecteurDialogue, noeud := "debut") -> void:
	lecteur = l
	# Un choix minuté interrompu (dialogue relancé) ne laisse pas sa mèche allumée.
	_arreter_delai()
	show()
	lecteur.demarrer(noeud)
	_suivant()


## La scène a fini d'exécuter la commande : on continue.
func reprendre() -> void:
	if _en_attente:
		_en_attente = false
		_montrer_plaque(true)
		_suivant()


func _process(delta: float) -> void:
	# Le cartouche suit le bord haut de la plaque, qui grandit vers le haut.
	_cartouche.position.y = _panneau.position.y - _cartouche.size.y + CHEVAUCHEMENT
	# Chevron : coin bas droit de la plaque, ou centré sous le texte en mode nu.
	var fin_p := _panneau.position + _panneau.size
	_suite.position = Vector2(_panneau.position.x + _panneau.size.x / 2.0 - 14.0, fin_p.y + 2.0) \
		if _nu else fin_p + Vector2(-80, -56)
	if _delai_total > 0.0:
		var avant := ceili(_delai_restant)
		_delai_restant -= delta
		var ecoule := 1.0 - maxf(_delai_restant, 0.0) / _delai_total
		_trait.reste = 1.0 - ecoule
		var apres := ceili(_delai_restant)
		if apres < avant and apres >= 1:
			delai_seconde.emit(apres)
		_prochain_battement -= delta
		if _prochain_battement <= 0.0 and _delai_restant > 0.0:
			_prochain_battement = lerpf(BATTEMENT_LENT, BATTEMENT_RAPIDE, ecoule)
			_trait.pulser()
			battement.emit(ecoule)
		if _delai_restant <= 0.0:
			_arreter_delai()
			delai_expire.emit()
			lecteur.expirer()
			_suivant()
			return
	if visible and _texte.visible_ratio < 1.0:
		var n := maxi(_texte.get_total_character_count(), 1)
		_texte.visible_ratio = minf(1.0, _texte.visible_ratio + delta * caracteres_par_seconde / n)
	var attend_suite := visible and not _en_attente and _choix.get_child_count() == 0 \
		and _texte.visible_ratio >= 1.0 and not _texte.text.is_empty()
	_clignote = _clignote + delta if attend_suite else 0.0
	_suite.visible = attend_suite
	_suite.temps = _clignote


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _en_attente:
		return
	if _choix.get_child_count() > 0:
		_selection_initiale(event)
		return
	if event.is_action_pressed("avancer"):
		get_viewport().set_input_as_handled()
		if _texte.visible_ratio < 1.0:
			_texte.visible_ratio = 1.0
		else:
			_suivant()


func _suivant() -> void:
	for b in _choix.get_children():
		b.queue_free()
	var e := lecteur.avancer()
	if e.type == "replique" or e.type == "choix":
		evenement.emit(e)
	var precedent := _precedent
	_precedent = e.type
	match e.type:
		"replique":
			_nu = BoiteDialogue.ligne_nue(e, disposition)
			_disposer()
			_poser_nom(e)
			_texte.text = BoiteDialogue.texte_affiche(e)
			if _nu and not e.personnage.is_empty():
				_texte.text = BoiteDialogue.nom_en_tete(e) + _texte.text
			# Narration (sans locuteur) : italique gris chaud ; répliques et vox : texte clair.
			_texte.add_theme_color_override("default_color",
				StyleSchisme.NARRATION if e.personnage.is_empty() else StyleSchisme.TEXTE)
			_texte.visible_ratio = 0.0
		"choix":
			# La question est la réplique précédente : elle reste au-dessus des options (relecture
			# Narrative v2). Après une commande ou une narration lointaine, le menu s'affiche seul.
			if precedent != "replique":
				_nom.text = ""
				_cartouche.hide()
				_texte.text = ""
			# Le choix reprend toujours la plaque ; la question nue y garde son nom en tête.
			_nu = false
			_disposer()
			_cartouche.visible = not _nom.text.is_empty() and _panneau.visible \
				and not _texte.text.begins_with("[font")
			_texte.visible_ratio = 1.0
			for o in e.options:
				var b := OptionChoix.new()
				b.text = BoiteDialogue.typographie(o.texte)
				b.pressed.connect(_choisir.bind(o.index))
				_choix.add_child(b)
			# Aucune option présélectionnée : le silence reste un vrai choix, et un appui
			# réflexe sur Entrée ne choisit rien. La première direction sélectionne.
			get_viewport().gui_release_focus()
			if e.delai > 0.0:
				_delai_total = e.delai
				_delai_restant = e.delai
				_prochain_battement = 0.0
				_trait.reste = 1.0
				_trait.show()
				delai_seconde.emit(ceili(e.delai))
		"commande":
			_en_attente = true
			_montrer_plaque(false)
			commande.emit(e.nom, e.args)
		"fin":
			hide()
			fini.emit()


const SUFFIXE_VOX := ", au vox"


## « FRÈRE 1 » → « Frère » (numéro caché) ; au vox : « Dremm, au vox » (relecture Narrative v2).
static func nom_affiche(e: Dictionary) -> String:
	if e.personnage.is_empty():
		return ""
	var brut := RegEx.create_from_string("\\s+[0-9]+$").sub(String(e.personnage).strip_edges(), "")
	var n: String = brut.substr(0, 1) + brut.substr(1).to_lower()
	return n + SUFFIXE_VOX if e.humeur == "vox" else n


## Typographie française à l'affichage : espace insécable avant ? ! : ; et à l'intérieur des
## guillemets. (Espace insécable normale U+00A0 : Cinzel et EB Garamond n'ont pas la fine U+202F.)
static func typographie(t: String) -> String:
	const ESP := "\u00A0"
	var r := RegEx.create_from_string("([^\\s?!:;\u00A0«])[ \u00A0\u202F]?([?!:;»])")
	t = r.sub(t, "$1" + ESP + "$2", true)
	t = RegEx.create_from_string("«[ \u00A0\u202F]?").sub(t, "«" + ESP, true)
	return t


func _poser_nom(e: Dictionary) -> void:
	var vox: bool = e.humeur == "vox"
	var n := BoiteDialogue.nom_affiche(e)
	_nom.text = n.trim_suffix(SUFFIXE_VOX) if vox else n
	_vox.visible = vox
	_cartouche.visible = not n.is_empty() and _panneau.visible and not _nu
	# Le cartouche se recale sur la largeur du nom.
	_cartouche.reset_size()


func _montrer_plaque(v: bool) -> void:
	_panneau.visible = v
	_voile.visible = v
	_cartouche.visible = v and not _nom.text.is_empty() and not _nu


## Ligne sans plaque : la narration (ni locuteur ni vox), ou toute réplique en disposition discrète.
static func ligne_nue(e: Dictionary, dispo: String) -> bool:
	return dispo == "discrete" or (e.personnage.is_empty() and e.humeur != "vox")


## Nom du locuteur en tête d'une ligne nue : capitales Cinzel 26 px en or terni, interlettrage
## +0,08 em, sans fond ni cadre (DA 02/12).
static func nom_en_tete(e: Dictionary) -> String:
	return "[font name=%s glyph_spacing=2][font_size=26][color=#%s]%s[/color][/font_size][/font]\u00A0\u00A0 " % [
		StyleSchisme.POLICE_TITRE, StyleSchisme.OR_TERNI.to_html(false), nom_affiche(e).to_upper()]


## Pose la plaque (ou le mode nu), le voile et l'alignement selon la disposition et la ligne.
func _disposer() -> void:
	var haut := disposition == "haut"
	var bord := 0.0 if haut else 1.0
	var mx := MARGE_X_NUE if _nu else MARGE_X
	_panneau.anchor_left = 0.0
	_panneau.anchor_right = 1.0
	_panneau.anchor_top = bord
	_panneau.anchor_bottom = bord
	_panneau.offset_left = mx
	_panneau.offset_right = -mx
	# Mode nu : hauteur du seul texte ; plaque : deux lignes au moins, qui grandit au besoin.
	var h := 0.0 if _nu else HAUTEUR
	if haut:
		_panneau.grow_vertical = Control.GROW_DIRECTION_END
		_panneau.offset_top = MARGE_HAUT
		_panneau.offset_bottom = MARGE_HAUT + h
	else:
		_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_panneau.offset_bottom = -MARGE_BAS
		_panneau.offset_top = -(MARGE_BAS + h)
	_panneau.nue = _nu
	_panneau.filet_en_bas = haut
	var sb := _panneau.get_theme_stylebox("panel") as StyleBoxEmpty
	if _nu:
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 4 if haut else 24
		sb.content_margin_bottom = 24 if haut else 4
	else:
		sb.content_margin_left = 64
		sb.content_margin_right = 64
		sb.content_margin_top = 40
		sb.content_margin_bottom = 26
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _nu else HORIZONTAL_ALIGNMENT_LEFT
	# Voile : du côté de la plaque, plus court en mode nu.
	var hv := VOILE_NU if _nu else VOILE
	_voile.anchor_top = bord
	_voile.anchor_bottom = bord
	_voile.offset_top = 0.0 if haut else -hv
	_voile.offset_bottom = hv if haut else 0.0
	_degrade_voile.fill_from = Vector2(0, 1) if haut else Vector2(0, 0)
	_degrade_voile.fill_to = Vector2(0, 0) if haut else Vector2(0, 1)
	if _nu:
		_cartouche.hide()


static func texte_affiche(e: Dictionary) -> String:
	var t := typographie(e.texte)
	return "[i]%s[/i]" % t if e.personnage.is_empty() or e.humeur == "vox" else t


func _arreter_delai() -> void:
	_delai_total = 0.0
	_trait.hide()


## Tant qu'aucune option n'a le focus, la première direction (touches ou stick) en
## sélectionne une : la première vers le bas, la dernière vers le haut.
func _selection_initiale(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() != null:
		return
	var bas := event.is_action_pressed("ui_down") or event.is_action_pressed("bas") \
		or event.is_action_pressed("ui_right") or event.is_action_pressed("droite")
	var haut := event.is_action_pressed("ui_up") or event.is_action_pressed("haut") \
		or event.is_action_pressed("ui_left") or event.is_action_pressed("gauche")
	if not (bas or haut):
		return
	get_viewport().set_input_as_handled()
	var i := 0 if bas else _choix.get_child_count() - 1
	(_choix.get_child(i) as Button).grab_focus()


## Trait fin qui se consume sous les options du choix minuté, des deux bouts vers le centre,
## avec une braise à chaque extrémité qui s'avive à chaque battement.
class TraitTemps extends Control:
	## Ambre, pas orange vif ; trait de 2 px et petites braises (DA 02/12).
	const BRAISE := Color("#E0A64B")
	const TRAIT := Color("#E6D3A4")
	var reste := 1.0:
		set(v):
			reste = clampf(v, 0.0, 1.0)
			queue_redraw()
	var _pouls := 0.0

	func pulser() -> void:
		_pouls = 1.0

	func _process(delta: float) -> void:
		if _pouls > 0.0:
			_pouls = maxf(0.0, _pouls - delta * 4.0)
			queue_redraw()

	func _draw() -> void:
		var y := size.y / 2.0
		var demi := size.x / 2.0 * reste
		var a := Vector2(size.x / 2.0 - demi, y)
		var b := Vector2(size.x / 2.0 + demi, y)
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(StyleSchisme.OR_TERNI, 0.3), 1.0)
		if reste <= 0.0:
			return
		draw_line(a, b, Color(TRAIT, 0.85 + 0.15 * _pouls), 2.0 + 1.0 * _pouls)
		for p in [a, b]:
			draw_circle(p, 6.0 + 3.0 * _pouls, Color(BRAISE, 0.2 + 0.2 * _pouls))
			draw_circle(p, 2.8 + 1.2 * _pouls, BRAISE)


func _choisir(index: int) -> void:
	_arreter_delai()
	lecteur.choisir(index)
	_suivant()


## Option d'un choix : texte en Garamond, losange vide qui s'emplit d'or au focus, filet et
## reflet chaud sous l'option focalisée (maquette v0.1, écran 3).
class OptionChoix extends Button:
	static var _reflet: StyleBoxTexture
	var _vide := StyleBoxEmpty.new()

	func _init() -> void:
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Texte des options aligné sur celui des répliques ; le losange est dans la marge de la plaque.
		_vide.content_margin_left = 0
		_vide.content_margin_right = 18
		_vide.content_margin_top = 9
		_vide.content_margin_bottom = 11
		for etat in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(etat, _vide)
		add_theme_font_override("font", StyleSchisme.texte())
		add_theme_font_size_override("font_size", 31)
		add_theme_color_override("font_color", StyleSchisme.OPTION)
		add_theme_color_override("font_hover_color", StyleSchisme.TEXTE)
		add_theme_color_override("font_focus_color", StyleSchisme.MARBRE)
		add_theme_color_override("font_pressed_color", StyleSchisme.MARBRE)
		add_theme_color_override("font_hover_pressed_color", StyleSchisme.MARBRE)
		focus_entered.connect(_focus.bind(true))
		focus_exited.connect(_focus.bind(false))
		mouse_entered.connect(func(): grab_focus())

	## Reflet chaud sous le texte, qui s'éteint vers la droite : posé en fond (normal, hover).
	static func reflet() -> StyleBoxTexture:
		if _reflet == null:
			var g := Gradient.new()
			g.colors = PackedColorArray([Color(0.227, 0.188, 0.133, 0.55), Color(0.227, 0.188, 0.133, 0.0)])
			g.offsets = PackedFloat32Array([0.0, 0.7])
			var t := GradientTexture2D.new()
			t.gradient = g
			t.width = 256
			t.height = 4
			_reflet = StyleBoxTexture.new()
			_reflet.texture = t
			_reflet.content_margin_left = 0
			_reflet.expand_margin_left = 44
			_reflet.content_margin_right = 18
			_reflet.content_margin_top = 9
			_reflet.content_margin_bottom = 11
		return _reflet

	func _focus(f: bool) -> void:
		for etat in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(etat, reflet() if f else _vide)
		queue_redraw()

	func _draw() -> void:
		var f := has_focus()
		var cy := size.y / 2.0
		if f:
			var largeur := minf(size.x * 0.6, get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x + 20)
			draw_line(Vector2(-36, size.y - 3), Vector2(largeur, size.y - 3), StyleSchisme.OR_TERNI, 1.0)
		var c := Vector2(-26, cy)
		var r := 6.4
		var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		if f:
			draw_circle(c, r * 1.9, Color(StyleSchisme.OR_CLAIR, 0.18))
			draw_colored_polygon(pts, StyleSchisme.OR_CLAIR)
		else:
			pts.append(pts[0])
			draw_polyline(pts, Color(StyleSchisme.OR_TERNI, 0.75), 1.0, true)


## Indicateur de suite : chevron d'or double qui descend de 4 px et remonte (1,2 s), sans clignoter.
class Chevron extends Control:
	var temps := 0.0:
		set(v):
			temps = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var dy := 4.0 * (0.5 - 0.5 * cos(TAU * temps / 1.2))
		var o := Vector2(0, dy)
		draw_polyline(PackedVector2Array([o + Vector2(3, 4), o + Vector2(14, 15), o + Vector2(25, 4)]), StyleSchisme.OR_CLAIR, 2.4, true)
		draw_polyline(PackedVector2Array([o + Vector2(8, 4), o + Vector2(14, 10), o + Vector2(20, 4)]), StyleSchisme.OR_TERNI, 1.4, true)
