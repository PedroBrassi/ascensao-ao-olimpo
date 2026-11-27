extends SceneTree
## Poderes roubados (um só: o do último deus vencido, só na fase seguinte).
## Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_poderes.gd -- <regra|escudo|vitoria_ares|passo|salto>
## regra: poder por essência (0 nenhum, 1 Afrodite, 2 Ares, 3 Hades, 4 Poseidon, 5 Zeus); Bênção só com essência 1
## escudo: na área de Hades (essência 2) K não lança pétalas; segurar K bloqueia um golpe; depois de soltar há recarga
## vitoria_ares: o painel de vitória sobre Ares anuncia o Escudo e que a Bênção se apagou
## salto: na Subida (essência 4) um segundo pulo no ar sobe mais que um pulo só; só um por salto (volta no chão)
## passo: na arena de Poseidon (essência 3) K vira névoa: avança ~180 px atravessando o chefe, sem dano e sem empurrão de onda
var cen := ""; var q := 0; var d := {}
func _initialize() -> void: cen = OS.get_cmdline_user_args()[0]
func _process(_d: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if cen == "regra":
		var r := []
		for k in 6: e.fase_essencia = k; r.append("%d:%s%s" % [k, e.poder_atual() if e.poder_atual() != "" else "-", "*" if e.tem_bencao() else ""])
		print("RESULTADO regra: ", " ".join(r)); return true
	if q == 1:
		e.fase_essencia = {"escudo": 2, "vitoria_ares": 1, "passo": 3, "salto": 4}[cen]
		change_scene_to_file({"escudo": "res://cenas/areas/area05_hades.tscn", "vitoria_ares": "res://cenas/chefes/chefe_ares.tscn", "passo": "res://cenas/chefes/chefe_poseidon.tscn", "salto": "res://cenas/areas/subida_olimpo.tscn"}[cen]); return false
	var c := current_scene
	if c == null or not ("jogador" in c) or c.jogador == null: return q > 600
	var j = c.jogador
	if cen == "escudo":
		for i in get_nodes_in_group(&"inimigos"): i._protecao = 5.0; i.set_physics_process(false)
		if q == 20: Input.action_press("magia")
		if q == 22: Input.action_release("magia"); d["projeteis"] = c.get_children().filter(func(n): return n.get_script() and str(n.get_script().resource_path).ends_with("projetil_magico.gd")).size()
		if q == 120: Input.action_press("magia")
		if q == 126: d["erguido"] = j.get_node("Escudo").erguido(); var v0: int = j.vida; j._protecao = 0.0; j.receber_dano(1); d["bloq"] = j.vida == v0
		if q == 130: Input.action_release("magia")
		if q == 134: Input.action_press("magia")
		if q == 136: d["recarga"] = not j.get_node("Escudo").erguido(); Input.action_release("magia")
		if q == 150: var v1: int = j.vida; j._protecao = 0.0; j.receber_dano(1); d["sem_escudo"] = v1 - j.vida
		if q == 160:
			print("RESULTADO escudo: poder=%s | K lança pétalas=%s | escudo erguido=%s, golpe bloqueado=%s | logo depois de soltar fica em recarga=%s | sem escudo perde %d" % [e.poder_atual(), d.projeteis > 0, d.erguido, d.bloq, d.recarga, d.sem_escudo]); return true
	if cen == "passo":
		var ch = c.chefe; ch._protecao = 5.0; ch.set_physics_process(false)
		if q == 20: j.global_position.x = ch.global_position.x - 110.0; j.velocity = Vector2.ZERO; j.get_node("Visual").scale.x = 1.0
		if q == 40: d["x0"] = j.global_position.x; d["chefe_x"] = ch.global_position.x; Input.action_press("magia")
		if q == 42:
			Input.action_release("magia"); d["nevoa"] = j.get_node("Passo").em_nevoa()
			var v0: int = j.vida; j.receber_dano(1); d["dano"] = v0 - j.vida
			var o = load("res://scripts/onda.gd").new(); o.dano = 0; o.direcao = -1.0; d["vx0"] = j.velocity.x; o._tocar(j); d["empurrao"] = j._empurrado > 0.0; o.free()
		if q == 60: d["x1"] = j.global_position.x; Input.action_press("magia")
		if q == 62: Input.action_release("magia"); d["recarga"] = not j.get_node("Passo").em_nevoa()
		if q == 70:
			print("RESULTADO passo: poder=%s | em névoa=%s | avançou %.0f px | passou do chefe=%s | dano na névoa=%d | empurrão de onda na névoa=%s | recarga logo depois=%s" % [e.poder_atual(), d.nevoa, d.x1 - d.x0, d.x1 > d.chefe_x, d.dano, d.empurrao, d.recarga]); return true
	if cen == "salto":
		c._relogio = 99.0  # sem raios nesta medição
		if q == 20: j.global_position = Vector2(1000, c.CAMINHO[2].y - 30.0); j.velocity = Vector2.ZERO
		if q == 40: d["y0"] = j.global_position.y; d["min1"] = 9999.0; Input.action_press("pular")
		if q > 40 and q < 120: d["min1"] = minf(d.min1, j.global_position.y)
		if q == 70: Input.action_release("pular")
		if q == 120: d["min2"] = 9999.0; Input.action_press("pular")
		if q == 132: Input.action_release("pular")
		if q == 140: Input.action_press("pular")  # segundo pulo, no ar
		if q == 141: d["usado"] = j.get_node("Salto").usado
		if q == 175: Input.action_release("pular")
		if q > 120 and q < 230: d["min2"] = minf(d.min2, j.global_position.y)
		if q == 185: Input.action_press("pular")  # terceiro: não deve existir
		if q == 186: Input.action_release("pular"); d["vy3"] = j.velocity.y
		if q == 240: d["volta"] = not j.get_node("Salto").usado
		if q == 245:
			print("RESULTADO salto: poder=%s | altura pulo simples=%.0f | com o segundo pulo=%.0f | usado no ar=%s | volta ao tocar o chão=%s" % [e.poder_atual(), d.y0 - d.min1, d.y0 - d.min2, d.usado, d.volta]); return true
	if cen == "vitoria_ares":
		if q == 30: c.chefe._protecao = 0.0; c.chefe.escudo_frontal = false; c.chefe.vida = 2; c.chefe.receber_dano(1)   # → 1: Ares se rende
		var n = c.get("_narr")   # a rendição (fala e golpe final por toque) é coberta por teste_ares_narrativa.gd
		if n and n.estado == "rendicao" and n.dialogo.ativo: n.dialogo.pular()
		if n and n.estado == "armado" and not d.has("golpe"): d["golpe"] = true; n._golpe_final()
		if c.hud._resultado.visible and not d.has("txt"):
			d["txt"] = str(c.hud._resultado.find_children("*", "Label", true, false).map(func(l): return l.text))
			print("RESULTADO vitoria_ares: poder agora=%s | painel=%s" % [e.poder_atual(), d.txt.replace("\n", " / ")]); return true
	return q > 900
