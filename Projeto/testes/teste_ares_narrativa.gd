extends SceneTree
## Vitória de Ares (roteiro aprovado) → absorção → a fortaleza cede → Arquivos → Margens do Estige.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_ares_narrativa.gd -- <modo> [pasta]
## forte: golpe de 50 → Ares fica com 1, rendição 1×; a fala avançada com a tecla de ATAQUE e mantida presa 2 s (não
##        golpeia); soltar não golpeia; a dica aparece; um novo toque golpeia; absorção; painel; fortaleza (bloco cai, ele
##        não recua, falas); objetivo da brecha; Arquivos (estandarte e registro, objetivo muda a cada um); Estige
## simultaneos: dois acertos no mesmo quadro com vida 2 → fica 1, rendição 1×
## esc: pula todas as falas com Esc; Esc não golpeia; o objetivo segue claro em cada etapa
## unica: depois do painel, chama a vitória de novo e acerta o deus morto: essência continua 2, painel 1×
## menu: depois do painel sai pelo menu; "Continuar" retoma nos Arquivos (a fortaleza já caiu)
## clipe: como forte, com as falas no ritmo de leitura (para gravar)
var modo := ""; var saida := ""; var t := 0.0; var q := 0; var f := 0; var d := {}; var marca := 0.0; var pisos := 0; var mortes := 0; var paineis := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void:
	_acao(n, true); d["soltar_" + n] = q + 2
func _ir(j, x: float) -> bool:
	_acao("mover_direita", false); _acao("mover_esquerda", false)
	if absf(x - j.global_position.x) < 10.0: return true
	_acao("mover_direita" if x > j.global_position.x else "mover_esquerda", true); return false
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).map(func(l): return l.text)
func _ritmo(curto: int, longo: int) -> int: return longo if modo == "clipe" else curto
func _fala(dl, s: float) -> void:   # avança (ou pula com Esc) as falas
	if not dl.ativo: return
	if modo == "esc": _toque("pausa"); return
	if not dl.completo():
		if modo != "clipe": _toque("ui_accept")
		d["completa_em"] = -1.0; return
	if d.get("completa_em", -1.0) < 0.0: d["completa_em"] = t
	if t > d.completa_em + _ritmo(12, 75) / 30.0: _toque("ui_accept"); d["completa_em"] = -1.0   # tempo de leitura

## GRAVAR_DE/GRAVAR_ATE (s de jogo): fora do trecho a tela não é desenhada (lógica igual, determinística) — grava em pedaços.
func _janela() -> void:
	var de: String = OS.get_environment("GRAVAR_DE"); var ate: String = OS.get_environment("GRAVAR_ATE")
	if de == "" and ate == "": return
	var dentro: bool = t >= (float(de) if de != "" else 0.0) and t <= (float(ate) if ate != "" else 1e9)
	if RenderingServer.render_loop_enabled != dentro: RenderingServer.render_loop_enabled = dentro
	if ate != "" and t > float(ate) + 0.2: print("RESULTADO trecho gravado até %.1f" % t); quit()

## Estige no clipe: espera atrás da coluna, entra na faixa a cada aviso; 1ª tentativa sem escudo (falha), depois 3 bloqueios.
func _estige_clipe(c, dt: float) -> bool:
	var corr = c.get("corrente"); var j = c.jogador
	if corr == null: return false
	if corr.quebrada:
		if not d.has("quebrou"): d["quebrou"] = t; print("MARCA corrente partiu t=%.2f" % t); _acao("mover_direita", false); _acao("magia", false)
		if t > d.quebrou + 3.0:
			print("RESULTADO clipe: acertos=%d erros=%d golpes=%d | rendição t=%.2f | Estige t=%.2f | partiu t=%.2f" % [corr.acertos, corr.erros, corr.golpes, d.get("t_rend", -1.0), d.estige, d.quebrou]); return true
		return false
	var k: int = corr.pronto_no_aviso.size() - 1
	var fase: float = corr._fase if corr._t >= 0.0 else -1.0
	var alvo: float = 200.0 if k < 0 or (fase > 1.6 and fase < 2.4) else 470.0
	var dx: float = alvo - j.global_position.x
	var andar: bool = absf(dx) > 12.0 and not (fase > 0.95 and fase < 1.5)
	_acao("mover_direita", andar and dx > 0.0); _acao("mover_esquerda", andar and dx < 0.0)
	if k >= 1:   # a 1ª passagem fica sem escudo, para mostrar a falha
		var ch := "m%d" % k
		if fase >= 0.72 and fase < 1.0 and not d.has(ch + "p"): d[ch + "p"] = true; _acao("magia", true)
		if fase >= 1.35 and d.has(ch + "p") and not d.has(ch + "s"): d[ch + "s"] = true; _acao("magia", false)
	return false

