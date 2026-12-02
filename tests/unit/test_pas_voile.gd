extends GutTest
## Pas des rigs sous le voile noir (QA 01/12) : ils s'éteignent avec l'image.


func after_each() -> void:
	RigPersonnage.voile = null


func test_sans_voile_gain_plein() -> void:
	RigPersonnage.voile = null
	assert_eq(RigPersonnage.gain_pas(), 1.0)


func test_voile_noir_coupe_les_pas() -> void:
	var v := ColorRect.new()
	add_child_autofree(v)
	RigPersonnage.voile = v
	v.modulate.a = 1.0
	assert_eq(RigPersonnage.gain_pas(), 0.0, "sous le noir : aucun pas")
	v.modulate.a = 0.25
	assert_almost_eq(RigPersonnage.gain_pas(), 0.75, 0.001, "pendant le fondu : les pas baissent avec l'image")
