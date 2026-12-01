extends SceneTree
## Captura a página do epílogo com a fala de Cronos sobre o fragmento (v14) e confere se o texto coube na caixa.
## Uso (xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_fala_cronos.gd -- <pasta>
var pasta := ""; var q := 0; var s := 0.0; var d := {}
func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(pasta)
func _process(dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 5
		change_scene_to_file("res://cenas/historia/epilogo.tscn"); return false
	var c := current_scene
	if c == null or c.get("fase_escolha") == null: return q > 300
	s += dt
	if s > 0.5 and not d.has("pula"):   # o save de teste retoma na escolha: volta para a página anterior à fala e avança
		d["pula"] = true; c.fase_escolha = ""; c._escolhas.hide(); c.indice = 4; c._texto.visible_ratio = 1.0; c._avancar()
	if c.indice == 5:
		if not d.has("t5"): d["t5"] = s
		if s > d.t5 + 7.0:   # deixa o texto terminar de aparecer
			var tx: Label = c._texto
			print("CRONOS texto=", tx.text.substr(0, 60), "… linhas=", tx.get_line_count(), " visíveis=", tx.get_visible_line_count(), " cabe=", tx.get_line_count() <= tx.get_visible_line_count() or tx.max_lines_visible < 0 and tx.get_line_count() * 30 <= tx.size.y + 4)
			root.get_texture().get_image().save_png(pasta + "/epilogo_fala_cronos.png"); print("CAP epilogo_fala_cronos")
			return true
	return s > 30.0
