extends SceneTree
## Desfecho de Hades (roteiro aprovado 28/11) → Ruínas Alagadas, só por eventos de tecla.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_hades_narrativa.gd -- <modo> [pasta]
## forte       golpe de 50 → Hades fica com 1, rendição 1×; fala, atril (E), 3 quadros, falas, golpe final por toque novo
## simultaneos dois acertos no mesmo quadro com vida 2 → fica 1, rendição 1×
## esc         Esc em tudo: pula as falas; no atril passa cada quadro (os três aparecem); objetivo igual; Esc não golpeia
## presa       tecla de ATAQUE presa desde a rendição até 2 s depois de armar: não golpeia; soltar não golpeia; toque novo sim
## remap       interagir em F: E perto do atril não examina; F examina
## antes       ataque perto de Hades ANTES do exame: nada acontece (o golpe final só arma depois do exame)
## unica       depois do painel chama a vitória de novo: essência continua 3, painel 1×
## menu        depois do painel sai pelo menu; "Continuar" retoma nas Ruínas Alagadas com o Passo das Sombras
## clipe       como forte, no ritmo de leitura, e segue na praia: 1 tentativa que falha na onda e a travessia com o Passo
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
func _toque_tecla(k: int) -> void: _tecla(k, true); d["solta_k_%d" % k] = q + 2
func _int() -> int: return KEY_F if modo == "remap" else KEY_E
func _parar() -> void: _acao("mover_direita", false); _acao("mover_esquerda", false)
func _ir(j, x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)
func _r(curto: float, longo: float) -> float: return longo if modo == "clipe" else curto
func _ev(s: String) -> void: log_ev.append("%.1f %s" % [t, s]); print("MARCA %s t=%.2f" % [s, t])
## GRAVAR_DE/GRAVAR_ATE (s de jogo): fora do trecho a tela não é desenhada — grava em pedaços (lógica igual).
func _janela() -> void:
	var de: String = OS.get_environment("GRAVAR_DE"); var ate: String = OS.get_environment("GRAVAR_ATE")
	if de == "" and ate == "": return
	var dentro: bool = t >= (float(de) if de != "" else 0.0) and t <= (float(ate) if ate != "" else 1e9)
	if RenderingServer.render_loop_enabled != dentro: RenderingServer.render_loop_enabled = dentro
	if ate != "" and t > float(ate) + 0.2: print("RESULTADO trecho gravado até %.1f" % t); quit()
## Avança (ou pula com Esc) a fala atual no ritmo do modo.
func _fala(dl) -> void:
	if not dl.ativo: d.erase("completa"); return
	if modo == "esc": _toque_acao("pausa"); return
	if not dl.completo(): d.erase("completa"); return
	if not d.has("completa"): d["completa"] = t
	if t > d.completa + _r(0.3, 2.4): _toque_acao("ui_accept"); d.erase("completa")

