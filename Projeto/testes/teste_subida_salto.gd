extends SceneTree
## Subida ao Olimpo: o lance desabado e o Salto da Maré, só por eventos de tecla (essência 4).
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_subida_salto.gd -- <modo>
##   varredura — pulo simples saindo a 0/25/60 px da quina (todos caem, sem custo) e segundo pulo de 0,15 a 0,85 s
##               depois do primeiro: janela de pouso no patamar e folga sobre a borda
##   padrao / remap (PULAR em I, direita em L) / medio / medio_remap — do pé da escada: degraus (raios), dica do Salto
##               (Fácil no contato, Médio após 2 quedas), quedas sem custo, salto duplo, patamar, portal → arena de Zeus
var modo := ""; var q := 0; var t := 0.0; var d := {}
var _tent := []; var _res := []
var _k_dir := KEY_D; var _k_pulo := KEY_SPACE
func _initialize() -> void:
	modo = OS.get_cmdline_user_args()[0]
	if modo.ends_with("remap"): _k_pulo = KEY_I
	if modo == "remap": _k_dir = KEY_L
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _dica_texto(c) -> String:
	var l = c.hud.get_node_or_null("Raiz/Dica")
	if l == null: return ""
	for n in l.find_children("*", "Label", true, false): return n.text
	return l.text if "text" in l else ""
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 1 if modo.begins_with("medio") else 0; e.fase_essencia = 4; e.fase_id = "zeus"; e.dicas_vistas = {}; e.salvar()
		Controles.restaurar_padrao()
		if modo.ends_with("remap"): Controles.definir("pular", KEY_I)
		if modo == "remap": Controles.definir("mover_direita", KEY_L)
		change_scene_to_file("res://cenas/areas/subida_olimpo.tscn"); return false
	var c := current_scene
	if c == null: return false
	if t > 120.0: print("RESULTADO %s: tempo esgotado %s" % [modo, d]); return true
	if c.scene_file_path.ends_with("chefe_zeus.tscn"):
		print("RESULTADO %s (%s FPS): dica=%s (texto '%s', no contato=%s) | quedas no vão=%d | vida %s→%s | tentativas %d→%d | saltos=%d | pouso margem=%s | raios=%s acertos=%s | arena=chefe_zeus | forma=%s" % [
			modo, OS.get_environment("FPS"), d.get("dica_vista", false), d.get("dica_txt", ""), d.get("dica_contato", false), d.get("quedas", 0), d.get("vida0", "-"), d.get("vida1", "-"),
			d.get("tent0", -1), e.tentativas, d.get("saltos", 0), d.get("margem", "-"), d.get("raios", "-"), d.get("acertos", "-"), d.get("forma", "-")])
		return true
	if not c.scene_file_path.ends_with("subida_olimpo.tscn") or c.get("jogador") == null: return false
	var j = c.jogador
	if not d.has("vida0"):
		d["vida0"] = j.vida; d["tent0"] = e.tentativas; d["forma"] = String(j.get_node("Visual/Sprite").sprite_frames.resource_path).get_base_dir().get_file()
	if not j.is_physics_processing() or c._voltando:
		_tecla(_k_dir, false); _tecla(_k_pulo, false); return false
	var tx: String = _dica_texto(c)
	if tx.contains("No ar, aperte") and not d.has("dica_vista"): d["dica_vista"] = true; d["dica_txt"] = tx; d["dica_contato"] = c.quedas_vao == 0
	if modo == "varredura": return _varredura(c, j, dt)
	return _jogar(c, j)

