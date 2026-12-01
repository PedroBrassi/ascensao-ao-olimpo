extends SceneTree
## Da quebra da corrente até a chegada ao trono de Hades, só por eventos de tecla (A/D, J, K ou L, E ou F, espaço).
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_estige_trono.gd -- <modo> [pasta]
## modos:
##   completo  — começa com a corrente inteira: 3 bloqueios a partem; 1ª alma: BLOQUEIO + contra-ataque na abertura;
##               as outras entram uma de cada vez; alavanca reage, ruínas espiam, puxar, subir a rota, trono
##   retomada  — save com a corrente já partida (menu/morte): sem corrente, as almas entram em etapas; o resto igual
##   esquiva   — como retomada, mas a 1ª alma é vencida RECUANDO do alcance (sem escudo) e contra-atacando
##   remap     — como retomada, com magia em L e interagir em F (K e E não fazem nada)
##   morte     — retomada; a 1ª alma acerta o herói com 1 de vida → "Tentar de novo" → a área volta sem corrente
##   menu      — completo até a corrente partir; sai pelo menu e "Continuar" volta ao Estige sem corrente
##   clipe     — completo, no ritmo de leitura (para gravar)
var modo := ""; var saida := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var marca := 0.0
var log_eventos: Array = []
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _mag() -> int: return KEY_L if modo == "remap" else KEY_K
func _int() -> int: return KEY_F if modo == "remap" else KEY_E
func _parar() -> void: _acao("mover_direita", false); _acao("mover_esquerda", false)
func _ir(j, x: float, tol: float = 10.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)
func _ev(s: String) -> void:
	log_eventos.append("%.1f %s" % [t, s])
## GRAVAR_DE/GRAVAR_ATE (s de jogo): fora do trecho a tela não é desenhada — grava em pedaços (lógica igual).
func _janela() -> void:
	var de: String = OS.get_environment("GRAVAR_DE"); var ate: String = OS.get_environment("GRAVAR_ATE")
	if de == "" and ate == "": return
	var dentro: bool = t >= (float(de) if de != "" else 0.0) and t <= (float(ate) if ate != "" else 1e9)
	if RenderingServer.render_loop_enabled != dentro: RenderingServer.render_loop_enabled = dentro
	if ate != "" and t > float(ate) + 0.2: print("RESULTADO trecho gravado até %.1f" % t); quit()

