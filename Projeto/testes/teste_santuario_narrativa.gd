extends SceneTree
## Santuário de Afrodite (narrativa aprovada) até os Portões de Ares.
## Uso: godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_santuario_narrativa.gd -- <modo> [pasta]
## forte: golpe de 50 → Afrodite fica com 1 e a contenção começa 1 vez; falas avançadas com a tecla de ATAQUE, a última
##        com a tecla PRESA 2 s (não golpeia); soltar não golpeia; um novo toque golpeia
## simultaneos: dois acertos no mesmo quadro com vida 2 → fica 1, contenção 1 vez
## esc: pula todas as falas com Esc; Esc não golpeia; painel mantém o custo; objetivo da fortaleza aparece
## clipe: como "forte", mas sem a conversa de abertura e com as falas no ritmo de leitura (para gravar)
## menu: depois da vitória (antes do portal) sai pelo menu e "Continuar" retoma nos Portões com a Bênção
var modo := ""; var saida := ""; var q := 0; var f := 0; var d := {}; var marca := 0; var pisos := 0; var mortes := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void:
	_acao(n, true); _acao(n, false)
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).map(func(l): return l.text)
func _process(_dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 0; e.conversa_afrodite = (modo == "clipe"); e.entrada_pendente = "santuario"
		change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	var n = c.get("_narr") if nome.ends_with("chefe_afrodite.tscn") else null
	match f:
		0:  # cena A
			if n == null or n.dialogo == null: return false
			if not d.has("ligado"): d["ligado"] = true; c.chefe.piso_atingido.connect(func(): pisos += 1); c.chefe.morreu.connect(func(): mortes += 1)
			if n.dialogo.ativo:
				d["conversa_a"] = true
				if modo == "esc": _toque("pausa")
				elif q % 10 == 0: _toque("ui_accept")
			if n.estado == "luta" and (d.has("conversa_a") or modo == "clipe"): f = 1; marca = q; _cap("s1_luta")
			if q > 900: print("RESULTADO %s: conversa A não terminou" % modo); return true
		1:  # golpe que zeraria a vida
			if modo == "morte":
				if q == marca + 10: c.jogador._protecao = 0.0; c.jogador.vida = 1; c.jogador.receber_dano(1)
				if q == marca + 90: d["tela"] = c.hud._resultado.get_node("Painel/Titulo").text; c.hud.botao_resultado.emit(); f = 20; marca = q
				return false
			if q == marca + (45 if modo == "clipe" else 20):
				var ch = c.chefe
				if modo == "simultaneos":
					ch.vida = 2; ch._protecao = 0.0; ch.receber_dano(1); ch._protecao = 0.0; ch.receber_dano(1)
				else:
					ch._protecao = 0.0; ch.receber_dano(50)
				d["vida_apos"] = ch.vida
			if q == marca + 26 and modo == "simultaneos": c.chefe._protecao = 0.0; c.chefe.receber_dano(3)   # outro acerto logo depois
			if q > marca + 30 and n.estado == "contencao": f = 2; marca = q; _cap("s2_contencao")
		2:  # falas da contenção e o golpe final
			var dl = n.dialogo
			if dl.ativo:
				if modo == "esc":
					if q > marca + 30: _toque("pausa"); d["pulou_contencao"] = true
				elif dl.indice >= dl.falas.size() - 1 and dl.completo():
					if not d.has("preso"): d["preso"] = q; _acao("atacar", true)   # avança a última fala e continua segurando
				elif q % (65 if modo == "clipe" else 12) == 0: _toque("atacar")
			elif n.estado == "armado":
				if modo == "esc":
					if not d.has("esc_q"): d["esc_q"] = q
					if q == d.esc_q + 60: d["golpes_apos_esc"] = n.golpes_finais; _toque("atacar"); d["tocou"] = q
				else:
					if not d.has("preso"): d["preso"] = q; _acao("atacar", true)   # a última fala fechou com um toque: segura a tecla agora
					if d.has("preso") and not d.has("solto") and q > d.preso + 60: d["golpes_preso"] = n.golpes_finais; _acao("atacar", false); d["solto"] = q
					if d.has("solto") and q == d.solto + 30: d["golpes_solto"] = n.golpes_finais; d["dica"] = _textos(c.hud).any(func(t): return t.contains("golpe final")); _cap("s3_armado"); _toque("atacar"); d["tocou"] = q
			if n.golpes_finais > 0 and not d.has("golpe_q"): d["golpe_q"] = q; d["vida_antes_golpe"] = 1; f = 3; marca = q
			if q > marca + 900: print("RESULTADO %s: travou na contenção (estado %s)" % [modo, n.estado]); return true
		3:  # preço → painel
			if n.dialogo.ativo:
				if not d.has("preco_fala"): d["preco_fala"] = true; _cap("s4_preco")
				if modo == "esc": _toque("pausa")
				elif q % (80 if modo == "clipe" else 15) == 0: _toque("ui_accept")
			if c.hud._resultado.visible and not d.has("painel"):
				d["painel"] = c.hud._resultado.get_node("Painel/Descricao").text.replace("\n", " | "); d["titulo"] = c.hud._resultado.get_node("Painel/Titulo").text
				d["ess"] = e.fase_essencia; d["bencao"] = e.tem_bencao(); d["cena_salva"] = e.cena_atual; d["contencoes"] = n.contencoes
				_cap("s5_painel"); marca = q
				c.chefe._protecao = 0.0; d["dano_depois"] = c.chefe.receber_dano(5)
			if d.has("painel") and q == marca + (50 if modo == "clipe" else 30):
				if modo == "menu":
					change_scene_to_file("res://cenas/menu_inicial.tscn"); f = 10; marca = q
				else:
					c.hud.botao_resultado.emit(); f = 4; marca = q
		4:  # mapa e a voz → portal
			var mapa = n.find_child("Mapa", true, false)
			if mapa and not d.has("mapa"): d["mapa"] = true; _cap("s6_mapa")
			if n.dialogo.ativo:
				if modo == "esc": _toque("pausa")
				elif q % (85 if modo == "clipe" else 15) == 0: _toque("ui_accept")
			if c._portal_t and c._portal_t.estado == 2 and not d.has("portal"): d["portal"] = q; d["obj"] = c.hud.objetivo; _cap("s7_portal")
			if d.has("portal") and q > d.portal + 20: _acao("mover_direita", true); f = 5; marca = q
			if q > marca + 900: print("RESULTADO %s: portal não abriu" % modo); return true
		5:
			if nome.ends_with("area03_ares.tscn"):
				if not d.has("ares"): d["ares"] = q; _acao("mover_direita", false)
				if q == d.ares + (45 if modo == "clipe" else 40):
					d["sub"] = _textos(c).filter(func(t): return t.contains("fortaleza")); _cap("s8_portoes")
					_fim(e, c); return true
		20:  # depois de morrer: a conversa não repete
			if q == marca + 120:
				var n2 = current_scene.get("_narr")
				print("RESULTADO morte: tela='%s' | depois: conversa ativa=%s | estado='%s' | conversa salva=%s | tentativas=%d" % [d.tela, n2.dialogo.ativo, n2.estado, e.conversa_afrodite, e.tentativas]); return true
		10:
			if nome.ends_with("menu_inicial.tscn") and q > marca + 10 and not d.has("cont"): d["cont"] = true; c.continuar(); marca = q
			if nome.ends_with("area03_ares.tscn") and q > marca + 30:
				d["obj"] = c.hud.objetivo; d["sub"] = []
				_fim(e, c); return true
	if q > 4000: print("RESULTADO %s: tempo esgotado na etapa %d (%s)" % [modo, f, nome.get_file()]); return true
	return false
func _fim(e, c) -> void:
	print("RESULTADO %s: vida após o golpe=%d | piso emitido %d× | contenção %d× | golpes finais=%d (tecla presa: %s, solta: %s, após Esc: %s) | dica do golpe=%s | morreu %d× | essência=%d bênção=%s | dano depois=%s | painel='%s' — '%s' | cena salva=%s | objetivo='%s' | Portões: cena=%s bênção=%s %s" % [
		modo, d.vida_apos, pisos, d.contencoes, 1 if d.has("golpe_q") else 0, d.get("golpes_preso", "-"), d.get("golpes_solto", "-"), d.get("golpes_apos_esc", "-"), d.get("dica", "-"),
		mortes, d.ess, d.bencao, d.dano_depois, d.titulo, d.painel, d.cena_salva.get_file(), d.obj, c.scene_file_path.get_file(), e.tem_bencao(), d.sub])
