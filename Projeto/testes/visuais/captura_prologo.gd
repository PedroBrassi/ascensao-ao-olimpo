extends SceneTree
## Captura uma página do prólogo com o texto completo. Uso: -- <indice> <png>
var q := 0
func _initialize() -> void: change_scene_to_file("res://cenas/historia/abertura.tscn")
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene; var a := OS.get_cmdline_user_args()
	if c == null: return false
	if q == 5:
		while c.indice < int(a[0]): c._texto.visible_ratio = 1.0; c._avancar()
	if q == 75:
		if c._tw: c._tw.kill()
		c._texto.visible_ratio = 1.0
	if q == 80: print("TXT ", c._texto.text, " ratio=", c._texto.visible_ratio, " linhas=", c._texto.get_line_count(), " vis=", c._texto.get_visible_line_count(), " tam=", c._texto.size); root.get_texture().get_image().save_png(a[1]); return true
	return false
