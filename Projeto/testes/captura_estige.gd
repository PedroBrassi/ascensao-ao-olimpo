extends SceneTree
## Capturas das Margens do Estige na câmera do jogo (v14): cenário limpo (referência do ComfyUI), poste com a corrente
## intacta e no aviso, a ruptura e os elos restantes, a alavanca travada / disponível / acionada e as ruínas emergindo.
## O herói fica ao lado do poste e da alavanca para comparar a escala.
## Uso (xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_estige.gd -- <pasta> [variacao]
## Com --write-movie, o trecho da ruptura até as ruínas emergirem vira o clipe (os tempos saem em "CAP <nome> t=").
var pasta := ""; var q := 0; var t := 0.0; var f := 0; var d := {}; var held := {}; var variacao := false; var clipe := false
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); pasta = a[0]; variacao = a.size() > 1 and a[1] == "variacao"; clipe = a.size() > 1 and a[1] == "clipe"
	DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n, " t=", snappedf(t, 0.01))
func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void: _acao(n, true); d["solta_" + n] = q + 3
func _process(dt: float) -> bool:
	q += 1
	for k in d.keys(): if k.begins_with("solta_") and q >= d[k]: _acao(k.substr(6), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 1 if variacao else 0; e.fase_essencia = 2; e.fase_id = "hades"; e.corrente_estige = false
		e.entrada_pendente = ""; e.cena_atual = "res://cenas/areas/area05_hades.tscn"
		change_scene_to_file("res://cenas/areas/area05_hades.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with("area05_hades.tscn") or c.get("jogador") == null: return false
	t += dt
	var j = c.jogador; var corr = c.get("corrente"); var rota = c.get_node_or_null("RotaLateral")
	if rota == null: for n in c.get_children(): if n.get_script() and String(n.get_script().resource_path).ends_with("rota_lateral.gd"): rota = n
	j.vida = j.vida_maxima   # sem piscar: a cura mantém o herói de pé enquanto as almas caem
	if variacao and corr: corr.variacao = true
	match f:
		0:
			if t > 0.3 and not d.has("limpo"):
				d["limpo"] = true
				for cl in c.find_children("*", "CanvasLayer", true, false): cl.visible = false
				j.visible = false; if corr: corr.visible = false
				if rota: rota.visible = false
			if t > 0.5: _cap("0_cenario_limpo")
			if t > 0.6 and not d.has("volta"):
				d["volta"] = true
				for cl in c.find_children("*", "CanvasLayer", true, false): cl.visible = true
				j.visible = true; if corr: corr.visible = true
				if rota: rota.visible = true
				j.global_position.x = 600.0 if clipe else 840.0; j.assentar()   # do lado direito do poste: escala sem entrar na faixa (no clipe: na faixa, para o 3º bloqueio)
				if clipe and corr: corr.acertos = 2
			if t > 1.2 and corr and not corr.quebrada:
				if corr._t >= 0.0 and corr._fase < corr.AVISO and corr._fase > corr.AVISO * 0.55: _cap("1_poste_aviso")
				if corr._t < -0.5: _cap("1_poste_intacto")
				if clipe:   # 3º bloqueio de verdade: ergue o Escudo 0,35 s antes do golpe
					if corr._t >= 0.0 and corr._fase >= corr.aviso_atual - 0.35 and corr._fase < corr.aviso_atual: _acao("magia", true)
				elif d.has("cap_1_poste_aviso") and not variacao: corr.acertos = 2; corr._partir(); f = 1; d["tp"] = t
			if clipe and corr and corr.quebrada and f == 0: _acao("magia", false); f = 1; d["tp"] = t; print("CLIPE ruptura t=", snappedf(t, 0.01))
			if variacao and corr and corr.golpes >= 4: f = 1; d["tp"] = t; corr._partir()
		1:
			if t > d.tp + 0.25: _cap("2_ruptura")
			if t > d.tp + 2.2: _cap("3_elos_restantes")
			if clipe: _acao("mover_direita", j.global_position.x < 925.0 and t > d.tp + 1.0)   # caminha até a alavanca
			elif t > d.tp + 2.4 and not d.has("ir"): d["ir"] = true; j.global_position.x = 930.0; j.assentar()
			if t > d.tp + 2.8: _cap("4_alavanca_travada")
			for i in c.get_tree().get_nodes_in_group("inimigos"):
				if t > d.tp + 3.0 and i.has_method("receber_dano"): i.receber_dano(99)
			if rota and rota.reagiu and not d.has("re"): d["re"] = t
			if d.has("re") and t > d.re + 2.6:
				_cap("5_alavanca_disponivel"); f = 2; d["tq"] = t
		2:
			if t > d.tq + 0.3 and not d.has("puxa"): d["puxa"] = true; rota.puxar()
			if t > d.tq + 0.62: _cap("6_alavanca_acionada")
			if t > d.tq + 1.9: _cap("7_ruinas_emergindo")
			if t > d.tq + 3.6: _cap("8_ruinas_emersas"); print("CLIPE fim t=", snappedf(t, 0.01)); return true
	return t > 80.0
