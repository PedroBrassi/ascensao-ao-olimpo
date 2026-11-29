extends SceneTree
## Ruínas Alagadas (onda já atravessada) → Afogados → Travessia → arena de Poseidon, só por eventos de tecla.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_ruinas_travessia.gd -- <modo> [pasta]
## modos:
##   normal  — 1º Afogado: atravessa o aviso com o Passo (K) e contra-ataca pelas costas; os outros: recua e ataca na
##             abertura; portal; na Travessia uma tentativa que FALHA (fica parado e a onda empurra) e depois pula as ondas
##   passo   — como normal, mas na Travessia atravessa as ondas com o Passo onde o aviso oferece ("ou K · Passo")
##   remap   — como normal com magia em L (K não vira névoa)
##   recuo   — o 1º Afogado é vencido só recuando do aviso (sem Passo)
##   queda   — na Travessia pula para a água de propósito: volta à última plataforma, sem perder vida/tentativa
##   clipe   — normal no ritmo de leitura (gravação)
##   final   — clipe de entrega: parte de um save salvo logo após Hades (SAVE_POS=<arquivo json>; padrão testes/dados/save_pos_hades.json) pelo menu
##             "Continuar"; atravessa a onda da praia com o Passo, vence os afogados, falha uma vez na Travessia e mergulha.
##             Checa o ícone do Passo das Sombras no HUD desde a chegada à praia.
var modo := ""; var saida := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var log_ev: Array = []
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
func _passo_tecla() -> void: _tecla(_mag(), true); d["solta_mag"] = q + 2
func _parar() -> void: _acao("mover_direita", false); _acao("mover_esquerda", false)
func _ir(j, x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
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
	if d.has("solta_mag") and q >= d.solta_mag: _tecla(_mag(), false); d.erase("solta_mag")
	if d.has("solta_at") and q >= d.solta_at: _acao("atacar", false); d.erase("solta_at")
	if d.has("solta_pulo") and q >= d.solta_pulo: _acao("pular", false); d.erase("solta_pulo")
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1 and modo == "final":   # save real de depois de Hades → menu → Continuar
		var arq: String = OS.get_environment("SAVE_POS") if OS.get_environment("SAVE_POS") != "" else "res://testes/dados/save_pos_hades.json"
		var src := FileAccess.open(arq, FileAccess.READ)
		var dst := FileAccess.open("user://progresso_v1.json", FileAccess.WRITE); dst.store_string(src.get_as_text()); dst.close()
		e.carregar(); d["save"] = "fase_essencia=%d onda_praia=%s cena=%s" % [e.fase_essencia, e.onda_praia, e.cena_atual.get_file()]
		change_scene_to_file("res://cenas/menu_inicial.tscn"); return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 3; e.fase_id = "poseidon"; e.onda_praia = true   # tutorial da onda já concluído
		e.entrada_pendente = "subterraneo"; e.cena_atual = "res://cenas/areas/area07_poseidon.tscn"; e.salvar()
		Controles.definir("magia", _mag())
		change_scene_to_file("res://cenas/areas/area07_poseidon.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	if q % 300 == 0: print("PROG t=%.1f f=%d %s" % [t, f, nome.get_file()])
	if t > 240.0: print("RESULTADO %s: tempo esgotado (%s) %s" % [modo, nome.get_file(), log_ev]); return true
	if nome.ends_with("menu_inicial.tscn"):
		if not d.has("menu"): d["menu"] = t
		if t > d.menu + 1.2 and not d.has("continuou"): d["continuou"] = true; _ev("menu: Continuar"); c.continuar()
		return false
	if nome.ends_with("area07_poseidon.tscn") and c.get("jogador") != null: return _ruinas(c, e, dt)
	if nome.ends_with("travessia_poseidon.tscn") and c.get("jogador") != null: return _travessia(c, e)
	if nome.ends_with("chefe_poseidon.tscn"):
		_parar(); _acao("pular", false)
		if not d.has("arena"): d["arena"] = t; _ev("arena de Poseidon")
		if t > d.arena + 1.2:
			_cap("r9_arena")
			var titulos: Array = c.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and (l.text.contains("Poseidon") or l.text.contains("Atlântida") or l.text.contains("ABISMO") or l.text.contains("Abismo"))).map(func(l): return l.text)
			if modo == "final": print("FINAL save: %s | HUD na praia: %s | onda: erros=%d atravessou=%s" % [d.get("save", "-"), d.get("hud_poder", "-"), d.get("onda_erros", 0), e.onda_praia])
			print("RESULTADO %s (%s FPS): afogados: com o 1º vivo no máx=%d | avisos juntos=%d | 1º atravessado com o Passo=%s (Passos na luta %d) | contra-ataque pelas costas=%s | recuou do aviso=%s | golpes sofridos=%d | contador antes='%s' depois='%s' | portal=%s | travessia: falha=%s (empurrões %d, quedas %d) | ondas atravessadas com o Passo=%d | Passo oferecido=%s | vida na travessia %s | tentativas %d→%d | arena=%s títulos=%s | eventos=%s" % [
				modo, OS.get_environment("FPS"), d.get("max_com_primeira", 0), d.get("avisos_juntos", 0), d.get("passo_1", false), d.get("passos_af", 0), d.get("costas", false), d.get("recuou", false), d.get("golpes", 0),
				d.get("contador_cedo", ""), d.get("contador", "-"), d.get("portal", false), d.get("falhou", false), d.get("emp", 0), d.get("quedas", 0), d.get("passos_trav", 0), d.get("passo_oferecido", false),
				d.get("vida_trav", "-"), d.get("tent0", -1), e.tentativas, nome.get_file(), titulos, log_ev])
			return true
	return false

func _vida(a: int, _m: int) -> void:
	if a < d.get("vida_ult", 99): d["golpes"] = d.get("golpes", 0) + 1; _ev("golpe sofrido (vida %d)" % a)
	d["vida_ult"] = a

func _ruinas(c, e, dt: float) -> bool:
	var j = c.jogador
	if not d.has("ligou_r"):
		d["ligou_r"] = true; d["tent0"] = e.tentativas
		j.vida_alterada.connect(_vida)
		_ev("Ruínas Alagadas"); d["t_praia"] = t
	if not d.has("hud_poder") and t > d.t_praia + 0.1:   # o ícone do poder carregado já está no HUD na chegada?
		var ic = c.hud._icone_bencao
		d["hud_poder"] = "%s visível=%s (%.1f s após chegar) | forma=%s" % [ic.get_meta("poder", "-"), ic.is_visible_in_tree(), t - d.t_praia, String(j.get_node("Visual/Sprite").sprite_frames.resource_path).get_base_dir().get_file()]
	var o = c.get("onda")
	if o != null and not o.passou: return _onda(c, o, j)
	if not c.almas_visiveis and c.hud._contador.text != "": d["contador_cedo"] = c.hud._contador.text
	if c.almas_visiveis and not d.has("contador"): d["contador"] = c.hud._contador.text
	var inim: Array = c.get_tree().get_nodes_in_group(&"inimigos").filter(func(n): return not n.derrotado and n.has_method("_comum"))
	var prep := inim.filter(func(n): return n.fase == n.Fase.PREPARANDO or n.fase == n.Fase.GOLPE)
	if prep.size() > 1: d["avisos_juntos"] = d.get("avisos_juntos", 0) + 1
	if is_instance_valid(c.primeira_alma) and not c.primeira_alma.derrotado: d["max_com_primeira"] = maxi(d.get("max_com_primeira", 0), inim.size())
	if c.almas_vencidas() and c.almas_visiveis:   # todos caíram: o portal
		_acao("atacar", false)
		if not d.has("venceu"): d["venceu"] = t; _ev("afogados vencidos"); d["portal"] = c._portal_aberto
		if t > d.venceu + (1.5 if modo in ["clipe", "final"] else 0.6): _ir(j, c.portal_x + 20.0, 6.0)
		return false
	if not c.almas_visiveis or inim.is_empty(): _ir(j, 880.0); return false
	var p = j.get_node("Passo")
	var alvo = inim[0]
	if OS.get_environment("DEPURAR") != "" and (q % 45 == 0 or (t > 4.3 and t < 6.1 and q % 2 == 0)): print("DBG t=%.1f j=%d vida=%d res=%s pausa=%s ts=%.2f inim=%s" % [t, int(j.global_position.x), j.vida, c.resultado, c.get_tree().paused, Engine.time_scale, inim.map(func(n): return "%d:%d:%d:v%d" % [int(n.global_position.x), n.fase, int(n.tempo * 10), n.vida])])
	for a in inim: if absf(a.global_position.x - j.global_position.x) < absf(alvo.global_position.x - j.global_position.x): alvo = a
	var dx: float = alvo.global_position.x - j.global_position.x; var dist: float = absf(dx)
	var primeira: bool = alvo == c.primeira_alma
	var usar_passo: bool = (modo != "recuo" or not primeira) and (p.pronto() or p.em_nevoa())
	var risco: bool = (alvo.fase == alvo.Fase.PREPARANDO or alvo.fase == alvo.Fase.GOLPE) and dist < alvo.alcance_corpo + 90.0
	if primeira and alvo.fase == alvo.Fase.PREPARANDO: _cap("r1_aviso_afogado")
	if risco:
		_acao("atacar", false)
		if usar_passo:
			# vira de frente para ele e atravessa em névoa no fim do aviso (o golpe cai no vazio)
			_ir(j, alvo.global_position.x, 4.0)
			if (alvo.tempo < 0.35 or alvo.fase == alvo.Fase.GOLPE) and p.pronto() and signf(j.get_node("Visual").scale.x) == signf(dx):
				_passo_tecla(); d["passos_af"] = d.get("passos_af", 0) + 1
				if primeira and not d.has("passo_1"): d["passo_1"] = true; d["lado_antes"] = signf(dx); _ev("Passo através do afogado"); _cap("r2_nevoa")
			return false
		_ir(j, alvo.global_position.x - signf(dx) * (alvo.alcance_corpo + 120.0), 6.0)
		if primeira and not d.has("recuou"): d["recuou"] = true; _ev("recuou do aviso")
		return false
	if alvo.fase == alvo.Fase.RECUPERANDO:   # abertura: ataca (pelas costas, se atravessou)
		if dist > 95.0: _ir(j, alvo.global_position.x - signf(dx) * 80.0, 8.0); _acao("atacar", false)
		else:
			_parar()
			if j.get_node("Visual").scale.x * dx < 0.0: _ir(j, alvo.global_position.x, 2.0)   # vira para ele
			if q % 6 == 0:
				_acao("atacar", true); d["solta_at"] = q + 2
				if primeira and d.has("lado_antes") and not d.has("costas_v"): d["costas_v"] = alvo.vida
			if d.has("costas_v") and not d.has("costas") and alvo.vida < d.costas_v and signf(dx) != d.lado_antes:
				d["costas"] = true; _ev("contra-ataque pelas costas"); _cap("r3_costas")
	else:
		_acao("atacar", false)
		if dist > alvo.alcance_corpo + 40.0: _ir(j, alvo.global_position.x - signf(dx) * (alvo.alcance_corpo * 0.75), 20.0)
		else: _parar()
	return false

## Onda da praia (save logo após Hades): atrás do bloco na água alta; avança no aviso e vira névoa quando a crista chega.
func _onda(c, o, j) -> bool:
	var p = j.get_node("Passo")
	if not d.has("onda_ini"): d["onda_ini"] = t; _ev("onda da praia")
	if o.erros != d.get("onda_erros", 0): d["onda_erros"] = o.erros; _ev("pego pela crista")
	var f: float = o._fase if o._t >= 0.0 else -1.0
	if f < 0.0 or f >= o.AVISO + o.QUEBRA: _ir(j, 500.0); d.erase("nevoa_ciclo")
	elif f < o.AVISO: _acao("mover_esquerda", false); _acao("mover_direita", true)
	else:
		_acao("mover_direita", true)
		if not d.has("nevoa_ciclo") and o.crista_x() - j.global_position.x < 90.0 and p.pronto():
			d["nevoa_ciclo"] = true; _passo_tecla(); _ev("Passo na crista"); _cap("r0_passo_praia")
	if o.passou or o.usou_passo_na_travessia: d["onda_ok"] = true
	return false

func _travessia(c, e) -> bool:
	var j = c.jogador
	if not d.has("trav"): d["trav"] = t; _ev("Travessia"); _parar(); d["vida_trav"] = j.vida
	var x: float = j.global_position.x
	if c.empurroes > d.get("emp", 0):
		d["emp"] = c.empurroes; _ev("onda empurrou"); _cap("r5_falha")
		if OS.get_environment("DEPURAR") != "": print("DBGE x=%d y=%d chao=%s vel=%s ult_pulo=%s" % [int(j.global_position.x), int(j.global_position.y), j.is_on_floor(), j.velocity, d.get("ult_pulo", -1)])
	if c.quedas > d.get("quedas", 0): d["quedas"] = c.quedas; _ev("caiu na água")
	if c.passo_mostrado > 0: d["passo_oferecido"] = true
	if c._anunciando: _cap("r4_altar")
	var p: Array = c.PLATAFORMAS[c.LONGA]
	# 1ª passagem: falha de propósito — fica parado na plataforma longa até a onda empurrar (ou cair)
	var falhar: bool = modo in ["normal", "passo", "remap", "clipe", "final"] and not d.has("falhou")
	if modo == "queda" and not d.has("queda_feita"):
		if x < 360.0: _acao("mover_direita", true)
		else:
			_acao("mover_direita", true)
			if j.is_on_floor() and x > 330 and x < 345: _acao("pular", true); d["solta_pulo"] = q + 4
		if c.quedas > 0: d["queda_feita"] = true; d["vida_queda"] = j.vida; _parar(); _ev("queda → volta à plataforma")
		return false
	var onda_perto := false; var onda_x := 99999.0
	for n in c.get_children():
		if n is Area2D and n.get("direcao") != null and n.get("_dissipando") != null and n._dissipando < 0.0:
			var dx: float = n.global_position.x - x
			if dx > 0 and dx < onda_x: onda_x = dx
			if dx > 0 and dx < 150: onda_perto = true
	if falhar:
		if c.empurroes > 0 or c.quedas > 0: d["falhou"] = true; d["t_falha"] = t
		elif x < p[0] + 80.0: _acao("mover_direita", true); _pular_se(j, x, [[290, 330], [515, 560]])
		else: _parar()
		return false
	if d.has("t_falha") and t < d.t_falha + (2.5 if modo in ["clipe", "final"] else 1.0): _parar(); return false
	# ponto de espera (2ª plataforma): só entra na longa logo depois de uma onda passar pela entrada dela
	var onda_na_entrada := false
	for n in c.get_children():
		if n is Area2D and n.get("direcao") != null and n.get("_dissipando") != null and n._dissipando < 0.0 and n.global_position.x > 640.0: onda_na_entrada = true
	var esperar: bool = modo != "passo" and x > 440 and x < 545 and j.is_on_floor() and (onda_na_entrada or (c._anunciando and c._relogio_onda < 0.6))   # passo: entra e atravessa a onda em névoa
	_acao("mover_direita", not esperar)
	if modo == "passo" and d.get("passos_trav", 0) == 0 and x >= 665.0 and x < 705.0: _parar()   # espera a próxima onda de frente para ela, onde o pouso ainda é plataforma
	var pode_passo: bool = modo == "passo" and c.passo_possivel()
	if pode_passo and c._mostrar_pule and onda_x < 150.0:
		_passo_tecla(); d["passos_trav"] = d.get("passos_trav", 0) + 1; _ev("Passo através da onda"); _cap("r6_passo_onda")
		return false
	var gap: float = onda_x - 95.0   # da frente da onda (35) ao corpo do herói (cápsula ~60 de meia largura com folga)
	var ttc: float = gap / (c.velocidade_onda + maxf(j.velocity.x, 0.0))
	_pular_se(j, x, [[290, 330], [515, 560], [930, 960]], onda_x < 9000.0 and ttc < 0.3 and not pode_passo)
	if c._mostrar_pule: _cap("r6_pule")
	return false

func _pular_se(j, x: float, faixas: Array, forcar: bool = false) -> void:
	if not j.is_on_floor() or d.has("solta_pulo"): return
	var ok := forcar
	for fx in faixas: if x > fx[0] and x < fx[1]: ok = true
	if ok: _acao("pular", true); d["solta_pulo"] = q + 10; d["ult_pulo"] = "%.2f x=%d" % [t, int(x)]
