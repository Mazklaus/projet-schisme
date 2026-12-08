extends GutTest
## Boucle d'images d'un calque (« boucle » : feux de la barricade).


func test_planche_garde_la_boucle() -> void:
	var g := {"resolution": [1920, 1080], "calques": [
		{"fichier": "calques/46_tirs.png", "ordre": 46, "fusion": "additif",
		 "boucle": {"images": ["calques/33_feux.png", "calques/33_feux_f01.png"], "ips": 9}}]}
	var d := Decor25D.depuis_planche(g, "res://assets/decors/orvane_bloc")
	assert_eq(d.calques.size(), 1)
	assert_true(d.calques[0].has("boucle"))
	assert_eq(int(d.calques[0].boucle.ips), 9)


func test_planche_garde_la_position_d_un_calque_rogne() -> void:
	# Lead 08/12 : calque rogné à sa zone utile (budget de textures) ; sans « position », il
	# s'affichait collé en haut à gauche.
	var g := {"resolution": [1920, 1080], "calques": [
		{"fichier": "calques/46_tirs.png", "ordre": 46, "position": [167, 597]}]}
	var d := Decor25D.depuis_planche(g, "res://assets/decors/orvane_bloc")
	assert_eq(d.calques[0].get("position"), [167.0, 597.0])
