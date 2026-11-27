extends SceneTree
## Clipes de aprovação (câmera e escala do jogo), gravados com --write-movie:
##   portao — Portões: herói diante do portão fechado → os inimigos caem → destrava, corrente estica, grade sobe e para
##            com peso, luz da antecâmara pelas barras → o herói entra; antecâmara: a engrenagem é acertada → gira,
##            corrente estica, grade sobe → o herói passa.
##   entrada — clipe curto: herói ao lado do portão fechado → grade sobe → o herói entra → antecâmara carregada.
##   fogo   — muralha acesa em loop com o herói parado diante dela → dica tardia (tecla + guia) → Bênção atravessa
##            (as chamas se abrem em volta dela e fecham) → segunda Bênção derruba o vigia → o fogo baixa até as brasas.
## Uso: xvfb-run … godot --rendering-driver opengl3 --write-movie x.avi --fixed-fps 30 --path Projeto
##      -s res://testes/visuais/teste_visual_ares_clipes.gd -- <portao|fogo> [pasta_capturas]
var modo := ""; var saida := ""; var t := 0.0; var q := 0; var d := {}; var marca := 0.0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _ir(j, x: float) -> bool:
	_acao("mover_direita", false); _acao("mover_esquerda", false)
	if absf(x - j.global_position.x) < 8.0: return true
	_acao("mover_direita" if x > j.global_position.x else "mover_esquerda", true); return false
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 1; e.fase_id = "ares"
		change_scene_to_file("res://cenas/areas/area03_ares.tscn"); return false
	var c := current_scene
	if c == null or c.get("jogador") == null: return false
	var j = c.jogador; var nome: String = c.scene_file_path
	if modo == "fogo": return _fogo(c, j)
	if modo == "entrada": return _entrada(c, j, nome)
	return _portao(c, j, nome)

func _fogo(c, j) -> bool:
	if not d.has("t0"): d["t0"] = t
	var s: float = t - d.t0
	if s < 2.0: _ir(j, 560.0); return false
	_acao("mover_direita", false); _acao("mover_esquerda", false)
	j.get_node("Visual").scale.x = 1.0   # de frente para o fogo
	if s > 3.0: _cap("f1_loop")
	if s > 8.6 and not d.has("tiro1"): d["tiro1"] = s; _acao("magia", true); _acao("magia", false)
	if d.has("tiro1") and s > d.tiro1 + 0.16: _cap("f2_abrindo")
	if d.has("tiro1") and s > d.tiro1 + 0.5: _cap("f3_fechou")
	if s > 10.4 and not d.has("tiro2"): d["tiro2"] = s; _acao("magia", true); _acao("magia", false)
	if d.has("tiro2"):   # os espartanos que entram depois do vigia ficam fora deste clipe (ele é só do fogo)
		for en in c.get_tree().get_nodes_in_group(&"inimigos"):
			if en != c._fogo.alvo: en.set_physics_process(false); en.visible = false
	if s > 12.0: _cap("f4_apagando")
	if s > 14.8: _cap("f5_brasas"); print("RESULTADO fogo: atravessaram=%d, apagando=%.2f" % [c._fogo.atravessaram, c._fogo._apagando]); return true
	return false

func _portao(c, j, nome: String) -> bool:
	if nome.ends_with("area03_ares.tscn"):
		if not d.has("t0"): d["t0"] = t
		var s: float = t - d.t0
		# o clipe é do portão: o vigia e os espartanos ficam fora de cena (parados e invisíveis) e caem quando o herói
		# já está diante do portão fechado — a grade abre quando o último cai, como no jogo
		for en in c.get_tree().get_nodes_in_group(&"inimigos"):
			en.visible = false
			if is_instance_valid(c._fogo) and en == c._fogo.alvo:
				if s > 0.3: en.receber_dano(999)
				continue
			en.set_physics_process(false)
			if s > 5.0: en.receber_dano(999)
		if s < 5.0: _ir(j, 935.0)
		else: _acao("mover_direita", false); _acao("mover_esquerda", false); j.get_node("Visual").scale.x = 1.0
		if s > 4.6: _cap("p1_fechado")
		if s > 4.6 and not d.has("pos"): d["pos"] = true; print("herói x=", j.global_position.x)
		if c.portao3d.estado == 1 and not d.has("abrindo"): d["abrindo"] = s
		if d.has("abrindo"):
			if s > d.abrindo + 0.5: _cap("p2_destrava")
			if s > d.abrindo + 1.1: _cap("p3_corrente")
			if s > d.abrindo + 2.4: _cap("p4_subindo")
			if s > d.abrindo + 4.4: _cap("p5_aberto")
			if s > d.abrindo + 5.2: _ir(j, 1120.0)
		return false
	if nome.ends_with("antecamara_ares.tscn"):
		if not d.has("a0"): d["a0"] = t
		var s: float = t - d.a0
		_ir(j, j.global_position.x)
		if s > 2.0: _cap("a1_fechada")
		if s > 2.5 and not d.has("acerto"): d["acerto"] = s; c.mecanismo.receber_dano(1)
		if d.has("acerto"):
			if s > d.acerto + 0.4: _cap("a2_engrenagem")
			if s > d.acerto + 1.3: _cap("a3_corrente")
			if s > d.acerto + 2.6: _cap("a4_subindo")
			if s > d.acerto + 5.0: _cap("a5_aberta"); _ir(j, 1200.0)
		return false
	if nome.ends_with("chefe_ares.tscn"):
		if not d.has("arena"): d["arena"] = t
		if t - d.arena > 1.5: print("RESULTADO portao: chegou à arena"); return true
	return t > 60.0

func _entrada(c, j, nome: String) -> bool:
	if nome.ends_with("antecamara_ares.tscn"):
		if not d.has("a0"): d["a0"] = t
		_ir(j, j.global_position.x)
		if t - d.a0 > 1.6: _cap("e4_antecamara"); print("RESULTADO entrada: antecâmara carregada"); return true
		return false
	if not nome.ends_with("area03_ares.tscn"): return t > 40.0
	if not d.has("t0"): d["t0"] = t
	var s: float = t - d.t0
	for en in c.get_tree().get_nodes_in_group(&"inimigos"):   # o clipe é do portão: inimigos fora de cena
		en.visible = false
		if is_instance_valid(c._fogo) and en == c._fogo.alvo: en.receber_dano(999); continue
		en.set_physics_process(false)
		if s > 1.2: en.receber_dano(999)
	if s < 0.2: j.global_position.x = 887.0
	_acao("mover_direita", false); _acao("mover_esquerda", false); j.get_node("Visual").scale.x = 1.0
	if s > 0.9: _cap("e1_fechado")
	if c.portao3d.estado == 1 and not d.has("ab"): d["ab"] = s
	if d.has("ab") and s > d.ab + 2.2: _cap("e2_subindo")
	if c.portao3d._livre and not d.has("livre"): d["livre"] = s; print("passagem livre aos %.2f s (folga %.0f px)" % [s - d.ab, c.portao3d.altura_livre_px()])
	if d.has("ab") and s > d.ab + 4.3:
		_cap("e3_aberto"); _acao("mover_direita", true)
	return false
