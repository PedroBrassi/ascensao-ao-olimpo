extends SceneTree
## Fase 1 de ponta a ponta (revisão de 26/11): Novo jogo → prólogo → Jardim (mover, espelho, pular, Espinheiro, portal)
## → Santuário. Uso: godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_fase1_fluxo.gd -- <completo|pular|morte|remap> [pasta]
## completo: avança o prólogo com Espaço, gira o espelho errado antes de acertar, pula a coluna, vence no contra-ataque
## pular: Esc no prólogo → o Jardim mostra o objetivo essencial
## morte: morre no Jardim → "Tentar de novo" → volta com a vida cheia, sem gastar tentativa
## remap: interagir em F → a instrução mostra F, F gira o espelho e E não gira
var cen := ""; var saida := ""; var q := 0; var f := 0; var d := {"paginas": [], "dicas": []}; var marca := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); cen = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/menu_inicial.tscn")
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _tecla(k: int) -> void:
	for p in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; Input.parse_input_event(e)
func _acao(n: String, p: bool) -> void:
	if p: Input.action_press(n)
	else: Input.action_release(n)
func _dica_atual(c: Node) -> String:
	var h = c.get("hud")
	if h == null: return ""
	var n: Node = h.get_node("Raiz").get_node_or_null("Dica")
	return n.get_child(0).text if n and n.get_child_count() > 0 else ""
