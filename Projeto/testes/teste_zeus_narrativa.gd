extends SceneTree
## Desfecho de Zeus → prisão → epílogo → escolha (roteiro aprovado 29/11), só por eventos de tecla.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_zeus_narrativa.gd -- <modo> [pasta]
## romper    rendição, fala, golpe por toque novo, 5 marcas, painel, o salão cede, fenda, queda; epílogo com VOZ e
##           depois CRONOS; escolha: K seleciona, K ainda preso não carrega, toque novo + 2 s carrega; silêncio,
##           viga, cartela; menu com a folha; "Rever o final" reproduz romper
## entregar  igual até a escolha; Entregar pede confirmação (nada muda antes dela); confirma; espera, cartela; rever
## cancela   carga solta aos 0,8 s volta à escolha; Esc durante a carga volta; confirmação Voltar/Esc volta; depois rompe
## remap     magia em O: K não faz nada; dica mostra O; O carrega e rompe
## esc       Esc pula as falas da arena; no epílogo Esc leva direto à escolha; Esc na escolha não decide
## salao     sai pelo menu depois do painel: Continuar volta ao salão já quebrado (sem nova concessão) e cai pela fenda
## escolha   sai pelo menu no meio do epílogo: Continuar volta à escolha com o Raio disponível
## unica     chama a vitória de novo depois do painel: a 5ª essência continua concedida 1×
## clipe     romper no ritmo de leitura (para gravar) · clipe_entregar: o mesmo, entregando
var modo := ""; var saida := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var marca := 0.0; var log_ev: Array = []
var MAGIA := KEY_K
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _toque(k: int) -> void: _tecla(k, true); d["solta_k_%d" % k] = q + 2
func _toque_acao(n: String) -> void: _acao(n, true); d["solta_a_" + n] = q + 2
func _ir(j, x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)
func _r(curto: float, longo: float) -> float: return longo if modo.begins_with("clipe") else curto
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
	if t > d.completa + _r(0.3, 2.4): _toque_acao("ui_accept"); d.erase("completa")
func _salvo() -> Dictionary:
	var fa := FileAccess.open("user://progresso_v1.json", FileAccess.READ)
	return JSON.parse_string(fa.get_as_text()) if fa else {}

