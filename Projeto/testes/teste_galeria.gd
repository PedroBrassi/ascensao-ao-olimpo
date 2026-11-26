extends SceneTree
## Galeria dos Espelhos (dois espelhos + ilusão). Uso: godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_galeria.gd -- <modo> [pasta]
## interromper: acerta o 1º espelho, a ilusão aparece e o herói a golpeia no aviso → espelho fica; resolve e entra no Santuário
## desalinhar: deixa a ilusão girar o 1º espelho → feixe sai do 2º na hora, 2º mantém o ângulo; corrige o 1º e resolve
## antes: acerta o 2º espelho às cegas e depois o 1º → resolve antes da ilusão: ela não age e a porta abre
## demorar: como desalinhar, mas espera 10 s antes de corrigir → a dica de correção aparece só depois de ~8 s
## remap: interagir em F → F gira, E não
var modo := ""; var saida := ""; var q := 0; var f := 0; var d := {}; var marca := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)

func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _tecla(k: int) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _girar() -> void:
	Input.action_press("interagir"); await process_frame; Input.action_release("interagir")
func _ir(c: Node, x: float) -> bool:
	var dx: float = x - c.jogador.global_position.x
	Input.action_release("mover_direita"); Input.action_release("mover_esquerda")
	if absf(dx) < 8.0: return true
	Input.action_press("mover_direita" if dx > 0 else "mover_esquerda"); return false
func _dica(c: Node) -> String:
	var n: Node = c.hud.get_node("Raiz").get_node_or_null("Dica")
	return n.get_child(0).text if n and n.get_child_count() > 0 else ""
