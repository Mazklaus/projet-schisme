extends GutTest
## Contrat des rigs (DA 08/12) : normales vers l'extérieur, convention OpenGL dans l'espace de
## l'image (rouge > 128 sur le bord DROIT d'une pièce, vert > 128 sur son bord HAUT), dans toutes
## les vues ; normale au cadre exact de sa pièce. Même mesure que tools/sprites/verifier_normales.py
## (qui sait aussi corriger) : bords de la silhouette, ligne par ligne (X) et colonne par colonne (Y).

const SEUIL := 0.2  # le contrôle CI ne refuse que les inversions nettes ; l'outil corrige dès 0,1


## Score d'un axe : ligne par ligne (axe X) ou colonne par colonne (axe Y), composante de la
## normale sur le quart extérieur de chaque côté de la silhouette, + du côté droit / haut.
func _score(piece: Image, normale: Image, axe_y: bool) -> float:
	var w := piece.get_width()
	var h := piece.get_height()
	var lignes := w if axe_y else h
	var long := h if axe_y else w
	var total := 0.0
	var compte := 0
	for i in lignes:
		var opaques: Array[int] = []
		for j in long:
			var p := Vector2i(i, j) if axe_y else Vector2i(j, i)
			if piece.get_pixelv(p).a > 0.78:
				opaques.append(j)
		if opaques.size() < 4:
			continue
		var mi := (opaques[0] + opaques[-1]) / 2.0
		var demi := maxf((opaques[-1] - opaques[0]) / 2.0, 1.0)
		for j in opaques:
			var t := (j - mi) / demi
			if absf(t) <= 0.5:
				continue
			var p := Vector2i(i, j) if axe_y else Vector2i(j, i)
			var c := normale.get_pixelv(p)
			var v := (c.g if axe_y else c.r) * 2.0 - 1.0
			# Y : + vers le haut de l'image, donc du côté des petits j.
			total += v * (-signf(t) if axe_y else signf(t))
			compte += 1
	return total / compte if compte >= 30 else 0.0


func test_normales_vers_l_exterieur_et_au_cadre() -> void:
	var defauts: Array = []
	var n_rigs := 0
	for perso in DirAccess.get_directories_at("res://assets/personnages"):
		for vue in DirAccess.get_directories_at("res://assets/personnages/" + perso):
			var dossier := "res://assets/personnages/%s/%s" % [perso, vue]
			if not vue.begins_with("pied") or not FileAccess.file_exists(dossier + "/rig.json"):
				continue
			n_rigs += 1
			for f in DirAccess.get_files_at(dossier):
				if not f.ends_with("_normal.png"):
					continue
				var fp := dossier + "/" + f.trim_suffix("_normal.png") + ".png"
				if not FileAccess.file_exists(fp):
					continue
				var piece := Image.load_from_file(ProjectSettings.globalize_path(fp))
				var normale := Image.load_from_file(ProjectSettings.globalize_path(dossier + "/" + f))
				if piece == null or normale == null:
					continue
				if piece.get_size() != normale.get_size():
					defauts.append("%s/%s : taille %s ≠ pièce %s" % [dossier, f, normale.get_size(), piece.get_size()])
					continue
				for axe_y in [false, true]:
					var s := _score(piece, normale, axe_y)
					if s <= -SEUIL:
						defauts.append("%s/%s : %s inversé (%.2f)" % [dossier, f, "Y" if axe_y else "X", s])
	assert_gt(n_rigs, 0, "aucun rig trouvé")
	assert_eq(defauts.size(), 0, "normales hors contrat (corriger : python3 tools/sprites/verifier_normales.py --corriger) :\n" + "\n".join(defauts))
