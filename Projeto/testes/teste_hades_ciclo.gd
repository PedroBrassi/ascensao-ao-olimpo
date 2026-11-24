extends SceneTree
## Ciclo contra Hades: faixa de correntes (sair da faixa → contra-atacar na recuperação) e golpe de machado de perto
## (recuar → contra-atacar). Uso: godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_hades_ciclo.gd -- [pasta] [ficar]
## "ficar" = na primeira faixa o herói fica dentro dela (deve levar dano).
var q := 0; var saida := ""; var ficar := false; var c: Node; var h: Node; var j: Node
var etapa := 0; var marca := 0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0] if a.size() > 0 and a[0] != "-" else ""; ficar = a.size() > 1 and a[1] == "ficar"
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/chefes/chefe_hades.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _por(x: float) -> void: j.global_position.x = clampf(x, 230.0, 1080.0); j.velocity = Vector2.ZERO
func _process(_dt: float) -> bool:
	q += 1; c = current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return false
	h = c.chefe; j = c.jogador
	var dx: float = j.global_position.x - h.global_position.x
	match etapa:
		0:  # longe: Hades usa a faixa de correntes
			if h.fase == 0 and absf(dx) < 260.0: _por(h.global_position.x + (-1.0 if h.global_position.x > 655 else 1.0) * 320.0)
			if h.fase == 1: marca = q; d["atual1"] = h.atual; d["v0"] = j.vida; etapa = 1
		1:
			if q == marca + 8: _cap("01_correntes_preparo_a")
			if q == marca + 12 and not ficar: _por(j.global_position.x + signf(j.global_position.x - h.global_position.x + 0.01) * 0.0 + (200.0 if h.alvo_raio.x < 655 else -200.0))
			if q == marca + 26: _cap("02_correntes_preparo_b")
			if h.fase == 2 and not d.has("g1"): d["g1"] = q
			if d.has("g1") and q == d["g1"] + 2: _cap("03_correntes_impacto")
			if h.fase == 3 and not d.has("r1"): d["r1"] = q; d["v1"] = j.vida
			if d.has("r1"):
				if q == d["r1"] + 6: _cap("04_correntes_afundando")
				if q == d["r1"] + 8: _por(h.global_position.x + h.lado * 90.0); d["hv1"] = h.vida
				if q == d["r1"] + 10: _acao("atacar", true)
				if q == d["r1"] + 11: _acao("atacar", false)
				if q == d["r1"] + 14: _cap("05_contra_ataque_correntes")
				if h.fase == 0: d["acertou1"] = h.vida < d["hv1"]; etapa = 2
		2:  # perto: golpe de machado
			if h.fase == 0: _por(h.global_position.x + h.lado * 120.0)
			if h.fase == 1: marca = q; d["atual2"] = h.atual; d["v2"] = j.vida; etapa = 3
		3:
			if q == marca + 6: _cap("06_machado_preparo")
			if q == marca + 12: _por(h.global_position.x - signf(h.global_position.x - j.global_position.x) * 290.0)
			if h.fase == 2 and not d.has("g2"): d["g2"] = q
			if d.has("g2") and q == d["g2"] + 3: _cap("07_machado_golpe")
			if h.fase == 3 and not d.has("r2"): d["r2"] = q; d["v3"] = j.vida
			if d.has("r2"):
				if q == d["r2"] + 4: _cap("08_machado_recupera")
				if q == d["r2"] + 6: _por(h.global_position.x + h.lado * 90.0); d["hv2"] = h.vida
				if q == d["r2"] + 8: _acao("atacar", true)
				if q == d["r2"] + 9: _acao("atacar", false)
				if q == d["r2"] + 20:
					print("RESULTADO hades: ataque longe=%s, %s (vida herói %d -> %d) | contra-ataque nas correntes acertou=%s | ataque perto=%s, desviou=%s | contra-ataque no machado acertou=%s (Hades %d -> %d)" % [d["atual1"], "ficou na faixa" if ficar else "saiu da faixa", d["v0"], d["v1"], d.get("acertou1"), d["atual2"], d["v3"] == d["v2"], h.vida < d["hv2"], h.vida_maxima, h.vida])
					return true
	return q > 1500
