extends SceneTree
## Painel de objetivo: captura com o painel aberto (q 40) e depois que vira a linha curta (q 260). Uso: -- <cena> <pasta>
var q := 0
func _initialize() -> void: change_scene_to_file(OS.get_cmdline_user_args()[0])
func _process(_d: float) -> bool:
	q += 1
	var a := OS.get_cmdline_user_args()
	if q == 40: root.get_texture().get_image().save_png(a[1] + "/obj_aberto.png")
	if q == 260: root.get_texture().get_image().save_png(a[1] + "/obj_linha.png"); return true
	return false