func _process(_dt: float) -> bool:
	q += 1
	if q == 1:
		var e0 = root.get_node("/root/EstadoTeste"); e0.sala_espelhos = false; e0.dificuldade = 0; e0.fase_essencia = 0
		if modo == "remap": Controles.definir("interagir", KEY_F)
		change_scene_to_file("res://cenas/areas/sala_espelhos.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.contains("sala_espelhos") and not c.scene_file_path.contains("chefe_afrodite"): return false
	var nome: String = c.scene_file_path
	var dc := _dica(c) if c.get("hud") else ""
	if dc != "":
		d[dc] = true
		if dc.contains("de volta") and not d.has("dica_q"): d["dica_q"] = q
	if modo == "giro":  # vitrine: pedestal parado e a moldura girando pelo pino, uma posição a cada 0,8 s (sem ilusão)
		if q == 30: c._ilusao_feita = true; c.jogador.global_position.x = c.M1.x - 90
		if q > 40 and q % 24 == 0:
			var n: int = (q - 40) / 24
			if n <= 6: c.girar(0, false)
			elif n <= 12: c.girar(1, false)
			else: print("RESULTADO giro: 12 giros, estados ", c.estado); return true
		return false
	match f:
		0:
			if c.get("hud") != null and q > 25: _cap("g1_entrada"); f = 1
		1:  # (antes) 2º espelho primeiro, às cegas
			if modo == "antes":
				if _ir(c, c.M2.x + 10):
					if q % 15 == 0:
						if c.estado[1] != c.certo[1]: _girar()
						else: f = 2
			else: f = 2
		2:  # 1º espelho até a luz chegar ao 2º
			if _ir(c, c.M1.x + 15) and q % 15 == 0:
				if modo == "remap" and not d.has("e"):
					var e0: int = c.estado[0]; _tecla(KEY_E); d["e"] = true; d["e_girou"] = c.estado[0] != e0
				if c.trajeto()[1] == "": 
					if modo == "remap": _tecla(KEY_F)
					else: _girar()
				else: d["m2_q"] = q; d["m1_certo"] = c.estado[0]; d["m2_antes"] = c.estado[1]; _cap("g2_m2_aceso"); f = 3; marca = q
		3:  # espera a ilusão
			if modo == "antes":
				if c.resolvido: f = 6; marca = q
				elif q > marca + 30: f = 5
				return false
			if modo == "remap": print("RESULTADO remap: tecla=%s | E girou=%s | F levou a luz ao 2º=%s" % [Controles.tecla("interagir"), d.e_girou, c.m2_aceso]); return true
			if is_instance_valid(c.ilusao) and not d.has("ilusao_q"): d["ilusao_q"] = q; d["espera_s"] = (q - d.m2_q) / 30.0
			if d.has("ilusao_q"):
				var il = c.ilusao
				if is_instance_valid(il) and il.fase == "aviso" and not d.has("aviso"): d["aviso"] = q; _cap("g3_aviso")
				if modo == "interromper" and d.has("aviso") and q > d.aviso + 8:
					c.jogador.get_node("Visual").scale.x = 1.0
					if q % 4 == 0: Input.action_press("atacar")
					else: Input.action_release("atacar")
				if modo == "interromper" and c.ilusao_desfeitas > 0 and not d.has("fim_il"):
					Input.action_release("atacar"); d["fim_il"] = q; d["no_lugar"] = c._no_lugar > 0.0; d["m1_depois"] = c.estado[0]; d["luz"] = c.trajeto()[1]; _cap("g4_interrompida"); f = 5; marca = q
				if modo in ["desalinhar", "demorar"] and c.ilusao_golpes > 0 and not d.has("fim_il"):
					d["fim_il"] = q; d["m1_depois"] = c.estado[0]; d["m2_depois"] = c.estado[1]; d["luz"] = c.trajeto()[1]; d["aviso_s"] = (q - d.aviso) / 30.0
					d["marca_peca"] = c._desalinhado > 0.0; f = 4; marca = q
			if q > 900: print("RESULTADO %s: a ilusão não apareceu" % modo); return true
		4:  # desalinhado: mostra e corrige
			if q == marca + 6: _cap("g5_desalinhado")
			var espera: int = 300 if modo == "demorar" else 30
			if q == marca + espera - 1: d["marca_antes_corrigir"] = c._desalinhado > 0.0
			if q > marca + espera and q % 15 == 0:
				if c.trajeto()[1] == "": _girar()
				else: d["corrigiu"] = q; d["giros_corrigir"] = c.giros; d["dica_s"] = (d.dica_q - marca) / 30.0 if d.has("dica_q") else -1.0; f = 5; marca = q
		5:  # 2º espelho até o disco
			if _ir(c, c.M2.x + 10) and q % 15 == 0:
				if c.resolvido or c._carga >= 0.0: f = 6; marca = q
				else: _girar()
		6:  # porta aberta → Santuário
			if q == marca + 30: _cap("g6_porta"); d["legenda"] = c._legenda.text; d["obj"] = c.hud.objetivo
			if q > marca + 30 and nome.ends_with("sala_espelhos.tscn"): _ir(c, 1200)
			if nome.ends_with("chefe_afrodite.tscn") and not d.has("sant"): d["sant"] = q
			if d.has("sant") and q > d.sant + 20:
				Input.action_release("mover_direita")
				var e = root.get_node("/root/EstadoTeste")
				match modo:
					"interromper": print("RESULTADO interromper: ilusão %.1f s depois de acertar o 2º | 1º espelho antes=%d depois=%d | luz depois='%s' | marca NO LUGAR na peça=%s | porta='%s' | santuário=true | salvo sala=%s" % [d.espera_s, d.m1_certo, d.m1_depois, d.luz, d.no_lugar, d.legenda, e.sala_espelhos])
					"desalinhar", "demorar": print("RESULTADO %s: aviso %.1f s | 1º espelho %d → %d | 2º preservado=%s | luz logo depois='%s' | marca DESALINHADO na peça=%s (ainda antes de corrigir=%s) | dica de correção aos %.1f s (-1 = não apareceu) | corrigiu=%s | porta='%s' | santuário=true" % [modo, d.aviso_s, d.m1_certo, d.m1_depois, d.m2_depois == d.m2_antes, d.luz, d.marca_peca, d.get("marca_antes_corrigir"), d.dica_s, d.has("corrigiu"), d.legenda])
					"antes": print("RESULTADO antes: ilusão apareceu=%s | porta='%s' | santuário=true" % [d.has("ilusao_q"), d.legenda])
				return true
	if q == 2999: print("RESULTADO %s: parou na etapa %d (%s)" % [modo, f, nome.get_file()])
	return q > 3000
