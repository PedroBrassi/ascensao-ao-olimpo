extends SceneTree
## Ciclo contra Zeus: raio simples (sair da marca → sem dano; "ficar" → −1) + contra-ataque na recuperação;
## depois a fúria (meia vida) e o raio duplo: segunda marca onde o herói está, esquivar das duas e contra-atacar
## só depois do segundo (confere que não há abertura entre os dois).
## Uso: godot --fixed-fps 30 --path Projeto -s res://testes/teste_zeus_ciclo.gd -- [pasta|-] [ficar]
var q := 0; var saida := ""; var ficar := false; var c: Node; var h: Node; var j: Node
var etapa := 0; var marca := 0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0] if a.size() > 0 and a[0] != "-" else ""; ficar = a.size() > 1 and a[1] == "ficar"
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/chefes/chefe_zeus.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _por(x: float) -> void: j.global_position.x = clampf(x, 230.0, 1080.0); j.velocity = Vector2.ZERO
func _fugir() -> void:  # sai da marca para o lado com mais espaço
	var ax: float = h.alvo_raio.x
	_por(ax + (170.0 if ax < 655.0 else -170.0))
func _contra(r: int, chave: String) -> void:
	if q == r + 10: _por(h.global_position.x + h.lado * 90.0); d[chave + "_hv"] = h.vida
	if q == r + 12: _acao("atacar", true)
	if q == r + 13: _acao("atacar", false)
func _process(_dt: float) -> bool:
	q += 1; c = current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return false
	h = c.chefe; j = c.jogador
	h.ataque_perto = ""; h.ataque_medio = ""   # v14b: este teste isola o raio e o raio duplo (a varrida e a descarga têm teste_zeus_combate.gd)
	match etapa:
		0:  # raio simples
			if h.fase == 0: _por(h.global_position.x + (-1.0 if h.global_position.x > 655 else 1.0) * 300.0)
			if h.fase == 1: marca = q; d["v0"] = j.vida; etapa = 1
		1:
			if q == marca + 6: _cap("01_raio_preparo_a")
			if q == marca + 12 and not ficar: _fugir()
			if q == marca + 22: _cap("02_raio_preparo_b")
			if h.fase == 2 and not d.has("g1"): d["g1"] = q
			if d.has("g1") and q == d["g1"] + 1: _cap("03_raio_impacto")
			if d.has("g1") and q == d["g1"] + 5: _cap("04_raio_impacto_fim")
			if h.fase == 3 and not d.has("r1"): d["r1"] = q; d["v1"] = j.vida
			if d.has("r1"):
				if q == d["r1"] + 6: _cap("05_raio_recuperacao")
				_contra(d["r1"], "c1")
				if q == d["r1"] + 16: _cap("06_contra_ataque")
				if q > d["r1"] + 16 and h.fase == 0:
					d["acertou1"] = h.vida < d["c1_hv"]
					h._protecao = 0.0; h.vida = h.vida_maxima / 2 + 1; h.receber_dano(1)  # chega à meia vida → fúria
					d["furioso"] = h._furioso; etapa = 2; marca = q
		2:  # raio duplo
			j._protecao = 0.0
			if h.fase == 0: _por(h.global_position.x + (-1.0 if h.global_position.x > 655 else 1.0) * 300.0)
			if h.fase == 1 and h._raios == 0: marca = q; d["v2"] = j.vida; etapa = 3
		3:
			if q == marca + 12: _fugir(); _cap("07_duplo_primeira_marca")
			if h.fase == 2 and h._raios == 0 and not d.has("g2"): d["g2"] = q
			if d.has("g2") and q == d["g2"] + 1: _cap("08_duplo_primeiro_impacto")
			if h.fase == 3 and not d.has("r2") and h._raios == 0: d["abriu_entre_os_dois"] = true
			if h.fase == 1 and h._raios == 1 and not d.has("p2"): d["p2"] = q; d["alvo2_segue_heroi"] = absf(h.alvo_raio.x - j.global_position.x) < 2.0
			if d.has("p2"):
				if q == d["p2"] + 4: _cap("09_duplo_segunda_marca")
				if q == d["p2"] + 9: _fugir()
				if q == d["p2"] + 18: _cap("10_duplo_segunda_marca_b")
			if h.fase == 2 and h._raios == 1 and not d.has("g3"): d["g3"] = q
			if d.has("g3") and q == d["g3"] + 1: _cap("11_duplo_segundo_impacto")
			if h.fase == 3 and h._raios == 1 and not d.has("r3"): d["r3"] = q; d["v3"] = j.vida
			if d.has("r3"):
				if q == d["r3"] + 6: _cap("12_duplo_recuperacao")
				_contra(d["r3"], "c3")
				if q == d["r3"] + 24:
					print("RESULTADO zeus: raio simples %s (vida herói %d -> %d) | contra-ataque acertou=%s | fúria=%s | duplo: segunda marca segue o herói=%s, abertura entre os dois=%s, vida %d -> %d, contra-ataque depois do 2º acertou=%s (Zeus vida %d)" % ["ficou na marca" if ficar else "saiu da marca", d["v0"], d["v1"], d.get("acertou1"), d.get("furioso"), d.get("alvo2_segue_heroi"), d.get("abriu_entre_os_dois", false), d["v2"], d["v3"], h.vida < d["c3_hv"], h.vida])
					return true
	return q > 2000
