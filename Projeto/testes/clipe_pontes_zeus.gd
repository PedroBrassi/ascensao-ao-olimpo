extends SceneTree
## Clipe da rodada de Zeus (gravação): pontes da Área 09 → Subida (raio de demonstração, degrau quebrado, Salto da
## Maré até o patamar) → luta contra Zeus (raio simples, esquiva, contra-ataque; fúria; sequência dupla com esquiva
## das duas marcas; contra-ataque na abertura). Essência 4, Fácil, teclas padrão, ritmo de leitura.
## Tudo pela luta normal: nas pontes o herói enfrenta os três guardiões (recua do aviso de golpe, pula a esfera do
## Sentinela e ataca na abertura); Zeus chega à fúria pelo dano dos contra-ataques.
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

func _pontes(c, j, dt) -> bool:
	if not d.has("p0"): d["p0"] = t; _ev("pontes"); d["vida_p"] = j.vida
	if t < d.p0 + 1.2: return false
	var vivos: Array = root.get_tree().get_nodes_in_group(&"inimigos").filter(func(i): return not i.derrotado)
	if vivos.is_empty():
		if not d.has("livres"): d["livres"] = t; _ev("guardiões vencidos (vida %d)" % j.vida)
		_a("mover_esquerda", false); _a("mover_direita", true); return false
	var x: float = j.global_position.x
	if OS.get_environment("DEPURAR") != "" and j.vida != d.get("vd", 3):
		print("   antes: ", d.get("snap", "")); d["vd"] = j.vida; print("DANO t=%.2f x=%.0f y=%.0f chao=%s | %s | proj=%s" % [t, x, j.global_position.y, j.is_on_floor(), vivos.map(func(i): return "%s x=%.0f f=%d tp=%.2f lado=%d" % [i.nome_exibicao.substr(0, 6), i.global_position.x, i.fase, i.tempo, i.lado]), c.get_children().filter(func(n): return n is Area2D and n.get_script() and str(n.get_script().resource_path).ends_with("projetil.gd")).map(func(n): return "%.0f,%.0f" % [n.global_position.x, n.global_position.y])])
	if OS.get_environment("DEPURAR") != "": d["snap"] = "t=%.2f x=%.0f y=%.0f %s plano=%s" % [t, x, j.global_position.y, vivos.map(func(i): return "%s x=%.0f f=%d tp=%.2f l=%d z=%s" % [i.nome_exibicao.substr(0, 4), i.global_position.x, i.fase, i.tempo, i.lado, str(Rect2(i._zona_golpe().position + i.global_position, i._zona_golpe().size)) if i.fase == 2 else ""]), d.get("plano_x", "-")]
	if OS.get_environment("DEPURAR") != "" and q % 15 == 0: print("PON t=%.1f x=%.0f vida=%d | %s" % [t, x, j.vida, vivos.map(func(i): return "%s x=%.0f f=%d v=%d" % [i.nome_exibicao.substr(0, 6), i.global_position.x, i.fase, i.vida])])
	# esfera do Sentinela chegando rente ao chão: pula
	for n in c.get_children():
		if n is Area2D and n.get_script() and str(n.get_script().resource_path).ends_with("projetil.gd"):
			var dx: float = n.global_position.x - x
			if signf(-dx) == signf(n.direcao) and absf(dx) < 140.0 and j.is_on_floor(): _a("pular", true); d["pulo_ate"] = t + 0.45; _ev("pula a esfera")
	# Faixas de perigo: a área de golpe (só na frente) de quem está avisando ou golpeando, com a meia largura do herói
	# e folga. O herói escolhe a posição mais perto do ataque desejado fora de todas as faixas (passar por trás vale:
	# não há dano de contato). Sem tempo de sair: pulo + Salto da Maré, alto o bastante para o golpe passar embaixo.
	if d.has("pulo_ate") and t >= d.pulo_ate: _a("pular", false); d.erase("pulo_ate")
	if d.has("pulo2_em") and t >= d.pulo2_em: _a("pular", true); d.erase("pulo2_em"); d["pulo_ate"] = t + 0.3; _ev("Salto da Maré por cima do golpe")
	var faixas: Array = []   # [x0, x1, tempo até o golpe]
	for i in vivos:
		var ativo: bool = i.fase in [1, 2] and (i.tipo_ataque != "projetil" or absf(i.global_position.x - x) < i.alcance_corpo + 120.0)
		if not ativo: continue
		var a0: float = i.global_position.x + float(i.lado) * 20.0; var a1: float = a0 + float(i.lado) * i.alcance_corpo
		faixas.append([minf(a0, a1) - 25.0 - 45.0, maxf(a0, a1) + 25.0 + 45.0, i.tempo if i.fase == 1 else 0.0])
	var dentro := func(px: float) -> Array:
		for f in faixas:
			if px > f[0] and px < f[1]: return f
		return []
	# alvo do ataque: o mais perto que esteja se recuperando ou parado
	vivos.sort_custom(func(a, b): return absf(a.global_position.x - x) < absf(b.global_position.x - x))
	var alvo = vivos[0]
	var lado2: float = signf(x - alvo.global_position.x); if lado2 == 0.0: lado2 = -1.0
	var desejado: float = alvo.global_position.x + lado2 * 95.0
	if desejado < 245.0 or desejado > 1155.0: desejado = alvo.global_position.x - lado2 * 95.0
	var f_aqui: Array = dentro.call(x)
	if not f_aqui.is_empty():
		var saidas: Array = [f_aqui[0] - 4.0, f_aqui[1] + 4.0].filter(func(px): return px > 240.0 and px < 1160.0 and dentro.call(px).is_empty())
		saidas.sort_custom(func(a, b): return absf(a - x) < absf(b - x))
		if not saidas.is_empty() and absf(saidas[0] - x) / 300.0 < f_aqui[2] - 0.05:
			if not d.has("ev_saida_%d" % int(t)): d["ev_saida_%d" % int(t)] = true; _ev("sai da área do golpe")
			_ir(j, saidas[0], 4.0); return false
		if j.is_on_floor() and f_aqui[2] < 0.42 and not d.has("pulo2_em") and not d.has("pulo_ate"):
			_a("pular", true); d["pulo_ate"] = t + 0.3; d["pulo2_em"] = t + 0.36
		if not saidas.is_empty(): _ir(j, saidas[0], 4.0)
		return false
	# fora de perigo: vai para o ponto de ataque mais perto que não entre numa faixa
	var dest: float = desejado
	if not dentro.call(dest).is_empty():
		var melhor: float = x; var dist_m: float = 1e9
		for c2 in range(250, 1151, 10):
			if dentro.call(float(c2)).is_empty() and absf(float(c2) - desejado) < dist_m: dist_m = absf(float(c2) - desejado); melhor = float(c2)
		dest = melhor
	# não atravessa uma faixa ativa no caminho
	for f in faixas:
		if (x < f[0] and dest > f[0]) or (x > f[1] and dest < f[1]): dest = f[0] - 4.0 if x < f[0] else f[1] + 4.0
	if _ir(j, dest, 14.0):
		_parar()
		if absf(alvo.global_position.x - x) < 120.0 and (alvo.fase in [0, 3]):
			j.get_node("Visual").scale.x = -lado2
			if not d.has("atk_p") or q >= d.atk_p + int(0.42 / dt): d["atk_p"] = q; _toque("atacar")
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
	if fase == 3 and (etapa == 0 or etapa == 2 and h._raios == 1):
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
		if etapa == 0 and h._furioso: etapa = 2; _ev("fúria (segunda metade) pelo dano: Zeus %d/%d" % [h.vida, h.vida_maxima])
		if etapa == 2 and d.has("hv_2"):
			if not d.has("fim"): d["fim"] = t
			if t > d.fim + 2.0: print("RESULTADO clipe: vida herói %d | Zeus %d | %s" % [j.vida, h.vida, log_ev]); return true
	return false
