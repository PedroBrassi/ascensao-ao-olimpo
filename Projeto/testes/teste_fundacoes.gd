extends SceneTree
## Fundações do Olimpo: o vão do Salto da Maré, só por eventos de tecla.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_fundacoes.gd -- <modo>
## modos:
##   varredura — mede a janela: pulo simples a partir de várias distâncias da quina (todos devem cair) e segundo pulo
##               apertado de 0,15 s a 0,85 s depois do primeiro (solta a tecla 2 quadros antes, como um jogador). Imprime
##               a janela de pouso e a menor/maior folga sobre a borda.
##   padrao    — Fácil, teclas padrão (D e Espaço): dica no primeiro contato; um pulo simples cai (vida/tentativas
##               intactas, volta à plataforma); o segundo pulo pousa; segue até as pontes (area09).
##   remap     — como padrao com PULAR em I e direita em L (Espaço não pula).
##   medio     — Médio, teclas padrão: sem dica no contato; duas quedas; a dica aparece com a tecla configurada; atravessa.
##   medio_remap — Médio com PULAR em I: a dica mostra "I".
var modo := ""; var q := 0; var t := 0.0; var d := {}
var _tent := []   # tentativas da varredura: [tipo, distância, atraso]
var _res := []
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
		e.limpar(); e.dificuldade = 1 if modo.begins_with("medio") else 0; e.fase_essencia = 4; e.fase_id = "zeus"; e.dicas_vistas = {}
		e.entrada_pendente = "elevador"; e.salvar()
		Controles.restaurar_padrao()
		if modo.ends_with("remap"): Controles.definir("pular", KEY_I)
		if modo == "remap": Controles.definir("mover_direita", KEY_L)
		change_scene_to_file("res://cenas/areas/fundacoes_olimpo.tscn"); return false
	var c := current_scene
	if c == null: return false
	if t > 150.0: print("RESULTADO %s: tempo esgotado %s" % [modo, d]); return true
	if c.scene_file_path.ends_with("area09_zeus.tscn"):
		if not d.has("a09"): d["a09"] = t
		if t > d.a09 + 0.5:
			print("RESULTADO %s (%s FPS): dica=%s (texto '%s', no contato=%s) | quedas=%d | vida %s→%s | tentativas %d→%d | saltos=%d | pouso margem=%s | area09=sim | forma=%s | fôlego=%s" % [
				modo, OS.get_environment("FPS"), d.get("dica_vista", false), d.get("dica_txt", ""), d.get("dica_contato", false), d.get("quedas", 0), d.get("vida0", "-"), d.get("vida1", "-"),
				d.get("tent0", -1), e.tentativas, d.get("saltos", 0), d.get("margem", "-"), d.get("forma", "-"), d.get("folego", false)])
			return true
		return false
	if not c.scene_file_path.ends_with("fundacoes_olimpo.tscn") or c.get("jogador") == null: return false
	var j = c.jogador
	if not j.is_physics_processing() or c._voltando:   # chegada pela corrente ou voltando da queda
		_tecla(_k_dir, false); _tecla(_k_pulo, false); return false
	if not d.has("vida0"):
		d["vida0"] = j.vida; d["tent0"] = e.tentativas
		var spr = j.get_node("Visual/Sprite"); d["forma"] = String(spr.sprite_frames.resource_path).get_base_dir().get_file()
		d["folego"] = j.has_node("Folego")
	var dt_txt: String = _dica_texto(c)
	if dt_txt.contains("Salto da Maré") and not d.has("dica_vista"):
		d["dica_vista"] = true; d["dica_txt"] = dt_txt; d["dica_contato"] = c.quedas == 0
		print("MARCA dica t=%.2f quedas=%d '%s'" % [t, c.quedas, dt_txt])
	if modo == "varredura": return _varredura(c, j, dt)
	return _jogar(c, j, e)

