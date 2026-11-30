extends SceneTree
## Campanha contínua para a build de revisão (roda contra o .pck exportado, fora da pasta do projeto):
##   godot --main-pack <build>/AscensaoAoOlimpo.pck -s <este arquivo> -- <pasta_relatorio> [capturas]
## Do menu (Novo jogo, Fácil, pelo teclado) até o final, cena a cena como o jogo encadeia, salvando e retomando
## pelo próprio save. Movimento, pulos, falas, examinar, golpe final e escolhas vão por eventos de tecla.
## ASSISTÊNCIA (declarada no relatório): o herói fica invulnerável; inimigos comuns e o mecanismo da antecâmara caem
## por dano direto; chefes recebem um golpe de 50 que leva à rendição; a corrente do Estige parte e a onda da praia é
## atravessada por chamada direta; na Galeria os espelhos giram por chamada direta. Cada mecânica dessas já tem teste
## próprio só por teclas no runner.
## Orçamento de tempo real por processo (ORCAMENTO_S, padrão 150 s): ao estourar, encerra no começo de uma cena (já
## salva); a próxima execução retoma pelo menu → Continuar. Depois do final Romper: carrega o save copiado antes da
## escolha → Continuar → Entregar (com confirmação) → menu → "Rever o final".
var q := 0; var t := 0.0; var tc := 0.0; var cena := ""; var d := {}; var cd := {}; var held := {}
var pasta := ""; var capt := false; var inicio_ms := 0; var orcamento := 150.0
var relatorio: Array = []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); pasta = a[0]; capt = a.size() > 1 and a[1] == "capturas"
	DirAccess.make_dir_recursive_absolute(pasta)
	inicio_ms = Time.get_ticks_msec()
	if OS.get_environment("ORCAMENTO_S") != "": orcamento = float(OS.get_environment("ORCAMENTO_S"))
	var f := FileAccess.open(pasta + "/estado.json", FileAccess.READ)
	if f: d = JSON.parse_string(f.get_as_text())
	d["execucoes"] = int(d.get("execucoes", 0)) + 1
	_log("execução %d começa (save: %s)" % [d.execucoes, "sim" if FileAccess.file_exists("user://progresso_v1.json") else "não"])
	change_scene_to_file("res://cenas/menu_inicial.tscn")

func _log(s: String) -> void:
	var l := "[%d %.1fs] %s" % [int(d.get("execucoes", 0)), t, s]; print("CAMP ", l)
	var f := FileAccess.open(pasta + "/log.txt", FileAccess.READ_WRITE if FileAccess.file_exists(pasta + "/log.txt") else FileAccess.WRITE)
	f.seek_end(); f.store_line(l); f.close()
func _guardar() -> void:
	var f := FileAccess.open(pasta + "/estado.json", FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
func _fim(msg: String) -> bool:
	for k in held.keys(): _acao(k, false)
	_log(msg); _guardar(); return true
func _cap(n: String) -> void:
	if capt: root.get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [pasta, int(d.get("ncap", 0)), n], 0.8); d["ncap"] = int(d.get("ncap", 0)) + 1
func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String, quadros: int = 2) -> void:
	if held.get(n, false): return
	_acao(n, true); cd["solta_" + n] = q + quadros
func _pulo_longo() -> void: _toque("pular", int(0.3 * Engine.physics_ticks_per_second))
func _tecla(k: int) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = true; Input.parse_input_event(ev)
	cd["soltak_%d" % k] = q + 2
