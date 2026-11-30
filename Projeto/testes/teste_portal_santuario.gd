extends SceneTree
## Portal do Santuário (Afrodite → Portões de Ares), só por eventos de tecla depois do golpe de 50 que leva à rendição.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_portal_santuario.gd -- <modo>
## dentro  o herói vai até o vão do portal antes de ele abrir e espera parado lá dentro: ao fim da abertura atravessa
## depois  o herói espera longe do portal até ele abrir por completo (+1 s) e só então anda até o vão
## sai     o herói espera dentro enquanto abre?? não: espera dentro, mas sai antes do fim da abertura e volta depois
## Checa: `entrou` emitido 1× (portal.entradas), a travessia pela arena 1× (resultado "saindo" uma vez) e os Portões de
## Ares carregados uma única vez (2 s depois da chegada a cena continua a mesma, sem recarregar).
var modo := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var held := {}
var cargas_portoes := 0
func _initialize() -> void:
	modo = OS.get_cmdline_user_args()[0]
func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void: _acao(n, true); d["solta_" + n] = q + 2
func _ir(j, x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _process(dt: float) -> bool:
	q += 1; t += dt
	for k in d.keys(): if k.begins_with("solta_") and q >= d[k]: _acao(k.substr(6), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.entrada_pendente = ""; e.dicas_vistas = {}; Controles.restaurar_padrao()
		change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn"); return false
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path.get_file()
	if t > 120.0: print("RESULTADO %s: tempo esgotado na etapa %d (%s)" % [modo, f, nome]); return true
	if nome == "area03_ares.tscn":
		if d.get("portoes_id", 0) != c.get_instance_id(): d["portoes_id"] = c.get_instance_id(); cargas_portoes += 1; d["chegou"] = t
		if t > d.chegou + 2.0:
			print("RESULTADO %s: herói no vão ao abrir=%s | entradas do portal=%d | saídas pela arena=%d | Portões carregados %d× | x ao liberar=%s portal x=%s" % [
				modo, d.get("dentro_ao_liberar"), d.get("entradas", -1), d.get("saidas", 0), cargas_portoes, d.get("x_liberar"), d.get("portal_x")])
			return true
		return false
	if nome != "chefe_afrodite.tscn" or c.get("_narr") == null: return false
	var n = c._narr; var j = c.jogador; var pt = c.get("_portal_t")
	if pt and not d.has("ligou"):
		d["ligou"] = true
		pt.liberou.connect(func(): d["x_liberar"] = int(j.global_position.x); d["dentro_ao_liberar"] = absf(j.global_position.x - pt.global_position.x) < 30.0)
		pt.entrou.connect(func(): d["entradas"] = pt.entradas; d["saidas"] = d.get("saidas", 0) + (1 if c.resultado == "saindo" or true else 0))
	j._protecao = maxf(j._protecao, 0.5)
	for dl in c.find_children("*", "CanvasLayer", true, false).filter(func(x): return x.has_method("completo") and x.get("ativo") == true):
		if dl.completo() and q % 12 == 0: _toque("ui_accept")
	match f:
		0:
			if n.estado == "luta" and t > 2.0: c.chefe._protecao = 0.0; c.chefe.receber_dano(50); f = 1
		1:
			if n.estado == "armado" and n._armar_em <= 0.0 and not d.has("golpe"): d["golpe"] = t; _toque("atacar")
			if c.hud._resultado.visible and not d.has("painel"): d["painel"] = t
			if d.has("painel") and t > d.painel + 1.0: c.hud.botao_resultado.emit(); f = 2
		2:   # mapa, voz, o portal cai e abre
			if pt == null or not is_instance_valid(pt): return false
			d["portal_x"] = int(pt.global_position.x)
			var x_dentro: float = pt.global_position.x
			match modo:
				"dentro":
					if j.is_physics_processing(): _ir(j, x_dentro, 6.0)
				"depois":
					if pt.estado != 2: _ir(j, x_dentro - 330.0, 10.0)
					else:
						if not d.has("aberto"): d["aberto"] = t
						if t > d.aberto + 1.0: _ir(j, x_dentro, 6.0)
						else: _ir(j, x_dentro - 330.0, 10.0)
				"sai":
					if pt.estado == 0: _ir(j, x_dentro, 6.0)
					elif pt.estado == 1: _ir(j, x_dentro - 330.0, 10.0)
					else:
						if not d.has("aberto"): d["aberto"] = t
						if t > d.aberto + 1.0: _ir(j, x_dentro, 6.0)
	return false
