extends SceneTree
## Capturas da Antecâmara (grade fechada, abrindo e aberta) e dos Arquivos na câmera do jogo.
## Uso (com janela/xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_antecamara.gd -- <pasta>
var pasta := ""; var q := 0; var t := 0.0; var d := {}
func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if not d.has(n): d[n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n)
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 1; e.fase_id = "ares"; e.entrada_pendente = ""
		change_scene_to_file("res://cenas/areas/antecamara_ares.tscn"); return false
	var c := current_scene
	if c == null: return false
	if c.scene_file_path.ends_with("antecamara_ares.tscn"):
		c.jogador._protecao = 1.0
		if is_instance_valid(c.guarda) and t < 1.6: c.guarda.set_physics_process(false)
		if t > 1.5: _cap("ante_1_fechada")
		if t > 1.6 and not d.has("hit"): d["hit"] = true; c.mecanismo.receber_dano(1)
		if t > 3.0: _cap("ante_2_abrindo")
		if t > 6.0: _cap("ante_3_aberta")
		if t > 6.2 and not d.has("arq"): d["arq"] = true; change_scene_to_file("res://cenas/areas/sala_arquivos.tscn"); d["t_arq"] = t
	elif c.scene_file_path.ends_with("sala_arquivos.tscn"):
		if t > d.t_arq + 1.5 and not d.has("pos"): d["pos"] = true; c.jogador.global_position.x = 400.0
		if t > d.t_arq + 2.5: _cap("arq_1_mesa")
		if t > d.t_arq + 2.6: return true
	return t > 30.0