func _ir(j, x: float, tol: float = 10.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _parar() -> void: _acao("mover_direita", false); _acao("mover_esquerda", false)
func _a_cada(chave: String, s: float) -> bool:
	if t - float(cd.get(chave, -99.0)) >= s: cd[chave] = t; return true
	return false

func _process(dt: float) -> bool:
	q += 1; t += dt; tc += dt
	for k in cd.keys():
		if k.begins_with("solta_") and q >= cd[k]: _acao(k.substr(6), false); cd.erase(k)
		elif k.begins_with("soltak_") and q >= cd[k]:
			var ev := InputEventKey.new(); ev.keycode = int(k.substr(7)); ev.physical_keycode = ev.keycode; ev.pressed = false; Input.parse_input_event(ev); cd.erase(k)
	var c := current_scene
	if c == null: return false
	var e = root.get_node("/root/EstadoTeste")
	var nome: String = c.scene_file_path.get_file().get_basename()
	if nome != cena:
		for k in held.keys(): _acao(k, false)
		cena = nome; tc = 0.0; cd = {}
		var musica: String = root.get_node("/root/Audio")._musica_nome
		d["cenas"] = d.get("cenas", []) + [nome]
		_log("cena %s | essência=%d | salvo='%s' | música(anterior)='%s'" % [nome, e.fase_essencia, String(e.cena_atual).get_file(), musica])
		if Time.get_ticks_msec() - inicio_ms > orcamento * 1000.0 and nome != "menu_inicial" and d.get("etapa", "") == "campanha":
			e.salvar(); return _fim("orçamento de tempo: encerra no começo de '%s' (retoma pelo Continuar)" % nome)
	if tc > 0.4 and not cd.has("som"):   # o que tocou e o que carregou na cena (artes no .pck)
		cd["som"] = true
		var au = root.get_node("/root/Audio")
		var texs := c.find_children("*", "Sprite2D", true, false).filter(func(s): return s.texture != null).size() + c.find_children("*", "TextureRect", true, false).filter(func(s): return s.texture != null).size()
		var nulos := c.find_children("*", "Sprite2D", true, false).filter(func(s): return s.texture == null and s.visible).size()
		_log("  música='%s' (stream=%s) | imagens com textura=%d | sprites visíveis sem textura=%d" % [au._musica_nome, au._stream("res://assets/audio/musica/%s.ogg" % au._musica_nome) != null if au._musica_nome != "" else "-", texs, nulos])
	if tc > 1.2 and not cd.has("cap"): cd["cap"] = true; _cap(nome)
	if t > 3000.0: return _fim("tempo de jogo esgotado em %s" % nome)
	if tc > float(OS.get_environment("TRAVA_S") if OS.get_environment("TRAVA_S") != "" else "240"):
		var j = c.get("jogador"); var n = c.get("_narr"); var h = c.get("hud")
		_log("  diagnóstico: x=%s y=%s chão=%s física=%s | narrativa=%s | objetivo='%s' | falas ativas=%d | resultado='%s' | portal=%s" % [
			j.global_position.x if j else "-", j.global_position.y if j else "-", j.is_on_floor() if j else "-", j.is_physics_processing() if j else "-",
			n.get("estado") if n else "-", h.get("objetivo") if h else "-", _dialogos(c).size(), c.get("resultado"),
			(c.get("_portal_t").estado if c.get("_portal_t") and is_instance_valid(c.get("_portal_t")) else "-")])
		for ii in get_nodes_in_group(&"inimigos"): _log("  inimigo %s vis=%s vida=%s derrotado=%s prot=%s x=%d" % [ii.name, ii.get("visible"), ii.get("vida"), ii.get("derrotado"), ii.get("_protecao"), int(ii.global_position.x)])
		_log("  almas pendentes=%s restantes=%s" % [str(c.get("_pendentes")).left(80), c.get("_restantes")])
		for dl in _dialogos(c): _log("  fala ativa: %s visível=%s completo=%s %d/%d '%s' proc=%s" % [dl.get_path(), dl.visible, dl.completo(), dl.indice, dl.falas.size(), dl._texto.text.left(60), dl.can_process()])
		return _fim("TRAVOU em %s (etapa %s)" % [nome, d.get("etapa", "")])
	match nome:
		"menu_inicial": return _menu(c, e)
		"abertura": if tc > 1.0 and _a_cada("pag", 1.4): _tecla(KEY_SPACE)
		"epilogo": return _epilogo(c, e)
		_: _jogo(c, e, nome, dt)
	return false

# ---------- menu ----------
func _menu(c, e) -> bool:
	if tc < 1.0: return false
	var etapa: String = d.get("etapa", "")
	var foco = root.gui_get_focus_owner()
	if etapa == "":   # primeira execução: Novo jogo → Fácil, pelo teclado
		if not cd.has("novo"):
			cd["novo"] = true; _log("menu: foco='%s' Continuar habilitado=%s" % [foco.name if foco else "", not c.get_node("Continuar").disabled])
			c.get_node("Novo").grab_focus(); _tecla(KEY_ENTER); cd["t_novo"] = t
		elif t > cd.t_novo + 0.8 and not cd.has("dif"):
			cd["dif"] = true; foco = root.gui_get_focus_owner(); _log("dificuldade: foco='%s'" % (foco.name if foco else "")); _tecla(KEY_ENTER); d["etapa"] = "campanha"
		return false
	if etapa == "campanha":   # retomada de uma execução anterior: Continuar
		if cd.has("dif"): return false   # acabou de escolher a dificuldade nesta execução
		if not cd.has("cont"): cd["cont"] = true; _log("menu: Continuar ('%s') → %s" % [c.get_node("Continuar").text, String(e.cena_atual).get_file()]); c.get_node("Continuar").grab_focus(); _tecla(KEY_ENTER)
		return false
	if etapa == "fim_romper":   # o outro final pelo save anterior à escolha
		if not cd.has("menu_final"):
			cd["menu_final"] = true
			d["menu_romper"] = "botão='%s' fundo=%s ramo=%s" % [c.get_node("Continuar").text, c.find_child("FundoFinal", true, false) != null, e.ramo_final]; _log("menu depois de Romper: " + d.menu_romper); _cap("menu_romper")
			d["etapa"] = "rever_romper"; c.get_node("Continuar").grab_focus(); _tecla(KEY_ENTER)
		return false
	if etapa == "romper_revisto":
		if not cd.has("menu_final"):
			cd["menu_final"] = true
			var bak := FileAccess.get_file_as_string(pasta + "/save_antes_escolha.json")
			var f := FileAccess.open("user://progresso_v1.json", FileAccess.WRITE); f.store_string(bak); f.close()
			e.carregar(); _log("save anterior à escolha carregado: ramo='%s' jornada=%s cena='%s'" % [e.ramo_final, e.jornada_concluida, String(e.cena_atual).get_file()])
			d["etapa"] = "entregar"; change_scene_to_file("res://cenas/menu_inicial.tscn")
		return false
	if etapa == "entregar":
		if not cd.has("cont"): cd["cont"] = true; _log("menu: '%s' → %s" % [c.get_node("Continuar").text, String(e.cena_atual).get_file()]); c.get_node("Continuar").grab_focus(); _tecla(KEY_ENTER)
		return false
	if etapa == "fim_entregar":
		if not cd.has("menu_final"):
			cd["menu_final"] = true; d["menu_entregar"] = "botão='%s' fundo=%s ramo=%s" % [c.get_node("Continuar").text, c.find_child("FundoFinal", true, false) != null, e.ramo_final]
			_log("menu depois de Entregar: " + d.menu_entregar); _cap("menu_entregar")
			d["etapa"] = "rever"; c.get_node("Continuar").grab_focus(); _tecla(KEY_ENTER)
		return false
	if etapa == "revisto":
		var sv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://progresso_v1.json"))
		_log("save final no disco: ramo_final=%s jornada_concluida=%s fase_essencia=%s" % [sv.get("ramo_final"), sv.get("jornada_concluida"), sv.get("fase_essencia")])
		d["etapa"] = "concluida"; return _fim("CAMPANHA CONCLUÍDA: cenas=%s" % [d.cenas])
	return false

# ---------- epílogo ----------
func _epilogo(c, e) -> bool:
	var etapa: String = d.get("etapa", "")
	if c.rever:
		if not cd.has("rever"): cd["rever"] = true; _log("Rever o final: ramo salvo='%s'" % e.ramo_final)
		if c.fase_escolha == "feito" and not cd.has("rev_ramo"): cd["rev_ramo"] = c._raio_estado; _log("Rever reproduziu '%s'" % c._raio_estado); _cap("rever_" + c._raio_estado)
		if cd.has("rev_ramo") and c.fase_escolha == "" and not c._espera and _a_cada("esc", 2.0): d["etapa"] = "romper_revisto" if etapa == "rever_romper" else "revisto"; _tecla(KEY_ESCAPE)
		elif not cd.has("rev_ramo") and c.fase_escolha == "" and c._texto.visible_ratio >= 1.0 and _a_cada("pag", 1.0): _tecla(KEY_ESCAPE if not cd.has("esc1") else KEY_SPACE); cd["esc1"] = true
		return false
	if not cd.has("ini"): cd["ini"] = true; _log("epílogo começa na página %d (fase da escolha='%s')" % [c.indice, c.fase_escolha])
	if c.voz and c.voz.texto_atual() != "":
		var k: String = "%s: %s" % [c.voz._nome.text, c.voz.texto_atual()]
		if not d.get("vozes", []).has(k): d["vozes"] = d.get("vozes", []) + [k]
	match c.fase_escolha:
		"":
			var p: Dictionary = c.paginas[c.indice] if c.indice >= 0 and c.indice < c.paginas.size() else {}
			if p.get("cartela", false):
				if c._cartela.modulate.a > 0.99 and not cd.has("cartela"): cd["cartela"] = t; _log("cartela: " + c._cartela.text.replace("\n", " · ")); _cap("cartela")
				if cd.has("cartela") and t > cd.cartela + 1.0 and _a_cada("sp", 1.0):
					d["etapa"] = "fim_romper" if e.ramo_final == "romper" else "fim_entregar"; _tecla(KEY_SPACE)
				return false
			if c._texto.visible_ratio >= 1.0 and not c._espera and _a_cada("pag", 1.0): _tecla(KEY_SPACE)
		"escolha":
			if not cd.has("escolha"):
				cd["escolha"] = t; _cap("escolha")
				if etapa == "campanha":
					var f := FileAccess.open(pasta + "/save_antes_escolha.json", FileAccess.WRITE); f.store_string(FileAccess.get_file_as_string("user://progresso_v1.json")); f.close()
					_log("save copiado antes da escolha: " + FileAccess.get_file_as_string("user://progresso_v1.json").replace("\n", "").replace("  ", ""))
			if t < cd.escolha + 1.0: return false
			if etapa == "campanha":   # Romper: K seleciona; solta; K de novo e segura 2 s
				if not cd.has("k1"): cd["k1"] = true; _acao("magia", true)
			else:   # Entregar: Enter no botão → confirmação → Enter em "Entregar"
				if not cd.has("ent"): cd["ent"] = true; c._btn_entregar.grab_focus(); _tecla(KEY_ENTER)
		"aguarda":
			if held.get("magia", false) and not cd.has("solto"): cd["solto"] = t; _acao("magia", false)
			elif cd.has("solto") and t > cd.solto + 0.3: _acao("magia", true); cd["segura"] = t
		"carga": pass
		"confirmar":
			if not cd.has("conf"): cd["conf"] = t; _log("confirmação aberta: ramo salvo='%s'" % e.ramo_final)
			elif t > cd.conf + 1.0 and not cd.has("confirmou"): cd["confirmou"] = true; c._btn_confirma.grab_focus(); _tecla(KEY_ENTER)
		"feito":
			if not cd.has("feito"):
				cd["feito"] = true; _acao("magia", false)
				var sv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://progresso_v1.json"))
				_log("decisão: ramo=%s carga=%.1fs | no disco: ramo_final=%s jornada=%s" % [e.ramo_final, t - float(cd.get("segura", t)), sv.get("ramo_final"), sv.get("jornada_concluida")])
	return false

# ---------- jogo (áreas e arenas) ----------
func _dialogos(c) -> Array:
	return c.find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("completo") and n.get("ativo") == true)

