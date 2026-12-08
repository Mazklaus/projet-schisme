class_name IntegrationFigure
extends Node
## Fait tenir un rig de personnage (RigPersonnage) dans l'image d'un décor peint (retours GD 30/11) :
## 1. échelle : taille réelle (1,70 m humain, 2,45 m Astartes) mise en perspective à la position
##    des pieds, depuis la caméra du JSON du décor (hauteur_m, point_de_fuite_px) ;
## 2. lumière : la figure prend la luminosité et la teinte du décor peint autour d'elle (carte
##    d'ambiance du décor), compensée du CanvasModulate comme les calques peints, et reçoit les
##    Light2D de la scène sur ses normales, avec un liseré du côté de la source ;
## 3. ombres : ombre de contact (celle du rig.json, sinon une tache) et ombre portée allongée vers
##    la caméra quand une source est derrière elle.
## Nœud enfant du rig (« Integration ») ; le rig garde son signe d'échelle (miroir).

## Astartes en Mk II : 2,45 m (GD 30/11), comme les figures peintes de CA1 ; humain 1,70 m.
const TAILLE_M := {"humain": 1.70, "astartes": 2.45}
## Luminance de référence d'une pièce peinte en albédo (éclairage plat) : à cette luminance de
## décor, la figure garde ses couleurs.
const LUMA_REFERENCE := 0.30
## Accord de valeur (retour DA 30/11) : sans lumière directe, la figure tombe à la luminance du
## décor autour d'elle, à ce facteur près (un peu au-dessus, pour qu'elle se lise) ; une armure
## blanche n'y brille donc pas plus qu'une façade dans l'ombre. Seuls le liseré et les Light2D
## l'éclaircissent.
const ACCORD_VALEUR := 1.1
## Bornes de l'ambiance appliquée à la figure (jamais noire, jamais surexposée).
const AMBIANCE_MIN := 0.18
const AMBIANCE_MAX := 1.0
const CARTE := Vector2i(192, 108)
## Liseré de contre-jour (réglage du Lead sur la galerie, retour DA 30/11) : force et dureté.
const LISERE_FORCE := 1.8
const LISERE_DURETE := 2.2
## Astartes des rigs (GD 30/11) : ivoire chaud #D8CDB4 (au lieu du blanc os des sprites), part de
## la teinte de scène réduite de moitié, et biais chaud sur l'ambiance (ombres brun-gris).
const OS_TEINTE_RIG := Color("#D8CDB4")
const ACCORD_ASTARTES_RIG := 0.6
const CHAUD_ASTARTES := Vector3(1.0, 0.985, 0.95)
## Accord de teinte d'un Astartes dans une ombre froide sans source chaude (DA 30/11 : 65-70 %).
const ACCORD_ASTARTES_FROID := 0.68
## Valeur prêtée au ciel et à l'espace dans la carte d'ambiance : une figure devant une baie est à
## contre-jour (retour bascule Dremm 30/11, vs_galerie et barge_galerie).
const CONTRE_JOUR := Color(0.07, 0.075, 0.095)
## Marge du bleu sur le rouge de l'ivoire en ombre froide : le liseré et les appoints chauds du
## décor (aube_est) ne doivent pas ramener le rouge devant.
const MARGE_FROID := 1.5
## Force gardée par une figure entièrement devant le ciel (contre-jour).
const CONTRE_JOUR_FORCE := 0.7
## Part de l'accord gris-bleu commun des Astartes en contre-jour plein (DA 01/12 : dos ≈ 215°,
## saturation ≤ 0,12 dans les ombres, quelle que soit la couleur des pièces du rig).
const CJ_ACCORD := 0.85
const CJ_VALEUR := 1.6
const CJ_TEINTE := Vector3(0.90, 0.94, 1.0)
## Gain des Light2D sur les rigs (shader : gain_lumiere) et sa part gardée dans une salle très sombre.
const GAIN_LUMIERE := 2.0
## Force d'ambiance gardée par une figure dont la lampe principale est dans son dos.
## Chroma gardée des lampes (PointLight) sur l'armure des Astartes : os chaud, pas d'or.
const LAMPE_CHROMA_ASTARTES := 0.25
## Pièce sombre et colorée (GD/DA 30/11 : vs_quartiers_27, briefing, loge, codicier) : la valeur
## du décor « vue » (carte × CanvasModulate) sous SOMBRE_SEUILS fait passer la figure en régime
## sombre (0 à 1) : ombre −35 %, accord à 50 % vers la source, hautes lumières teintées par elle.
const SOMBRE_SEUILS := Vector2(0.10, 0.20)
const SOMBRE_OMBRE := 0.35
const SOMBRE_ACCORD := 0.5
const SOMBRE_LAMPE_CHROMA := 0.7
## Pièce sombre : part des lampes gardée (seul le côté tourné vers la source garde un liseré) et
## seuil de compression des hautes lumières peintes (p90 de la figure vers 0,22, DA 01/12).
const SOMBRE_GAIN := 0.45
const SOMBRE_SPEC_SEUIL := 0.42
## Saturation plafond de l'armure des rigs Astartes hors pièce sombre (DA 01/12 : Dremm à 0,42
## tirait vers le kaki olive dans barge_quartiers_27). En pièce sombre, le plafond se lève pour
## garder l'ambre de la lampe (codicier).
const SAT_MAX_ASTARTES := 0.28
## Demi-largeur d'une figure de face ou de trois quarts, en part de sa hauteur (lumière clé).
const DEMI_LARGEUR_FIGURE := 0.17
const CLE_FIGURES := "res://data/cle_figures.json"
## CanvasModulate de référence (salle claire) : au-dessus, la carte peinte vaut la valeur vue.
const CANVAS_REFERENCE := 0.85
## Plancher de force d'ambiance des figures dans un décor « plein_air » (DA 01/12).
const PLEIN_AIR_FORCE := 1.0
const PLEIN_AIR_FORCE_MAX := 1.5
const DOS_FORCE := 0.7
const GAIN_SALLE_SOMBRE := 0.4
## Part de la teinte de scène prise par un humain (l'Astartes suit data/blanc_os.json) :
## 75 % dans l'ombre, 50 % sous une source chaude (DA 30/11, figurants peints).
const ACCORD_HUMAIN := 0.75
const ACCORD_HUMAIN_CHAUD := 0.5
## Luminance du décor autour de la figure : sous la première, elle est dans l'ombre peinte et ne
## reçoit pas le soleil (DirectionalLight2D) ; au-dessus de la seconde, elle le reçoit en plein.
const SOLEIL_SEUILS := Vector2(0.28, 0.55)

