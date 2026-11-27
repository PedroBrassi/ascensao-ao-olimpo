extends SceneTree
## Portões → Antecâmara → chegada à arena de Ares, com tempo medido em segundos (vale a 30 e a 60 FPS).
## Uso: godot --headless --fixed-fps <30|60> --path Projeto -s res://testes/teste_ares_percurso.gd -- <modo> [pasta]
## desde_santuario: vence Afrodite pelo caminho do jogo (contenção, golpe final, preço) para ganhar a Bênção, cruza o
##   portal e segue: Portões (barrado no fogo, dica da tecla só depois de esperar, 2 Bênçãos através do fogo derrubam o
##   vigia, espartanos) → Antecâmara (1ª tentativa falha: magia bloqueada de frente e estocada recebida; 2ª resolve:
##   atrai a estocada, sai da faixa, Bênção na recuperação → mecanismo → grade) → arena (entrada e objetivo)
## morte: na antecâmara fica na faixa até morrer → "TENTE NOVAMENTE" → a própria sala recomeça (uma tentativa a menos)
## menu: entra na antecâmara, sai pelo menu e "Continuar" volta à antecâmara
## remap: magia em L → K não dispara, L abre a grade
## clipe: igual a desde_santuario, mas começa nos Portões já com a Bênção (para gravar o vídeo)
var modo := ""; var saida := ""; var t := 0.0; var f := 0; var d := {}; var marca := 0.0; var q := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _tecla(k: int) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _magia() -> void:
	if modo == "remap": _tecla(KEY_L)
	else: _acao("magia", true); _acao("magia", false)
func _ir(j, x: float) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", false); _acao("mover_esquerda", false)
	if absf(dx) < 10.0: return true
	_acao("mover_direita" if dx > 0 else "mover_esquerda", true); return false
