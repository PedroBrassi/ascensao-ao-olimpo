extends SceneTree
## Validação da fase 1 (Jardim → Santuário). Uso: godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_fase1.gd -- <jardim|pulo|contato|vitoria>
## jardim : 4 giros do espelho acendem o receptor (portal desperta), vencer o Espinheiro libera o portal, entrar nele leva à Galeria dos Espelhos
## pulo   : herói pula na hora certa sobre a esfera de Afrodite → sem dano
## contato: herói parado no caminho da esfera → perde 1 de vida; a esfera se desfaz (rastro de pétalas)
## vitoria: Afrodite vencida → bênção (fase_essencia ≥ 1) → o portal de Ares cai, abre e leva à área de Ares
var caso := ""; var q := 0; var dados := {}; var saida := ""  # 2º argumento opcional: pasta de capturas (jardim)
func _initialize() -> void:
	caso = OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().size() > 1: saida = OS.get_cmdline_user_args()[1]; DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/teste_afrodite.tscn" if caso == "jardim" else "res://cenas/chefes/chefe_afrodite.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cena() -> Node: return current_scene
func _jog() -> Node: return get_first_node_in_group(&"jogador")
func _process(_d: float) -> bool:
	q += 1
	var c := _cena()
	if c == null: return false
	match caso:
		"jardim":
			if q == 30: _jog().global_position.x = 340.0
			if saida != "" and q in [36, 100, 112, 124, 140]: root.get_texture().get_image().save_png("%s/jardim_q%03d.png" % [saida, q])
			if q in [40, 48, 56, 64]: _acao("interagir", true)
			if q in [42, 50, 58, 66]: _acao("interagir", false)
			if q == 70: dados["carregando"] = c.espelho._carga >= 0.0 and not c.espelho.resolvido
			if q == 100: dados["receptor"] = c.espelho.resolvido; dados["portal_desperto"] = c.get_node("Portal/Visual").estado
			pass
			if q == 108:
				for i in get_nodes_in_group(&"inimigos"): i.receber_dano(999)
			if q == 130: dados["portal_liberado"] = c.get_node("Portal/Visual").estado
			if q == 135: _jog().global_position.x = 960.0; _acao("mover_direita", true)
			if q == 150: _acao("mover_direita", false)
			if q == 240:
				print("RESULTADO jardim: ", dados, " cena=", c.scene_file_path, " entrada_pendente_consumida=", root.get_node("/root/EstadoTeste").entrada_pendente == "")
				return true
		"pulo", "contato":
			if c.get("_narr") and c._narr.dialogo.ativo: c._narr.dialogo.pular()   # a conversa de abertura (26/11) vem antes da luta
			var j := _jog()
			if q == 5: dados["vida0"] = j.vida; dados["v"] = j.vida
			if j.vida != dados.get("v", j.vida): print("  dano em q", q, " vida ", j.vida, " jogador y=", snappedf(j.global_position.y, 1)); dados["v"] = j.vida
			var esfera = null
			for n in c.get_children():
				if n.get_script() and str(n.get_script().resource_path).ends_with("esfera_petalas.gd"): esfera = n
			if esfera and not dados.has("viu"): dados["viu"] = q; dados["esfera_y"] = snappedf(esfera.global_position.y, 1)
			if caso == "pulo" and esfera and not dados.has("pulou") and esfera.global_position.x - j.global_position.x < float(OS.get_environment("DIST_PULO") if OS.get_environment("DIST_PULO") != "" else "130"):
				dados["pulou"] = q; _acao("pular", true)
			if caso == "pulo" and dados.has("pulou") and q == dados["pulou"] + 12: _acao("pular", false)
			if esfera: dados["esfera_x_min"] = snappedf(esfera.global_position.x, 1)
			if caso == "pulo" and dados.has("pulou") and q == dados["pulou"] + 40: dados.erase("pulou"); dados["pulos"] = dados.get("pulos", 0) + 1
			if q == 330:
				var rastros := 0
				for n in c.get_children():
					if n.get_script() and str(n.get_script().resource_path).ends_with("petalas_soltas.gd"): rastros += 1
				print("RESULTADO %s: vida %d -> %d | esfera vista q%s y=%s | pulo q%s | x final da esfera %s | rastros de pétalas %d" % [caso, dados.get("vida0", -1), j.vida, dados.get("viu", "-"), dados.get("esfera_y", "-"), dados.get("pulou", "-"), dados.get("esfera_x_min", "-"), rastros])
				return true
		"vitoria":
			if q == 30: c._narr.vencer_para_teste()  # contenção + golpe final + preço (narrativa de 26/11)
			if q == 420:
				print("RESULTADO vitoria: essencia=", root.get_node("/root/EstadoTeste").fase_essencia, " bencao=", root.get_node("/root/EstadoTeste").tem_bencao(), " proxima=", c.proxima_cena)
				var b = root.get_viewport().gui_get_focus_owner()
				if b is BaseButton: b.pressed.emit()
			if q == 520 and "_portal_t" in c and c._portal_t: c._entrar_portal()  # "Continuar" abriu o portal: o herói entra
			if q == 600:
				print("RESULTADO vitoria: cena depois = ", c.scene_file_path); return true
	return q > 700