const SHADER_FIGURE := """
shader_type canvas_item;
// Ambiance locale (teinte et luminosité du décor peint autour de la figure) sur l'albédo ; les
// Light2D éclairent l'albédo d'origine par les normales, avec un liseré rasant côté source.
uniform vec3 ambiance = vec3(1.0);
uniform float lisere = 1.8;
uniform float durete = 2.2;
uniform float gain_lumiere = 2.0;
// Part du soleil (DirectionalLight2D) qui atteint la figure : 0 dans l'ombre peinte du décor.
uniform float soleil = 1.0;
const float LISERE_OMBRE = 0.45;
// Ombre froide sans source chaude (0 à 1) : le liseré de la lumière directionnelle chaude s'éteint.
uniform float froid = 0.0;
// Contre-jour (0 à 1, part de ciel derrière la figure) : les lampes ponctuelles sont alors des
// lumières de baie, dans son dos ; elles ne gardent que le liseré.
uniform float contre_jour = 0.0;
// Compensation du CanvasModulate (1 / sa couleur) déjà comprise dans « ambiance ».
uniform vec3 comp_canvas = vec3(1.0);
// Céramite mate (kit 5b : spéculaire -40 %) : les hautes lumières peintes sont comprimées.
uniform float spec_seuil = 0.62;
// Saturation maximale de l'armure après l'accord de scène (DA 01/12 : « os et lune, jamais kaki ») ;
// 1 = libre (humains, pièce sombre où la lampe ambre colore la figure).
uniform float sat_max = 1.0;
// Accord de contre-jour (DA 01/12, galerie de fin : Dremm brun kaki, Vaskar gris violacé devant la
// même baie) : la silhouette perd sa couleur propre et prend un gris-bleu neutre commun, à la
// valeur de chaque pixel. 0 hors contre-jour ; la peau est épargnée.
uniform float cj_accord = 0.0;
uniform vec3 cj_teinte = vec3(0.90, 0.94, 1.0);
uniform float cj_valeur = 1.0;
uniform float cj_plancher = 0.0;
// Courbe de l'accord de contre-jour (clé « gamma », DA 03/12, galerie du serment) : valeur vue
// v -> 0,32 (v / 0,32)^gamma après « valeur ». > 1 creuse les ombres et garde le modelé (aisselles, joints),
// là où le plancher aplatissait tout en plastique gris.
uniform float cj_gamma = 1.0;
const float CJ_PIVOT = 0.32;
const float SPEC_GARDE = 0.6;
const float SPEC_GENOU = 0.16;
// Blanc os des Astartes (data/blanc_os.json) : ivoire chaud un peu désaturé sur les blancs, et
// crasse qui monte depuis les pieds (pieds_y, hauteur : figure en coordonnées du canvas).
uniform float os_force = 0.0;
// Chroma des lampes sur l'armure (1 = couleur de la lampe) : à 1, une lampe chaude dorait l'os
// en métal saturé (DA 30/11, barge_quartiers_27) ; les Astartes la plafonnent.
uniform float lampe_chroma = 1.0;
uniform vec4 os_teinte : source_color = vec4(0.863, 0.835, 0.776, 1.0);
// Variante d'armure (vert d'eau, ép. 3) : une pièce en exception (épaulière de Krenn) garde le
// blanc os, os_teinte_garde.
uniform vec4 os_teinte_garde : source_color = vec4(0.847, 0.804, 0.706, 1.0);
instance uniform float garde_os = 0.0;
uniform float os_desat = 0.35;
uniform vec4 crasse : source_color = vec4(0.549, 0.510, 0.439, 1.0);
uniform float crasse_frac = 0.22;
uniform float crasse_force = 0.45;
uniform float pieds_y = 0.0;
uniform float hauteur = 1.0;
varying float monde_y;
varying float monde_x;
// Lumière clé latérale d'un décor (data/cle_figures.json, DA 01/12 : Vaskar enfant à cthonia,
// lanterne à droite) : liseré chaud côté source, côté opposé assombri. 0 = inactif.
uniform float cle_ombre = 0.0;
// Valeur vue maximale du liseré au point le plus clair (DA 01/12 : 0,30).
uniform float cle_pic = 0.30;
// Largeur du liseré en px de pièce (2 par défaut ; plus large pour une figure petite à l'écran).
uniform float cle_rim_px = 2.0;
// Part du liseré ramenée à la teinte de cle_couleur à luminance égale (0 = addition pure : sur l'os
// clair, l'ambre ajouté sortait presque blanc, DA 02/12 Dremm à l'aube).
uniform float cle_rim_teinte = 0.0;
// Valeur vue minimale d'un pixel pour porter le liseré : une pièce arrière sombre (bras dans
// l'ombre) ne le prend plus, sinon il flotte hors du corps (DA 02/12, Dremm et Vaskar à l'aube).
uniform float cle_rim_seuil = 0.0;
// Liseré des deux côtés, sur la tête et le haut du corps seulement (clé « rim_deux_cotes », DA
// 08/12 : lampe dans le dos de Vaskar à orvane_rues de nuit, contour chaud de la tête et des épaulières).
uniform float cle_rim_deux = 0.0;
// Liseré continu (clé « rim_continu », DA 08/12 : les tirets décollés du bord se lisaient comme un
// contour découpé) : trait plein, posé à l'intérieur de la pièce sur son bord réel (pixels opaques
// seulement, pas la frange d'anticrénelage), qui s'efface en douceur vers l'intérieur.
uniform float cle_rim_continu = 0.0;
const float TETE_RELEVE = 0.04;
// Part du relevé de la tête côté source gardée (clé « tete_releve », 1 par défaut). DA 08/12 : de
// nuit à orvane_rues, la tête gauche de Vaskar, côté lampe, sortait en masque gris pâle.
uniform float cle_tete_releve = 1.0;
// Liseré de la clé, ajouté au fragment : la passe light() ne doit pas le rééclairer (pic doré).
varying vec3 v_rim;
uniform float cle_rim = 0.0;
uniform vec3 cle_couleur = vec3(1.0, 0.82, 0.54);
// Côté de la source (+1 : à droite de la figure à l'écran, -1 : à gauche).
uniform float cle_cote = 1.0;
uniform float cle_centre_x = 0.0;
uniform float cle_demi_largeur = 1.0;
// Signe de l'échelle x du rig : le côté « source » de la texture s'inverse en miroir.
uniform float miroir_x = 1.0;
uniform float peau_force = 1.0;
// Valeur de la peau relevée × ce facteur (clé « peau_valeur », DA 02/12, pont : en salle sombre,
// le visage relevé sortait pâle à côté des visages peints du calque).
uniform float peau_valeur = 1.0;
// Valeur de la figure × ce facteur (clé « exposition » de cle_figures, DA 03/12 : Ilse accroupie
// d'un cran sous l'essai, au niveau des soldats peints de la ligne d'orvane_rues).
uniform float exposition = 1.0;
// Pièce qui peut porter de la peau (1) ou non (0) : sur un Astartes, seule la tête. Sans ça, l'ivoire
// plus saturé de la vue gauche de Dremm passait pour de la peau : ni plafond, ni accord, teinte
// chaude du visage (DA 01/12, galerie de fin).
instance uniform float peut_peau = 1.0;
// Visage d'un Astartes (tete, tete_face, yeux_fermes*) : hors de l'accord os et du plafond de
// saturation, sinon le visage sort gris (DA 02/12, Dremm vue gauche). Le casque reste accordé.
instance uniform float piece_visage = 0.0;
// Début de la bande du gorgerin peint dans la pièce tête (part de sa hauteur) ; 2 : aucun.
instance uniform float gorgerin_y = 2.0;
varying float v_visage;
// Pièce de tête : le liseré de la clé prend tout son profil côté source (DA 01/12, Vaskar de dos :
// la tête étroite tombait sous le seuil de position dans la figure).
instance uniform float piece_tete = 0.0;
// Saturation minimale de la peau : plus haute pour un Astartes (l'ivoire teinté n'est pas de la peau).
uniform float peau_sat_min = 0.18;
const float PEAU_ACCORD = 0.3;
const float PEAU_VALEUR = 1.5;
void vertex() {
	vec2 mv = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	monde_y = mv.y;
	monde_x = mv.x;
}
void fragment() {
	v_rim = vec3(0.0);
	COLOR = texture(TEXTURE, UV) * COLOR;
	if (os_force > 0.0) {
		float lh = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
		// Genou doux (DA 30/11 : la compression linéaire faisait une marche visible) : la pente
		// passe de 1 à SPEC_GARDE sur SPEC_GENOU au-dessus du seuil, sans cassure.
		float au_dessus = max(lh - spec_seuil + 0.5 * SPEC_GENOU, 0.0);
		float comp = au_dessus < SPEC_GENOU ? au_dessus * au_dessus / (2.0 * SPEC_GENOU) : au_dessus - 0.5 * SPEC_GENOU;
		float lh2 = lh - (1.0 - SPEC_GARDE) * comp;
		if (lh > 0.001) {
			COLOR.rgb *= lh2 / lh;
		}
		vec3 c = COLOR.rgb;
		float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
		float mx = max(c.r, max(c.g, c.b));
		float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.001);
		float blanc = smoothstep(0.30, 0.65, l) * (1.0 - smoothstep(0.10, 0.28, sat));
		vec3 t = mix(c, vec3(l), os_desat) * mix(os_teinte.rgb, os_teinte_garde.rgb, garde_os);
		float haut = clamp((pieds_y - monde_y) / max(hauteur, 1.0), 0.0, 1.0);
		t = mix(t, t * crasse.rgb, (1.0 - smoothstep(0.0, crasse_frac, haut)) * crasse_force);
		COLOR.rgb = mix(c, t, blanc * os_force);
	}
	// Peau (retour DA) : l'accord de scène n'y prend que ~30 % de la teinte, et la valeur est
	// relevée pour que le visage reste lisible.
	vec3 c2 = COLOR.rgb;
	float mx2 = max(c2.r, max(c2.g, c2.b));
	float sat2 = (mx2 - min(c2.r, min(c2.g, c2.b))) / max(mx2, 0.001);
	float peau = peut_peau * step(c2.b, c2.g) * step(c2.g, c2.r) * smoothstep(peau_sat_min, peau_sat_min + 0.12, sat2) * (1.0 - smoothstep(0.65, 0.8, sat2)) * smoothstep(0.36, 0.48, mx2);
	// Pièce visage d'un Astartes : peau d'office, la pièce décide et non la teinte (DA 02/12, pont :
	// le visage désaturé par CA1 passait sous peau_sat_min et prenait l'ambiance bleue, mauve).
	// Le gorgerin peint dans la pièce tête (sombre, grain saturé dans les noirs, règle DA 02/12) est de l'armure : sans
	// ça, il prenait l'ambiance de la peau et sortait en rectangle noir en salle sombre (DA 08/12,
	// Dremm vue gauche à la galerie). Il reste hors de l'accord os (hors_accord ci-dessous).
	// Seulement sous gorgerin_y (rig.json « gorgerin » : début de la bande, en part de la hauteur
	// de la pièce) : les cheveux sombres et la barbe restent du visage.
	float gorgerin = piece_visage * (1.0 - smoothstep(0.55, 0.70, sat2)) * (1.0 - smoothstep(0.28, 0.38, mx2))
		* smoothstep(gorgerin_y, gorgerin_y + 0.04, UV.y);
	peau = max(peau, piece_visage * (1.0 - gorgerin));
	// Accord de la peau calculé sur l'ambiance de scène, puis la même compensation du
	// CanvasModulate que l'armure (sinon visage brique sous #121010).
	vec3 a0 = ambiance / max(comp_canvas, vec3(0.001));
	float la = dot(a0, vec3(0.2126, 0.7152, 0.0722));
	vec3 amb_peau = min(mix(vec3(la), a0, PEAU_ACCORD) * PEAU_VALEUR * peau_valeur, vec3(1.0)) * comp_canvas;
	COLOR.rgb *= mix(ambiance, amb_peau, peau * peau_force) * exposition;
	v_visage = piece_visage * (1.0 - gorgerin);
	float hors_accord = max(peau, piece_visage * (1.0 - gorgerin));
	if (sat_max < 1.0) {
		vec3 c3 = COLOR.rgb;
		float mx3 = max(c3.r, max(c3.g, c3.b));
		float s3 = (mx3 - min(c3.r, min(c3.g, c3.b))) / max(mx3, 0.001);
		if (s3 > sat_max) {
			float l3 = dot(c3, vec3(0.2126, 0.7152, 0.0722));
			COLOR.rgb = mix(c3, mix(vec3(l3), c3, sat_max / s3), 1.0 - hors_accord);
		}
	}
	if (cj_accord > 0.0) {
		float l4 = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
		// Teinte visée après le CanvasModulate (sa couleur est compensée), valeur relevée (DA :
		// dos p50 ≈ 0,10–0,12).
		vec3 tc = cj_teinte * comp_canvas;
		// Plancher (DA 02/12, citadelle à l'aube : pas de noirs francs) : valeur vue minimale,
		// approchée en douceur (les creux remontent, les clairs ne bougent pas).
		float lv4 = l4 * cj_valeur;
		float lc4 = dot(comp_canvas, vec3(0.2126, 0.7152, 0.0722));
		if (cj_gamma != 1.0) {
			// Pivot à CJ_PIVOT de valeur vue : « valeur » place les moyens, gamma écarte creux et hauts.
			lv4 = lc4 * min(CJ_PIVOT * pow(max(lv4 / max(lc4, 1e-4), 0.0) / CJ_PIVOT, cj_gamma), 1.0);
		}
		float pl = cj_plancher * lc4;
		if (pl > 0.0) {
			lv4 += pl * exp(-lv4 / pl);
		}
		vec3 cible = lv4 * tc / dot(tc, vec3(0.2126, 0.7152, 0.0722));
		COLOR.rgb = mix(COLOR.rgb, cible, cj_accord * (1.0 - hors_accord));
	}
	if (cle_ombre > 0.0 || cle_rim > 0.0) {
		// Position dans la largeur de la figure : -1 loin de la source, +1 côté source.
		float cx = clamp((monde_x - cle_centre_x) / max(cle_demi_largeur, 1.0), -1.0, 1.0) * cle_cote;
		COLOR.rgb *= 1.0 - cle_ombre * smoothstep(-0.15, 0.75, -cx);
		// Liseré : bord de la pièce tourné vers la source (alpha voisin vide de ce côté), sur la
		// moitié de la figure côté source seulement. Les normales peintes des rigs humains sont
		// trop faibles et de signe variable pour ça (mesuré sur vaskar_enfant v4). DA 01/12 : 2 px
		// au plus, interrompu, et un pic borné (pas de halo sur un coude).
		vec2 pas = vec2(cle_cote * miroir_x * TEXTURE_PIXEL_SIZE.x, 0.0);
		float vide = 1.0 - texture(TEXTURE, UV + pas * cle_rim_px).a;
		float troncon = step(0.35, fract(sin(floor(UV.y / max(TEXTURE_PIXEL_SIZE.y, 1e-5) / 7.0) * 12.9898) * 43758.5453));
		if (cle_rim_continu > 0.0) {
			// Distance au bord côté source, en quatre pas sur cle_rim_px : 1 au bord, 1/4 au fond.
			float vc = 0.0;
			for (int k = 1; k <= 4; k++) {
				float s = float(k) / 4.0;
				vc = max(vc, (1.0 - texture(TEXTURE, UV + pas * cle_rim_px * s).a) * (1.25 - s));
			}
			vc *= smoothstep(0.75, 0.98, texture(TEXTURE, UV).a);
			vide = mix(vide, vc, cle_rim_continu);
			troncon = mix(troncon, 1.0, cle_rim_continu);
		}
		float cote_rim = max(smoothstep(0.15, 0.6, cx), piece_tete * smoothstep(-0.1, 0.15, cx));
		if (cle_rim_deux > 0.0) {
			// Source dans le dos : les deux contours de la tête et du haut du corps (au-dessus de
			// 70 % de la hauteur), quel que soit le côté.
			float vide_autre = 1.0 - texture(TEXTURE, UV - pas * cle_rim_px).a;
			float haut_corps = smoothstep(0.66, 0.74, clamp((pieds_y - monde_y) / max(hauteur, 1.0), 0.0, 1.0));
			float deux = cle_rim_deux * max(piece_tete, haut_corps);
			vide = max(vide, vide_autre * deux);
			// Seulement la tête et le haut des épaulières : pas de liseré le long des jambes.
			cote_rim = mix(cote_rim, deux, cle_rim_deux);
		}
		float rim = cle_rim * cote_rim * vide * troncon;
		// Tête côté source relevée de TETE_RELEVE (valeur vue), pour que le profil se lise.
		COLOR.rgb += comp_canvas * TETE_RELEVE * cle_tete_releve * piece_tete * smoothstep(-0.3, 0.3, cx) * step(0.001, cle_rim) * COLOR.a;
		// Compensé du CanvasModulate comme l'ambiance (sinon le liseré disparaît dans le noir) ;
		// valeur vue plafonnée à cle_pic au point le plus clair.
		float l_base = dot(COLOR.rgb / comp_canvas, vec3(0.2126, 0.7152, 0.0722));
		rim *= cle_rim_seuil > 0.0 ? smoothstep(cle_rim_seuil, cle_rim_seuil + 0.08, l_base) : 1.0;
		vec3 ajout = cle_couleur * comp_canvas * rim * COLOR.a;
		float l_vue = dot((COLOR.rgb + ajout) / comp_canvas, vec3(0.2126, 0.7152, 0.0722));
		float marge = max(cle_pic - l_base, 0.0) / max(l_vue - l_base, 1e-4);
		v_rim = ajout * min(marge, 1.0);
		if (cle_rim_teinte > 0.0 && rim > 0.0) {
			vec3 res = COLOR.rgb + v_rim;
			vec3 cc = cle_couleur * comp_canvas;
			vec3 teinte = dot(res, vec3(0.2126, 0.7152, 0.0722)) * cc / max(dot(cc, vec3(0.2126, 0.7152, 0.0722)), 1e-4);
			res = mix(res, teinte, cle_rim_teinte * clamp(rim / max(cle_rim, 1e-4), 0.0, 1.0));
			v_rim = res - COLOR.rgb;
		}
		COLOR.rgb += v_rim;
	}
}
void light() {
	vec3 albedo = max(COLOR.rgb - v_rim, vec3(0.0)) / max(ambiance, vec3(0.02));
	// Contre-jour : l'albédo relu ici retrouvait l'ivoire chaud des pièces (COLOR / ambiance bleue),
	// et la lampe de baie le dorait en brun kaki (DA 01/12, Dremm à la galerie de fin).
	float la_cj = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	albedo = mix(albedo, la_cj * cj_teinte / dot(cj_teinte, vec3(0.2126, 0.7152, 0.0722)), cj_accord * (1.0 - v_visage));
	float ndl = max(dot(NORMAL, LIGHT_DIRECTION), 0.0);
	vec2 n2 = NORMAL.xy;
	float bord = pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), durete);
	float cote = length(n2) > 0.001 ? max(dot(normalize(n2), normalize(LIGHT_DIRECTION.xy + vec2(0.0001))), 0.0) : 0.0;
	// Dans l'ombre peinte, le soleil ne garde que le liseré de contre-jour (silhouette, retour DA).
	float part = LIGHT_IS_DIRECTIONAL ? soleil : 1.0 - 0.7 * contre_jour;
	// En contre-jour, la baie éclaire surtout les arêtes (liseré froid), la face à moitié.
	part *= 1.0 - 0.5 * cj_accord;
	float part_lisere = LIGHT_IS_DIRECTIONAL ? max(soleil, LISERE_OMBRE * (1.0 - 0.75 * froid)) : 1.0 + 0.6 * contre_jour;
	vec3 lc = LIGHT_COLOR.rgb;
	if (!LIGHT_IS_DIRECTIONAL) {
		lc = mix(vec3(dot(lc, vec3(0.2126, 0.7152, 0.0722))), lc, max(lampe_chroma, cj_accord * contre_jour));
	}
	LIGHT = vec4(albedo * lc * LIGHT_ENERGY * gain_lumiere * (part * ndl + part_lisere * lisere * bord * cote), LIGHT_COLOR.a);
}
"""
static var _shader: Shader
static var _tache: Texture2D