## Jogo: anda até a quina; (padrao/remap) 1 pulo simples, depois o duplo; (medio) 2 pulos simples, depois o duplo.
func _jogar(c, j, e) -> bool:
	var simples_antes: int = 2 if modo.begins_with("medio") else 1
	if c._chegou:
		if not d.has("margem"): d["margem"] = "%.0f" % (j.global_position.x - c.X_CHEGADA); d["vida1"] = j.vida; d["saltos"] = c.saltos_usados; d["quedas"] = c.quedas
		_tecla(_k_pulo, false); _tecla(_k_dir, true); return false
	var x: float = j.global_position.x
	if d.get("ult_q", 0) != c.quedas: d["ult_q"] = c.quedas; d.erase("no_ar")   # voltou da queda: novo salto
	if not d.has("contato_espera") and j.is_on_floor() and x > c.BORDA_ELEVADOR - 60.0:
		d["contato_espera"] = t; _tecla(_k_dir, false)   # para na quina um instante (o jogador olha o vão)
	if d.has("contato_espera") and t < d.contato_espera + 1.2: return false
	if j.is_on_floor():
		d.erase("no_ar")
		_tecla(_k_dir, true)
		if x >= c.BORDA_ELEVADOR - 22.0: _tecla(_k_pulo, true); d["pulo_em"] = t
		return false
	# no ar
	if not d.has("no_ar"): d["no_ar"] = t
	if OS.get_environment("DEPURAR") != "" and q % 3 == 0: print("AR t=%.2f x=%.0f y=%.0f vy=%.0f quedas=%d saltos=%d" % [t, j.global_position.x, j.global_position.y, j.velocity.y, c.quedas, c.saltos_usados])
	var duplo: bool = c.quedas >= simples_antes
	if duplo and t >= d.no_ar + 0.34 and not d.has("solto_" + str(c.quedas)): _tecla(_k_pulo, false); d["solto_" + str(c.quedas)] = q
	elif duplo and d.has("solto_" + str(c.quedas)) and q == d["solto_" + str(c.quedas)] + 2: _tecla(_k_pulo, true)
	return false

## Varredura: tentativas independentes; cada uma recomeça parada a 220 px da quina.
func _varredura(c, j, dt: float) -> bool:
	if _tent.is_empty() and not d.has("montada"):
		d["montada"] = true
		for dist in [0.0, 25.0, 60.0]: _tent.append(["simples", dist, 0.0])
		var a := 0.15
		while a <= 0.851: _tent.append(["duplo", 20.0, a]); a += 0.05
		for dist in [0.0, 60.0, 100.0]: _tent.append(["duplo", dist, 0.38])
	if not d.has("atual"):
		if _tent.is_empty():
			var ok := _res.filter(func(r): return r[0] == "duplo" and r[3] == "pousou")
			var janela := ok.filter(func(r): return r[1] == 20.0).map(func(r): return r[2])
			var margens := ok.map(func(r): return r[4])
			print("RESULTADO varredura (%s FPS): vão=%.0f desnível=%.0f | simples: %s | duplo (quina-20, atraso→resultado/margem): %s | janela de pouso %s..%s s (%d de %d) | margem mín=%s máx=%s" % [
				OS.get_environment("FPS"), c.VAO, c.DESNIVEL, _res.filter(func(r): return r[0] == "simples").map(func(r): return "%d:%s" % [r[1], r[3]]),
				_res.filter(func(r): return r[0] == "duplo").map(func(r): return "%d/%.2f:%s/%s" % [r[1], r[2], r[3], r[4]]),
				"%.2f" % janela.min() if janela.size() else "-", "%.2f" % janela.max() if janela.size() else "-", janela.size(), _res.filter(func(r): return r[0] == "duplo" and r[1] == 20.0).size(),
				"%.0f" % margens.min() if margens.size() else "-", "%.0f" % margens.max() if margens.size() else "-"])
			return true
		d["atual"] = _tent.pop_front(); d["fase"] = "pos"; d["quedas0"] = c.quedas
		j.global_position = Vector2(c.BORDA_ELEVADOR - 220.0, c.Y_ELEVADOR - 2.0); j.velocity = Vector2.ZERO
		c._chegou = false; c.saltos_usados = 0; d["espera"] = 3
		return false
	var at: Array = d.atual
	if d.espera > 0: d.espera -= 1; _tecla(_k_dir, false); _tecla(_k_pulo, false); return false
	if c.quedas > d.quedas0 or c._chegou:
		var r: String = "pousou" if c._chegou else "caiu"
		var m: String = "%.0f" % (j.global_position.x - c.X_CHEGADA) if c._chegou else "-"
		_res.append([at[0], at[1], at[2], r, float(m) if m != "-" else 0.0])
		_tecla(_k_dir, false); _tecla(_k_pulo, false); d.erase("atual"); d.erase("no_ar"); d.erase("solto")
		return false
	if d.fase == "pos":
		_tecla(_k_dir, true)
		if j.is_on_floor() and j.global_position.x >= c.BORDA_ELEVADOR - at[1]: _tecla(_k_pulo, true); d.fase = "ar"
		return false
	if not j.is_on_floor() and not d.has("no_ar"): d["no_ar"] = t
	if at[0] == "duplo" and d.has("no_ar"):
		if not d.has("solto") and t >= d.no_ar + at[2] - 2.0 * dt: _tecla(_k_pulo, false); d["solto"] = q
		elif d.has("solto") and q == d.solto + 2: _tecla(_k_pulo, true)
	return false
