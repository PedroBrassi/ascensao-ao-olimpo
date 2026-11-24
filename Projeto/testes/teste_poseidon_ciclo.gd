extends SceneTree
## Ciclo contra Poseidon: onda de longe (pular → sem dano, pousa na espuma de trás; ficar → −1), contra-ataque na
## recuperação da onda, tridente de perto (recuar → sem dano) e contra-ataque.
## Uso: godot --fixed-fps 30 --path Projeto -s res://testes/teste_poseidon_ciclo.gd -- [pasta|-] [ficar]
var q := 0; var saida := ""; var ficar := false; var c: Node; var h: Node; var j: Node
var etapa := 0; var marca := 0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0] if a.size() > 0 and a[0] != "-" else ""; ficar = a.size() > 1 and a[1] == "ficar"
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/chefes/chefe_poseidon.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _por(x: float) -> void: j.global_position.x = clampf(x, 230.0, 1080.0); j.velocity = Vector2.ZERO
func _onda() -> Node:
	for n in c.get_children():
		if n is Area2D and n.get_script() and String(n.get_script().resource_path).ends_with("onda.gd"): return n
	return null
func _process(_dt: float) -> bool:
	q += 1; c = current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return false
	h = c.chefe; j = c.jogador
	j._protecao = 0.0 if etapa in [1, 2] else maxf(j._protecao, 0.0)
	match etapa:
		0:  # longe: Poseidon invoca a onda
			if h.fase == 0: _por(h.global_position.x + (-1.0 if h.global_position.x > 655 else 1.0) * 330.0)
			if h.fase == 1 and h.atual == "onda": marca = q; d["v0"] = j.vida; etapa = 1
			if h.fase == 1 and h.atual != "onda": h.fase = 0; h.tempo = 0.2
		1:
			if q == marca + 8: _cap("01_onda_preparo_a")
			if q == marca + 20: _cap("02_onda_preparo_b")
			if h.fase == 2 and not d.has("g1"): d["g1"] = q
			if d.has("g1") and q == d["g1"] + 1: _cap("03_onda_impacto")
			var o := _onda()
			if o:
				var dist: float = absf(o.global_position.x - j.global_position.x)
				if not d.has("cap_av") and dist < 260.0: d["cap_av"] = 1; _cap("04_onda_avanco")
				if not ficar and dist < 115.0 and j.is_on_floor() and not d.has("pulou"): d["pulou"] = q; _acao("pular", true)
				if d.has("pulou") and q == d["pulou"] + 3 and not d.has("cap_pulo"): d["cap_pulo"] = 1; _cap("05_salto_sobre_crista")
			if d.has("pulou") and q == d["pulou"] + 12: _acao("pular", false)
			if d.has("pulou") and j.is_on_floor() and q > d["pulou"] + 5 and not d.has("pousou"):
				d["pousou"] = q; d["v_pouso"] = j.vida; _cap("06_pouso_na_espuma")
			if h.fase == 3 and not d.has("r1"): d["r1"] = q; _cap("07_recuperacao_onda")
			if d.has("r1") and q == d["r1"] + 24: d["v1"] = j.vida; d["onda_viva"] = o != null; _por(h.global_position.x + h.lado * 90.0); d["hv1"] = h.vida
			if d.has("r1") and q == d["r1"] + 26: _acao("atacar", true)
			if d.has("r1") and q == d["r1"] + 27: _acao("atacar", false)
			if d.has("r1") and q == d["r1"] + 29: _cap("08_contra_ataque_onda")
			if d.has("r1") and q > d["r1"] + 30 and h.fase == 0: d["acertou1"] = h.vida < d["hv1"]; etapa = 2; marca = q
			if q == marca + 50 and o == null and d.has("g1"): pass
		2:  # dissipação capturada logo depois (a onda chega à borda)
			etapa = 3
		3:  # perto: tridente
			if h.fase == 0: _por(h.global_position.x + h.lado * 120.0)
			if h.fase == 1 and h.atual == "corpo": marca = q; d["v2"] = j.vida; etapa = 4
			elif h.fase == 1: h.fase = 0; h.tempo = 0.2
		4:
			if q == marca + 5: _cap("09_tridente_preparo")
			if q == marca + 12: _por(h.global_position.x - signf(h.global_position.x - j.global_position.x) * 300.0)
			if h.fase == 2 and not d.has("g2"): d["g2"] = q
			if d.has("g2") and q == d["g2"] + 2: _cap("10_tridente_golpe")
			if h.fase == 3 and not d.has("r2"): d["r2"] = q; d["v3"] = j.vida
			if d.has("r2"):
				if q == d["r2"] + 4: _cap("11_tridente_recupera")
				if q == d["r2"] + 6: _por(h.global_position.x + h.lado * 90.0); d["hv2"] = h.vida
				if q == d["r2"] + 8: _acao("atacar", true)
				if q == d["r2"] + 9: _acao("atacar", false)
				if q == d["r2"] + 20:
					print("RESULTADO poseidon: onda %s (vida herói %d -> %d, no pouso %s) | contra-ataque na onda acertou=%s | tridente: desviou=%s | contra-ataque no tridente acertou=%s (Poseidon %d -> %d)" % ["ficou no chão" if ficar else "pulada", d["v0"], d["v1"], str(d.get("v_pouso", "-")), d.get("acertou1"), d["v3"] == d["v2"], h.vida < d["hv2"], h.vida_maxima, h.vida])
					return true
	return q > 1500
