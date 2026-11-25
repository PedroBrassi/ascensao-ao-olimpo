extends SceneTree
## Poderes roubados (um só: o do último deus vencido, só na fase seguinte).
## Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_poderes.gd -- <regra|escudo|vitoria_ares>
## regra: poder por essência (0 nenhum, 1 Afrodite, 2 Ares, 3 Hades, 4 Poseidon, 5 Zeus); Bênção só com essência 1
## escudo: na área de Hades (essência 2) K não lança pétalas; segurar K bloqueia um golpe; depois de soltar há recarga
## vitoria_ares: o painel de vitória sobre Ares anuncia o Escudo e que a Bênção se apagou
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
		e.fase_essencia = 2 if cen == "escudo" else 1
		change_scene_to_file("res://cenas/areas/area05_hades.tscn" if cen == "escudo" else "res://cenas/chefes/chefe_ares.tscn"); return false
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
	if cen == "vitoria_ares":
		if q == 30: c.chefe._protecao = 0.0; c.chefe.escudo_frontal = false; c.chefe.vida = 1; c.chefe.receber_dano(1)
		if c.hud._resultado.visible and not d.has("txt"):
			d["txt"] = str(c.hud._resultado.find_children("*", "Label", true, false).map(func(l): return l.text))
			print("RESULTADO vitoria_ares: poder agora=%s | painel=%s" % [e.poder_atual(), d.txt.replace("\n", " / ")]); return true
	return q > 900
