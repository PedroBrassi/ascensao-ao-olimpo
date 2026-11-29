extends SceneTree
## Desfecho de Poseidon (roteiro aprovado 29/11) → Fundações do Olimpo, só por eventos de tecla.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_poseidon_narrativa.gd -- <modo> [pasta]
## forte  golpe de 50 → Poseidon fica com 1, de joelhos (rendição 1×); fala; golpe final só com um toque novo;
##        absorção (forma, fôlego), painel; a cúpula cede, a concha abre, as bolhas correm até a corrente; entra;
##        na subida "VOZ"; chega às Fundações pela corrente
## esc    Esc pula a fala; sem tocar, nada acontece; um toque novo dá o golpe
## presa  ATAQUE preso desde a rendição até 2 s depois de armar: não golpeia; soltar não golpeia; toque novo sim
## unica  depois do painel chama a vitória de novo: essência continua 4, painel 1×
## menu   depois do painel sai pelo menu; "Continuar" retoma nas Fundações com o Salto da Maré
## remap  ATAQUE em U: J armado não golpeia; o objetivo e a dica mostram U; U golpeia
## clipe  como forte no ritmo de leitura e segue nas Fundações até o primeiro pouso (dica no contato, salto duplo)
var modo := ""; var saida := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var marca := 0.0; var pisos := 0; var mortes := 0; var paineis := 0
var log_ev: Array = []
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _toque_acao(n: String) -> void: _acao(n, true); d["solta_a_" + n] = q + 2
func _parar() -> void: _acao("mover_direita", false); _acao("mover_esquerda", false)
func _ir(j, x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)
func _r(curto: float, longo: float) -> float: return longo if modo == "clipe" else curto
func _ev(s: String) -> void: log_ev.append("%.1f %s" % [t, s]); print("MARCA %s t=%.2f" % [s, t])
func _janela() -> void:
	var de: String = OS.get_environment("GRAVAR_DE"); var ate: String = OS.get_environment("GRAVAR_ATE")
	if de == "" and ate == "": return
	var dentro: bool = t >= (float(de) if de != "" else 0.0) and t <= (float(ate) if ate != "" else 1e9)
	if RenderingServer.render_loop_enabled != dentro: RenderingServer.render_loop_enabled = dentro
	if ate != "" and t > float(ate) + 0.2: print("RESULTADO trecho gravado até %.1f" % t); quit()
func _fala(dl) -> void:
	if not dl.ativo: d.erase("completa"); return
	if modo == "esc": _toque_acao("pausa"); return
	if not dl.completo(): d.erase("completa"); return
	if not d.has("completa"): d["completa"] = t
	if t > d.completa + _r(0.3, 2.2): _toque_acao("ui_accept"); d.erase("completa")