func _process(dt: float) -> bool:
	q += 1; t += dt
	_janela()
	for k in d.keys():
		if k.begins_with("solta_a_") and q >= d[k]: _acao(k.substr(8), false); d.erase(k)
		elif k.begins_with("solta_k_") and q >= d[k]: _tecla(int(k.substr(8)), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 4; e.fase_id = "zeus"; e.entrada_pendente = ""; e.dicas_vistas = {}
		Controles.restaurar_padrao()
		if modo == "remap": Controles.definir("magia", KEY_O); MAGIA = KEY_O
		if OS.get_environment("INICIO") == "epilogo":   # gravação: começa na queda (o arena já foi gravado)
			e.fase_essencia = 5; e.entrada_pendente = "queda"; f = 4; change_scene_to_file("res://cenas/historia/epilogo.tscn"); return false
		change_scene_to_file("res://cenas/chefes/chefe_zeus.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	if q % 300 == 0: print("PROG t=%.1f f=%d %s %s" % [t, f, nome.get_file(), ("i=%d/%d fase='%s' vr=%.2f espera=%s" % [c.indice, c.paginas.size(), c.fase_escolha, c._texto.visible_ratio, c._espera]) if nome.ends_with("epilogo.tscn") else ""])
	if t > 170.0: print("RESULTADO %s: tempo esgotado na etapa %d (%s) %s" % [modo, f, nome.get_file(), log_ev]); return true
	if nome.ends_with("menu_inicial.tscn"): return _menu(c, e)
	if nome.ends_with("epilogo.tscn"): return _epilogo(c, e)
	if not nome.ends_with("chefe_zeus.tscn") or c.get("_narr") == null: return false
	var n = c._narr; var j = c.jogador; var h = c.chefe
	if f >= 10:   # retomada: o salão já quebrado
		if not d.has("quebrado"):
			d["quebrado"] = "estado=%s zeus visível=%s essência=%d concessões=%d poço=%.2f" % [n.estado, h.visible, e.fase_essencia, n.concessoes, n._poco]; d["tq"] = t
		if d.has("tq") and t > d.tq + 1.0 and not d.has("barra_retomada"): d["barra_retomada"] = "barra de Zeus na retomada=%s" % c.hud.barra_chefe_visivel(); _cap("r1_salao_quebrado"); _ev("salão quebrado")
		if n.estado == "fenda": _ir(j, 640.0, 30.0)
		return false
	match f:
		0:
			if n.estado != "luta" or t < 2.0: return false
			j._protecao = 600.0
			h._protecao = 0.0; h.vida = 2; h.receber_dano(1)
			d["vida_apos"] = h.vida; f = 1; marca = t
		1:
			if n.estado == "rendicao" and n.dialogo.ativo:
				if not d.has("rend"): d["rend"] = true; _ev("rendição"); d["fala_rend"] = n.dialogo.falas[1][1]
				if t > marca + 1.6: _cap("z1_joelhos_folha")
				_fala(n.dialogo)
			if n.estado == "armado": f = 2; marca = t; d["obj_arm"] = c.hud.objetivo; d["folha"] = n._folha; d["circulo"] = n._circulo_apagado; _ev("armado")
			if t > marca + 30.0: print("RESULTADO %s: travou na rendição (%s)" % [modo, n.estado]); return true
		2:
			if not d.has("tocou") and t > marca + _r(0.8, 2.0):
				d["golpes_antes"] = n.golpes_finais; d["dica"] = _textos(c.hud).filter(func(x): return x.contains("golpe final")); _cap("z2_armado"); _toque_acao("atacar"); d["tocou"] = t
			if n.golpes_finais > 0: f = 3; marca = t; d["golpes"] = n.golpes_finais; d["rendicoes"] = n.rendicoes; _ev("golpe final")
			if t > marca + 30.0: print("RESULTADO %s: não golpeou (%s)" % [modo, n.estado]); return true
		3:
			if n._marcas > 0.9: _cap("z3_cinco_marcas")
			if n.voz.ditas > 0 and not d.has("voz_arena"): d["voz_arena"] = n.voz.texto_atual(); _cap("z3b_voz_interrompe")
			if c.hud._resultado.visible and not d.has("painel"):
				d["painel"] = c.hud._resultado.get_node("Painel/Descricao").text.replace("\n", " | ")
				d["ess"] = e.fase_essencia; d["cena_salva"] = e.cena_atual.get_file(); d["jornada_painel"] = e.jornada_concluida
				d["salvo_painel"] = "%s/%s/%s" % [_salvo().get("fase_essencia"), _salvo().get("jornada_concluida"), str(_salvo().get("cena", "")).get_file()]
				_cap("z4_painel"); marca = t; _ev("painel")
				if modo == "unica": c._vitoria(); d["ess_2"] = e.fase_essencia
			if d.has("painel") and t > marca + _r(0.8, 3.5):
				d["concessoes"] = n.concessoes
				if modo == "salao": f = 10; change_scene_to_file("res://cenas/menu_inicial.tscn"); marca = t; return false
				c.hud.botao_resultado.emit(); f = 4; marca = t
			if t > marca + 40.0: print("RESULTADO %s: painel não apareceu" % modo); return true
		4:
			if n.estado == "quebrando" and t > marca + 1.8: _cap("z5_circulo_racha")
			if n.estado == "fenda":
				if not d.has("fenda"): d["fenda"] = t; d["obj_fenda"] = c.hud.objetivo; d["pilares"] = n._pilares_apagados; d["barra_fenda"] = "barra de Zeus na fenda=%s" % c.hud.barra_chefe_visivel(); _cap("z6_poco"); _ev("fenda")
				if t > d.fenda + _r(0.3, 1.5): _ir(j, 640.0, 30.0)
			if t > marca + 30.0: print("RESULTADO %s: salão não cedeu (%s)" % [modo, n.estado]); return true
	return false

func _epilogo(c, e) -> bool:
	_acao("mover_direita", false); _acao("mover_esquerda", false)
	if d.get("epi_id", 0) != c.get_instance_id():
		d["epi_id"] = c.get_instance_id(); d["epi"] = t; d["epi_ini"] = d.get("epi_ini", []) + [c.indice]; d["epi_cena"] = e.cena_atual.get_file(); d["rever_ini"] = c.rever; _ev("epílogo")
	if c.rever: return _rever(c, e)
	var p: Dictionary = c.paginas[maxi(c.indice, 0)] if c.indice < c.paginas.size() else {}
	# o que a voz disse e com que rótulo (antes e depois do nome)
	if c.voz and c.voz.texto_atual() != "":
		var k: String = "%s: %s" % [c.voz._nome.text, c.voz.texto_atual()]
		if not d.get("vozes", []).has(k): d["vozes"] = d.get("vozes", []) + [k]; _cap("e_voz_%d" % d.vozes.size())
	if c._quem.text != "" and not d.get("quem", []).has(c._quem.text): d["quem"] = d.get("quem", []) + [c._quem.text]
	if p.has("fundo") and not d.get("fundos", []).has(String(p.fundo).get_file()): d["fundos"] = d.get("fundos", []) + [String(p.fundo).get_file()]
	if c.fase_escolha == "":
		if modo == "escolha" and c.indice == 2 and not d.has("saiu"):
			d["saiu"] = true; d["cena_meio"] = e.cena_atual.get_file(); change_scene_to_file("res://cenas/menu_inicial.tscn"); marca = t; return false
		if modo == "esc" and c.indice == 0 and not d.has("esc_epi") and t > d.epi + 0.5:
			d["esc_epi"] = true; _toque(KEY_ESCAPE); return false
		if c.indice >= 0 and p.get("cartela", false):
			if c._cartela.modulate.a > 0.99 and not d.has("cartela"):
				d["cartela"] = c._cartela.text.replace("\n", " · "); d["silencio"] = snappedf(t - d.get("ultima_pag", t), 0.1); _cap("e9_cartela"); marca = t
			if d.has("cartela") and t > marca + _r(0.6, 3.0): _toque(KEY_SPACE)
			return false
		if c.indice >= 0 and not p.has("cartela"): d["ultima_pag"] = t
		if c._texto.visible_ratio >= 1.0 and not c._espera:
			if not d.has("pag_%d_%d" % [c.indice, c.paginas.size()]): d["pag_%d_%d" % [c.indice, c.paginas.size()]] = t
			if t > d["pag_%d_%d" % [c.indice, c.paginas.size()]] + _r(0.7, 3.2): _toque(KEY_SPACE); if c.indice == 6: _cap("e6_folha")
		return false
	var ramo: String = "entregar" if modo in ["entregar", "clipe_entregar"] else "romper"
	match c.fase_escolha:
		"escolha":
			if not d.has("escolha_t"):
				d["escolha_t"] = t; d["previas"] = c._escolhas.find_children("*", "Label", true, false).map(func(l): return l.text)
				d["foco"] = String(root.gui_get_focus_owner().name) if root.gui_get_focus_owner() else ""
				d["ramo_antes"] = e.ramo_final; _cap("e8_escolha")
			if modo == "esc" and not d.has("esc_esc"):
				if t > d.escolha_t + 0.4: d["esc_esc"] = true; _toque(KEY_ESCAPE); d["esc_marca"] = t
				return false
			if modo == "esc" and t < d.esc_marca + 0.5: return false
			if modo == "esc" and not d.has("esc_res"): d["esc_res"] = "%s/%s" % [c.fase_escolha, e.jornada_concluida]
			if t < d.escolha_t + _r(0.6, 3.0): return false
			if ramo == "entregar":
				if d.get("conf_n", 0) == 0 or (modo == "cancela" and d.get("conf_n", 0) == 1 and not d.has("conf_feita")):
					c._btn_entregar.grab_focus(); _toque(KEY_ENTER); d["conf_n"] = d.get("conf_n", 0) + 1
				return false
			if modo == "cancela" and d.get("conf_n", 0) == 0:   # primeiro abre e desiste da entrega
				c._btn_entregar.grab_focus(); _toque(KEY_ENTER); d["conf_n"] = 1; d["enter_t"] = t; return false
			if modo == "cancela" and t < d.get("enter_t", -9.0) + 0.4: return false
			if not d.has("sel_t") or (d.has("cancelou") and not d.has("sel2_t")):
				if modo == "remap" and not d.has("k_t"): d["k_t"] = t; _toque(KEY_K); return false
				if modo == "remap" and t < d.k_t + 0.4: return false
				if modo == "remap" and not d.has("k_res"): d["k_res"] = "%s/%s" % [c.fase_escolha, e.ramo_final]
				_tecla(MAGIA, true)   # seleciona Romper com a tecla de magia e continua segurando
				d["sel2_t" if d.has("sel_t") else "sel_t"] = t
		"confirmar":
			if not d.has("conf_t"): d["conf_t"] = t; d["conf_antes"] = "ramo='%s' jornada=%s marcas_modo='%s' raio='%s'" % [e.ramo_final, e.jornada_concluida, c._marcas_modo, c._raio_estado]; _cap("e8b_confirmar")
			if modo == "cancela" and not d.has("conf_feita"):
				if t > d.conf_t + 0.5: d["conf_feita"] = true; _toque(KEY_ESCAPE); d["conf_volta"] = true; d.erase("conf_t")
				return false
			if t > d.conf_t + _r(1.0, 2.5) and not d.has("confirmou"):
				d["antes_confirmar"] = "ramo='%s' jornada=%s" % [e.ramo_final, e.jornada_concluida]
				c._btn_confirma.grab_focus(); _toque(KEY_ENTER); d["confirmou"] = t
		"aguarda":
			if not d.has("ag_t"): d["ag_t"] = t; d["dica_carga"] = c._dica.text
			if t > d.ag_t + 0.5 and not d.has("preso_res"): d["preso_res"] = "carga=%.2f fase=%s" % [c.carga, c.fase_escolha]; _tecla(MAGIA, false); d["solto_t"] = t
			if d.has("solto_t") and t > d.solto_t + 0.3: _tecla(MAGIA, true); d["segura_t"] = t; d.erase("solto_t")
		"carga":
			if not d.has("carga_ini"): d["carga_ini"] = t
			if c.carga > 0.5: _cap("e8c_carga")
			if modo == "cancela" and d.get("cancel", 0) == 0 and t > d.carga_ini + 0.8:
				d["cancel"] = 1; _tecla(MAGIA, false); d["cancelou"] = true; d["cancel_res"] = "carga=%.2f" % c.carga; d.erase("ag_t"); d.erase("preso_res"); d.erase("carga_ini"); d.erase("segura_t")
			elif modo == "cancela" and d.get("cancel", 0) == 1 and d.has("carga_ini") and t > d.carga_ini + 0.5 and not d.has("esc_carga"):
				d["esc_carga"] = true; _tecla(KEY_ESCAPE, true); d["solta_k_%d" % KEY_ESCAPE] = q + 2; _tecla(MAGIA, false); d.erase("carga_ini"); d.erase("ag_t"); d.erase("preso_res"); d.erase("segura_t"); d.erase("sel2_t")
		"feito":
			if not d.has("feito_t"):
				_tecla(MAGIA, false)
				d["feito_t"] = t; d["carga_s"] = snappedf(t - d.get("segura_t", t), 0.1); d["decisao"] = "ramo=%s jornada=%s salvo=%s/%s cancelamentos=%d" % [e.ramo_final, e.jornada_concluida, _salvo().get("ramo_final"), _salvo().get("jornada_concluida"), c.cancelamentos]
				d["vozes_carga"] = d.get("vozes", []).filter(func(v): return v.begins_with("CRONOS: Pare") or v.contains("morrer") or v.contains("imóvel!"))
			if t > d.feito_t + 0.6: _cap("e8d_raio_" + ramo)
	return false

func _rever(c, e) -> bool:
	if c.indice >= 0 and c.indice < c.paginas.size() and c.paginas[c.indice].has("auto") and not d.has("auto"):
		d["auto"] = c.paginas[c.indice].auto; d["botoes_rever"] = c._escolhas.visible; _cap("m2_rever")
	if c.fase_escolha == "feito" and not d.has("rever_ramo"): d["rever_ramo"] = c._raio_estado
	if d.has("rever_ramo") and not c._espera and not d.has("rever_saiu"):
		if c.paginas.size() > 9 and not d.has("rever_pag"): d["rever_pag"] = String(c.paginas[9].get("fundo", "")).get_file()
		d["rever_saiu"] = true; _toque(KEY_ESCAPE)
		return false
	if not d.has("auto") and c._texto.visible_ratio >= 1.0 and c.fase_escolha == "":
		if not d.has("rv_esc"): d["rv_esc"] = true; _toque(KEY_ESCAPE)   # Esc ao rever: direto à escolha registrada
	elif d.has("auto") and c.fase_escolha == "" and c._texto.visible_ratio >= 1.0 and not d.has("rv_sp"): d["rv_sp"] = true; _toque(KEY_SPACE)
	return false

func _menu(c, e) -> bool:
	if not d.has("menu_%d" % f): d["menu_%d" % f] = t
	var t0: float = d["menu_%d" % f]
	if t < t0 + 0.6: return false
	if d.has("rever_saiu"):   # fim
		print("RESULTADO %s: %s" % [modo, _resumo(e)]); return true
	if d.has("cartela") and not d.has("menu_final"):
		d["menu_final"] = "botão='%s' fundo=%s ramo=%s" % [c.get_node("Continuar").text, c.find_child("FundoFinal", true, false) != null, e.ramo_final]
		_cap("m1_menu_" + e.ramo_final)
		e.carregar()   # como ao abrir o jogo de novo
		d["recarregado"] = "ramo=%s jornada=%s cena='%s'" % [e.ramo_final, e.jornada_concluida, e.cena_atual]
		c.continuar(); _ev("Rever o final")
		return false
	if (f >= 10 or d.has("saiu")) and not d.has("cartela"):   # retomadas
		if not d.has("cont_%d" % f):
			d["cont_%d" % f] = true; d["cont_txt"] = c.get_node("Continuar").text; d["cena_menu"] = e.cena_atual.get_file(); c.continuar(); _ev("Continuar")
	return false

func _resumo(e) -> String:
	var r := []
	for k in ["vida_apos", "fala_rend", "obj_arm", "folha", "circulo", "dica", "golpes_antes", "golpes", "rendicoes", "voz_arena", "painel", "ess", "ess_2", "concessoes", "cena_salva", "jornada_painel", "salvo_painel", "obj_fenda", "pilares", "barra_fenda", "quebrado", "barra_retomada", "cont_txt", "cena_menu", "cena_meio", "epi_ini", "epi_cena", "fundos", "vozes", "quem", "previas", "foco", "ramo_antes", "esc_res", "k_res", "dica_carga", "preso_res", "cancel_res", "conf_volta", "conf_antes", "antes_confirmar", "carga_s", "decisao", "vozes_carga", "silencio", "cartela", "menu_final", "recarregado", "rever_ini", "auto", "botoes_rever", "rever_ramo"]:
		if d.has(k): r.append("%s=%s" % [k, d[k]])
	return " | ".join(r)
