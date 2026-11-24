extends SceneTree
## Testes da Subida ao Olimpo. Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_subida.gd -- <cenario>
## cenarios: demo, parado, desvia, queda, morte, chegada, area09
var cen := ""; var t := 0.0; var f := 0; var d := {}
func _initialize() -> void:
	cen = OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://cenas/areas/area09_zeus.tscn" if cen == "area09" else "res://cenas/areas/subida_olimpo.tscn")
func _process(dt: float) -> bool:
	t += dt
	var sc = current_scene; var e = root.get_node("/root/EstadoTeste")
	if sc == null: return false
	if cen == "area09":
		if f == 0 and t > 0.3:
			for i in root.get_tree().get_nodes_in_group(&"inimigos"): i.receber_dano(999)
			f = 1
		elif f == 1 and t > 1.0: sc.jogador.global_position.x = 1100.0; f = 2
		elif f == 2 and t > 2.0: print("RESULTADO area09: depois do portal -> ", sc.scene_file_path); return true
		return false
	if not sc.has_method("_escolher_alvo"):
		print("RESULTADO %s: cena = %s | tentativas %d" % [cen, sc.scene_file_path, e.tentativas]); return true
	var j = sc.jogador
	match cen:
		"demo":  # fica no patamar seguro: o 1º raio cai na plataforma 1
			if t > 3.0: print("RESULTADO demo: raios %d | acertos %d | vida %d (patamar seguro)" % [sc.raios, sc.acertos, j.vida]); return true
		"parado", "desvia":
			if f == 0 and t > 2.5: j.global_position = Vector2(520, 500); j.velocity = Vector2.ZERO; f = 1; d["r0"] = sc.raios
			if f == 1 and sc.raios > d.r0 and not d.has("t_raio"): d["t_raio"] = t
			if cen == "desvia" and d.has("t_raio") and t - d.t_raio > 0.35 and t - d.t_raio < 0.9: Input.action_press("mover_esquerda")
			else: Input.action_release("mover_esquerda")
			if d.has("t_raio") and t - d.t_raio > 1.6:
				print("RESULTADO %s: raio marcado em x=%.0f quando o jogador estava em 520 | acertos %d | vida %d" % [cen, 520.0, sc.acertos, j.vida]); return true
		"queda":
			if f == 0 and t > 0.3: j.global_position = Vector2(800, 430); f = 1
			elif f == 1 and t > 0.8: d["v"] = j.vida; d["tent"] = e.tentativas; j.global_position = Vector2(950, 650); f = 2
			elif f == 2 and sc.quedas > 0 and t > 1.4: print("RESULTADO queda: voltou a (%.0f,%.0f) plataforma %d | vida %d -> %d | tentativas %d -> %d" % [j.global_position.x, j.global_position.y, sc._ultima, d.v, j.vida, d.tent, e.tentativas]); return true
		"morte":
			if f == 0 and t > 0.3: d["tent"] = e.tentativas; j.vida = 1; j._protecao = 0.0; j.receber_dano(1); f = 1
			elif f == 1 and t > 3.0: print("RESULTADO morte: resultado=%s | tentativas %d -> %d | tela: %s" % [sc.resultado, d.tent, e.tentativas, "TENTE NOVAMENTE"]); return true
		"chegada":
			if f == 0 and t > 0.3: j.global_position = Vector2(1180, 370); f = 1
	return t > 12.0