func _process(dt: float) -> bool:
	q += 1; t += dt
	_janela()
	for k in d.keys():
		if k.begins_with("solta_a_") and q >= d[k]: _acao(k.substr(8), false); d.erase(k)
		elif k.begins_with("solta_k_") and q >= d[k]: _tecla(int(k.substr(8)), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 2; e.fase_id = "hades"; e.corrente_estige = true; e.entrada_pendente = ""
		Controles.definir("interagir", _int()); Controles.definir("magia", KEY_K)
		change_scene_to_file("res://cenas/chefes/chefe_hades.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	if q % 300 == 0: print("PROG t=%.1f f=%d %s" % [t, f, nome.get_file()])
	if t > 200.0: print("RESULTADO %s: tempo esgotado na etapa %d (%s) %s" % [modo, f, nome.get_file(), log_ev]); return true
	if nome.ends_with("menu_inicial.tscn"):
		if not d.has("cont") and t > marca + 0.5: d["cont"] = true; c.continuar(); _ev("Continuar")
		return false
	if nome.ends_with("area07_poseidon.tscn"): return _praia(c, e)
	if not nome.ends_with("chefe_hades.tscn") or c.get("_narr") == null: return false
	var n = c._narr; var j = c.jogador; var h = c.chefe
	if not d.has("ligou"):
		d["ligou"] = true; h.piso_atingido.connect(func(): pisos += 1); h.morreu.connect(func(): mortes += 1)
		c.hud._resultado.visibility_changed.connect(func(): if c.hud._resultado.visible: paineis += 1)
	match f:
		0:  # luta → golpe que zeraria a vida
			if n.estado != "luta" or t < 0.8: return false
			h._protecao = 0.0
			if modo == "simultaneos": h.vida = 2; h.receber_dano(1); h._protecao = 0.0; h.receber_dano(1)
			else: h.receber_dano(50)
			d["vida_apos"] = h.vida; f = 1; marca = t
		1:  # rendição: a fala
			if modo == "simultaneos" and t > marca + 0.3 and not d.has("outro"): d["outro"] = true; h._protecao = 0.0; h.receber_dano(3)
			if n.estado == "rendicao" and n.dialogo.ativo:
				if not d.has("rend"): d["rend"] = true; _ev("rendição"); _cap("h1_rendicao"); d["fala_rend"] = n.dialogo.falas[0][1]
				if modo == "presa" and not d.has("presa"): d["presa"] = t; _acao("atacar", true)   # segura daqui em diante
				_fala(n.dialogo)
			if n.estado == "ler": f = 2; marca = t; d["obj_ler"] = c.hud.objetivo; _ev("pode examinar")
			if t > marca + 20.0: print("RESULTADO %s: travou na rendição (%s)" % [modo, n.estado]); return true
		2:  # caminhar até o atril e examinar
			if modo == "antes" and not d.has("antes_ok"):
				if _ir(j, h.global_position.x - 90.0) and j.is_on_floor():
					_parar(); if not d.has("antes_t"): d["antes_t"] = t; _toque_acao("atacar")
					if t > d.antes_t + 0.5 and not d.has("antes_2"): d["antes_2"] = true; _toque_acao("atacar")
					if t > d.antes_t + 1.2: d["antes_ok"] = true; d["antes_golpes"] = n.golpes_finais; d["antes_vida"] = h.vida; d["antes_estado"] = n.estado
				return false
			if _ir(j, n.ATRIL_X) and j.is_on_floor():
				_parar(); _cap("h2_atril")
				if modo == "remap" and not d.has("e_testado"): d["e_testado"] = true; _toque_tecla(KEY_E); d["e_t"] = t; return false
				if modo == "remap" and t < d.get("e_t", 0.0) + 0.5: return false
				if modo == "remap" and not d.has("e_examinou"): d["e_examinou"] = n.exames > 0
				if not d.has("examinar"): d["examinar"] = t; _toque_tecla(_int())
			if n.estado == "exame": f = 3; marca = t; _ev("exame")
			if t > marca + 20.0: print("RESULTADO %s: não examinou (%s)" % [modo, n.estado]); return true
		3:  # os três quadros
			if n.estado == "exame":
				if t > marca + 0.3: _cap("h3_quadro%d" % n.quadro)
				if t > marca + _r(0.5, 3.2):
					marca = t
					if modo == "esc": _toque_acao("pausa")
					else: _toque_tecla(_int())
			else:
				f = 4; marca = t; d["quadros"] = n.quadros_vistos.duplicate(); d["obj_exame"] = c.hud.objetivo; _ev("fim do exame")
		4:  # falas depois do exame → armar
			_fala(n.dialogo)
			if n.estado == "armado":
				if modo == "presa":
					if t > d.presa + 0.1 and not d.has("solto") and t > marca + 2.0: d["golpes_preso"] = n.golpes_finais; _acao("atacar", false); d["solto"] = t
					if d.has("solto") and t > d.solto + 1.0 and not d.has("tocou"): d["golpes_solto"] = n.golpes_finais; _toque_acao("atacar"); d["tocou"] = t
				elif modo == "esc":
					if not d.has("esc_arm"): d["esc_arm"] = t
					if t > d.esc_arm + 1.0 and not d.has("tocou"): d["golpes_apos_esc"] = n.golpes_finais; _toque_acao("atacar"); d["tocou"] = t
				else:
					if not d.has("arm"): d["arm"] = t
					if t > d.arm + _r(0.8, 2.5) and not d.has("tocou"): d["dica"] = _textos(c.hud).any(func(x): return x.contains("golpe final")); _cap("h4_armado"); _toque_acao("atacar"); d["tocou"] = t
			if n.golpes_finais > 0: f = 5; marca = t; d["golpes"] = n.golpes_finais; d["rendicoes"] = n.rendicoes; _ev("golpe final")
			if t > marca + 30.0: print("RESULTADO %s: não armou (%s)" % [modo, n.estado]); return true
		5:  # preço → painel
			if t > marca + 2.6: _cap("h5_marcas")
			if t > marca + 3.4: _cap("h6_aperto")
			if c.hud._resultado.visible and not d.has("painel"):
				d["painel"] = c.hud._resultado.get_node("Painel/Descricao").text.replace("\n", " | "); d["titulo"] = c.hud._resultado.get_node("Painel/Titulo").text
				d["ess"] = e.fase_essencia; d["poder"] = e.poder_atual(); d["cena_salva"] = e.cena_atual
				_cap("h7_painel"); marca = t; _ev("painel")
				h._protecao = 0.0; d["dano_depois"] = h.receber_dano(5)
				if modo == "unica": c._vitoria(); d["ess_2"] = e.fase_essencia
			if d.has("painel") and t > marca + _r(0.8, 3.0):
				if modo == "menu": change_scene_to_file("res://cenas/menu_inicial.tscn"); f = 10; marca = t; return false
				c.hud.botao_resultado.emit(); f = 6; marca = t
			if t > marca + 30.0: print("RESULTADO %s: painel não apareceu" % modo); return true
		6:  # salão: braseiros, almas, a passagem
			if n.estado == "saida":
				if not d.has("saida"): d["saida"] = t; d["obj_saida"] = c.hud.objetivo; d["almas"] = n._almas.size(); _cap("h8_salao"); _ev("salão")
				var amb = c.get_node_or_null("AmbienteTrono"); if amb: d["apagados"] = amb._apagado.filter(func(v): return v >= 1.0).size()
				if t > d.saida + _r(0.3, 2.0): _ir(j, n.PASSAGEM.x, 10.0)
			if t > marca + 30.0: print("RESULTADO %s: o salão travou (%s)" % [modo, n.estado]); return true
	return false

func _praia(c, e) -> bool:
	if c.get("jogador") == null: return false
	if not d.has("praia"):
		d["praia"] = t; _ev("Ruínas Alagadas"); _parar()
		d["sub_praia"] = _textos(c).filter(func(x): return x.contains("costa alagada"))
	var o = c.get("onda")
	if modo != "clipe" and t > d.praia + 1.5:
		_cap("h9_praia")
		var resumo := "RESULTADO %s (%s FPS): vida após o golpe=%d | piso %d× | rendição %d× | fala='%s' | golpes finais=%d (antes do exame: %s; tecla presa: %s, solta: %s, após Esc: %s) | dica do golpe=%s | E com remap examinou=%s | quadros=%s | morreu %d× | painel %d× '%s' — '%s' | essência=%d poder=%s (2ª vitória: %s) | dano depois=%s | cena salva=%s | braseiros apagados=%s almas=%s | objetivos: ler='%s' exame='%s' saída='%s' | praia: subtítulo=%s onda=%s poder=%s | eventos=%s"
		print(resumo % [modo, OS.get_environment("FPS"), d.get("vida_apos", -1), pisos, d.get("rendicoes", -1), d.get("fala_rend", "-"), d.get("golpes", 0),
			d.get("antes_golpes", "-"), d.get("golpes_preso", "-"), d.get("golpes_solto", "-"), d.get("golpes_apos_esc", "-"), d.get("dica", "-"), d.get("e_examinou", "-"), d.get("quadros", "-"),
			mortes, paineis, d.get("titulo", "-"), d.get("painel", "-"), d.get("ess", e.fase_essencia), d.get("poder", e.poder_atual()), d.get("ess_2", "-"), d.get("dano_depois", "-"), String(d.get("cena_salva", "-")).get_file(),
			d.get("apagados", "-"), d.get("almas", "-"), d.get("obj_ler", "-"), d.get("obj_exame", "-"), d.get("obj_saida", "-"), d.sub_praia.size() > 0, o != null and not o.passou, e.poder_atual(), log_ev])
		return true
	if modo != "clipe": return false
	# clipe: uma tentativa que falha e a travessia com o Passo
	var j = c.jogador; var p = j.get_node("Passo")
	if o == null: return true
	if o.passou:
		_parar()
		if not d.has("atravessou"): d["atravessou"] = t; _ev("atravessou")
		if t > d.atravessou + 2.5: print("RESULTADO clipe: erros na onda=%d | atravessou com o Passo=%s | %s" % [o.erros, o.usou_passo_na_travessia, log_ev]); return true
		return false
	var fz: float = o._fase if o._t >= 0.0 else -1.0
	if fz >= 0.0 and fz < 0.1 and d.get("tc", -1) != o.ondas: d["tc"] = o.ondas; d["tent"] = o.erros + 1
	if o.erros > d.get("err", 0): d["err"] = o.erros; _ev("pego pela crista")
	var tent: int = d.get("tent", 1)
	if fz < 0.0 or fz >= o.AVISO + o.QUEBRA or (tent == 1 and d.get("tc", -1) < 1): _ir(j, 500.0); return false   # observa uma onda inteira atrás do bloco
	_acao("mover_esquerda", false); _acao("mover_direita", true)
	if fz >= o.AVISO and tent >= 2 and not d.has("nevoa_%d" % tent) and o.crista_x() - j.global_position.x < 90.0 and p.pronto():
		d["nevoa_%d" % tent] = true; _toque_tecla(KEY_K); _ev("Passo das Sombras")
	return false