var rig: RigPersonnage
var decor: Decor25D
## Multiplicateur de l'échelle calculée (« echelle » d'un figurant posé par le LD).
var facteur := 1.0
var taille_m := 1.70
var materiau: ShaderMaterial
var ombre_portee: Sprite2D
var _camera: Dictionary = {}
var _ambiance_canvas: CanvasModulate
var _lumieres: Array = []
var _cle: Dictionary = {}
var _dernier_echantillon := Vector2(INF, INF)
var _ambiance_locale := Color.WHITE
var _soleil := 1.0
var _froid := 0.0
var _contre_jour := 0.0
var _dos := 0.0
var _dos_echantillon := 0.0
## Luminance moyenne des pièces peintes (albédo) : référence de l'accord de valeur.
var _albedo := LUMA_REFERENCE
## Régime « pièce sombre » au dernier échantillon (0 à 1), et teinte de la lampe chaude dominante.
var _sombre := 0.0
var _teinte_lampe := Vector3.ZERO


## Intègre le rig au décor ; sans décor (ou décor sans caméra), seule la lumière s'applique.
static func integrer(r: RigPersonnage, d: Decor25D) -> IntegrationFigure:
	if r == null:
		return null
	var i := de(r)
	if i == null:
		i = IntegrationFigure.new()
		i.name = "Integration"
		i.rig = r
		i.decor = d
		r.add_child(i)
	i.rig = r
	i.decor = d
	i._preparer()
	return i


static func de(r: Node) -> IntegrationFigure:
	return r.get_node_or_null(^"Integration") as IntegrationFigure if r else null


## Hauteur à l'écran (px du décor) d'un objet de hauteur_m posé au sol à y : caméra à hauteur_m
## au-dessus du sol, horizon à la ligne du point de fuite. 0 sans caméra connue.
static func hauteur_px(camera: Dictionary, y_sol: float, hauteur_m: float) -> float:
	if camera.is_empty():
		return 0.0
	var dy := y_sol - float(camera.horizon)
	return maxf(dy, 1.0) * hauteur_m / float(camera.hauteur_m)


## Hauteur de caméra supposée d'un décor qui ne donne que son horizon (horizon_y).
const HAUTEUR_CAMERA_DEFAUT_M := 1.7