func _jogo(c, e, nome: String, dt: float) -> void:
	var j = c.get("jogador")
	if j == null or not is_instance_valid(j): return
	j._protecao = maxf(j._protecao, 0.6)   # assistência: invulnerável
	if j.has_method("receber_dano") and j.vida < j.vida_maxima: j.vida = j.vida_maxima
	# falas
	if OS.get_environment("DEPURAR") != "" and _a_cada("dep", 0.25):
		for dl in _dialogos(c): _log("  DEP %s i=%d vis=%d/%d _vis=%.1f ocupado=%s held=%s" % [dl.name, dl.indice, dl._texto.visible_characters, dl._texto.get_total_character_count(), dl._vis, c.get("_ocupado"), held])
	for dl in _dialogos(c):
		if dl.completo():
			if not cd.has("fala_ok"): cd["fala_ok"] = t
			if t > cd.fala_ok + 0.5: _toque("ui_accept"); cd.erase("fala_ok")
		else: cd.erase("fala_ok")
	# painel de resultado
	var hud = c.get("hud")
	if hud and hud.get("_resultado") and hud._resultado.visible:
		if not cd.has("painel"): cd["painel"] = t; _log("painel: " + str(hud._resultado.find_children("*", "Label", true, false).map(func(l): return l.text)).replace("\n", " | ")); _cap(nome + "_painel")
		if t > cd.painel + 1.2: cd.erase("painel"); hud.botao_resultado.emit()
		_parar(); return
	# chefe com narrativa
	var narr = c.get("_narr"); var chefe = c.get("chefe")
	if narr and is_instance_valid(chefe) and narr.get("estado") != null:
		if narr.estado == "luta" and tc > 2.0 and _a_cada("golpe50", 2.5): chefe._protecao = 0.0; chefe.receber_dano(50); _log("  assistência: golpe de 50 em %s (vida %d)" % [chefe.name, chefe.vida])
		if narr.estado == "armado" and narr.get("_armar_em") != null and narr._armar_em <= 0.0 and _a_cada("golpe", 1.0): _toque("atacar"); _log("  golpe final (toque novo)")
	# inimigos comuns (e o mecanismo da antecâmara)
	if _a_cada("limpa", 0.5):
		for n in get_nodes_in_group(&"inimigos"):
			if (n == chefe and narr != null) or not is_instance_valid(n) or not n.has_method("receber_dano"): continue
			if nome == "antecamara_ares" and not n.get_script().resource_path.ends_with("mecanismo_grade.gd"): continue
			if n.get("visible") == false: continue
			if n.get("_protecao") != null: n._protecao = 0.0
			if n.get("escudo_frontal") == true: n.escudo_frontal = false   # o golpe direto não passa pelo bloqueio frontal
			if n.receber_dano(99) and not cd.has("ab_" + str(n.get_instance_id())): cd["ab_" + str(n.get_instance_id())] = true; _log("  assistência: %s abatido" % (n.get("nome_exibicao") if n.get("nome_exibicao") else String(n.name)))
	# examinar/interagir onde houver o que examinar
	if not nome in ["sala_espelhos", "sala_arquivos"] and _a_cada("e", 0.3): _toque("interagir")
	if c.get("_fogo") != null and is_instance_valid(c.get("_fogo")) and _a_cada("bencao", 1.5): _toque("magia")   # Bênção através do fogo (vigia)
	match nome:
		"teste_afrodite": _jardim(c, j)
		"sala_espelhos":
			if not c.resolvido and _a_cada("girar", 0.6):
				if c.estado[1] != c.certo[1]: c.girar(1)
				else: c.girar(0)
			_andar(c, j, dt)
		"area05_hades": _estige(c, j, dt)
		"sala_arquivos":   # examina cada objeto uma vez (E perto dele), depois segue
			var falta := ""
			for k in c.OBJETOS: if not c.vistos.has(k) and falta == "": falta = k
			if falta == "": _andar(c, j, dt)
			elif _ir(j, c.OBJETOS[falta].x, 20.0) and not c._ocupado and _a_cada("ex", 1.0): _toque("interagir")
		"area07_poseidon":
			var o = c.get("onda")
			if o and is_instance_valid(o) and not o.get("passou") and j.global_position.x > o.X0 - 60.0 and not cd.has("onda"):
				cd["onda"] = true; o._atravessar(); _log("  assistência: onda da praia atravessada por chamada direta")
			_andar(c, j, dt)
		"travessia_poseidon": _travessia(c, j)
		"fundacoes_olimpo":
			if OS.get_environment("DEPURAR") != "" and _a_cada("dp2", 0.1): _log("  POS x=%d y=%d chão=%s vel=%s held=%s cd=%s" % [int(j.global_position.x), int(j.global_position.y), j.is_on_floor(), j.velocity, held, cd.keys().filter(func(k): return k in ["saltou", "s2"])])
			_salto(j, c.BORDA_ELEVADOR - 25.0, 9999.0)
		"subida_olimpo": _salto(j, c.VAO_X0 - 20.0, 9999.0)
		"chefe_hades":
			if narr and narr.estado == "saida": _ir(j, narr.PASSAGEM.x, 10.0)
			else: _andar(c, j, dt)
		"chefe_poseidon":
			if narr and narr.estado == "saida": _ir(j, narr.ELEVADOR_X, 20.0)
			else: _andar(c, j, dt)
		"chefe_zeus":
			if narr and narr.estado == "fenda": _ir(j, 640.0, 30.0)
			elif narr and narr.estado in ["luta", "armado"]: _parar()
			else: _andar(c, j, dt)
		_: _andar(c, j, dt)

