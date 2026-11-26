extends SceneTree
## Espelho 3D na Galeria: captura as 6 posições de cada espelho (o feixe acompanha) e o estado resolvido.
## Uso (com janela): godot --path Projeto -s res://testes/visuais/captura_galeria3d.gd -- <pasta>
var q := 0; var pasta := ""; var k := 0; var c
func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(pasta)
func _process(_d: float) -> bool:
	q += 1
	if q == 2:
		var e = root.get_node("/root/EstadoTeste"); e.sala_espelhos = false; e.fase_essencia = 0; e.dificuldade = 0
		change_scene_to_file("res://cenas/areas/sala_espelhos.tscn"); return false
	c = current_scene
	if c == null or not c.scene_file_path.contains("sala_espelhos"): return false
	if q == 20: c.jogador.global_position = Vector2(c.M1.x - 70, 520); c._ilusao_feita = true  # sem ilusão nas fotos
	# 1º espelho: 6 posições (2º já na posição certa para mostrar o caminho inteiro quando o 1º acerta)
	if q >= 40 and q < 40 + 6 * 25 and (q - 40) % 25 == 0:
		var i: int = (q - 40) / 25
		c.estado = [i, c.certo[1]]; c._ang = [c.angulos[0][i], c.angulos[1][c.certo[1]]]
	if q >= 40 and q < 40 + 6 * 25 and (q - 40) % 25 == 20:
		root.get_texture().get_image().save_png("%s/m1_%d.png" % [pasta, (q - 40) / 25])
	var b := 40 + 6 * 25
	if q >= b and q < b + 6 * 25 and (q - b) % 25 == 0:
		var i: int = (q - b) / 25
		c.estado = [c.certo[0], i]; c._ang = [c.angulos[0][c.certo[0]], c.angulos[1][i]]
	if q >= b and q < b + 6 * 25 and (q - b) % 25 == 20:
		root.get_texture().get_image().save_png("%s/m2_%d.png" % [pasta, (q - b) / 25])
	if q == b + 6 * 25 + 5:
		print("certos ", c.certo, " angulos ", c.angulos); return true
	return false