func _process(dt: float) -> bool:
	q += 1; t += dt
	_janela()
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 1 if modo == "morte" else (int(OS.get_environment("DIF")) if OS.get_environment("DIF") != "" else 0);   # DIF=1|2: partida de revisão no Médio/Difícil
		e.fase_essencia = 2; e.fase_id = "hades"
		e.corrente_estige = modo in ["retomada", "esquiva", "remap", "morte"]
		e.entrada_pendente = "estige"; e.cena_atual = "res://cenas/areas/area05_hades.tscn"; e.salvar()
		Controles.definir("magia", _mag()); Controles.definir("interagir", _int())
		change_scene_to_file("res://cenas/areas/area05_hades.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	if q % 300 == 0: print("PROG t=%.1f f=%d %s" % [t, f, nome.get_file()])
	if t > 260.0: print("RESULTADO %s: tempo esgotado na etapa %d (%s) %s" % [modo, f, nome.get_file(), log_eventos]); return true
	if nome.ends_with("chefe_hades.tscn"): return _trono(c, e)
	if nome.ends_with("menu_inicial.tscn"):
		if not d.has("cont") and t > marca + 0.5: d["cont"] = true; c.continuar(); _ev("Continuar")
		return false
	if not nome.ends_with("area05_hades.tscn") or c.get("jogador") == null: return false
	if c != d.get("cena_obj"): d["cena_obj"] = c; d["entradas"] = d.get("entradas", 0) + 1; _ev("Estige (entrada %d)" % d.entradas); f = 0; marca = t; d.erase("ligou")
	var j = c.jogador
	if d.entradas == 1 and q < 5: return false
	if c.resultado == "derrota":   # morte: o painel aparece; "Tentar de novo" volta à área
		_parar(); _tecla(_mag(), false); _acao("atacar", false)
		if not d.has("morreu"): d["morreu"] = t; d["tela"] = c.hud._resultado.get_node("Painel/Titulo").text if c.hud._resultado.visible else "?"; _ev("morreu"); d["salvo_morte"] = e.corrente_estige
		if t > d.morreu + 2.0 and not d.has("retry"):
			d["retry"] = true; d["tela"] = c.hud._resultado.get_node("Painel/Titulo").text if c.hud._resultado.visible else "?"; c.hud.botao_resultado.emit()
		return false
	# HUD: contador escondido até as almas surgirem
	if not c.almas_visiveis and c.hud._contador.text != "": d["contador_cedo"] = c.hud._contador.text
	if c.almas_visiveis and not d.has("contador"): d["contador"] = c.hud._contador.text
	match f:
		0:  # corrente (se houver)
			var corr = c.get("corrente")
			if corr == null or corr.quebrada:
				if corr and not d.has("partiu") and corr.golpes > 0: d["partiu"] = t; _ev("corrente partiu"); _cap("e1_partiu")
				if modo == "menu" and d.has("partiu") and t > d.partiu + 1.0 and not d.has("menu"):
					d["menu"] = true; _parar(); _tecla(_mag(), false); marca = t; change_scene_to_file("res://cenas/menu_inicial.tscn"); return false
				if d.entradas == 2 and modo == "menu":
					d["menu_ok"] = {"desafio": not corr.quebrada if corr else false, "salvo": e.corrente_estige}
				if modo == "menu" and not d.has("menu"): _parar(); _tecla(_mag(), false); return false
				if corr == null or corr.golpes == 0 or t > d.get("partiu", t) + 0.5: f = 1; marca = t; _tecla(_mag(), false)
				return false
			_corrente(c, corr, j)
		1:  # almas
			return _almas(c, j, dt)
		2:  # alavanca e rota
			return _rota(c, j, dt)
	return false

func _corrente(c, corr, j) -> void:
	var k: int = corr.pronto_no_aviso.size() - 1
	var fase: float = corr._fase if corr._t >= 0.0 else -1.0
	if k < 0 or (fase > 1.6 and fase < 2.4): _ir(j, 200.0)
	elif fase < 0.95 or fase > 1.5: _ir(j, 470.0)
	else: _parar()
	var ch := "c%d" % k
	if fase >= 0.72 and fase < 1.0 and not d.has(ch): d[ch] = true; _tecla(_mag(), true)
	if fase >= 1.35 and d.has(ch) and not d.has(ch + "s"): d[ch + "s"] = true; _tecla(_mag(), false)

func _almas(c, j, dt: float) -> bool:
	var almas: Array = c.get_tree().get_nodes_in_group(&"inimigos").filter(func(n): return not n.derrotado and n.has_method("_comum"))
	if not c.almas_visiveis:
		_ir(j, 470.0); return false
	# legibilidade: nunca dois avisos ao mesmo tempo; a 1ª fica sozinha até cair
	var prep := almas.filter(func(n): return n.fase == n.Fase.PREPARANDO or n.fase == n.Fase.GOLPE)
	if prep.size() > 1: d["avisos_juntos"] = d.get("avisos_juntos", 0) + 1
	if is_instance_valid(c.primeira_alma) and not c.primeira_alma.derrotado: d["max_com_primeira"] = maxi(d.get("max_com_primeira", 0), almas.size())
	if not d.has("ligou"):
		d["ligou"] = true; d["vida0"] = j.vida
		j.get_node("Escudo").bloqueou.connect(func(): d["bloqueios"] = d.get("bloqueios", 0) + 1; d["x_bloq"] = j.global_position.x; d["t_bloq"] = t; _ev("bloqueio"))
	if almas.is_empty():
		_parar(); _tecla(_mag(), false); _acao("atacar", false)
		if c.almas_vencidas():
			if not d.has("venceu"): d["venceu"] = t; _ev("almas vencidas"); d["obj_almas"] = c.hud.objetivo
			f = 2; marca = t
		return false
	var esc = j.get_node("Escudo")
	if d.has("t_bloq") and not d.has("recuo") and t > d.t_bloq + 0.35: d["recuo"] = absf(j.global_position.x - d.x_bloq) + 0.0; d["recuo"] = d.recuo; d["recarga_apos"] = esc.recarga > 0.0 or esc.erguido()
	var alvo = almas[0]
	for a in almas: if absf(a.global_position.x - j.global_position.x) < absf(alvo.global_position.x - j.global_position.x): alvo = a
	var dx: float = alvo.global_position.x - j.global_position.x; var dist: float = absf(dx)
	var primeira: bool = alvo == c.primeira_alma
	var esquivar: bool = modo == "esquiva" and primeira
	if modo == "morte" and primeira and not d.has("morreu"):
		if not d.has("vida1"): d["vida1"] = true; j.vida = 1
		_ir(j, alvo.global_position.x - 150.0 * signf(dx)); return false
	var em_risco: bool = (alvo.fase == alvo.Fase.PREPARANDO or alvo.fase == alvo.Fase.GOLPE) and dist < alvo.alcance_corpo + 40.0
	if em_risco:
		_acao("atacar", false)
		if esquivar:   # recua para fora do alcance
			_ir(j, alvo.global_position.x - signf(dx) * (alvo.alcance_corpo + 90.0), 6.0)
			if not d.has("esquivou_q"): d["esquivou_q"] = true; _ev("recuou do aviso")
		else:
			_parar()
			if alvo.fase == alvo.Fase.GOLPE or alvo.tempo < 0.5:
				if not esc.erguido() and esc.recarga <= 0.0 and not d.get("mag_preso", false): d["mag_preso"] = true; _tecla(_mag(), true)
		return false
	if d.get("mag_preso", false): d["mag_preso"] = false; _tecla(_mag(), false)
	if alvo.fase == alvo.Fase.RECUPERANDO:   # abertura: avança e golpeia
		if dist > 95.0: _ir(j, alvo.global_position.x - signf(dx) * 80.0, 8.0); _acao("atacar", false)
		else:
			_parar()
			if q % 6 == 0:
				_acao("atacar", true); d["soltar_at"] = q + 2
				if not d.has("contra"): d["contra_q"] = alvo.vida
			if d.has("contra_q") and not d.has("contra") and alvo.vida < d.contra_q: d["contra"] = true; _ev("contra-ataque na abertura"); _cap("e3_contra")
	else:   # espera fora do alcance a alma vir e mostrar o aviso
		_acao("atacar", false)
		var quero: float = alvo.global_position.x - signf(dx) * (alvo.alcance_corpo * 0.75)
		if dist > alvo.alcance_corpo + 60.0: _ir(j, quero, 20.0)
		else: _parar()
	if d.has("soltar_at") and q >= d.soltar_at: _acao("atacar", false); d.erase("soltar_at")
	if alvo.fase == alvo.Fase.PREPARANDO and primeira: _cap("e2_aviso")
	return false

func _rota(c, j, dt: float) -> bool:
	var r = c.get_node("RotaLateral"); var x: float = j.global_position.x; var y: float = j.global_position.y
	if not d.has("reagiu_antes") and r.reagiu: d["reagiu_antes"] = not r.aberta; _ev("alavanca reagiu"); d["obj_alav"] = c.hud.objetivo
	if r.reagiu and not r.aberta: d["espiou"] = d.get("espiou", false) or r._sub.max() > 0.05   # as pontas das ruínas aparecem antes de puxar
	if r.reagiu and t > marca + 2.4: _cap("e4_alavanca")
	match d.get("r", 0):
		0:
			if t < marca + (3.2 if modo == "clipe" else 2.6): _parar(); return false   # deixa a reação acontecer
			if _ir(j, 1010.0, 10.0) and j.is_on_floor():
				_parar(); _tecla(KEY_E, true); _tecla(KEY_E, false)   # com remap, E não pode puxar
				d["e_antes"] = r.aberta; _tecla(_int(), true); d["r"] = 1; d["t1"] = t
		1:
			_tecla(_int(), false)
			if t > d.t1 + 0.3 and not d.has("e_puxou"): d["e_puxou"] = d.e_antes; d["puxou"] = r.aberta; _ev("alavanca puxada=%s" % r.aberta)
			if t > d.t1 + 4.4: d["r"] = 2; _cap("e5_ruinas")
		2:
			if x > 345.0 and absf(y - 655.0) < 8.0: _acao("mover_esquerda", true); _acao("mover_direita", false)
			else: d["r"] = 3
		_:
			var pulo: float = d.get("pulo", 0.0) - dt; d["pulo"] = pulo
			if pulo <= 0: _acao("pular", false)
			if j.is_on_floor(): d["base"] = y
			var base: float = d.get("base", 655.0); var parar := 9999.0
			var alvo := {655: 415.0, 545: 525.0, 445: 640.0, 350: 760.0}
			for k in alvo: if absf(base - k) < 6 and not j.is_on_floor(): parar = alvo[k]
			_acao("mover_esquerda", false); _acao("mover_direita", j.is_on_floor() or x < parar)
			if j.is_on_floor() and pulo <= 0:
				if (absf(y - 655) < 6 and x > 345 and x < 400) or (absf(y - 545) < 6 and x > 425) or (absf(y - 445) < 6 and x > 535) or (absf(y - 350) < 6 and x > 645): _acao("pular", true); d["pulo"] = 0.3
			var px: int = r.proximo(); if px != d.get("ult_prox", -1): d["ult_prox"] = px; d["seq_prox"] = d.get("seq_prox", []) + [px]
			if px == 2: _cap("e6_rota")
	return false

func _trono(c, e) -> bool:
	_parar(); _acao("pular", false)
	if not d.has("trono"): d["trono"] = t; _ev("trono"); d["sub_trono"] = _textos(c).filter(func(x): return x.contains("Cidade dos Condenados"))
	var ch = c.get("chegada")
	if ch == null: print("RESULTADO %s: chegou ao trono sem a cena de chegada" % modo); return true
	var dl = ch.dialogo
	if dl.ativo:
		if not d.has("conversa"): d["conversa"] = t; d["contido"] = c.chefe.contido; _cap("e7_trono")
		if dl.completo():
			if not d.has("fala_t"): d["fala_t"] = t
			if t > d.fala_t + (2.6 if modo == "clipe" else 0.4): _acao("ui_accept", true); d["solta"] = q + 2; d.erase("fala_t")
	if d.has("solta") and q >= d.solta: _acao("ui_accept", false); d.erase("solta")
	if ch.estado == "luta" and not d.has("luta"): d["luta"] = t; d["obj_trono"] = c.hud.objetivo; d["hades_x"] = c.chefe.global_position.x
	if d.has("luta") and t > d.luta + (3.0 if modo == "clipe" else 0.5):
		_cap("e8_luta")
		print("RESULTADO %s (%s FPS): entradas no Estige=%d | contador antes das almas='%s' depois='%s' | com a 1ª alma viva, almas em cena no máx=%d | avisos juntos=%d | bloqueios=%d recuo=%s recarga depois=%s | contra-ataque=%s | vida %s→%d | menu=%s | morte: tela='%s' salvo=%s | alavanca reagiu antes de puxar=%s, ruínas espiaram=%s | E com remap puxou=%s | puxou=%s | próximo ponto=%s | trono: subtítulo=%s, Hades parado na conversa=%s, falas=%s | objetivos: almas='%s' alavanca='%s' trono='%s' | eventos=%s" % [
			modo, OS.get_environment("FPS"), d.entradas, d.get("contador_cedo", ""), d.get("contador", "-"), d.get("max_com_primeira", 0), d.get("avisos_juntos", 0),
			d.get("bloqueios", 0), "%.0f" % d.get("recuo", -1.0), d.get("recarga_apos", "-"), d.get("contra", false), d.get("vida0", "-"), c.jogador.vida, d.get("menu_ok", "-"), d.get("tela", "-"), d.get("salvo_morte", "-"),
			d.get("reagiu_antes", false), d.get("espiou", false), d.get("e_puxou", "-"), d.get("puxou", false), d.get("seq_prox", []), d.sub_trono.size() > 0, d.get("contido", false), ch.falas_ditas.size(),
			d.get("obj_almas", ""), d.get("obj_alav", ""), d.obj_trono, log_eventos])
		return true
	return false