## Caméra du JSON brut d'un décor (bloc « camera » : hauteur_m, point_de_fuite_px), à l'échelle
## des coordonnées du décor (le point de fuite est donné en 1080p). {} si absente.
static func camera_du_decor(d: Decor25D) -> Dictionary:
	if d == null:
		return {}
	if d.has_meta("camera_sol"):
		return d.get_meta("camera_sol")
	var cam := {}
	var chemin := Decor25D.chemin_json(d.id_decor)
	if FileAccess.file_exists(chemin):
		var j = JSON.parse_string(FileAccess.get_file_as_string(chemin))
		if typeof(j) == TYPE_DICTIONARY and typeof(j.get("camera")) == TYPE_DICTIONARY:
			var c: Dictionary = j.camera
			var k := (d.taille.y / 1080.0) if d.taille.y > 0.0 else 1.0
			if c.has("hauteur_m") and typeof(c.get("point_de_fuite_px")) == TYPE_ARRAY:
				cam = {"hauteur_m": float(c.hauteur_m), "horizon": float(c.point_de_fuite_px[1]) * k}
			elif c.has("hauteur_m") and c.has("focale_px_1080p") and c.has("tangage_deg"):
				# Caméra inclinée (orvane_bloc) : l'horizon passe à f·tan(tangage) sous le centre
				# quand elle regarde vers le haut (tangage positif).
				var h := 540.0 + float(c.focale_px_1080p) * tan(deg_to_rad(float(c.tangage_deg)))
				cam = {"hauteur_m": float(c.hauteur_m), "horizon": h * k}
			elif typeof(c.get("position_m")) == TYPE_ARRAY and c.has("focale_px"):
				# Caméra de la scène 3D (ép. 2 : vs_ateliers, nikaea_*, xenobia_*…) : hauteur = y de
				# la position (sol à 0), horizon à f·tan(tangage) du centre optique. Sans ce cas, ces
				# décors n'avaient pas de perspective et les rigs y sortaient 2,4 fois trop petits.
				var cy := float(c.centre_px[1]) if typeof(c.get("centre_px")) == TYPE_ARRAY else 540.0
				var h2 := cy + float(c.focale_px) * tan(deg_to_rad(float(c.get("tangage_deg", 0.0))))
				cam = {"hauteur_m": float(c.position_m[1]), "horizon": h2 * k}
		elif typeof(j) == TYPE_DICTIONARY and typeof(j.get("horizon_y")) in [TYPE_FLOAT, TYPE_INT]:
			# Décor sans bloc « camera » (ullanor_aube, ullanor_nuit : horizon_y seul) : caméra à
			# hauteur d'homme, faute de mieux, pour que les figures suivent la perspective.
			var k2 := (d.taille.y / 1080.0) if d.taille.y > 0.0 else 1.0
			cam = {"hauteur_m": HAUTEUR_CAMERA_DEFAUT_M, "horizon": float(j.horizon_y) * k2}
	d.set_meta("camera_sol", cam)
	return cam


## Pièce dont la peau est traitée comme telle : toutes chez un humain (mains, visage), la tête
## seule chez un Astartes (gantelets, armure ivoire : jamais de la peau).
## Pièce de visage d'un Astartes, hors de l'accord os (le casque, lui, est de l'armure).
## De dos, « tete » est la nuque et les cheveux : accordée (sinon une bague de peau rose au cou,
## DA 02/12 sur Vaskar dos v3) ; tete_face (tête tournée) reste un visage.
static func est_visage_astartes(type_rig: String, piece: String, vue_rig := "") -> bool:
	if type_rig != "astartes":
		return false
	if piece == "tete" and vue_rig.ends_with("dos"):
		return false
	return piece in ["tete", "tete_face"] or piece.begins_with("yeux")


static func peut_porter_peau(type_rig: String, piece: String) -> bool:
	if type_rig != "astartes":
		return true
	return piece.begins_with("tete") or piece.begins_with("yeux")


## Lumière clé latérale pour les figures (data/cle_figures.json, source à la « cle » du décor) : {position (px du
## décor), ombre (part retirée côté opposé), rim (force du liseré), couleur, ombre_contact
## (largeur de l'ombre de contact, 1 = inchangée)}. Vide si le décor n'en demande pas.
static func cle_figures(d: Decor25D) -> Dictionary:
	if d == null:
		return {}
	if d.has_meta("cle_figures") and String(d.get_meta("cle_figures_etat", "")) == d.etat:
		return d.get_meta("cle_figures")
	var res := {}
	var reglages = null
	if FileAccess.file_exists(CLE_FIGURES):
		reglages = JSON.parse_string(FileAccess.get_file_as_string(CLE_FIGURES))
	var f = reglages.get(d.id_decor) if typeof(reglages) == TYPE_DICTIONARY else null
	var chemin := Decor25D.chemin_json(d.id_decor)
	# « etats » : réglages propres à un état du décor (orvane_aube : à l'heure / en retard), par-dessus
	# les communs ; « source_px » : source de la clé quand le décor n'a pas de « cle.position_px »
	# (soleil peint du ciel).
	if typeof(f) == TYPE_DICTIONARY and typeof(f.get("etats")) == TYPE_DICTIONARY \
			and typeof(f.etats.get(d.etat)) == TYPE_DICTIONARY:
		f = f.duplicate()
		f.merge(f.etats[d.etat], true)
	if typeof(f) == TYPE_DICTIONARY:
		res = _traduire_cle(f, d, chemin)
		# « par_figure » : {perso: réglages} par-dessus ceux de l'état, pour une figure seulement
		# (DA 08/12 : Vaskar à orvane_rues de nuit prend un liseré, la clé d'Ilse reste la sienne).
		if typeof(f.get("par_figure")) == TYPE_DICTIONARY:
			var pf := {}
			for perso in f.par_figure:
				var f2: Dictionary = f.duplicate()
				f2.erase("par_figure")
				f2.erase("seulement")
				f2.merge(f.par_figure[perso], true)
				pf[String(perso)] = _traduire_cle(f2, d, chemin)
			res["par_figure"] = pf
	d.set_meta("cle_figures", res)
	d.set_meta("cle_figures_etat", d.etat)
	return res


## Réglages de clé traduits pour le shader, depuis l'entrée brute f de cle_figures.json.
static func _traduire_cle(f: Dictionary, d: Decor25D, chemin: String) -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(chemin)) if FileAccess.file_exists(chemin) else null
	var c = j.get("cle") if typeof(j) == TYPE_DICTIONARY else null
	if typeof(c) != TYPE_DICTIONARY:
		c = {}
	if typeof(f.get("source_px")) == TYPE_ARRAY and typeof(c.get("position_px")) != TYPE_ARRAY:
		c = c.duplicate()
		c["position_px"] = f.source_px
	var k := (d.taille.y / 1080.0) if d.taille.y > 0.0 else 1.0
	var a_source := typeof(c.get("position_px")) == TYPE_ARRAY
	var coul = c.get("couleur", "#FFD08A")
	var res := {
		# Sans « cle.position_px » au décor, pas de côté : ni liseré ni ombre latérale.
		"position": Vector2(float(c.position_px[0]), float(c.position_px[1])) * k if a_source else Vector2.ZERO,
		"ombre": float(f.get("ombre", 0.0)) if a_source else 0.0,
		"rim": float(f.get("rim", 0.0)) if a_source else 0.0,
		"couleur": Color(String(f.get("couleur", coul if typeof(coul) == TYPE_STRING else "#FFD08A"))),
		"ombre_contact": float(f.get("ombre_contact", 1.0)),
		"pic": float(f.get("pic", 0.30)),
		"rim_px": float(f.get("rim_px", 2.0)),
		"rim_teinte": float(f.get("rim_teinte", 0.0)),
		"rim_seuil": float(f.get("rim_seuil", 0.0)),
		# Part du liseré de lumière (normales, light()) gardée : 1 = inchangé.
		"lisere_lumiere": float(f.get("lisere_lumiere", 1.0)),
		# Part gardée de l'éclairage des Light2D du décor sur la figure (feux de la veillée
		# d'Ullanor, DA 08/12 : faces tournées vers les feux en plaques jaunes) : 1 = inchangé.
		"gain_lumieres": float(f.get("gain_lumieres", 1.0)),
		# Accord de l'armure des Astartes (DA 01/12, Vaskar de dos) : part tirée vers « teinte »
		# (os), à la valeur de chaque pixel × « valeur », et plafond de saturation.
		"accord": float(f.get("accord", 0.0)),
		"teinte": Color(String(f.get("teinte", "#DBCCAD"))),
		"valeur": float(f.get("valeur", 1.0)),
		"sat_max": float(f.get("sat_max", 1.0)),
		"plancher": float(f.get("plancher", 0.0)),
		"peau_valeur": float(f.get("peau_valeur", 1.0)),
		# Force de l'ombre portée projetée depuis la source de la clé quand aucune lampe du
		# décor ne la donne (0 : aucune).
		"portee": float(f.get("portee", 0.0)) if a_source else 0.0,
		"portee_longueur": float(f.get("portee_longueur", 1.0)),
		# La clé prime sur l'accord de contre-jour du ciel (accord de contre-jour des Astartes).
		"prime": bool(f.get("prime", false)),
		"gamma": float(f.get("gamma", 1.0)),
		"exposition": float(f.get("exposition", 1.0)),
		# Figures concernées (persos) : vide = toutes. Une clé posée pour une seule figure
		# (Ilse dans la ligne d'orvane_rues) ne change pas les autres (Vaskar validé DA).
		"seulement": f.get("seulement", []) if typeof(f.get("seulement")) == TYPE_ARRAY else [],
		"rim_deux_cotes": float(f.get("rim_deux_cotes", 0.0)),
		"rim_continu": float(f.get("rim_continu", 0.0)),
		"tete_releve": float(f.get("tete_releve", 1.0)),
	}
	return res


