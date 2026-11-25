extends SceneTree
## Final da jornada: chegada ao trono (título + feixe), fúria (clarão, rugido, pose), vitória (queda, tempestade
## enfraquecendo, selo) → jornada concluída salva → epílogo → escolha (romper|entregar) → menu →
## "Rever o final" reabre o epílogo. Uso: godot --fixed-fps 30 --path Projeto -s res://testes/teste_zeus_final.gd -- <romper|entregar> [pasta]
var q := 0; var ramo := "romper"; var saida := ""; var etapa := 0; var marca := 0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); ramo = a[0] if a.size() > 0 else "romper"; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)

func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _process(_dt: float) -> bool:
	q += 1
	if q == 1:
		root.get_node("/root/EstadoTeste").entrada_pendente = "trono_zeus"
		change_scene_to_file("res://cenas/chefes/chefe_zeus.tscn"); return false
	var c := current_scene
	if c == null: return false
	var e = root.get_node("/root/EstadoTeste")
	match etapa:
		0:
			if not ("chefe" in c) or c.chefe == null: return false
			c.jogador._protecao = 5.0
			if q == 12: _cap("01_chegada_titulo")
			if q == 75: _cap("02_trono_focal")
			if q >= 80 and c.chefe.fase == 0 and etapa == 0:  # a fúria começa com Zeus em guarda (vê-se a postura)
				var h = c.chefe; h._protecao = 0.0; h.vida = h.vida_maxima / 2 + 1; h.receber_dano(1); marca = q; d["furioso"] = h._furioso
				etapa = 1
		1:
			if q == marca + 4: _cap("03_furia_clarao")
			if q == marca + 22: _cap("04_furia_pose"); d["pose_furia"] = String(c.chefe.sprite.animation)
			if q == marca + 60: _cap("05_tempestade_furiosa")
			if q == marca + 70:
				var h = c.chefe; h._protecao = 0.0; h.vida = 1; h.receber_dano(1); marca = q; etapa = 2
		2:
			if q == marca + 15: _cap("06_queda_zeus")
			if q == marca + 50: _cap("07_tempestade_enfraquece")
			if c.resultado == "vitoria" and q == marca + 150:
				_cap("08_selo"); d["jornada"] = e.jornada_concluida
				var f := FileAccess.open("user://progresso_v1.json", FileAccess.READ)
				if f == null: f = FileAccess.open(OS.get_user_data_dir() + "/progresso_v1.json", FileAccess.READ)
				d["salvo"] = f != null and JSON.parse_string(f.get_as_text()).get("jornada_concluida", false)
				c._continuar(); etapa = 3; marca = q
		3:
			if c.scene_file_path.ends_with("epilogo.tscn"):
				if not d.has("epi"): d["epi"] = q; _cap("09_epilogo")
				if q == d["epi"] + 20: c._pular()
				if c._escolhas.visible and not d.has("escolheu"):
					d["escolheu"] = true; _cap("10_escolha")
					c._escolhas.get_child(0 if ramo == "entregar" else 1).pressed.emit()
				if d.has("escolheu") and q % 20 == 0:
					if not d.has("pag_final") and q > 0: pass
					c._avancar()
				if d.has("escolheu") and c.indice == c.paginas.size() - 1 and not d.has("cap_final"): d["cap_final"] = 1; _cap("10b_final_" + ramo)
			elif c.scene_file_path.ends_with("menu_inicial.tscn"):
				if not d.has("menu"): d["menu"] = q; d["ramo"] = e.ramo_final
				if q == d["menu"] + 30:
					_cap("11_menu")
					d["continuar_txt"] = c.get_node("Continuar").text; d["sem_creditos"] = not c.has_node("Creditos")
					c.continuar(); etapa = 4; marca = q
		4:
			if q == marca + 30:
				print("RESULTADO final: fúria=%s pose=%s | jornada concluída=%s (salvo no arquivo=%s) | epílogo → escolha '%s' → volta ao menu (sem créditos=%s) | botão do menu='%s' → reabre %s" % [d.get("furioso"), d.get("pose_furia"), d.get("jornada"), d.get("salvo"), d.get("ramo"), d.get("sem_creditos"), d.get("continuar_txt"), c.scene_file_path])
				return true
	return q > 3000
