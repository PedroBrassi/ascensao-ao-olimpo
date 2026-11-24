extends SceneTree
## Teste visual automatizado: abre uma cena, simula entradas e salva capturas.
## Uso: godot --path Projeto -s res://testes/visuais/captura.gd -- <cena> <pasta_saida> [roteiro]
## roteiro: lista "quadro:acao" separada por vírgula (acao = direita, esquerda, soltar, pular, atacar, cap, essencia, vencer, botao, log, cena, esc, morrer)
var cena: String; var saida: String; var roteiro: Dictionary = {}; var quadro: int = 0; var ultimo: int = 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	cena = args[0] if args.size() > 0 else "res://cenas/teste_afrodite.tscn"
	saida = args[1] if args.size() > 1 else "user://capturas"
	var r: String = args[2] if args.size() > 2 else "30:cap,40:direita,90:cap,120:soltar,130:atacar,136:cap,150:pular,160:cap,200:essencia,201:essencia,210:cap"
	for item in r.split(","):
		var p := item.split(":")
		var q := int(p[0]); roteiro[q] = roteiro.get(q, []) + [p[1]]; ultimo = maxi(ultimo, q)
	DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file(cena)

func _acao(nome: String, pressionar: bool) -> void:
	var ev := InputEventAction.new(); ev.action = nome; ev.pressed = pressionar; Input.parse_input_event(ev)

func _process(_d: float) -> bool:
	quadro += 1
	for a in roteiro.get(quadro, []):
		if a.begins_with("x") and a.substr(1).is_valid_int():  # teleporta o jogador: x300
			for j in root.get_tree().get_nodes_in_group(&"jogador"): j.global_position.x = float(a.substr(1)); j.velocity = Vector2.ZERO
			continue
		match a:
			"direita": _acao("mover_direita", true)
			"esquerda": _acao("mover_esquerda", true)
			"soltar": _acao("mover_direita", false); _acao("mover_esquerda", false)
			"pular": _acao("pular", true); _acao("pular", false)
			"atacar": _acao("atacar", true); _acao("atacar", false)
			"magia": _acao("magia", true); _acao("magia", false)
			"ess1": root.get_node("/root/EstadoTeste").fase_essencia = maxi(root.get_node("/root/EstadoTeste").fase_essencia, 1)
			"perf": print("PERF fps=%.0f process_ms=%.2f desenho_objs=%d nos=%d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
			"interagir": _acao("interagir", true); _acao("interagir", false)
			"essencia": root.get_node_or_null("/root/EstadoTeste").fase_essencia += 1
			"log":
				for i in root.get_tree().get_nodes_in_group(&"inimigos"): print("LOG t=", Engine.get_physics_frames()/60.0, " inimigo vida=", i.vida)
				for j in root.get_tree().get_nodes_in_group(&"jogador"): print("LOG t=", Engine.get_physics_frames()/60.0, " jogador vida=", j.vida)
			"espaco":
				var k2 := InputEventKey.new(); k2.keycode = KEY_SPACE; k2.pressed = true; Input.parse_input_event(k2)
				var k3 := InputEventKey.new(); k3.keycode = KEY_SPACE; k3.pressed = false; Input.parse_input_event(k3)
			"esc":
				var k := InputEventKey.new(); k.keycode = KEY_ESCAPE; k.pressed = true; Input.parse_input_event(k)
				var pa := InputEventAction.new(); pa.action = "pausa"; pa.pressed = true; Input.parse_input_event(pa)  # tecla configurável
			"morrer":
				for j in root.get_tree().get_nodes_in_group(&"jogador"): j.vida = 1; j._protecao = 0.0; j.receber_dano(1)
			"dir":
				for j in root.get_tree().get_nodes_in_group(&"jogador"): print("DIR visual=", j.get_node("Visual").scale.x, " zona_x=", j.get_node("Ataque/Zona").position.x, " fase=", j.get_node("Ataque").fase, " vel_x=", snappedf(j.velocity.x, 1))
			"fases":
				var tx := ""
				for i in root.get_tree().get_nodes_in_group(&"inimigos"): tx += " x%.0f:f%d" % [i.global_position.x, i.fase]
				print("FASES t=%.2f%s" % [Engine.get_physics_frames() / 60.0, tx])
			"fasesj":
				var cs = root.get_tree().current_scene
				if cs and cs.has_node("EspinheiroEncantado"):
					var esp = cs.get_node("EspinheiroEncantado"); print("ESP q=%d x=%.0f f=%d jx=%.0f" % [quadro, esp.global_position.x, esp.get_node("Combate").fase, cs.jogador.global_position.x])
			"estado":
				var e = root.get_node("/root/EstadoTeste"); var c = root.get_tree().current_scene
				print("ESTADO cena=", c.scene_file_path if c else "-", " salva=", e.cena_atual, " fase=", e.fase_id, " tent=", e.tentativas, " essencia=", e.fase_essencia, " concluida=", e.jornada_concluida, " continuar=", (c.get_node("Continuar").text + (" (off)" if c.get_node("Continuar").disabled else "")) if c and c.has_node("Continuar") else "-")
			"cena": print("CENA ", root.get_tree().current_scene.scene_file_path if root.get_tree().current_scene else "-", " tentativas=", root.get_node("/root/EstadoTeste").tentativas)
			"esquerda_so": _acao("mover_direita", false); _acao("mover_esquerda", true)
			"ferir":  # metade da vida (para testar a fúria de Zeus)
				for i in root.get_tree().get_nodes_in_group(&"inimigos"):
					while i.vida > i.vida_maxima / 2: i._protecao = 0.0; i.receber_dano(1)
			"vencer":
				for i in root.get_tree().get_nodes_in_group(&"inimigos"): i.receber_dano(999)
			"botao":
				var b = root.get_viewport().gui_get_focus_owner(); if b is BaseButton: b.pressed.emit()
			"cap":
				var img := root.get_texture().get_image()
				img.save_png("%s/cap_%04d.png" % [saida, quadro])
	return quadro > ultimo + 2
