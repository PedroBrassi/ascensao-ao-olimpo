extends SceneTree
## Captura rápida de uma cena com o herói parado (conferir cenário/chão). Uso: -- <cena> <png> [x_heroi] [quadro]
var q := 0
func _initialize() -> void: change_scene_to_file(OS.get_cmdline_user_args()[0])
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene
	if q == 20 and c and "jogador" in c and c.jogador:
		var a := OS.get_cmdline_user_args(); c.jogador.global_position.x = float(a[2]) if a.size() > 2 else 500.0
	if q == (int(OS.get_cmdline_user_args()[3]) if OS.get_cmdline_user_args().size() > 3 else 60): root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1]); return true
	return false
