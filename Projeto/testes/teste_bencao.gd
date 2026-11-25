extends SceneTree
## Testes da Bênção de Afrodite. Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_bencao.gd -- <cenario>
## cenarios: sem_bencao, vitoria_afrodite, ensino_ares, escudo_ares, morte_reinicio, save_antigo
var cen := ""; var t := 0.0; var f := 0; var d := {}
var _pronto := false
func _initialize() -> void:
	cen = OS.get_cmdline_user_args()[0]
func _preparar() -> void:
	var e = root.get_node("/root/EstadoTeste")
	match cen:
		"sem_bencao": e.fase_essencia = 0; change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn")
		"vitoria_afrodite": e.fase_essencia = 0; change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn")
		"ensino_ares", "morte_reinicio": e.fase_essencia = 1; change_scene_to_file("res://cenas/areas/area03_ares.tscn")
		"escudo_ares": e.fase_essencia = 1; change_scene_to_file("res://cenas/chefes/chefe_ares.tscn")
		"save_antigo":
			var f2 := FileAccess.open("user://progresso_v1.json", FileAccess.WRITE)
			f2.store_string('{"versao":1,"fase":"jardim_espinheiro","checkpoint_ativo":false,"inimigo_derrotado":false,"fase_essencia":2,"tentativas":3,"fase_id":"hades","cena":"res://cenas/areas/area05_hades.tscn"}'); f2.close()
			e.carregar(); change_scene_to_file("res://cenas/menu_inicial.tscn")
func _k() -> void:
	var ev := InputEventAction.new(); ev.action = "magia"; ev.pressed = true; Input.parse_input_event(ev)
	var ev2 := InputEventAction.new(); ev2.action = "magia"; ev2.pressed = false; Input.parse_input_event(ev2)
func _projeteis(sc) -> int:
	var n := 0
	for c in sc.get_children(): if c.get_script() and c.get_script().resource_path.ends_with("projetil_magico.gd"): n += 1
	return n
func _process(dt: float) -> bool:
	if not _pronto: _pronto = true; _preparar(); return false
	t += dt
	var sc = current_scene; var e = root.get_node("/root/EstadoTeste")
	if sc == null: return false
	match cen:
		"sem_bencao":
			if t > 0.5 and f == 0: _k(); f = 1
			if t > 0.6 and f == 1: print("RESULTADO sem_bencao: tem_bencao=%s | projéteis após K = %d" % [e.tem_bencao(), _projeteis(sc)]); return true
		"vitoria_afrodite":
			if f == 0 and t > 0.3: d["antes"] = e.tem_bencao(); for i in root.get_tree().get_nodes_in_group(&"inimigos"): i.receber_dano(999)
			if f == 0 and t > 0.3: f = 1
			if f == 1 and t > 7.0:
				var txt := FileAccess.get_file_as_string("user://progresso_v1.json")
				print("RESULTADO vitoria_afrodite: antes=%s depois=%s | salvo fase_essencia=%s" % [d.antes, e.tem_bencao(), JSON.parse_string(txt).get("fase_essencia")]); return true
		"ensino_ares":
			var j = sc.jogador
			if f == 0 and t > 0.5: d["fogo"] = is_instance_valid(sc._fogo); d["vivos0"] = root.get_tree().get_nodes_in_group(&"inimigos").size(); f = 1
			if f == 1 and t > 0.6: _k(); f = 2; d["t"] = t
			if f == 2 and t - d.t > 1.6: _k(); f = 3; d["t"] = t
			if f == 3 and t - d.t > 1.2:
				print("RESULTADO ensino_ares: fogo no início=%s | inimigos no início=%d | depois de 2 disparos: vigia morto=%s, fogo=%s, inimigos agora=%d" % [d.fogo, d.vivos0, root.get_tree().get_nodes_in_group(&"inimigos").all(func(i): return i.nome_exibicao != "Vigia de Ares"), is_instance_valid(sc._fogo) and sc._fogo._apagando < 0.0, root.get_tree().get_nodes_in_group(&"inimigos").size()]); return true
		"escudo_ares":
			var c = sc.chefe; var j = sc.jogador
			if f == 0 and t > 0.4: j.global_position.x = 600.0; d["v0"] = c.vida; d["b0"] = c.bloqueios_total; f = 1
			if f == 1 and t > 0.6 and c.fase == 0: _k(); f = 2; d["t"] = t
			if f == 2 and t - d.t > 1.0: d["v1"] = c.vida; d["b1"] = c.bloqueios_total; f = 3
			if f == 3 and c.fase == 3 and j.get_node("Bencao").recarga <= 0.0:
				print("  abertura: recarga=%.2f jx=%.0f cx=%.0f olhar=%.0f lado_ares=%.0f" % [j.get_node("Bencao").recarga, j.global_position.x, c.global_position.x, j.get_node("Visual").scale.x, c.lado]); _k(); f = 4; d["t"] = t
			if f == 4 and t - d.t > 0.8:
				print("RESULTADO escudo_ares: de frente (guarda alta): vida %d->%d, bloqueios %d->%d | na abertura: vida %d->%d" % [d.v0, d.v1, d.b0, d.b1, d.v1, c.vida]); return true
		"morte_reinicio":
			var j = sc.jogador
			if f == 0 and t > 0.4: j.vida = 1; j._protecao = 0.0; j.receber_dano(1); f = 1
			if f == 1 and t > 3.0: sc._continuar(); f = 2; d["t"] = t
			if f == 2 and t - d.t > 0.5:
				print("RESULTADO morte_reinicio: depois de morrer e recomeçar a área: tem_bencao=%s | fogo de ensino=%s" % [e.tem_bencao(), is_instance_valid(current_scene._fogo)]); return true
		"save_antigo":
			if t > 0.3: print("RESULTADO save_antigo: save sem campo novo (essência 2, Hades: o poder é o Escudo de Ares) → tem_bencao=%s" % e.tem_bencao()); return true
	return t > 20