func _process(dt: float) -> bool:
	q += 1; t += dt
	_janela()
	for k in d.keys():
		if k.begins_with("soltar_") and q >= d[k]: _acao(k.substr(7), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 1; e.fase_id = "ares"; e.entrada_pendente = "ares"
		change_scene_to_file("res://cenas/chefes/chefe_ares.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	var s: float = t - marca
	if q % 300 == 0: print("PROG t=%.1f f=%d cena=%s" % [t, f, nome.get_file()])
	match f:
		0:
			var n = c.get("_narr") if nome.ends_with("chefe_ares.tscn") else null
			if n == null or n.estado != "luta": return false
			if not d.has("ligado"):
				d["ligado"] = true; c.chefe.piso_atingido.connect(func(): pisos += 1); c.chefe.morreu.connect(func(): mortes += 1)
				c.hud._resultado.visibility_changed.connect(func(): if c.hud._resultado.visible: paineis += 1)
			if s > _ritmo(1, 3) * 1.0: f = 1; marca = t; _cap("a1_luta")
		1:  # golpe que zeraria a vida (o escudo de frente desligado só para o teste acertar)
			var ch = c.chefe; var n = c._narr
			if not d.has("bateu"):
				d["bateu"] = true; ch.escudo_frontal = false; ch._protecao = 0.0
				if modo == "simultaneos": ch.vida = 2; ch.receber_dano(1); ch._protecao = 0.0; ch.receber_dano(1)
				else: ch.receber_dano(50)
				d["vida_apos"] = ch.vida
			if s > 0.4 and modo == "simultaneos" and not d.has("outro"): d["outro"] = true; ch._protecao = 0.0; ch.receber_dano(3)
			if n.estado == "rendicao" and n.dialogo.ativo: f = 2; marca = t; _cap("a2_rendicao"); d["t_rend"] = t; print("MARCA rendição t=%.2f" % t)
			if s > 10.0: print("RESULTADO %s: a rendição não começou" % modo); return true
		2:  # a fala e o golpe final por toque novo
			var n = c._narr; var dl = n.dialogo
			if dl.ativo:
				if modo == "esc": _toque("pausa"); d["pulou"] = true
				elif not dl.completo(): pass
				elif not d.has("preso") and s > _ritmo(0, 2) * 1.0: d["preso"] = t; _acao("atacar", true)   # avança a fala e continua segurando
			elif n.estado == "armado":
				if modo == "esc":
					if not d.has("esc_t"): d["esc_t"] = t
					if t > d.esc_t + 2.0 and not d.has("tocou"): d["golpes_apos_esc"] = n.golpes_finais; _toque("atacar"); d["tocou"] = t
				else:
					if not d.has("preso"): d["preso"] = t; _acao("atacar", true)
					if not d.has("solto") and t > d.preso + 2.0: d["golpes_preso"] = n.golpes_finais; _acao("atacar", false); d["solto"] = t
					if d.has("solto") and t > d.solto + _ritmo(1, 3) * 1.0 and not d.has("tocou"):
						d["golpes_solto"] = n.golpes_finais; d["dica"] = _textos(c.hud).any(func(x): return x.contains("golpe final")); _cap("a3_armado"); _toque("atacar"); d["tocou"] = t
			if n.golpes_finais > 0 and not d.has("golpe"): d["golpe"] = t; f = 3; marca = t
			if s > 30.0: print("RESULTADO %s: travou na rendição (%s)" % [modo, n.estado]); return true
		3:  # absorção → painel
			var n = c._narr
			if s > 1.2: _cap("a4_fragmentos")
			if s > 2.6: _cap("a5_fissuras")
			if c.hud._resultado.visible and not d.has("painel"):
				d["painel"] = c.hud._resultado.get_node("Painel/Descricao").text.replace("\n", " | "); d["titulo"] = c.hud._resultado.get_node("Painel/Titulo").text
				d["ess"] = e.fase_essencia; d["poder"] = e.poder_atual(); d["cena_salva"] = e.cena_atual; d["rendicoes"] = n.rendicoes
				_cap("a6_painel"); marca = t
				c.chefe._protecao = 0.0; d["dano_depois"] = c.chefe.receber_dano(5)
				if modo == "unica": c._vitoria(); d["ess_2"] = e.fase_essencia
			if d.has("painel") and t > marca + _ritmo(1, 3) * 1.0:
				if modo == "menu": change_scene_to_file("res://cenas/menu_inicial.tscn"); f = 10; marca = t
				else: c.hud.botao_resultado.emit(); f = 4; marca = t
			if s > 25.0: print("RESULTADO %s: painel não apareceu" % modo); return true
		4:  # a fortaleza cede
			if nome.ends_with("sala_arquivos.tscn"): f = 5; marca = t; _acao("mover_direita", false); return false
			var n = c._narr
			_fala(n.dialogo, s)
			if n.dialogo.ativo and not d.has("fala_bloco"): d["fala_bloco"] = n.dialogo.falas.map(func(x): return x[1]); _cap("a7_bloco")
			if n.estado == "saida" and not d.has("saida"):
				d["saida"] = t; d["nao_recuou"] = n.nao_recuou; d["obj_brecha"] = c.hud.objetivo; d["ess_fort"] = e.fase_essencia; _cap("a8_ruinas")
			if d.has("saida") and t > d.saida + _ritmo(0.5, 2.0): _ir(c.jogador, 1200.0)
			if s > 40.0: print("RESULTADO %s: a fortaleza travou (%s)" % [modo, n.estado]); return true
		5:  # Arquivos
			if nome.ends_with("area05_hades.tscn"): f = 6; marca = t; _acao("mover_direita", false); return false
			if not nome.ends_with("sala_arquivos.tscn"): return false
			if not d.has("arq0"): d["arq0"] = true; d["obj_arq0"] = c.objetivo_atual(); d["tit_arq"] = _textos(c).filter(func(x): return x.contains("Arquivos")); _cap("b1_arquivos")
			_fala(c.dialogo, s)
			if c._ocupado: return false
			if not c.vistos.has("estandarte"):
				if _ir(c.jogador, c.OBJETOS.estandarte.x) and not d.has("e1"): d["e1"] = t; _toque("interagir")
				elif d.has("e1") and t > d.e1 + 0.5 and not c._ocupado and not c.vistos.has("estandarte"): d.erase("e1")
			elif not c.vistos.has("registro"):
				if not d.has("obj_arq1"): d["obj_arq1"] = c.objetivo_atual(); _cap("b2_estandarte")
				if _ir(c.jogador, c.OBJETOS.registro.x) and not d.has("r1"): d["r1"] = t; _toque("interagir")
				elif d.has("r1") and t > d.r1 + 0.5 and not c._ocupado and not c.vistos.has("registro"): d.erase("r1")
			else:
				if not d.has("obj_arq2"): d["obj_arq2"] = c.objetivo_atual(); d["hud_arq2"] = c.hud.objetivo; _cap("b3_registro"); d["t_arq2"] = t
				if t > d.t_arq2 + _ritmo(0.3, 2.0): _ir(c.jogador, 1250.0)
			if nome.ends_with("sala_arquivos.tscn") and s > 60.0: print("RESULTADO %s: arquivos travaram" % modo); return true
			return false
		10:  # menu → Continuar
			if nome.ends_with("menu_inicial.tscn") and t > marca + 0.4 and not d.has("cont"): d["cont"] = true; c.continuar(); marca = t
			if nome.ends_with("sala_arquivos.tscn") and t > marca + 1.0:
				print("RESULTADO menu: cena salva=%s | Continuar → %s | essência=%d poder=%s | painel='%s'" % [d.cena_salva.get_file(), nome.get_file(), e.fase_essencia, e.poder_atual(), d.painel]); return true
	if nome.ends_with("area05_hades.tscn") and f == 6:
		if not d.has("estige"): d["estige"] = t; print("MARCA Estige t=%.2f" % t)
		if modo == "clipe": return _estige_clipe(c, dt)
		if t > d.estige + 1.5:
			_cap("c1_estige")
			var corr = c.get("corrente")
			print("RESULTADO %s (%s FPS): vida após o golpe=%d | piso %d× | rendição %d× | golpes finais=%d (tecla presa: %s, solta: %s, após Esc: %s) | dica do golpe=%s | morreu %d× | painel %d× '%s' — '%s' | essência=%d poder=%s (depois da 2ª vitória: %s) | dano depois=%s | cena salva=%s | falas do bloco=%s | não recuou=%s | objetivo da brecha='%s' | arquivos: '%s' → '%s' → '%s' (HUD '%s') | Estige: corrente=%s, título=%s" % [
				modo, OS.get_environment("FPS"), d.vida_apos, pisos, d.rendicoes, 1 if d.has("golpe") else 0, d.get("golpes_preso", "-"), d.get("golpes_solto", "-"), d.get("golpes_apos_esc", "-"), d.get("dica", "-"),
				mortes, paineis, d.titulo, d.painel, d.ess, d.poder, d.get("ess_2", "-"), d.dano_depois, d.cena_salva.get_file(), d.get("fala_bloco", "-"), d.nao_recuou, d.obj_brecha,
				d.obj_arq0, d.get("obj_arq1", "-"), d.obj_arq2, d.hud_arq2, corr != null, _textos(c).filter(func(x): return x.contains("Estige") or x.contains("escada"))])
			return true
	if t > 220.0: print("RESULTADO %s: tempo esgotado na etapa %d (%s)" % [modo, f, nome.get_file()]); return true
	return false
