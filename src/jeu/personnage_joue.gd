class_name PersonnageJoue
extends Node2D
## Personnage joué dans les phases d'exploration : déplacement sur le plan du sol (2.5D).
## Touches : ZQSD / WASD (position physique, valable en AZERTY comme en QWERTY) ou flèches.
## Plus haut sur l'écran = plus loin : le personnage rapetisse un peu (profondeur).

@export var vitesse := 300.0
var actif := false
## Zone de marche, en pixels du décor (x, y du sol).
var limites := Rect2(100, 800, 3640, 200)
## Sprite d'un bloc ou RigPersonnage (origine aux pieds dans les deux cas).
var sprite: Node2D
## Vrai pendant une image où le joueur a bougé (invite de déplacement, inactivité).
var en_mouvement := false
var _temps := 0.0


func _process(delta: float) -> void:
	var v := Input.get_vector("gauche", "droite", "haut", "bas") if actif else Vector2.ZERO
	en_mouvement = v != Vector2.ZERO
	if en_mouvement:
		position += Vector2(v.x, v.y * 0.6) * vitesse * delta
		position = position.clamp(limites.position, limites.end)
		if v.x != 0.0:
			orienter(v.x < 0.0)
		_temps += delta
	elif sprite:
		_temps = 0.0
	if sprite is RigPersonnage:
		(sprite as RigPersonnage).marche = 1.0 if en_mouvement else 0.0
	elif sprite:
		sprite.position.y = -absf(sin(_temps * 9.0)) * 5.0
		# En marche, le pas prend le relais de la respiration (fondu court, pas de saut).
		var vie := VieFigure.de(sprite)
		if vie:
			vie.intensite = move_toward(vie.intensite, 0.25 if en_mouvement else 1.0, delta * 3.0)
	# Un rig intégré au décor prend sa taille de la perspective du décor (IntegrationFigure).
	if sprite and IntegrationFigure.de(sprite):
		scale = Vector2.ONE
		return
	var k := inverse_lerp(limites.position.y, limites.end.y, position.y)
	scale = Vector2.ONE * lerpf(0.9, 1.05, clampf(k, 0.0, 1.0))


## Distance « au sol » : l'écart vertical compte moins (plan du sol vu de biais).
func distance_sol(p: Vector2) -> float:
	var d := p - position
	return Vector2(d.x, d.y * 1.6).length()


## Tourne la figure vers la gauche (vrai) ou la droite, qu'elle soit un sprite d'un bloc ou un rig.
func orienter(vers_gauche: bool) -> void:
	if sprite is Sprite2D:
		(sprite as Sprite2D).flip_h = vers_gauche
	elif sprite:
		sprite.scale.x = absf(sprite.scale.x) * (-1.0 if vers_gauche else 1.0)