func _andar(c, j, dt: float) -> void:
	var pt = c.get("_portal_t")
	if pt != null and is_instance_valid(pt) and pt.get("estado") == 2:   # portal aberto: entra nele (fica onde a cena o pôs)
		if not cd.has("portal"):
			cd["portal"] = true; cd["fora"] = absf(j.global_position.x - pt.global_position.x) < 160.0
			_log("  portal aberto em x=%d (herói em x=%d%s)" % [int(pt.global_position.x), int(j.global_position.x), ", já dentro da área: sai e entra de novo" if cd.fora else ""])
		if cd.fora:
			if _ir(j, pt.global_position.x - 260.0, 15.0): cd.fora = false
			return
		_ir(j, pt.global_position.x, 6.0); return
	_acao("mover_esquerda", false); _acao("mover_direita", true)
	var x: float = j.global_position.x
	if absf(x - float(cd.get("ult_x", -1.0))) > 4.0: cd["ult_x"] = x; cd["parado"] = 0.0
	else: cd["parado"] = float(cd.get("parado", 0.0)) + dt
	if cd.parado > 0.8 and j.is_on_floor() and _a_cada("pulo", 1.2): _pulo_longo(); cd["pulo2"] = t + 0.4
	if cd.has("pulo2") and t > cd.pulo2 and not held.get("pular", false): cd.erase("pulo2"); if not j.is_on_floor(): _pulo_longo()

