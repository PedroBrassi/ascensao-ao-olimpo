extends SceneTree
## Ciclo completo contra Ares: golpe bloqueado pela frente → recuar da estocada → contra-atacar na abertura.
## Uso (lógica): godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_ares_ciclo.gd -- [pasta_capturas]
## Com xvfb e uma pasta, salva capturas em cada momento-chave (bloqueio, preparo, estocada, recuperação, acerto).
var q := 0; var saida := ""; var c: Node; var a: Node; var j: Node
var etapa := 0; var marca := 0; var log := {}
var fps := 30
func _initialize() -> void:
	var args := OS.get_cmdline_user_args(); saida = args[0] if args.size() > 0 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/chefes/chefe_ares.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cap(nome: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%02d_%s.png" % [saida, q % 100, nome])
	print("  [%d] %s  ares x=%.0f fase=%d  jogador x=%.0f vida=%d" % [q, nome, a.global_position.x, a.fase, j.global_position.x, j.vida])
func _process(_d: float) -> bool:
	q += 1
	c = current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return false
	a = c.chefe; j = c.jogador
	if j.vida != log.get("vj", j.vida): print("  dano no jogador q", q, " ares x=", a.global_position.x, " fase=", a.fase, " jogador x=", j.global_position.x)
	log["vj"] = j.vida
	match etapa:
		0:  # mantém distância (fora do alcance) e espera Ares preparar a estocada
			if a.fase == 0 and absf(j.global_position.x - a.global_position.x) < 250.0:
				j.global_position.x = clampf(a.global_position.x + a.lado * 300.0, 230.0, 1080.0); j.velocity = Vector2.ZERO
			if a.fase == 1: marca = q; etapa = 1
		1:
			if q == marca + 6: _cap("preparo_a")
			if q == marca + 10:  # recua um passo durante o aviso (como o jogo ensina)
				j.global_position.x = clampf(j.global_position.x + a.lado * 110.0, 230.0, 1080.0); j.velocity = Vector2.ZERO
			if q == marca + 18: _cap("preparo_b")
			if a.fase == 2: marca = q; log["vida_jogador_antes"] = j.vida; etapa = 2
		2:
			if q == marca + 1: _cap("estocada_a")
			if q == marca + 3: _cap("estocada_b")
			if a.fase == 3: marca = q; log["evitou"] = j.vida == log["vida_jogador_antes"]; etapa = 3
		3:  # abertura: chega perto e ataca
			if q == marca + 3: _cap("recupera_a")
			if q == marca + 5:
				j.global_position.x = a.global_position.x + a.lado * 80.0; j.velocity = Vector2.ZERO; log["vida_chefe_antes"] = a.vida
			if q == marca + 7: _acao("atacar", true)
			if q == marca + 8: _acao("atacar", false)
			if q == marca + 11: _cap("contra_ataque")
			if q == marca + 20: _cap("recupera_fim")
			if a.fase == 0 and q > marca + 8:
				log["acertou"] = a.vida < log["vida_chefe_antes"]; log["vida_chefe_depois"] = a.vida
				# guarda alta de novo: golpe pela frente é bloqueado
				j.global_position.x = a.global_position.x + a.lado * 100.0; j.velocity = Vector2.ZERO
				log["bloqueios0"] = a.bloqueios_total; log["vida_antes_bloqueio"] = a.vida
				_acao("atacar", true); marca = q; etapa = 4
		4:
			if q == marca + 1: _acao("atacar", false)
			if q == marca + 4: _cap("bloqueio_a")
			if q == marca + 8: _cap("bloqueio_b")
			if q == marca + 10:
				var bloqueou: bool = a.bloqueios_total > log["bloqueios0"] and a.vida == log["vida_antes_bloqueio"]
				print("RESULTADO ciclo: estocada evitada=%s | contra-ataque acertou=%s (vida Ares %d -> %d) | golpe pela frente bloqueado=%s" % [log["evitou"], log["acertou"], log["vida_chefe_antes"], log["vida_chefe_depois"], bloqueou])
				return true
	return q > 900