func _jogar(c, j) -> bool:
	var simples_antes: int = 2 if modo.begins_with("medio") else 1
	var x: float = j.global_position.x
	if c._ultima == 3 and j.is_on_floor():
		if not d.has("margem"): d["margem"] = "%.0f" % (x - c.PATAMAR_X); d["vida1"] = j.vida; d["saltos"] = c.saltos_usados; d["quedas"] = c.quedas_vao; d["raios"] = c.raios; d["acertos"] = c.acertos
		_tecla(_k_pulo, false); _tecla(_k_dir, true); return false
	if d.get("ult_q", 0) != c.quedas_vao: d["ult_q"] = c.quedas_vao; d.erase("no_ar")
	if not d.has("espera") and j.is_on_floor() and x > c.VAO_X0 - 50.0: d["espera"] = t; _tecla(_k_dir, false)   # para no degrau quebrado
	if d.has("espera") and t < d.espera + 1.2: return false
	if j.is_on_floor():
		d.erase("no_ar"); _tecla(_k_dir, true)
		if x >= c.VAO_X0 - 20.0: _tecla(_k_pulo, true)
		return false
	if not d.has("no_ar"): d["no_ar"] = t
	if c.quedas_vao >= simples_antes:
		var ch: String = "solto_%d" % c.quedas_vao
		if t >= d.no_ar + 0.34 and not d.has(ch): _tecla(_k_pulo, false); d[ch] = q
		elif d.has(ch) and q == d[ch] + 2: _tecla(_k_pulo, true)
	return false

func _varredura(c, j, dt: float) -> bool:
	j._protecao = 1.0
	if _tent.is_empty() and not d.has("montada"):
		d["montada"] = true
		for dist in [0.0, 25.0, 60.0]: _tent.append(["simples", dist, 0.0])
		var a := 0.15
		while a <= 0.851: _tent.append(["duplo", 20.0, a]); a += 0.05
		for dist in [0.0, 50.0]: _tent.append(["duplo", dist, 0.38])
	if not d.has("atual"):
		if _tent.is_empty():
			var ok := _res.filter(func(r): return r[0] == "duplo" and r[3] == "pousou")
			var janela := ok.filter(func(r): return r[1] == 20.0).map(func(r): return r[2])
			var margens := ok.map(func(r): return r[4])
			print("RESULTADO varredura (%s FPS): vão=%.0f subida=%.0f | simples: %s | duplo: %s | janela de pouso %s..%s s (%d de %d) | margem mín=%s máx=%s | vida %d" % [
				OS.get_environment("FPS"), c.PATAMAR_X - c.VAO_X0, c._y_caminho(c.VAO_X0) - c.CAMINHO[1].y, _res.filter(func(r): return r[0] == "simples").map(func(r): return "%d:%s" % [r[1], r[3]]),
				_res.filter(func(r): return r[0] == "duplo").map(func(r): return "%d/%.2f:%s/%s" % [r[1], r[2], r[3], r[4]]),
				"%.2f" % janela.min() if janela.size() else "-", "%.2f" % janela.max() if janela.size() else "-", janela.size(), _res.filter(func(r): return r[0] == "duplo" and r[1] == 20.0).size(),
				"%.0f" % margens.min() if margens.size() else "-", "%.0f" % margens.max() if margens.size() else "-", j.vida])
			return true
		d["atual"] = _tent.pop_front(); d["fase"] = "pos"; d["q0"] = c.quedas_vao
		var x0: float = c.VAO_X0 - 150.0
		j.global_position = Vector2(x0, c._y_caminho(x0) - 4.0); j.velocity = Vector2.ZERO; c._ultima = 1; d["espera"] = 3
		return false
	var at: Array = d.atual
	if d.espera > 0: d.espera -= 1; _tecla(_k_dir, false); _tecla(_k_pulo, false); return false
	if c.quedas_vao > d.q0 or (c._ultima == 3 and j.is_on_floor()):
		var pousou: bool = c._ultima == 3
		_res.append([at[0], at[1], at[2], "pousou" if pousou else "caiu", j.global_position.x - c.PATAMAR_X if pousou else 0.0])
		_tecla(_k_dir, false); _tecla(_k_pulo, false); d.erase("atual"); d.erase("no_ar"); d.erase("solto")
		return false
	if d.fase == "pos":
		_tecla(_k_dir, true)
		if j.is_on_floor() and j.global_position.x >= c.VAO_X0 - at[1]: _tecla(_k_pulo, true); d.fase = "ar"
		return false
	if not j.is_on_floor() and not d.has("no_ar"): d["no_ar"] = t
	if at[0] == "duplo" and d.has("no_ar"):
		if not d.has("solto") and t >= d.no_ar + at[2] - 2.0 * dt: _tecla(_k_pulo, false); d["solto"] = q
		elif d.has("solto") and q == d.solto + 2: _tecla(_k_pulo, true)
	return false