func _salto(j, x_pulo: float, _x2: float) -> void:   # vão: pula na borda e pula de novo no ar (Salto da Maré)
	var x: float = j.global_position.x
	_acao("mover_esquerda", false)
	if not cd.has("saltou") and x < x_pulo: _acao("mover_direita", true); return
	if not cd.has("saltou") and j.is_on_floor(): cd["saltou"] = t; _pulo_longo(); return
	if cd.has("saltou") and not cd.has("s2") and t > cd.saltou + 0.4 and not held.get("pular", false): cd["s2"] = true; _pulo_longo()
	_acao("mover_direita", true)
	if cd.has("s2") and j.is_on_floor() and t > cd.saltou + 1.5 and x < x_pulo: cd.erase("saltou"); cd.erase("s2")   # caiu e voltou: tenta de novo

func _jardim(c, j) -> void:
	if not c.espelho.resolvido:
		if _ir(j, 330.0, 15.0) and _a_cada("gira", 0.8): _toque("interagir")
		return
	var x: float = j.global_position.x
	_acao("mover_esquerda", false); _acao("mover_direita", true)
	if x > c.COLUNA.x - 95 and x < c.COLUNA.x and j.is_on_floor() and _a_cada("pulo", 0.8): _acao("pular", true); cd["solta_pular"] = q + 12

