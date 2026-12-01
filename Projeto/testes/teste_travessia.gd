extends SceneTree
## Testes da travessia: aviso PULE!, queda, reinício e chegada. Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_travessia.gd -- <cenario>
var cen := ""; var t := 0.0; var fase := 0; var dados := {}
func _initialize() -> void:
	cen = OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://cenas/areas/travessia_poseidon.tscn")
func _onda(sc):
	for n in sc.get_children():
		if n is Area2D and "direcao" in n: return n
	return null
func _process(d: float) -> bool:
	t += d
	var sc = current_scene
	if sc == null: return false
	if not sc.has_method("_lancar_onda"):
		print("RESULTADO chegada: cena atual = ", sc.scene_file_path, " tentativas=", root.get_node("/root/EstadoTeste").tentativas); return true
	var j = sc.jogador
	match cen:
		"parado", "andando", "seguro":
			if t < 0.1:   # v14: o herói já entra assentado na 1ª plataforma; põe-no acima da plataforma da cena e assenta
				j.global_position = Vector2({"parado": 720.0, "andando": 660.0, "seguro": 500.0}[cen], 470.0); j.velocity = Vector2.ZERO; j.assentar()
			if cen == "andando" and t > 1.15 and not dados.has("contato"): Input.action_press("mover_direita")  # anda de frente para a onda desde o anúncio
			if cen == "andando" and dados.has("contato"): Input.action_release("mover_direita")
			var o = _onda(sc)
			if sc._mostrar_pule and not dados.has("mostrou"):
				var frente: float = o.global_position.x - 35.0 if o else 0.0
				dados["mostrou"] = t; dados["gap"] = frente - (j.global_position.x + 25.0); dados["vx"] = j.velocity.x
			if sc.empurroes > 0 and not dados.has("contato"): dados["contato"] = t
			if dados.has("mostrou") and not sc._mostrar_pule and not dados.has("sumiu"): dados["sumiu"] = t
			if sc._mostrar_pule: dados["quadros"] = dados.get("quadros", 0) + 1
			if t > 4.0:
				if dados.has("mostrou"):
					var c = dados.get("contato", -1.0)
					print("RESULTADO %s: PULE! apareceu em t=%.2f (frente da onda a %.0f px, vx=%.0f); contato em %s -> antecedência %s; sumiu em %s" % [cen, dados.mostrou, dados.gap, dados.vx, ("t=%.2f" % c) if c > 0 else "sem contato", ("%.2f s" % (c - dados.mostrou)) if c > 0 else "-", ("t=%.2f" % dados.sumiu) if dados.has("sumiu") else "não sumiu"])
				else: print("RESULTADO %s: PULE! nunca apareceu (quadros=%d)" % [cen, dados.get("quadros", 0)])
				return true
		"queda":
			if fase == 0 and t > 0.5:  # pisa na plataforma 2 e cai na água
				j.global_position = Vector2(500, 540); j.velocity = Vector2.ZERO; fase = 1
			elif fase == 1 and t > 1.0:
				dados["vida"] = j.vida; dados["tent"] = root.get_node("/root/EstadoTeste").tentativas; dados["ult"] = sc._ultima
				j.global_position = Vector2(600, 600); j.velocity = Vector2.ZERO; fase = 2
			elif fase == 2 and sc.quedas > 0 and t > 1.6:
				print("RESULTADO queda: voltou a (%.0f, %.0f) = plataforma %d | vida %d -> %d | tentativas %d -> %d | quedas %d" % [j.global_position.x, j.global_position.y, sc._ultima, dados.vida, j.vida, dados.tent, root.get_node("/root/EstadoTeste").tentativas, sc.quedas]); return true
		"reinicio":
			if fase == 0 and t > 0.5:
				dados["tent"] = root.get_node("/root/EstadoTeste").tentativas
				j.global_position.x = 800.0; sc.hud.pedido_reiniciar_area.emit(); fase = 1; dados["t0"] = t
			elif fase == 1 and t - dados.t0 > 0.5:
				print("RESULTADO reinicio: jogador em x=%.0f | tentativas %d -> %d | texto da confirmação: %s" % [j.global_position.x, dados.tent, root.get_node("/root/EstadoTeste").tentativas, "Reiniciar sem gastar tentativa?" if not sc.hud.reinicio_gasta_tentativa else "gasta 1 tentativa"]); return true
		"chegada":
			if t > 0.3 and fase == 0: j.global_position = Vector2(1180, 560); fase = 1
	return t > 8.0