func _process(_dt: float) -> bool:
	q += 1
	var c := current_scene
	if c == null: return false
	var e = root.get_node("/root/EstadoTeste")
	var nome: String = c.scene_file_path
	var dc: String = _dica_atual(c)
	if dc != "" and not d.dicas.has(dc): d.dicas.append(dc)
	match f:
		0:  # menu → Novo jogo → Fácil
			if q == 10:
				if cen == "remap": Controles.definir("interagir", KEY_F)
				c._abrir_escolha()  # (com save existente o menu pediria confirmação antes)
			if q == 14 and c.get("_escolha") and c._escolha.visible: (c._escolha.find_child("Dif%s" % (OS.get_environment("DIF") if OS.get_environment("DIF") != "" else "0"), true, false) as Button).pressed.emit()  # DIF=1 testa o Médio
			if q == 30 and not nome.ends_with("menu_inicial.tscn"): f = 1; marca = q
		1:  # prólogo
			if nome.ends_with("abertura.tscn"):
				if c.indice >= 0 and c.indice < c.paginas.size() and (d.paginas.is_empty() or d.paginas[-1] != c.paginas[c.indice].texto):
					d.paginas.append(c.paginas[c.indice].texto); _cap("p%d" % d.paginas.size())
				if cen == "pular" and q == marca + 20: _tecla(KEY_ESCAPE)
				elif cen != "pular" and (q - marca) % 45 == 0: _tecla(KEY_SPACE)
			elif nome.ends_with("teste_afrodite.tscn"): f = 2; marca = q
		2:  # entrada no Jardim
			if q == marca + 15:
				d["obj_entrada"] = c.hud.objetivo; _cap("j1_entrada")
				if cen == "pular":
					print("RESULTADO pular: páginas vistas=%d | objetivo ao entrar='%s'" % [d.paginas.size(), d.obj_entrada]); return true
				if cen == "morte": f = 20; marca = q; return false
				f = 3
		3:  # anda até o espelho
			_acao("mover_direita", c.jogador.global_position.x < 330)
			if c.jogador.global_position.x >= 330:
				_acao("mover_direita", false); d["mover_some"] = not _dica_atual(c).contains("mover"); f = 4; marca = q; _cap("j2_espelho")
		4:  # gira o espelho (tecla configurada)
			if (q - marca) % 24 == 0 and not c.espelho.resolvido:
				_tecla(Controles.teclas("interagir")[0])
				if cen == "remap" and not d.has("e_testado"):
					var est0: int = c.espelho.estado; _tecla(KEY_E); d["e_testado"] = true; d["e_girou"] = c.espelho.estado != est0
			if cen == "remap" and q == marca + 3: d["obj_remap"] = c.hud.objetivo
			if c.espelho.estado == 2 and not d.has("cap_errado"): d["cap_errado"] = true; _cap("j3_giro_errado")
			if c.espelho.resolvido and not d.has("resolvido"): d["resolvido"] = q; d["giros_errados"] = c._giros
			if d.has("resolvido") and q == d.resolvido + 30:
				d["placa_espelho"] = c.get_node("Portal/Legenda").text; _cap("j4_disco_aceso")
				if cen == "remap":
					print("RESULTADO remap: tecla=%s | objetivo='%s' | E girou=%s | resolvido com F=true" % [Controles.tecla("interagir"), d.obj_remap, d.e_girou]); return true
				f = 5; marca = q
		5:  # coluna: pula
			var x: float = c.jogador.global_position.x
			_acao("mover_direita", true)
			if x > c.COLUNA.x - 95 and x < c.COLUNA.x and c.jogador.is_on_floor() and not d.has("pulou"): d["pulou"] = q; _acao("pular", true); _cap("j5_coluna")
			if d.has("pulou") and q == d.pulou + 12: _acao("pular", false)
			if x > c.COLUNA.x + 70: d["passou_coluna"] = true; f = 6; marca = q
			elif q > marca + 300: d["preso_coluna"] = x; f = 6; marca = q
		6:  # Espinheiro: pula no aviso, ataca na guarda aberta
			var ini = c.inimigo; var cb = ini.get_node("Combate")
			if ini.derrotado:
				for a in ["mover_direita", "mover_esquerda", "pular", "atacar"]: _acao(a, false)
				marca = q; f = 7; return false
			var dx: float = ini.global_position.x - c.jogador.global_position.x
			_acao("mover_direita", cb.fase == 0 and dx > 70); _acao("mover_esquerda", false)
			if cb.fase == 1 and not d.has("cap_aviso"): d["cap_aviso"] = true; _cap("j6_aviso")
			if cb.fase == 1 and c.jogador.is_on_floor() and q % 8 == 0: _acao("pular", true)
			else: _acao("pular", false)
			if cb.fase == 3: _acao("atacar", q % 6 < 3)
			else: _acao("atacar", false)
			if q > marca + 1800: print("RESULTADO completo: não venceu o Espinheiro"); return true
		7:  # portal liberado → Galeria (resolve os dois espelhos e desfaz a ilusão) → Santuário
			if q == marca + 30: d["placa_final"] = c.get_node("Portal/Legenda").text; d["obj_final"] = c.hud.objetivo; _cap("j7_portal")
			_acao("mover_direita", q > marca + 30 and nome.ends_with("teste_afrodite.tscn"))
			if nome.ends_with("sala_espelhos.tscn"):
				if not d.has("galeria"): d["galeria"] = q; _acao("mover_direita", false)
				if q > d.galeria + 30 and not c.resolvido and q % 20 == 0:
					if c.estado[1] != c.certo[1]: c.girar(1)
					else: c.girar(0)
				if is_instance_valid(c.ilusao): c.ilusao.receber_dano(1)
				if c.resolvido: _acao("mover_direita", true)
			if nome.ends_with("chefe_afrodite.tscn") and not d.has("santuario"): d["santuario"] = q
			if d.has("santuario") and q == d.santuario + 40:
				_acao("mover_direita", false); _cap("j8_santuario")
				var txts: Array = c.hud.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(t): return t.contains("espelhos"))
				print("RESULTADO completo: páginas=%d (voz=%s, tarefa=%s) | objetivo ao entrar='%s' | dica mover some ao andar=%s | giros errados=%d | dica do espelho=%s | placa depois do disco='%s' | dica pular=%s | passou a coluna=%s | placa final='%s' | objetivo final='%s' | Santuário: %s" % [
					d.paginas.size(), d.paginas.any(func(t): return t.begins_with("—")), d.paginas.any(func(t): return t.contains("Procure os espelhos")),
					d.obj_entrada, d.get("mover_some"), d.giros_errados, d.dicas.any(func(t): return t.contains("continue girando")), d.placa_espelho,
					d.dicas.any(func(t): return t.contains("pular a coluna")), d.get("passou_coluna", false), d.placa_final, d.obj_final, txts])
				if cen != "ate_ares": return true
				f = 30; marca = q
		30:  # (ate_ares) Santuário pela narrativa: falas com Espaço, golpe que zeraria a vida, contenção, golpe final com toque novo
			var n = c.get("_narr")
			if n == null: return false
			if n.dialogo.ativo and q % 12 == 0: _tecla(KEY_SPACE)
			if n.estado == "luta" and not d.has("forte"): d["forte"] = q; c.chefe._protecao = 0.0; c.chefe.receber_dano(50); d["vida_afrodite"] = c.chefe.vida
			if n.estado == "armado" and n._armar_em <= 0.0 and not d.has("golpe"): d["golpe"] = q; _tecla(KEY_J)
			if c.hud._resultado.visible and not d.has("painel"):
				d["painel"] = c.hud._resultado.get_node("Painel/Descricao").text.replace("\n", " | "); _cap("j9_painel"); d["pq"] = q
			if d.has("painel") and q == d.pq + 30: c.hud.botao_resultado.emit(); f = 31; marca = q
			if q > marca + 2400: print("RESULTADO ate_ares: travou no Santuário (%s)" % n.estado); return true
		31:  # mapa, voz, portal de Ares → Portões
			var n = c.get("_narr")
			if n and n.dialogo.ativo and q % 12 == 0: _tecla(KEY_SPACE)
			if n and n.find_child("Mapa", true, false) and not d.has("mapa"): d["mapa"] = true; _cap("j10_mapa")
			if nome.ends_with("chefe_afrodite.tscn") and c._portal_t and c._portal_t.estado == 2: _acao("mover_direita", true)
			if nome.ends_with("area03_ares.tscn") and not d.has("ares"): d["ares"] = q; _acao("mover_direita", false)
			if d.has("ares") and q == d.ares + 40:
				_cap("j11_portoes")
				var sub: Array = c.find_children("*", "Label", true, false).map(func(l): return l.text).filter(func(t): return t.contains("fortaleza"))
				print("RESULTADO ate_ares: Afrodite com %d após golpe de 50 | painel='%s' | mapa=%s | Portões=%s | bênção=%s | essência=%d | %s" % [d.vida_afrodite, d.painel, d.has("mapa"), nome.get_file(), root.get_node("/root/EstadoTeste").tem_bencao(), root.get_node("/root/EstadoTeste").fase_essencia, sub])
				return true
		20:  # morte
			if q == marca + 5: c.jogador._protecao = 0.0; c.jogador.vida = 1; c.jogador.receber_dano(1)
			if q == marca + 40:
				d["tela"] = c.get_node("HUD/Resultado/Titulo").text; d["desc"] = c.get_node("HUD/Resultado/Descricao").text; d["tent"] = e.tentativas; _cap("m1_derrota")
				c.get_node("HUD/Resultado/Reiniciar").pressed.emit(); f = 21; marca = q
		21:
			if q == marca + 30:
				print("RESULTADO morte: tela='%s' | '%s' | depois: vida=%d/%d | tentativas %d → %d | cena=%s" % [d.tela, d.desc.replace("\n", " "), c.jogador.vida, c.jogador.vida_maxima, d.tent, e.tentativas, nome.get_file()]); return true
	if q == 11999: print("RESULTADO %s: parou na etapa %d (cena %s)" % [cen, f, nome.get_file()])
	return q > 12000