func _preparer() -> void:
	taille_m = float(TAILLE_M.get(rig.type_rig, 1.70))
	_camera = camera_du_decor(decor)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_FIGURE
	materiau = ShaderMaterial.new()
	materiau.shader = _shader
	materiau.set_shader_parameter("lisere", LISERE_FORCE)
	materiau.set_shader_parameter("durete", LISERE_DURETE)
	var os_luma := 1.0
	var b := Decor25D.blanc_os()
	# Variante d'armure de l'épisode (vert d'eau) : remplace teinte, désaturation et crasse du
	# blanc os ; coupée (data/vert_eau.json « actif » faux), rien ne change.
	# Autoload lu à l'exécution : un nom d'autoload cité en dur ne compile pas sous -s (bancs de
	# captures et de concordance, « Identifier not found: Jeu »).
	var jeu = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Jeu")
	var episode := String(jeu.etat.episode) if jeu else ""
	var variante := {} if rig.type_rig != "astartes" else Decor25D.variante_armure(episode)
	if rig.type_rig == "astartes" and not b.is_empty():
		var t := OS_TEINTE_RIG
		var r := b
		if not variante.is_empty():
			t = Color(String(variante.get("teinte", OS_TEINTE_RIG.to_html(false))))
			r = variante
		materiau.set_shader_parameter("os_force", float(r.get("force", 1.0)))
		materiau.set_shader_parameter("peau_sat_min", 0.24)
		materiau.set_shader_parameter("lampe_chroma", LAMPE_CHROMA_ASTARTES)
		materiau.set_shader_parameter("os_teinte", t)
		materiau.set_shader_parameter("os_teinte_garde", OS_TEINTE_RIG)
		materiau.set_shader_parameter("os_desat", float(r.get("desaturation", 0.35)))
		materiau.set_shader_parameter("crasse", Color(String(r.get("crasse", "#8C8270"))))
		materiau.set_shader_parameter("crasse_frac", float(r.get("crasse_frac", 0.22)))
		materiau.set_shader_parameter("crasse_force", float(r.get("crasse_force", 0.45)))
		os_luma = t.get_luminance()
	var gardees := pieces_blanc_os(variante, String(rig.perso))
	_albedo = albedo_moyen(rig) * os_luma
	for n in rig.pieces:
		var s: Sprite2D = rig.pieces[n]
		s.material = materiau
		s.light_mask = Decor25D.MASQUE_LUMIERE | Decor25D.MASQUE_PERSONNAGES
		var pp := 1.0 if peut_porter_peau(rig.type_rig, String(n)) else 0.0
		s.set_instance_shader_parameter("peut_peau", pp)
		s.set_instance_shader_parameter("piece_tete", 1.0 if String(n).begins_with("tete") else 0.0)
		var visage := 1.0 if est_visage_astartes(rig.type_rig, String(n), String(rig.get_meta("vue_rig", ""))) else 0.0
		s.set_instance_shader_parameter("piece_visage", visage)
		s.set_instance_shader_parameter("gorgerin_y", float(rig.gorgerin.get(String(n), 2.0)) if visage > 0.0 else 2.0)
		s.set_instance_shader_parameter("garde_os", 1.0 if String(n) in gardees else 0.0)
		# Calques de la pièce et marques héraldiques (porteur Node2D, puis le calque) : même
		# matériau que la pièce, sinon ils sortent non éclairés (arches de compagnie blanches de nuit).
		var calques: Array = []
		for c in s.get_children():
			if c is Sprite2D:
				calques.append(c)
			elif c is Node2D and String(c.name).begins_with("Heraldique_"):
				(c as Node2D).use_parent_material = true
				for cc in c.get_children():
					if cc is Sprite2D:
						calques.append(cc)
		for c in calques:
			if c is Sprite2D:
				(c as Sprite2D).use_parent_material = true
				(c as Sprite2D).light_mask = s.light_mask
				(c as Sprite2D).set_instance_shader_parameter("peut_peau", pp)
				(c as Sprite2D).set_instance_shader_parameter("piece_visage", visage)
				(c as Sprite2D).set_instance_shader_parameter("garde_os", 1.0 if String(n) in gardees else 0.0)
	for s_pose in rig.images_pose.values():
		(s_pose as Sprite2D).material = materiau
		(s_pose as Sprite2D).light_mask = Decor25D.MASQUE_LUMIERE | Decor25D.MASQUE_PERSONNAGES
		# Calque « Visage » (masque_visage) : hors de l'accord os, comme la pièce tête.
		for c in (s_pose as Sprite2D).get_children():
			if c is Sprite2D:
				(c as Sprite2D).use_parent_material = true
				(c as Sprite2D).light_mask = (s_pose as Sprite2D).light_mask
				(c as Sprite2D).set_instance_shader_parameter("piece_visage", 1.0 if c.has_meta("visage") else 0.0)
	if rig.ombre == null:
		var o := Sprite2D.new()
		o.name = "Ombre"
		o.texture = tache()
		o.material = Decor25D.materiau_ombre()
		o.light_mask = 0
		var w := rig.hauteur() * (0.42 if rig.type_rig == "astartes" else 0.36)
		o.scale = Vector2(w, w * 0.2) / 256.0
		rig.add_child(o)
		rig.move_child(o, 1)
		rig.ombre = o
	# Noyau de contact (retours DA/GD 30/11 : ombre trop discrète) : ovale sombre et doux, plus
	# étroit, sous les pieds, par-dessus l'ombre du rig.json.
	if rig.get_node_or_null(^"OmbreNoyau") == null:
		var k := Sprite2D.new()
		k.name = "OmbreNoyau"
		k.texture = tache_noyau()
		k.material = Decor25D.materiau_ombre()
		k.light_mask = 0
		# Astartes : plus large que l'écart des pieds (sabatons 5b), sinon le noyau disparaît
		# derrière eux et la figure flotte sur un sol sombre (DA 30/11, Vaskar à orvane_aube).
		var wk := rig.hauteur() * (0.52 if rig.type_rig == "astartes" else 0.30)
		k.scale = Vector2(wk, wk * (0.26 if rig.type_rig == "astartes" else 0.24)) / 256.0
		rig.add_child(k)
		rig.move_child(k, mini(2, rig.get_child_count() - 1))
	_cle = cle_pour(cle_figures(decor), String(rig.perso))
	materiau.set_shader_parameter("exposition", float(_cle.get("exposition", 1.0)))
	if not _cle.is_empty():
		var cc: Color = _cle.couleur
		materiau.set_shader_parameter("cle_ombre", _cle.ombre)
		materiau.set_shader_parameter("cle_rim", _cle.rim)
		materiau.set_shader_parameter("cle_pic", _cle.pic)
		materiau.set_shader_parameter("cle_rim_px", float(_cle.get("rim_px", 2.0)))
		materiau.set_shader_parameter("cle_rim_teinte", float(_cle.get("rim_teinte", 0.0)))
		materiau.set_shader_parameter("cle_rim_seuil", float(_cle.get("rim_seuil", 0.0)))
		materiau.set_shader_parameter("cle_rim_deux", float(_cle.get("rim_deux_cotes", 0.0)))
		materiau.set_shader_parameter("cle_rim_continu", float(_cle.get("rim_continu", 0.0)))
		materiau.set_shader_parameter("cle_tete_releve", float(_cle.get("tete_releve", 1.0)))
		materiau.set_shader_parameter("cle_couleur", Vector3(cc.r, cc.g, cc.b))
		# Salle sombre (DA 02/12, pont) : le liseré des normales sortait blanc et en créneaux ; il
		# cède la place au liseré de clé (2 px, interrompu, gris-bleu).
		materiau.set_shader_parameter("lisere", LISERE_FORCE * float(_cle.get("lisere_lumiere", 1.0)))
		materiau.set_shader_parameter("peau_valeur", float(_cle.get("peau_valeur", 1.0)))
		_serrer_ombre_contact(float(_cle.ombre_contact))
	if ombre_portee == null:
		ombre_portee = Sprite2D.new()
		ombre_portee.name = "OmbrePortee"
		ombre_portee.texture = tache()
		ombre_portee.material = Decor25D.materiau_ombre()
		ombre_portee.light_mask = 0
		ombre_portee.visible = false
		rig.add_child(ombre_portee)
		rig.move_child(ombre_portee, 1)
	_lumieres.clear()
	if decor:
		for l in decor.find_children("*", "PointLight2D", true, false):
			_lumieres.append(l)
		if not decor.etat_change.is_connected(_sur_etat):
			decor.etat_change.connect(_sur_etat)
	_dernier_echantillon = Vector2(INF, INF)
	if _ambiance_canvas == null:
		_chercher_ambiance()
	actualiser()


func _ready() -> void:
	_chercher_ambiance()


func _chercher_ambiance() -> void:
	if rig == null or not rig.is_inside_tree():
		return
	for c in get_tree().root.find_children("*", "CanvasModulate", true, false):
		if (c as CanvasModulate).get_canvas() == rig.get_canvas():
			_ambiance_canvas = c as CanvasModulate
			break


func _sur_etat(_nom: String, duree: float) -> void:
	_reechantillonner()
	# La carte suit les fondus d'état : relue à la fin du fondu.
	if duree > 0.0 and is_inside_tree():
		get_tree().create_timer(duree + 0.05).timeout.connect(_reechantillonner)


func _reechantillonner() -> void:
	if is_instance_valid(decor):
		decor.remove_meta("carte_ambiance")
		decor.remove_meta("carte_ciel")
		_lumieres = decor.find_children("*", "PointLight2D", true, false)
	_dernier_echantillon = Vector2(INF, INF)


func _process(_delta: float) -> void:
	actualiser()


