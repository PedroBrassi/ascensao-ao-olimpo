extends SceneTree
## Clipe da rodada de Zeus (gravação): pontes da Área 09 → Subida (raio de demonstração, degrau quebrado, Salto da
## Maré até o patamar) → luta contra Zeus (raio simples, esquiva, contra-ataque; fúria; sequência dupla com esquiva
## das duas marcas; contra-ataque na abertura). Essência 4, Fácil, teclas padrão, ritmo de leitura.
## Nas pontes, os três guardiões são derrubados pelo script depois de 2,5 s (o clipe mostra a travessia, não essa luta).
## Uso: godot --fixed-fps 30 --path Projeto --write-movie x.avi -s res://testes/clipe_pontes_zeus.gd   (GRAVAR_DE/GRAVAR_ATE em s)
var q := 0; var t := 0.0; var d := {}; var etapa := 0; var log_ev: Array = []
var segurando := {}
func _a(n: String, p: bool) -> void:
	if segurando.get(n, false) == p: return
	segurando[n] = p
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void: _a(n, true); d["solta_" + n] = q + 2
func _parar() -> void: _a("mover_direita", false); _a("mover_esquerda", false)
func _ir(j, x: float, tol: float = 10.0) -> bool:
	var dx: float = x - j.global_position.x
	_a("mover_direita", dx > tol); _a("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _ev(s: String) -> void: log_ev.append("%.1f %s" % [t, s]); print("MARCA %s t=%.2f" % [s, t])
func _janela() -> void:
	var de: String = OS.get_environment("GRAVAR_DE"); var ate: String = OS.get_environment("GRAVAR_ATE")
	if de == "" and ate == "": return
	var dentro: bool = t >= (float(de) if de != "" else 0.0) and t <= (float(ate) if ate != "" else 1e9)
	if RenderingServer.render_loop_enabled != dentro: RenderingServer.render_loop_enabled = dentro
	if ate != "" and t > float(ate) + 0.2: print("RESULTADO trecho gravado até %.1f" % t); quit()
func _process(dt: float) -> bool:
	q += 1; t += dt
	_janela()
	for k in d.keys():
		if k.begins_with("solta_") and q >= d[k]: _a(k.substr(6), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 4; e.fase_id = "zeus"; e.dificuldade = 0; e.dicas_vistas = {}; e.entrada_pendente = "fundacoes"
		Controles.restaurar_padrao()
		change_scene_to_file("res://cenas/areas/area09_zeus.tscn"); return false
	var c := current_scene
	if c == null or c.get("jogador") == null or c.jogador == null: return false
	if t > 160.0: print("RESULTADO clipe: tempo esgotado %s" % [log_ev]); return true
	var n: String = c.scene_file_path.get_file()
	var j = c.jogador
	if n == "area09_zeus.tscn": return _pontes(c, j, dt)
	if n == "subida_olimpo.tscn": return _subida(c, j, dt)
	if n == "chefe_zeus.tscn": return _zeus(c, j, dt)
	return false

func _pontes(c, j, _dt) -> bool:
	if not d.has("p0"): d["p0"] = t; _ev("pontes")
	if t < d.p0 + 1.5: return false
	if t < d.p0 + 2.5: _ir(j, 420.0); return false
	if not d.has("derrubou"):
		d["derrubou"] = true; _ev("guardiões derrubados pelo script")
		for i in root.get_tree().get_nodes_in_group(&"inimigos"): i.receber_dano(999)
	if t > d.p0 + 4.0: _a("mover_direita", true)
	return false

func _subida(c, j, dt) -> bool:
	if not d.has("s0"): d["s0"] = t; _ev("subida"); _parar()
	if t < d.s0 + 1.6: return false
	if c._voltando: _parar(); return false
	var x: float = j.global_position.x
	if OS.get_environment("DEPURAR") != "" and q % 15 == 0: print("SUB t=%.1f x=%.0f y=%.0f chao=%s ultima=%d raios=%d grupo=%d" % [t, x, j.global_position.y, j.is_on_floor(), c._ultima, c.raios, root.get_tree().get_nodes_in_group(&"raios_marcados").size()])
	if c._ultima == 3:
		if not d.has("patamar"): d["patamar"] = t; _ev("patamar (Salto da Maré)"); _a("pular", false)
		if t > d.patamar + 1.2: _a("mover_esquerda", false); _a("mover_direita", true)
		else: _parar()
		return false
	# raio marcado nos degraus: sai da marca (volta um passo) e espera cair
	for r in root.get_tree().get_nodes_in_group(&"raios_marcados"):
		if absf(r.global_position.x - x) < 95.0:
			if not d.has("esquiva_sub"): d["esquiva_sub"] = t; _ev("esquiva do raio na subida")
			_ir(j, r.global_position.x - 120.0); return false
	if root.get_tree().get_nodes_in_group(&"raios_marcados").size() > 0 and x > 500.0 and x < c.ESPERA_X0: _parar(); return false
	if not d.has("quina") and j.is_on_floor() and x > c.VAO_X0 - 50.0: d["quina"] = t; _parar(); _ev("degrau quebrado (espera)")
	if d.has("quina") and t < d.quina + 2.6: return false
	if j.is_on_floor():
		d.erase("no_ar"); _a("mover_esquerda", false); _a("mover_direita", true)
		if d.has("quina") and x >= c.VAO_X0 - 20.0: _a("pular", true)
		return false
	if not d.has("no_ar"): d["no_ar"] = t
	if t >= d.no_ar + 0.36 and not d.has("solto"): _a("pular", false); d["solto"] = q
	elif d.has("solto") and q == d.solto + 3: _a("pular", true); _ev("segundo pulo")
	return false

func _zeus(c, j, dt) -> bool:
	var h = c.chefe
	if h == null: return false
	if not d.has("z0"): d["z0"] = t; _ev("arena de Zeus"); _parar(); h.abriu_guarda.connect(func(): _ev("abertura (%d raio%s)" % [h._raios + 1, "s" if h._raios == 1 else ""]))
	if t < d.z0 + 1.0: return false
	var fase: int = h.fase
	if fase == 1 and h.atual == "raio":
		var ax: float = h.alvo_raio.x
		var ch := "av_%d_%d" % [etapa, h._raios]
		if not d.has(ch): d[ch] = t; _ev("aviso do %s raio" % ("1º" if h._raios == 0 else "2º"))
		if t > d[ch] + 0.3:
			if absf(j.global_position.x - ax) < 95.0:
				if not d.has(ch + "_e"): d[ch + "_e"] = true; _ev("esquiva")
				_ir(j, ax + (150.0 if ax < 655.0 else -150.0))
			else: _parar()
		return false
	if fase == 3 and (etapa == 0 and h._raios == 0 or etapa == 2 and h._raios == 1):
		var lado: float = signf(j.global_position.x - h.global_position.x)
		if _ir(j, h.global_position.x + lado * 105.0, 14.0):
			_parar()
			var ch2 := "atk_%d" % etapa
			if not d.has(ch2) or q >= d[ch2] + int(0.45 / dt):
				if not d.has(ch2): _ev("contra-ataque")
				d[ch2] = q; d["hv_%d" % etapa] = d.get("hv_%d" % etapa, h.vida); _toque("atacar")
		return false
	_parar()
	if fase == 0:
		match etapa:
			0:
				if d.has("hv_0"): h.vida = h.vida_maxima / 2 + 1; h.vida_alterada.emit(h.vida, h.vida_maxima); etapa = 1; d["e1"] = t
			1:
				if t > d.e1 + 0.3 and not h._furioso: h._protecao = 0.0; h.receber_dano(1)
				if h._furioso: etapa = 2; _ev("fúria (segunda metade)")
			2:
				if d.has("hv_2"):
					if not d.has("fim"): d["fim"] = t
					if t > d.fim + 2.0: print("RESULTADO clipe: vida herói %d | Zeus %d | %s" % [j.vida, h.vida, log_ev]); return true
	return false