func _estige(c, j, dt: float) -> void:
	var cor = c.get("corrente")
	if cor and is_instance_valid(cor) and not cor.get("quebrada") and tc > 2.0 and not cd.has("corrente"):
		cd["corrente"] = true; cor._partir(); _log("  assistência: corrente do Estige partida por chamada direta")
	var r = c.get_node_or_null("RotaLateral")
	if r == null: _andar(c, j, dt); return
	var x: float = j.global_position.x; var y: float = j.global_position.y
	if not r.aberta:
		if r.liberada() and _ir(j, 1010.0, 10.0) and j.is_on_floor() and _a_cada("puxa", 0.6): _toque("interagir")
		elif not r.liberada(): _ir(j, 900.0, 30.0)
		cd["t_aberta"] = t
		return
	if t < float(cd.get("t_aberta", 0.0)) + 4.4: _parar(); return
	if not cd.has("subindo"):
		if x > 345.0 and absf(y - 655.0) < 8.0: _acao("mover_esquerda", true); _acao("mover_direita", false); return
		cd["subindo"] = true
	var pulo: float = float(cd.get("tpulo", 0.0)) - dt; cd["tpulo"] = pulo
	if pulo <= 0: _acao("pular", false)
	if j.is_on_floor(): cd["base"] = y
	var base: float = float(cd.get("base", 655.0)); var parar := 9999.0
	var alvo := {655: 415.0, 545: 525.0, 445: 640.0, 350: 760.0}
	for k in alvo: if absf(base - k) < 6 and not j.is_on_floor(): parar = alvo[k]
	_acao("mover_esquerda", false); _acao("mover_direita", j.is_on_floor() or x < parar)
	if j.is_on_floor() and pulo <= 0:
		if (absf(y - 655) < 6 and x > 345 and x < 400) or (absf(y - 545) < 6 and x > 425) or (absf(y - 445) < 6 and x > 535) or (absf(y - 350) < 6 and x > 645): _acao("pular", true); cd["tpulo"] = 0.3

func _travessia(c, j) -> void:
	var x: float = j.global_position.x
	var onda_x := 99999.0; var na_entrada := false
	for n in c.get_children():
		if n is Area2D and n.get("direcao") != null and n.get("_dissipando") != null and n._dissipando < 0.0:
			var dx: float = n.global_position.x - x
			if dx > 0 and dx < onda_x: onda_x = dx
			if n.global_position.x > 640.0: na_entrada = true
	var esperar: bool = x > 440 and x < 545 and j.is_on_floor() and (na_entrada or (c._anunciando and c._relogio_onda < 0.6))
	_acao("mover_esquerda", false); _acao("mover_direita", not esperar)
	var gap: float = onda_x - 95.0; var ttc: float = gap / (c.velocidade_onda + maxf(j.velocity.x, 0.0))
	var ok: bool = onda_x < 9000.0 and ttc < 0.3
	for fx in [[290, 330], [515, 560], [930, 960]]: if x > fx[0] and x < fx[1]: ok = true
	if ok and j.is_on_floor() and not cd.has("solta_pular"): _acao("pular", true); cd["solta_pular"] = q + 10
