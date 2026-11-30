extends SceneTree
## Capturas do atril na arena de Hades, na câmera do jogo: cenário limpo (referência do ComfyUI), luta, rendição,
## "ler" de longe e de perto (tecla), os três quadros do exame e o golpe final armado.
## Uso (com janela/xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_hades_atril.gd -- <pasta>
var pasta := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var held := {}
func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n, " t=", snappedf(t, 0.01))
func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void: _acao(n, true); d["solta_" + n] = q + 2
func _ir(j, x: float) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > 8.0); _acao("mover_esquerda", dx < -8.0)
	return absf(dx) <= 8.0
func _process(dt: float) -> bool:
	q += 1; t += dt
	for k in d.keys(): if k.begins_with("solta_") and q >= d[k]: _acao(k.substr(6), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 2; e.fase_id = "hades"; e.corrente_estige = true; e.entrada_pendente = ""
		change_scene_to_file("res://cenas/chefes/chefe_hades.tscn"); return false
	var c := current_scene
	if c == null or c.get("_narr") == null: return false
	var n = c._narr; var j = c.jogador
	j._protecao = maxf(j._protecao, 0.5)
	for dl in c.find_children("*", "CanvasLayer", true, false).filter(func(x): return x.has_method("completo") and x.get("ativo") == true):
		if dl.completo() and q % 20 == 0: _toque("ui_accept")
	match f:
		0:
			if t > 1.0 and not d.has("limpo"):   # cenário limpo: sem HUD, herói, Hades e atril
				d["limpo"] = true
				for cl in c.find_children("*", "CanvasLayer", true, false): cl.visible = false
				j.visible = false; c.chefe.visible = false; n.visible = false
			if t > 1.2: _cap("0_cenario_limpo")
			if t > 1.3 and not d.has("volta"):
				d["volta"] = true
				for cl in c.find_children("*", "CanvasLayer", true, false): cl.visible = true
				j.visible = true; c.chefe.visible = true; n.visible = true
			if t > 1.4 and n.estado == "luta":
				if c.chefe.fase in [1, 2]: _cap("1_luta_aviso")
				if t > 6.0: c.chefe._protecao = 0.0; c.chefe.receber_dano(50); f = 1
		1:
			if n.estado == "rendicao" and n.dialogo.ativo: _cap("2_rendicao")
			if n.estado == "ler":
				if not d.has("ler"): d["ler"] = t
				if t > d.ler + 0.8: _cap("3_ler_longe")
				if t > d.ler + 1.0 and _ir(j, n.ATRIL_X - 40.0) and t > d.ler + 1.5:
					_cap("4_ler_perto"); _toque("interagir")
			if n.estado == "exame":
				if not d.has("ex"): d["ex"] = t
				if t > d.ex + 1.0: _cap("5_quadro_%d" % n.quadro)
				if t > d.ex + 1.2 and not d.has("av%d" % n.quadro): d["av%d" % n.quadro] = true; d.ex = t; _toque("interagir")
			if n.estado == "armado" and n._armar_em <= 0.0: _cap("6_armado"); return true
	return t > 90.0
