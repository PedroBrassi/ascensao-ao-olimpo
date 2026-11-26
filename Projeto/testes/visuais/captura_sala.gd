extends SceneTree
## Prévia do Salão dos Espelhos: <estado: inicio|m2|aberta> <png>. Coloca o herói junto do 1º espelho (ou da coluna).
var q := 0; var est := ""; var png := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); est = a[0]; png = a[1]
	root.get_node("/root/EstadoTeste").sala_espelhos = false
	change_scene_to_file("res://cenas/areas/sala_espelhos.tscn")
func _process(_d: float) -> bool:
	q += 1; var c := current_scene
	if c == null: return false
	if q == 5:
		c.jogador.global_position = Vector2(c.M1.x + 30 if est == "inicio" else c.M2.x + 20, 520)
		if est != "inicio":
			while c.trajeto()[1] == "": c.girar(0)
		if est == "aberta":
			while c.trajeto()[1] != "receptor": c.girar(1)
	if q == 90: root.get_texture().get_image().save_png(png); return true
	return false