## Luminance de référence des pièces visibles du rig : le 70e centile (pondéré par l'alpha) sur
## des vignettes, soit la matière claire dominante (l'ivoire d'une armure), que l'accord de valeur
## ramène à la luminance du décor ; une moyenne laisserait les blancs trop clairs.
static func albedo_moyen(r: RigPersonnage) -> float:
	var valeurs: Array[float] = []
	for n in r.pieces:
		var sp: Sprite2D = r.pieces[n]
		if not sp.visible or sp.texture == null:
			continue
		var tex: Texture2D = sp.texture
		if tex is CanvasTexture:
			tex = (tex as CanvasTexture).diffuse_texture
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null:
			continue
		if img.is_compressed():
			img.decompress()
		img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
		for y in 16:
			for x in 16:
				var c := img.get_pixel(x, y)
				if c.a > 0.5:
					valeurs.append(c.get_luminance())
	if valeurs.is_empty():
		return LUMA_REFERENCE
	valeurs.sort()
	return valeurs[int(valeurs.size() * 0.7)]


## Position des pieds dans les coordonnées du décor.
func pieds() -> Vector2:
	if decor:
		return decor.to_local(rig.global_position)
	return rig.global_position


## Échelle de perspective, ambiance locale (rééchantillonnée quand la figure bouge), ombres.
func actualiser() -> void:
	if rig == null:
		return
	var p := pieds()
	var e := echelle_au_sol(p.y)
	if e > 0.0:
		var parent_echelle := absf(rig.get_parent().global_scale.y) if rig.get_parent() is Node2D else 1.0
		var parent_decor := absf(decor.global_scale.y) if decor else 1.0
		var k := e * facteur * parent_decor / maxf(parent_echelle, 0.001)
		rig.scale = Vector2(k * signf(rig.scale.x if rig.scale.x != 0.0 else 1.0), k)
	_ombre_portee(p)
	if p.distance_to(_dernier_echantillon) > 12.0 or absf(_dos - _dos_echantillon) > 0.05:
		_dos_echantillon = _dos
		_dernier_echantillon = p
		_ambiance_locale = ambiance_locale(p)
	var amb := _ambiance_locale
	var gain := GAIN_LUMIERE
	# Éclairage déjà peint dans les pièces (rig.json « eclairage_peint », CA1 01/12 : l'émissaire
	# en nuit) : pas d'accord de valeur ni de teinte au décor, seulement la compensation du
	# CanvasModulate ; les Light2D gardent « gain_peint » de leur gain.
	var peint := rig.has_meta("eclairage_peint")
	if peint:
		amb = Color.WHITE
		gain *= float(rig.get_meta("eclairage_peint"))
	if is_instance_valid(_ambiance_canvas) and _ambiance_canvas.visible:
		var c := _ambiance_canvas.color
		amb = Color(amb.r / maxf(c.r, 0.05), amb.g / maxf(c.g, 0.05), amb.b / maxf(c.b, 0.05))
		materiau.set_shader_parameter("comp_canvas", Vector3(1.0 / maxf(c.r, 0.05), 1.0 / maxf(c.g, 0.05), 1.0 / maxf(c.b, 0.05)))
		# Salle très sombre éclairée de lampes (vs_cales_loge, CanvasModulate #121010) : à gain
		# plein, les lampes chromaient l'armure (DA 30/11) ; l'os doit rester mat.
		gain *= lerpf(GAIN_SALLE_SOMBRE, 1.0, smoothstep(0.05, 0.4, c.get_luminance()))
	gain *= lerpf(1.0, SOMBRE_GAIN, _sombre)
	gain *= float(_cle.get("gain_lumieres", 1.0))
	materiau.set_shader_parameter("gain_lumiere", gain)
	if rig.type_rig == "astartes":
		materiau.set_shader_parameter("spec_seuil", lerpf(0.62, SOMBRE_SPEC_SEUIL, _sombre))
		materiau.set_shader_parameter("lampe_chroma", lerpf(LAMPE_CHROMA_ASTARTES, SOMBRE_LAMPE_CHROMA, _sombre * (1.0 - _dos)))
		var smax := sat_max_armure(_sombre * (1.0 - _dos))
		if not _cle.is_empty():
			smax = minf(smax, float(_cle.sat_max))
		if not armure_os(rig):
			smax = 1.0
		materiau.set_shader_parameter("sat_max", smax)
	# Les ombres en multiplication suivent la compensation du CanvasModulate (sinon rectangle noir).
	var noyau := rig.get_node_or_null(^"OmbreNoyau") as CanvasItem
	if noyau and rig.ombre:
		noyau.self_modulate = rig.ombre.self_modulate
	materiau.set_shader_parameter("ambiance", Vector3(amb.r, amb.g, amb.b))
	materiau.set_shader_parameter("soleil", _soleil)
	materiau.set_shader_parameter("froid", _froid)
	materiau.set_shader_parameter("pieds_y", rig.global_position.y)
	if not _cle.is_empty():
		var source: Vector2 = _cle.position
		materiau.set_shader_parameter("cle_cote", 1.0 if source.x >= p.x else -1.0)
		materiau.set_shader_parameter("cle_centre_x", rig.global_position.x)
		materiau.set_shader_parameter("cle_demi_largeur", rig.hauteur() * absf(rig.global_scale.y) * DEMI_LARGEUR_FIGURE)
		materiau.set_shader_parameter("miroir_x", signf(rig.scale.x) if rig.scale.x != 0.0 else 1.0)
	materiau.set_shader_parameter("hauteur", rig.hauteur() * absf(rig.global_scale.y))
	var ciel_cj := smoothstep(0.1, 0.5, _contre_jour)
	materiau.set_shader_parameter("contre_jour", maxf(ciel_cj, _dos * (1.0 - ciel_cj)))
	if rig.type_rig == "astartes":
		var acc := ciel_cj * CJ_ACCORD * (1.0 - _soleil)
		var tcj := CJ_TEINTE
		var vcj := CJ_VALEUR
		if not armure_os(rig):
			acc = 0.0
		var par_cle := false
		# « prime » (clé du décor) : la clé fixe la teinte, la valeur et le plancher de l'accord même
		# quand le contre-jour de ciel en demande un plus fort (galerie du serment, DA 03/12 :
		# l'accord 0,8 du LD cédait à celui du ciel, 0,83, et valeur et plancher restaient sans
		# effet). Sans elle, comportement d'avant (la loge et le briefing, validés ainsi).
		var prime: bool = not _cle.is_empty() and bool(_cle.get("prime", false))
		if armure_os(rig) and not _cle.is_empty() and float(_cle.accord) > 0.0 \
				and (float(_cle.accord) > acc or prime):
			acc = maxf(acc, float(_cle.accord))
			var t: Color = _cle.teinte
			tcj = Vector3(t.r, t.g, t.b)
			vcj = float(_cle.valeur)
			par_cle = true
		materiau.set_shader_parameter("cj_accord", acc)
		materiau.set_shader_parameter("cj_teinte", tcj)
		materiau.set_shader_parameter("cj_valeur", vcj)
		materiau.set_shader_parameter("cj_plancher", float(_cle.get("plancher", 0.0)) if par_cle else 0.0)
		materiau.set_shader_parameter("cj_gamma", float(_cle.get("gamma", 1.0)) if par_cle else 1.0)


## Armure os (Luna Wolves, défaut) : accord os et plafond de saturation. Une autre légion
## (rig.json « armure_os »: false) garde sa couleur peinte.
static func armure_os(r: Node) -> bool:
	return bool(r.get_meta("armure_os", true))


## Échelle du rig (pièces peintes en px source) pour sa taille réelle à y. 0 sans caméra.
func echelle_au_sol(y: float) -> float:
	var h := hauteur_px(_camera, y, taille_m)
	return h / rig.hauteur() if h > 0.0 and rig.hauteur() > 0.0 else 0.0