func _process(dt: float) -> bool:
	q += 1; t += dt
	_janela()
	for k in d.keys():
		if k.begins_with("solta_a_") and q >= d[k]: _acao(k.substr(8), false); d.erase(k)
		elif k.begins_with("solta_k_") and q >= d[k]: _tecla(int(k.substr(8)), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 3; e.fase_id = "poseidon"; e.onda_praia = true; e.entrada_pendente = ""; e.dicas_vistas = {}
		Controles.restaurar_padrao()
		if modo == "remap": Controles.definir("atacar", KEY_U)
		change_scene_to_file("res://cenas/chefes/chefe_poseidon.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	if q % 300 == 0: print("PROG t=%.1f f=%d %s" % [t, f, nome.get_file()])
	if t > 170.0: print("RESULTADO %s: tempo esgotado na etapa %d (%s) %s" % [modo, f, nome.get_file(), log_ev]); return true
	if nome.ends_with("menu_inicial.tscn"):
		if not d.has("cont") and t > marca + 0.5: d["cont"] = true; c.continuar(); _ev("Continuar")
		return false
	if nome.ends_with("fundacoes_olimpo.tscn"): return _fundacoes(c, e)
	if not nome.ends_with("chefe_poseidon.tscn") or c.get("_narr") == null: return false
	var n = c._narr; var j = c.jogador; var h = c.chefe
	if not d.has("ligou"):
		d["ligou"] = true; h.piso_atingido.connect(func(): pisos += 1); h.morreu.connect(func(): mortes += 1)
		c.hud._resultado.visibility_changed.connect(func(): if c.hud._resultado.visible: paineis += 1)
		d["forma_luta"] = String(j.get_node("Visual/Sprite").sprite_frames.resource_path).get_base_dir().get_file()
	match f:
		0:
			if n.estado != "luta" or t < 2.6: return false
			h._protecao = 0.0; h.receber_dano(50)
			d["vida_apos"] = h.vida; f = 1; marca = t
		1:
			if n.estado == "rendicao" and n.dialogo.ativo:
				if not d.has("rend"): d["rend"] = true; _ev("rendição"); d["fala_rend"] = n.dialogo.falas[0][1]; d["quadro_joelho"] = h.sprite.animation + ":" + str(h.sprite.frame)
				if t > marca + 1.4: _cap("p1_joelhos")
				if (modo == "presa" or modo == "esc") and not d.has("presa"): d["presa"] = t; _acao("atacar", true)   # segura daqui em diante
				_fala(n.dialogo)
			if n.estado == "armado": f = 2; marca = t; d["obj_arm"] = c.hud.objetivo; _ev("armado")
			if t > marca + 20.0: print("RESULTADO %s: travou na rendição (%s)" % [modo, n.estado]); return true
		2:
			if modo == "presa" or modo == "esc":
				if not d.has("solto") and t > marca + 2.0: d["golpes_preso"] = n.golpes_finais; _acao("atacar", false); d["solto"] = t
				if d.has("solto") and t > d.solto + 1.0 and not d.has("tocou"): d["golpes_solto"] = n.golpes_finais; d["dica"] = _textos(c.hud).any(func(x): return x.contains("golpe final")); _toque_acao("atacar"); d["tocou"] = t
			elif modo == "remap":
				if not d.has("j_t") and t > marca + 0.8: d["j_t"] = t; _tecla(KEY_J, true); d["solta_k_%d" % KEY_J] = q + 2
				if d.has("j_t") and t > d.j_t + 0.6 and not d.has("tocou"):
					d["golpes_j"] = n.golpes_finais; d["dica"] = _textos(c.hud).filter(func(x): return x.contains("golpe final")); _tecla(KEY_U, true); d["solta_k_%d" % KEY_U] = q + 2; d["tocou"] = t
			elif t > marca + _r(0.8, 2.4) and not d.has("tocou"):
				d["dica"] = _textos(c.hud).any(func(x): return x.contains("golpe final")); _cap("p2_armado"); _toque_acao("atacar"); d["tocou"] = t
			if n.golpes_finais > 0: f = 3; marca = t; d["golpes"] = n.golpes_finais; d["rendicoes"] = n.rendicoes; _ev("golpe final")
			if t > marca + 30.0: print("RESULTADO %s: não golpeou (%s)" % [modo, n.estado]); return true
		3:
			if n.dialogo.ativo: _fala(n.dialogo)
			if t > marca + 1.6: _cap("p3_absorcao")
			if j.has_node("Folego") and not d.has("folego_t"): d["folego_t"] = t; d["forma_preco"] = String(j.get_node("Visual/Sprite").sprite_frames.resource_path).get_base_dir().get_file()
			if c.hud._resultado.visible and not d.has("painel"):
				d["painel"] = c.hud._resultado.get_node("Painel/Descricao").text.replace("\n", " | "); d["titulo"] = c.hud._resultado.get_node("Painel/Titulo").text
				d["ess"] = e.fase_essencia; d["poder"] = e.poder_atual(); d["cena_salva"] = e.cena_atual
				_cap("p4_painel"); marca = t; _ev("painel")
				if modo == "unica": c._vitoria(); d["ess_2"] = e.fase_essencia
			if d.has("painel") and t > marca + _r(0.8, 3.0):
				if modo == "menu": change_scene_to_file("res://cenas/menu_inicial.tscn"); f = 10; marca = t; return false
				c.hud.botao_resultado.emit(); f = 4; marca = t
			if t > marca + 30.0: print("RESULTADO %s: painel não apareceu" % modo); return true
		4:   # a cúpula cede → entrar na corrente
			if n.estado == "cupula" and t > marca + 1.2: _cap("p5_cupula")
			if n.estado == "saida":
				if not d.has("saida"): d["saida"] = t; d["obj_saida"] = c.hud.objetivo; d["concha"] = n._concha; _ev("concha aberta")
				if t > d.saida + 0.6:
					d["bolhas"] = maxi(d.get("bolhas", 0), n._bolhas.size())
					d["bolhas_rumo"] = n._bolhas.filter(func(b): return absf(b[0].x - n.ELEVADOR_X) < 20.0).size()
					_cap("p6_concha")
				if t > d.saida + _r(0.8, 2.2): _ir(j, n.ELEVADOR_X, 10.0)
			if n.estado == "saindo":
				_parar()
				if n.dialogo.ativo:
					if not d.has("voz_nome"): d["voz_nome"] = n.dialogo._nome.text; d["voz_fala"] = n.dialogo.falas[0][1]; _cap("p7_subida")
					_fala(n.dialogo)
			if t > marca + 40.0: print("RESULTADO %s: a cúpula travou (%s)" % [modo, n.estado]); return true
	return false

func _fundacoes(c, e) -> bool:
	if c.get("jogador") == null: return false
	var j = c.jogador
	if not d.has("fund"):
		d["fund"] = t; _ev("Fundações"); _parar()
		d["sub_fund"] = _textos(c).filter(func(x): return x.contains("corrente"))
		d["poder_fund"] = e.poder_atual(); d["salto_pronto"] = j.get_node("Salto").pronto(); d["fase_fund"] = e.fase_id; d["tent_fund"] = e.tentativas
		d["forma_fund"] = String(j.get_node("Visual/Sprite").sprite_frames.resource_path).get_base_dir().get_file()
	if modo != "clipe" and t > d.fund + 2.0:
		_cap("p8_fundacoes")
		print("RESULTADO %s (%s FPS): vida após o golpe=%d | piso %d× | rendição %d× | joelho=%s | fala='%s' | golpes finais=%d (tecla presa: %s, solta: %s, J com remap: %s) | dica do golpe=%s | objetivo='%s' | forma luta=%s preço=%s | fôlego=%s | morreu %d× | painel %d× '%s' — '%s' | essência=%d poder=%s (2ª vitória: %s) | cena salva=%s | concha=%.2f bolhas=%s (na corrente %s) | saída='%s' | subida: nome='%s' fala='%s' | Fundações: subtítulo=%s poder=%s Salto pronto=%s fase=%s tentativas=%s forma=%s | eventos=%s" % [
			modo, OS.get_environment("FPS"), d.get("vida_apos", -1), pisos, d.get("rendicoes", -1), d.get("quadro_joelho", "-"), d.get("fala_rend", "-"), d.get("golpes", 0), d.get("golpes_preso", "-"), d.get("golpes_solto", "-"), d.get("golpes_j", "-"),
			d.get("dica", "-"), d.get("obj_arm", "-"), d.get("forma_luta", "-"), d.get("forma_preco", "-"), d.has("folego_t"), mortes, paineis, d.get("titulo", "-"), d.get("painel", "-"),
			d.get("ess", e.fase_essencia), d.get("poder", e.poder_atual()), d.get("ess_2", "-"), String(d.get("cena_salva", "-")).get_file(), d.get("concha", -1.0), d.get("bolhas", "-"), d.get("bolhas_rumo", "-"),
			d.get("obj_saida", "-"), d.get("voz_nome", "-"), d.get("voz_fala", "-"), d.sub_fund.size() > 0, d.poder_fund, d.salto_pronto, d.fase_fund, d.tent_fund, d.forma_fund, log_ev])
		return true
	if modo != "clipe": return false
	# clipe: anda até a quina (dica no contato), salto duplo, primeiro pouso
	if c._chegou:
		_parar(); _acao("pular", false)
		if not d.has("pousou"): d["pousou"] = t; _ev("primeiro pouso")
		if t > d.pousou + 1.8: print("RESULTADO clipe: pouso nas Fundações t=%.1f | %s" % [t, log_ev]); return true
		return false
	if not j.is_physics_processing() or t < d.fund + 2.4: return false
	var x: float = j.global_position.x
	if not d.has("quina") and j.is_on_floor() and x > c.BORDA_ELEVADOR - 60.0: d["quina"] = t; _parar()
	if d.has("quina") and t < d.quina + 2.4: return false
	if j.is_on_floor():
		_acao("mover_direita", true)
		if x >= c.BORDA_ELEVADOR - 22.0: _acao("pular", true)
		return false
	if not d.has("no_ar"): d["no_ar"] = t
	if t >= d.no_ar + 0.4 and not d.has("solto_p"): _acao("pular", false); d["solto_p"] = q
	elif d.has("solto_p") and q == d.solto_p + 2: _acao("pular", true)
	return false
