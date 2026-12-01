extends SceneTree
## Capturas do Salão Cedido (v14b) na câmera do jogo: da rendição de Zeus ao poço aberto, e a retomada por Continuar.
## Conduz a narrativa como o teste (dano direto só para chegar à rendição; aqui é captura, não teste de combate).
## Uso (xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_salao.gd -- <pasta> [retomada]
## Com --write-movie, os tempos "CAP <nome> t=" marcam o trecho do salão cedendo para o clipe.
var pasta := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var held := {}; var retomada := false
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); pasta = a[0]; retomada = a.size() > 1 and a[1] == "retomada"
	DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n, " t=", snappedf(t, 0.01))
func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void: _acao(n, true); d["solta_" + n] = q + 2
func _process(dt: float) -> bool:
	q += 1; t += dt
	for k in d.keys(): if k is String and k.begins_with("solta_") and q >= d[k]: _acao(k.substr(6), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 1; e.fase_id = "zeus"; e.entrada_pendente = ""
		e.fase_essencia = 5 if retomada else 4
		change_scene_to_file("res://cenas/chefes/chefe_zeus.tscn"); return false
	var c := current_scene
	if c == null or c.get("_narr") == null: return t > 60.0
	var n = c._narr; var h = c.chefe; var j = c.jogador
	for dl in c.find_children("*", "CanvasLayer", true, false).filter(func(x): return x.has_method("completo") and x.get("ativo") == true):
		if dl.completo() and q % 18 == 0: _toque("ui_accept")
	if retomada:
		if t > 1.5 and not d.has("cap_retomada_continuar"): _cap("retomada_continuar"); print("BARRA retomada=", c.hud.barra_chefe_visivel())
		return t > 1.6
	match f:
		0:
			if n.estado == "luta" and t > 1.0:
				j.global_position.x = 300.0; j.assentar(); _cap("0_luta"); h._protecao = 0.0; h.vida = 2; h.receber_dano(1); f = 1
		1:
			if n.estado == "armado" and n._armar_em <= 0.0 and not d.has("g"): d["g"] = true; _toque("atacar")
			if c.hud._resultado.visible and not d.has("painel"): d["painel"] = t; print("BARRA no painel=", c.hud.barra_chefe_visivel())
			if d.has("painel") and t > d.painel + 1.0: c.hud.botao_resultado.emit(); f = 2; d["tq"] = t
		2:
			if n.estado == "quebrando":
				for k in [0.4, 1.2, 2.0, 2.6, 3.2, 3.8]:
					if t > d.tq + k: _cap("1_quebrando_%.1f" % k)
			if n.estado == "fenda":
				if not d.has("tf"): d["tf"] = t
				if t > d.tf + 0.8 and not d.has("cap_2_poco_aberto"): _cap("2_poco_aberto"); print("BARRA na fenda=", c.hud.barra_chefe_visivel())
				if t > d.tf + 1.2: _acao("mover_direita", j.global_position.x < 630.0)
				if t > d.tf + 2.4: _cap("3_heroi_na_borda")
				if t > d.tf + 4.5: return true
	return t > 90.0