## Couleur du décor peint derrière la figure (de ses pieds à sa tête), ramenée à la luminance de
## référence d'une pièce en albédo : une ruelle sombre assombrit la figure, un plein jour non.
func ambiance_locale(p: Vector2) -> Color:
	var carte := carte_ambiance(decor)
	if carte == null:
		return Color.WHITE
	# Hauteur vue, échelle du point comprise (« echelle » ×6 du toit d'orvane_aube) : sans elle,
	# la fenêtre ne couvre que le sol sous les pieds et la figure passe en pièce sombre (DA 01/12).
	var h := hauteur_px(_camera, p.y, taille_m) * facteur
	if h <= 0.0:
		h = rig.hauteur() * absf(rig.scale.y)
	var t := decor.taille if decor.taille.x > 0.0 else Vector2(1920, 1080)
	var somme := Vector3.ZERO
	var n := 0.0
	var ciel_carte: Image = decor.get_meta("carte_ciel") if decor.has_meta("carte_ciel") else null
	var ciel := 0.0
	# Échantillonnage dense (12 × 5) : une ligne isolée qui tombe sur un bord clair (cadre de
	# baie) ne doit pas doubler l'ambiance quand la taille change un peu.
	for j in 12:
		for i in 5:
			var q := p + Vector2((float(i) - 2.0) * h * 0.125, -h * (float(j) + 0.5) / 12.0)
			var x := clampi(int(q.x / t.x * CARTE.x), 0, CARTE.x - 1)
			var y := clampi(int(q.y / t.y * CARTE.y), 0, CARTE.y - 1)
			var c := carte.get_pixel(x, y)
			if c.a > 0.1:
				somme += Vector3(c.r, c.g, c.b)
				n += 1.0
				if ciel_carte:
					ciel += ciel_carte.get_pixel(x, y).r
	if n == 0.0:
		return Color.WHITE
	var m := somme / n
	var l := maxf(0.2126 * m.x + 0.7152 * m.y + 0.0722 * m.z, 0.001)
	# Le soleil n'est reçu que là où le décor est peint au soleil (luminance haute).
	_soleil = smoothstep(SOLEIL_SEUILS.x, SOLEIL_SEUILS.y, l)
	# Valeur vue du décor : la carte est peinte avant le CanvasModulate ; une salle assombrie
	# (loge #121010) ne doit pas donner à l'armure la clarté de la peinture brute.
	var lv := l * facteur_canvas()
	_sombre = 1.0 - smoothstep(SOMBRE_SEUILS.x, SOMBRE_SEUILS.y, lv)
	var force := clampf(lv * ACCORD_VALEUR / maxf(_albedo, 0.05), AMBIANCE_MIN * (1.0 - SOMBRE_OMBRE * _sombre), AMBIANCE_MAX)
	# Plein air (« plein_air » du JSON du décor, DA 01/12 : la citadelle de jour) : jamais de régime
	# de pièce sombre, et un plancher de valeur pour que l'armure se lise os clair sur un toit peint
	# sombre (la figure vise p50 0,35–0,45).
	var pa := plein_air_du_decor(decor)
	if pa > 0.0:
		_sombre = 0.0
		force = maxf(force, pa)
	force *= 1.0 - SOMBRE_OMBRE * _sombre
	# Contre-jour : la part de ciel derrière la figure l'assombrit (DA 30/11, galeries à baie).
	_contre_jour = ciel / n
	# Lampe dans le dos (porte) : la face est dans l'ombre, la figure se découpe en silhouette.
	# (pas deux fois devant une baie : le ciel y compte déjà)
	force *= lerpf(1.0, DOS_FORCE, _dos * (1.0 - smoothstep(0.1, 0.5, _contre_jour)))
	var cj := lerpf(1.0, CONTRE_JOUR_FORCE, smoothstep(0.1, 0.5, _contre_jour))
	# Décor dont la baie est peinte dans un calque opaque (vs_galerie) : contre-jour imposé par
	# « contre_jour_force » du JSON du décor (force gardée par les figures).
	var cjd := contre_jour_du_decor(decor)
	if cjd < 1.0:
		_contre_jour = 1.0
		cj = minf(cj, cjd)
	force = maxf(force * cj, AMBIANCE_MIN * cj)
	var chaleur := maxf(_soleil, chaleur_lumieres(p - Vector2(0.0, h * 0.5)))
	var tn := m / maxf(m.x, maxf(m.y, m.z))
	# Pièce sombre éclairée d'une lampe chaude : la teinte vue est celle de la lampe (feu, ambre).
	if _sombre > 0.0 and _teinte_lampe != Vector3.ZERO:
		# (pas en silhouette devant une lampe froide : la porte de la loge garde son liseré froid)
		tn = tn.lerp(_teinte_lampe, 0.5 * _sombre * chaleur * (1.0 - _dos))
		tn /= maxf(tn.x, maxf(tn.y, tn.z))
	_froid = froid_de(tn, chaleur) if rig.type_rig == "astartes" else 0.0
	var teinte := teinte_accordee(tn, rig.type_rig == "astartes", chaleur, _sombre * (1.0 - _dos))
	return Color(teinte.x * force, teinte.y * force, teinte.z * force)


## Clé d'un décor pour une figure : {} si la clé est réservée à d'autres (« seulement »).
static func cle_pour(cle: Dictionary, perso: String) -> Dictionary:
	if typeof(cle.get("par_figure")) == TYPE_DICTIONARY and cle.par_figure.has(perso):
		return cle.par_figure[perso]
	var seul: Array = cle.get("seulement", [])
	if not seul.is_empty() and not perso in seul:
		return {}
	return cle


## Pièces d'un rig qui gardent le blanc os sous une variante d'armure (« exceptions » :
## {"krenn": {"epauliere_avant": "blanc_os"}}).
static func pieces_blanc_os(variante: Dictionary, perso: String) -> Array:
	var ex = variante.get("exceptions", {})
	if typeof(ex) != TYPE_DICTIONARY or typeof(ex.get(perso)) != TYPE_DICTIONARY:
		return []
	var r: Array = []
	for k in ex[perso]:
		if String(ex[perso][k]) == "blanc_os":
			r.append(String(k))
	return r


## Teinte du décor appliquée à la figure. Astartes (retour DA 30/11) : l'ivoire « os et lune » ne
## prend la teinte de scène qu'à « accord_force » (data/blanc_os.json, 50 %) et ne vire jamais au
## kaki : le vert ne dépasse pas le rouge. Rig (GD 30/11) : l'ivoire reste
## chaud, ombres brun-gris et non gris bleu : la teinte de scène est réduite (ACCORD_ASTARTES_RIG
## × accord_force) et réchauffée (CHAUD_ASTARTES).
## Ombre froide (DA 30/11) : sans source chaude, sur un décor bleu, l'accord monte à
## ACCORD_ASTARTES_FROID, le réchauffement disparaît et le bleu final rattrape le rouge de l'ivoire
## (os_teinte × teinte : B ≥ R), sinon l'ivoire × ambiant sombre vire au taupe olive.
## « chaleur » : 1 au soleil ou sous une lampe chaude, 0 dans l'ombre sans source.
## « contre_jour_force » du JSON du décor (1 si absent).
static func contre_jour_du_decor(d: Decor25D) -> float:
	if d == null:
		return 1.0
	if d.has_meta("contre_jour_force"):
		return d.get_meta("contre_jour_force")
	var v := 1.0
	var chemin := Decor25D.chemin_json(d.id_decor)
	if FileAccess.file_exists(chemin):
		var j = JSON.parse_string(FileAccess.get_file_as_string(chemin))
		if typeof(j) == TYPE_DICTIONARY and typeof(j.get("contre_jour_force")) in [TYPE_FLOAT, TYPE_INT]:
			v = clampf(float(j.contre_jour_force), 0.05, 1.0)
	d.set_meta("contre_jour_force", v)
	return v


## Plancher de force des figures d'un décor de plein jour : « plein_air » du JSON (true vaut
## PLEIN_AIR_FORCE, un nombre donne le plancher), 0 si absent.
static func plein_air_du_decor(d: Decor25D) -> float:
	if d == null:
		return 0.0
	if d.has_meta("plein_air"):
		return d.get_meta("plein_air")
	var v := 0.0
	var chemin := Decor25D.chemin_json(d.id_decor)
	if FileAccess.file_exists(chemin):
		var j = JSON.parse_string(FileAccess.get_file_as_string(chemin))
		if typeof(j) == TYPE_DICTIONARY:
			var x = j.get("plein_air")
			if typeof(x) == TYPE_BOOL and x:
				v = PLEIN_AIR_FORCE
			elif typeof(x) in [TYPE_FLOAT, TYPE_INT]:
				v = clampf(float(x), 0.0, PLEIN_AIR_FORCE_MAX)
	d.set_meta("plein_air", v)
	return v


## Plafond de saturation de l'armure d'un rig Astartes : SAT_MAX_ASTARTES en salle claire, levé
## en pièce sombre (« sombre » côté lampe, 0 à 1) pour garder l'ambre de la lampe.
static func sat_max_armure(sombre: float) -> float:
	return lerpf(SAT_MAX_ASTARTES, 1.0, clampf(sombre, 0.0, 1.0))


static func froid_de(teinte: Vector3, chaleur: float) -> float:
	return clampf((teinte.z - teinte.x) * 10.0, 0.0, 1.0) * (1.0 - clampf(chaleur, 0.0, 1.0))


static func teinte_accordee(teinte: Vector3, astartes: bool, chaleur := 1.0, sombre := 0.0) -> Vector3:
	if not astartes:
		# Humain : une teinte de scène saturée (aube bleue) éteindrait les bruns ; 75 %, et 50 %
		# sous une source chaude (soleil peint, lampe chaude), qui éclaire déjà la figure.
		var th := Vector3.ONE.lerp(teinte, lerpf(ACCORD_HUMAIN, ACCORD_HUMAIN_CHAUD, clampf(chaleur, 0.0, 1.0)))
		return th / maxf(th.x, maxf(th.y, th.z))
	var froid := froid_de(teinte, chaleur)
	var accord_chaud := lerpf(float(Decor25D.blanc_os().get("accord_force", 0.5)) * ACCORD_ASTARTES_RIG,
		SOMBRE_ACCORD, sombre)
	var accord := lerpf(accord_chaud, ACCORD_ASTARTES_FROID, froid)
	var t := Vector3.ONE.lerp(teinte, accord) * CHAUD_ASTARTES.lerp(Vector3.ONE, froid)
	t.y = minf(t.y, t.x)  # jamais plus vert que rouge : sur l'ivoire, ça vire au kaki
	if froid > 0.0:
		var os := OS_TEINTE_RIG
		# Bleu final ≥ rouge final sur l'ivoire, au prorata du froid.
		t.z = maxf(t.z, lerpf(t.z, t.x * os.r / os.b * MARGE_FROID, froid))
		t.y = minf(t.y, t.x * os.r / os.g)
		# Même valeur que l'accord chaud : le bleu ne doit pas assombrir la figure.
		var tc := Vector3.ONE.lerp(teinte, accord_chaud) * CHAUD_ASTARTES
		tc.y = minf(tc.y, tc.x)
		tc /= maxf(tc.x, maxf(tc.y, tc.z))
		var tn := t / maxf(t.x, maxf(t.y, t.z))
		var luma := func(v: Vector3) -> float: return 0.2126 * v.x + 0.7152 * v.y + 0.0722 * v.z
		return tn * lerpf(1.0, luma.call(tc) / maxf(luma.call(tn), 0.01), froid)
	return t / maxf(t.x, maxf(t.y, t.z))


## Part de la peinture vue à travers le CanvasModulate (1 en salle claire, ~0,28 sous #121010).
func facteur_canvas() -> float:
	if not is_instance_valid(_ambiance_canvas) or not _ambiance_canvas.visible:
		return 1.0
	return sqrt(clampf(_ambiance_canvas.color.get_luminance() / CANVAS_REFERENCE, 0.0, 1.0))


