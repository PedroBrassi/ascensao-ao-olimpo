extends SceneTree
## Captura do painel de escolha da dificuldade (menu → Novo jogo). Uso: -- <png>
var q := 0
func _initialize() -> void: change_scene_to_file("res://cenas/menu_inicial.tscn")
func _process(_d: float) -> bool:
	q += 1
	if q == 10: current_scene._abrir_escolha()
	if q == 40: root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); return true
	return false