func _dica(c) -> String:
	var h = c.get("hud")
	if h == null: return ""
	var n: Node = h.get_node("Raiz").get_node_or_null("Dica")
	return n.get_child(0).text if n and n.get_child_count() > 0 else ""
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 0; e.conversa_afrodite = true
		if modo == "remap": Controles.definir("magia", KEY_L)
		if modo == "desde_santuario": e.entrada_pendente = "santuario"; change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn")
		elif modo == "clipe": e.fase_essencia = 1; e.fase_id = "ares"; change_scene_to_file("res://cenas/areas/area03_ares.tscn")  # vídeo: começa nos Portões
		else: e.fase_essencia = 1; e.fase_id = "ares"; e.entrada_pendente = "ares"; change_scene_to_file("res://cenas/areas/antecamara_ares.tscn"); f = 20
		return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	var j = c.get("jogador")
	match f:
		0:  # Santuário: Bênção pelo caminho do jogo
			if nome.ends_with("chefe_afrodite.tscn") and c.get("_narr") and not d.has("v"): d["v"] = t; c._narr.vencer_para_teste()
			if nome.ends_with("chefe_afrodite.tscn") and c.get("_narr") and c._narr.dialogo.ativo: c._narr.dialogo.pular()
			if d.has("v") and c.hud._resultado.visible and not d.has("cont"): d["cont"] = t; d["bencao_ganha"] = e.tem_bencao(); c.hud.botao_resultado.emit()
			if d.has("cont") and c.get("_portal_t") and c._portal_t.estado == 2: _acao("mover_direita", true)
			if nome.ends_with("area03_ares.tscn"): _acao("mover_direita", false); f = 1; marca = t
		1:  # Portões: anda até o fogo e espera (a dica da tecla deve vir só depois)
			if j == null: return false
			if t - marca < 2.5: _ir(j, 900.0); return false
			if not d.has("barrado"): d["barrado"] = snappedf(j.global_position.x, 1); _acao("mover_direita", false); _cap("p1_fogo"); d["dica_antes"] = _dica(c)
			var dc := _dica(c)
			if dc.contains("Bênção") and not d.has("dica_t"): d["dica_t"] = snappedf(t - marca, 0.1); d["dica"] = dc
			if t - marca > 9.0:
				j.get_node("Visual").scale.x = 1.0; _magia(); d["tiro1"] = t; f = 2
		2:
			if t - d.tiro1 > 0.25 and not d.has("cap2"): d["cap2"] = true; _cap("p2_magia_no_fogo")
			if t - d.tiro1 > 1.7 and not d.has("tiro2"): d["tiro2"] = t; _magia()
			if not is_instance_valid(c._fogo) or c._fogo._apagando >= 0.0:
				d["vigia_caiu_s"] = snappedf(t - d.tiro1, 0.1); d["atravessou"] = d.get("atr", 0); f = 3; marca = t
			elif is_instance_valid(c._fogo): d["atr"] = c._fogo.atravessaram
			if t - d.tiro1 > 8.0: print("RESULTADO %s: vigia não caiu (%.0f FPS)" % [modo, int(OS.get_environment("FPS")) if OS.get_environment("FPS") != "" else 0]); return true
		3:  # espartanos (o combate com eles tem teste próprio: teste_entrada_ares) → portal
			for en in (get_nodes_in_group(&"inimigos") if nome.ends_with("area03_ares.tscn") else []):
				if t - marca > 1.0: en._protecao = 0.0; en.receber_dano(999)
			if nome.ends_with("area03_ares.tscn") and c._portal_aberto: _ir(j, 1200.0)
			if nome.ends_with("antecamara_ares.tscn"): _acao("mover_direita", false); f = 20; marca = t
			if t - marca > 25.0: print("RESULTADO %s: portal dos Portões não abriu" % modo); return true
		20:  # Antecâmara: espera a entrada
			if nome.ends_with("antecamara_ares.tscn") and c.get("guarda"):
				if not d.has("ante"): d["ante"] = t; d["tent0"] = e.tentativas
				if t - d.ante > 2.0: _cap("a1_antecamara"); f = 21 if modo != "menu" else 40; marca = t
		21:  # 1ª tentativa (falha): de frente para o guarda, a magia é bloqueada; fica na faixa e leva a estocada
			if not d.has("bloq0"):
				d["bloq0"] = c.bloqueios; d["vida0"] = j.vida
				if modo == "remap": d["k_antes"] = j.get_node("Bencao").recarga; _tecla(KEY_K); d["k_testado"] = t
			if d.has("k_testado") and not d.has("k_disparou") and t - d.k_testado > 0.2: d["k_disparou"] = j.get_node("Bencao").recarga > 0.0
			if not d.has("tiro_frente"):   # de longe, com o guarda parado: o escudo bloqueia
				if _ir(j, 540.0): j.get_node("Visual").scale.x = 1.0; d["tiro_frente"] = t; _magia()
			elif t - d.tiro_frente > 1.2:
				_ir(j, 690.0)   # entra na faixa e fica lá
			if c.guarda.fase == 2 and not d.has("cap_est"): d["cap_est"] = true; _cap("a2_estocada")
			if modo == "morte":
				if j.vida <= 0 or c.resultado != "": f = 30; marca = t
				elif j.vida > 1 and c.guarda.fase == 1: j.vida = 1
				return false
			if j.vida < d.vida0 and c.guarda.fase == 3 and not d.has("falhou"):
				d["falhou"] = t; d["bloqueada_de_frente"] = c.bloqueios > d.bloq0; d["dano"] = d.vida0 - j.vida; _cap("a3_falhou"); f = 22; marca = t
			if t - marca > 15.0: print("RESULTADO %s: 1ª tentativa não aconteceu (est=%d bloq=%d)" % [modo, c.estocadas, c.bloqueios]); return true
		22:  # 2ª tentativa: sai, atrai, recua na preparação, Bênção na recuperação
			if c.aberta:
				if not d.has("abriu"): d["abriu"] = snappedf(t - marca, 0.1); d["passagens"] = c.passagens; _cap("a5_grade_subindo")
				_ir(j, 1250.0)
				if nome.ends_with("chefe_ares.tscn"): pass
				f = 23 if t - marca > 0.1 else 22
				return false
			if not d.has("pronto2"):   # recomeça do zero: espera o guarda voltar ao posto, longe da faixa
				_ir(j, 480.0)
				if c.guarda.fase == 0 and absf(c.guarda.global_position.x - c.POSTO) < 3.0 and j.global_position.x < 500.0: d["pronto2"] = t; marca = t; d["est_antes2"] = c.estocadas
				return false
			match c.guarda.fase:
				0: _ir(j, 650.0)
				1: _ir(j, 500.0)
				3:
					_acao("mover_esquerda", false); _acao("mover_direita", false)
					if not d.has("atirou_%d" % c.estocadas):
						d["atirou_%d" % c.estocadas] = true; d["atirou"] = true; j.get_node("Visual").scale.x = 1.0; _magia(); _cap("a4_bencao_na_recuperacao")
			if t - marca > 40.0: print("RESULTADO %s: não abriu a grade (est=%d)" % [modo, c.estocadas]); return true
		23:
			_ir(j, 1250.0)
			if nome.ends_with("chefe_ares.tscn"):
				_acao("mover_direita", false)
				if not d.has("arena"): d["arena"] = t
				if t - d.arena > (4.0 if modo == "clipe" else 1.2):
					var sub: Array = c.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(x): return x.contains("portão") or x.contains("Fortaleza"))
					_cap("a6_arena")
					print("RESULTADO %s (%.0f FPS): Bênção ganha=%s | Portões: barrado x=%s, dica antes de esperar='%s', dica da tecla aos %s s ('%s'), magia atravessou o fogo %s×, vigia caiu %.1f s após o 1º tiro | Antecâmara: 1ª tentativa bloqueada de frente=%s, dano %s | 2ª (do posto, longe da faixa) abriu a grade em %s s, estocadas na 2ª=%d, magia passou por cima %d× | Arena: %s | objetivo='%s' | K disparou com magia em L=%s" % [
						modo, int(OS.get_environment("FPS")) if OS.get_environment("FPS") != "" else 0, d.get("bencao_ganha", e.tem_bencao()), d.get("barrado", "-"), d.get("dica_antes", "-"), d.get("dica_t", "-"), d.get("dica", "-"), d.get("atravessou", "-"), d.get("vigia_caiu_s", -1.0),
						d.get("bloqueada_de_frente"), d.get("dano"), d.get("abriu"), d.get("est", 0) - d.get("est_antes2", 0), d.get("passagens", 0), sub, c.hud.objetivo, d.get("k_disparou", "-")])
					return true
			elif c.get("estocadas") != null: d["est"] = c.estocadas
		30:  # morte
			if c.hud._resultado.visible and not d.has("tela"):
				d["tela"] = c.hud._resultado.get_node("Painel/Titulo").text; d["tent1"] = e.tentativas; c.hud.botao_resultado.emit(); marca = t
			if d.has("tela") and t - marca > 1.5 and nome.ends_with("antecamara_ares.tscn"):
				print("RESULTADO morte: tela='%s' | tentativas %d → %d | recomeçou na antecâmara=%s | vida=%d | grade fechada=%s" % [d.tela, d.tent0, d.tent1, nome.ends_with("antecamara_ares.tscn"), c.jogador.vida, not c.aberta]); return true
		40:  # menu
			if not d.has("menu"): d["menu"] = t; d["salva"] = e.cena_atual; change_scene_to_file("res://cenas/menu_inicial.tscn"); return false
			if nome.ends_with("menu_inicial.tscn") and not d.has("cont") and t - d.menu > 0.5: d["cont"] = true; c.continuar()
			if d.has("cont") and nome.ends_with("antecamara_ares.tscn") and c.get("guarda"):
				print("RESULTADO menu: cena salva=%s | Continuar → %s | bênção=%s" % [d.salva.get_file(), nome.get_file(), e.tem_bencao()]); return true
	if t > 150.0: print("RESULTADO %s: tempo esgotado na etapa %d (%s)" % [modo, f, nome.get_file()]); return true
	return false
