extends SceneTree
## Testes da rota do Estige. Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_estige.gd -- <ponte|trancada|lateral|lateral_sem_alavanca|reinicio> [pasta_capturas]
var cen := ""; var t := 0.0; var f := 0; var d := {}; var _pulo := 0.0
func _initialize() -> void:
	cen = OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://cenas/areas/area05_hades.tscn")
func _p(a: String, v: bool) -> void:
	if v: Input.action_press(a)
	else: Input.action_release(a)
func _process(dt: float) -> bool:
	t += dt
	var sc = current_scene
	if sc == null: return false
	if not sc.has_node("RotaLateral"):
		print("RESULTADO %s: saiu para %s em %.1fs | inimigos vivos na saída: %s" % [cen, sc.scene_file_path, t, str(d.get("vivos", "?"))]); return true
	var j = sc.jogador; var r = sc.get_node("RotaLateral")
	if j == null: return false
	d["vivos"] = root.get_tree().get_nodes_in_group(&"inimigos").size()
	for e in root.get_tree().get_nodes_in_group(&"inimigos"): e._protecao = 0.3  # nesta medição, o foco é o caminho
	if cen != "trancada" and t > 0.4 and not d.has("mortas"):  # as almas caem (só assim a alavanca funciona)
		d["mortas"] = true
		for e in root.get_tree().get_nodes_in_group(&"inimigos"): e._protecao = 0.0; e.receber_dano(999)
	j._protecao = 1.0  # e o jogador não morre
	_pulo = maxf(_pulo - dt, 0.0)
	if _pulo <= 0: _p("pular", false)
	var x: float = j.global_position.x; var y: float = j.global_position.y
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and int(t * 4) != int((t - dt) * 4):  # capturas opcionais a cada 0,25 s (rodar com janela)
		DirAccess.make_dir_recursive_absolute(args[1])
		root.get_texture().get_image().save_jpg("%s/%s_%04.1f.jpg" % [args[1], cen, t], 0.88)
	match cen:
		"ponte":  # almas derrotadas: a ponte/direita não é mais saída (o portal é a porta do templo)
			_p("mover_direita", t > 0.6)
			if t > 5.0: print("RESULTADO ponte: com as almas derrotadas, andar até a direita (x=%.0f) não sai da área = %s" % [x, sc.scene_file_path.ends_with("area05_hades.tscn")]); return true
		"trancada":  # almas vivas: a alavanca não funciona
			if f == 0 and t > 0.5:  # (as almas bloqueiam a passagem: põe o herói direto ao lado da alavanca)
				if not d.has("tp"): d["tp"] = true; j.global_position = Vector2(1010, 640); j.velocity = Vector2.ZERO
				if t > 1.0 and j.is_on_floor(): Input.action_press("interagir"); f = 1; d["t1"] = t
			elif f == 1:
				Input.action_release("interagir")
				if t - d.t1 > 1.0: print("RESULTADO trancada: almas vivas %d | alavanca abriu = %s" % [d.vivos, r.aberta]); return true
		"lateral", "lateral_sem_alavanca":
			if f == 0:  # vai até a alavanca, à direita (chão pintado, y 655), depois das almas
				_p("mover_esquerda", x > 1020); _p("mover_direita", x < 1000 and t > 0.5)
				if absf(x - 1010) < 12 and j.is_on_floor():
					_p("mover_esquerda", false); _p("mover_direita", false)
					if cen == "lateral": Input.action_press("interagir")
					f = 1; d["t1"] = t
			elif f == 1:
				Input.action_release("interagir")
				if t - d.t1 > 1.0: f = 2
			elif f == 2:  # pedestal → margem de pedras à esquerda
				_p("mover_esquerda", true); _p("mover_direita", false)
				if j.is_on_floor() and _pulo <= 0 and y > 550: Input.action_press("pular"); _pulo = 0.3
				if j.is_on_floor() and absf(y - 540) < 5: f = 3
				if t > 35: print("RESULTADO %s: não chegou à saída (x=%.0f y=%.0f, levadiça aberta=%s)" % [cen, x, y, r.aberta]); return true
			elif f >= 3:  # templo → escadaria → levadiça → salto → terraço
				# como um jogador: pula na borda e segura o direcional no ar para pousar no degrau seguinte
				if j.is_on_floor(): d["base"] = y
				var base: float = d.get("base", 655.0); var parar := 9999.0
				if not j.is_on_floor() and absf(base - 540) < 5: parar = 280.0
				elif not j.is_on_floor() and absf(base - 432) < 5: parar = 400.0
				_p("mover_esquerda", false); _p("mover_direita", j.is_on_floor() or x < parar)
				if j.is_on_floor() and _pulo <= 0:
					if (absf(y - 540) < 5 and x > 190) or (absf(y - 432) < 5 and x > 285) or (absf(y - 335) < 5 and x > 600): Input.action_press("pular"); _pulo = 0.3
				if t > 35: print("RESULTADO %s: não chegou à saída (x=%.0f y=%.0f, levadiça aberta=%s)" % [cen, x, y, r.aberta]); return true
		"reinicio":
			if f == 0 and t > 0.5: r.puxar(); f = 1
			elif f == 1 and t > 0.6: sc.hud.pedido_reiniciar_area.emit(); f = 2; d["t2"] = t
			elif f == 2 and t - d.t2 > 0.6:
				print("RESULTADO reinicio: alavanca aberta depois de reiniciar = %s | inimigos %d | tentativas %d" % [r.aberta, d.vivos, root.get_node("/root/EstadoTeste").tentativas]); return true
	return t > 40
