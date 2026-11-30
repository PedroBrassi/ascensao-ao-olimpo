extends SceneTree
## Capturas do desfecho do Santuário (espelhos da contenção, folha de bronze do preço, mapa da rota) na câmera do jogo.
## Uso (com janela/xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_santuario.gd -- <pasta>
var pasta := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var held := {}
func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n)
func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void: _acao(n, true); d["solta_" + n] = q + 2
func _process(dt: float) -> bool:
	q += 1; t += dt
	for k in d.keys(): if k.begins_with("solta_") and q >= d[k]: _acao(k.substr(6), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.conversa_afrodite = true; e.entrada_pendente = ""
		change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn"); return false
	var c := current_scene
	if c == null or c.get("_narr") == null: return false
	if not c.scene_file_path.ends_with("chefe_afrodite.tscn"): return true
	var n = c._narr; var j = c.jogador
	j._protecao = maxf(j._protecao, 0.5)
	var falas: Array = c.find_children("*", "CanvasLayer", true, false).filter(func(x): return x.has_method("completo") and x.get("ativo") == true)
	for dl in falas:
		if dl.completo():
			if not d.has("ok"): d["ok"] = t
			if t > d.ok + 1.2: _toque("ui_accept"); d.erase("ok")
	match f:
		0:
			if n.estado == "luta" and t > 1.5: c.chefe._protecao = 0.0; c.chefe.receber_dano(50); f = 1; d["t1"] = t
		1:
			if n.estado == "contencao" and not d.has("cont"): d["cont"] = t
			if d.has("cont") and t > d.cont + 1.6: _cap("1_espelhos")
			if n.estado == "armado" and n._armar_em <= 0.0 and not d.has("golpe"): d["golpe"] = true; _toque("atacar")
			if n.estado == "preco" and not d.has("preco"): d["preco"] = t
			if d.has("preco") and t > d.preco + 4.5: _cap("2_folha")
			if c.hud._resultado.visible and not d.has("painel"): d["painel"] = t
			if d.has("painel") and t > d.painel + 1.0: c.hud.botao_resultado.emit(); f = 2
		2:
			var m = n.find_child("Mapa", true, false)
			if m and not d.has("mapa"): d["mapa"] = t
			if d.has("mapa") and t > d.mapa + 2.4: _cap("3_mapa")
			if d.has("mapa") and t > d.mapa + 4.0: return true
	return t > 120.0
