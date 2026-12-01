extends SceneTree
## Capturas do herói no primeiro diálogo do Santuário de Afrodite (antes/depois da correção dos pés, v14).
## Uso (xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_pes_afrodite.gd -- <pasta>
var pasta := ""; var q := 0; var t := 0.0; var d := {}
func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n)
func _process(dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.conversa_afrodite = false; e.entrada_pendente = "santuario"
		change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with("chefe_afrodite.tscn") or c.get("jogador") == null: return q > 300
	t += dt
	if not d.has("q1"): d["q1"] = true; _cap("0_primeiro_quadro")
	if t > 1.5: _cap("1_dialogo")
	if t > 4.0: _cap("2_dialogo"); return true
	return false
