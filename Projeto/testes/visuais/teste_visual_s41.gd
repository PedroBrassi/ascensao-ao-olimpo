extends SceneTree
## Capturas rápidas do portão s41 na câmera do jogo: herói ao lado do portão fechado, etapas da abertura e aberto.
## Uso: xvfb-run … -s res://testes/visuais/teste_visual_s41.gd -- <pasta>
var t := 0.0; var q := 0; var saida := ""; var d := {}
func _initialize() -> void:
	saida = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if not d.has(n): d[n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 1; e.fase_id = "ares"; change_scene_to_file("res://cenas/areas/area03_ares.tscn"); return false
	var c := current_scene
	if c == null or c.get("portao3d") == null: return false
	for en in c.get_tree().get_nodes_in_group(&"inimigos"): en.visible = false; en.set_physics_process(false)
	c.jogador.global_position.x = 887.0; c.jogador.get_node("Visual").scale.x = 1.0
	if t > 1.2: _cap("1_fechado"); if not d.has("vp"): d["vp"] = true; c.portao3d._vp.get_texture().get_image().save_png(saida + "/vp.png")
	if t > 1.3 and not d.has("ab"): d["ab"] = t; c.portao3d.abrir()
	if d.has("ab"):
		if t > d.ab + 0.45: _cap("2_ferrolho")
		if t > d.ab + 1.0: _cap("3_corrente")
		if t > d.ab + 2.4: _cap("4_subindo")
		if t > d.ab + 4.6: _cap("5_aberto"); return true
	return false