## Chaleur reçue des lampes chaudes du décor (PointLight2D à dominante rouge) au point p (mi-hauteur
## de la figure) : 0 à 1. Une lampe qui touche la figure, même faible (liseré sodium), compte pleinement.
func chaleur_lumieres(p: Vector2) -> float:
	var c := 0.0
	var meilleure := 0.0
	_teinte_lampe = Vector3.ZERO
	for l in _lumieres:
		if not is_instance_valid(l):
			continue
		var lum := l as PointLight2D
		if lum == null or not lum.enabled or not lum.is_visible_in_tree() or lum.energy <= 0.01:
			continue
		if lum.color.r < lum.color.b * 1.15:
			continue
		var lp := decor.to_local(lum.global_position) if decor else lum.global_position
		var portee := (lum.texture.get_size().x * lum.texture_scale * 0.5) if lum.texture else 512.0
		var dist := lp.distance_to(p)
		if dist < portee:
			var k := lum.energy * (1.0 - dist / portee)
			c = maxf(c, smoothstep(0.02, 0.1, k))
			if k > meilleure:
				meilleure = k
				var lc := Vector3(lum.color.r, lum.color.g, lum.color.b)
				_teinte_lampe = lc / maxf(lc.x, maxf(lc.y, lc.z))
	return c


## Carte basse définition du décor peint tel qu'il est composé (calques visibles, du fond vers
## l'avant, sans foules, additifs ni avant-plans) ; gardée en méta jusqu'au changement d'état.
static func carte_ambiance(d: Decor25D) -> Image:
	if d == null:
		return null
	if d.has_meta("carte_ambiance"):
		return d.get_meta("carte_ambiance")
	var carte := Image.create(CARTE.x, CARTE.y, false, Image.FORMAT_RGBA8)
	carte.fill(Color(0, 0, 0, 0))
	# Couverture du ciel (r = 1 là où le ciel ou l'espace se voit) : contre-jour des figures.
	var ciel_img := Image.create(CARTE.x, CARTE.y, false, Image.FORMAT_RGBA8)
	ciel_img.fill(Color(0, 0, 0, 1))
	var t := d.taille if d.taille.x > 0.0 else Vector2(1920, 1080)
	# Décor au format texte (ép. 2, Decor25D « calques_texte ») : carte vide, figures neutres.
	var en_texte := bool(d.get_meta("calques_texte", false))
	for c in d.calques:
		if not c.visible or en_texte:
			continue
		var nom := String(c.name).to_lower()
		if nom.contains("avant_plan") or nom.contains("particule") or nom.contains("brume") \
				or nom.contains("lisere") or nom.contains("personnage") or nom.contains("fenetres_allumees"):
			continue
		# Ciel et espace derrière une baie : une figure devant est à contre-jour, pas éclairée par
		# eux ; ils comptent comme une ombre (CONTRE_JOUR), jamais comme leur propre clarté.
		var ciel := nom.contains("exterieur") or nom.contains("ciel") or nom.contains("flotte")
		var spr := c.get_node_or_null(^"Image") as Sprite2D
		if spr == null or not spr.visible or spr.texture == null:
			continue
		# États en fondu (modulate_par_etat, calques d'état à alpha 0) : la carte suit l'état affiché.
		var mod: Color = c.modulate * spr.modulate * spr.self_modulate if c is CanvasItem else spr.modulate * spr.self_modulate
		if mod.a <= 0.02:
			continue
		var mat := spr.material as CanvasItemMaterial
		if mat and mat.blend_mode != CanvasItemMaterial.BLEND_MODE_MIX:
			continue
		var tex: Texture2D = spr.texture.diffuse_texture if spr.texture is CanvasTexture else spr.texture
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null:
			continue
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		# Le calque couvre sa zone du décor (position et échelle de l'image).
		var zone := Rect2(spr.position, Vector2(tex.get_size()) * spr.scale)
		if spr.centered:
			zone.position -= zone.size / 2.0
		var w := maxi(1, int(zone.size.x / t.x * CARTE.x))
		var h := maxi(1, int(zone.size.y / t.y * CARTE.y))
		img.resize(w, h, Image.INTERPOLATE_BILINEAR)
		if ciel:
			for y in h:
				for x in w:
					var px := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(CONTRE_JOUR, px.a * mod.a))
		elif not mod.is_equal_approx(Color.WHITE):
			for y in h:
				for x in w:
					img.set_pixel(x, y, img.get_pixel(x, y) * mod)
		var origine := Vector2i(int(zone.position.x / t.x * CARTE.x), int(zone.position.y / t.y * CARTE.y))
		carte.blend_rect(img, Rect2i(Vector2i.ZERO, Vector2i(w, h)), origine)
		var masque := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var v := 1.0 if ciel else 0.0
		for y in h:
			for x in w:
				masque.set_pixel(x, y, Color(v, v, v, img.get_pixel(x, y).a))
		ciel_img.blend_rect(masque, Rect2i(Vector2i.ZERO, Vector2i(w, h)), origine)
	d.set_meta("carte_ambiance", carte)
	d.set_meta("carte_ciel", ciel_img)
	return carte


## Ombre portée : la source la plus forte derrière la figure (plus loin qu'elle, donc plus haut à
## l'écran) et à portée allonge une tache vers la caméra, à l'opposé de la source.
func _ombre_portee(p: Vector2) -> void:
	var meilleure: Node2D = null
	var force := 0.0
	# Lampe froide dans le dos (porte, baie) : la figure est découpée en silhouette, liseré seul ;
	# une lampe chaude derrière (brasero, lampe de quartier) n'éteint pas la face.
	_dos = 0.0
	for l in _lumieres:
		if not is_instance_valid(l):
			continue
		var lum := l as PointLight2D
		if lum == null or not lum.enabled or not lum.is_visible_in_tree() or lum.energy <= 0.01:
			continue
		var lp := decor.to_local(lum.global_position) if decor else lum.global_position
		if lp.y >= p.y - 10.0:
			continue
		var portee := (lum.texture.get_size().x * lum.texture_scale * 0.5) if lum.texture else 512.0
		var dist := lp.distance_to(p)
		if dist >= portee:
			continue
		var f := lum.energy * (1.0 - dist / portee)
		if lum.color.b > lum.color.r:
			_dos = maxf(_dos, clampf(f * 4.0, 0.0, 1.0))
		if f > force:
			force = f
			meilleure = lum
	# « portee » de la clé du décor (soleil peint sans PointLight2D, ex. bivouac au couchant, DA
	# 02/12) : la source de la clé projette l'ombre à cette force quand aucune lampe ne le fait.
	var source_cle: bool = not _cle.is_empty() and float(_cle.get("portee", 0.0)) > 0.0 and _cle.position != Vector2.ZERO
	var depuis_cle: bool = (meilleure == null or force < 0.05) and source_cle
	if depuis_cle:
		force = float(_cle.portee)
	elif meilleure == null or force < 0.05:
		ombre_portee.visible = false
		return
	var lp2: Vector2 = _cle.position if depuis_cle \
		else (decor.to_local(meilleure.global_position) if decor else meilleure.global_position)
	var dir := (p - lp2).normalized()
	# Projetée au sol : l'axe de profondeur est écrasé à l'écran.
	var d_sol := Vector2(dir.x, dir.y * 0.5).normalized()
	var h := rig.hauteur()
	var longueur := h * clampf(0.5 + force * 0.6, 0.5, 1.1)
	if depuis_cle:
		# Soleil bas (« portee_longueur » de la clé) : ombre plus longue, comme celles des caisses peintes.
		longueur *= float(_cle.get("portee_longueur", 1.0))
	var largeur := h * (0.30 if rig.type_rig == "astartes" else 0.24)
	# Dans le repère du rig (miroir compris) : la tache de 256 px est mise à la taille voulue.
	var d_loc := Vector2(d_sol.x * signf(rig.scale.x if rig.scale.x != 0.0 else 1.0), d_sol.y)
	ombre_portee.rotation = d_loc.angle()
	ombre_portee.scale = Vector2(longueur, largeur) / 256.0
	ombre_portee.position = d_loc * longueur * 0.45
	ombre_portee.modulate = Color(1, 1, 1, clampf(force * 0.7, 0.15, 0.6))
	ombre_portee.self_modulate = rig.ombre.self_modulate if rig.ombre else Color.WHITE
	ombre_portee.visible = true


static var _noyau: Texture2D


## Noyau de l'ombre de contact : plus sombre au centre, bord doux.
static func tache_noyau() -> Texture2D:
	if _noyau == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.6, 0.85, 1.0])
		g.colors = PackedColorArray([Color(0.05, 0.045, 0.055, 0.95), Color(0.05, 0.045, 0.055, 0.85), Color(0.05, 0.045, 0.055, 0.35), Color(0.05, 0.045, 0.055, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_noyau = t
	return _noyau


## Tache ronde dégradée (256 px) : ombre de contact de secours et ombre portée, en multiplication
## (RVB = teinte de l'ombre, alpha = force), comme ombre_contact.png de Tools.
static func tache() -> Texture2D:
	if _tache == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.118, 0.106, 0.125, 0.75), Color(0.118, 0.106, 0.125, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_tache = t
	return _tache


## Ombre de contact plus serrée (« ombre_contact » < 1 de la clé du décor) : ombre du rig.json et
## noyau rétrécis en largeur autour des pieds.
func _serrer_ombre_contact(f: float) -> void:
	if is_equal_approx(f, 1.0) or rig == null:
		return
	if rig.ombre and rig.ombre.texture and not rig.ombre.has_meta("serree"):
		var o := rig.ombre
		var w := o.texture.get_size().x * o.scale.x
		var cx := (o.position.x + w * 0.5) if not o.centered else o.position.x
		o.scale.x *= f
		o.position.x = (cx - w * f * 0.5) if not o.centered else cx
		o.set_meta("serree", true)
	var k := rig.get_node_or_null(^"OmbreNoyau") as Sprite2D
	if k and not k.has_meta("serree"):
		k.scale.x *= f
		k.set_meta("serree", true)
