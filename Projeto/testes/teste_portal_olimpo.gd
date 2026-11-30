extends SceneTree
## Portal do Olimpo (Subida): o herói chega ao patamar e anda para o portal segurando a tecla de andar.
## Confere: fechado no início (parede no vão segura o herói); abre sozinho ao chegar ao patamar; a passagem só libera
## quando a folga visível embaixo da grade passa da altura do herói; o herói atravessa e a arena de Zeus carrega.
## Uso: godot [--headless] --fixed-fps 30|60 --path Projeto -s res://testes/teste_portal_olimpo.gd -- <passagem|menu> [pasta p/ capturas]
##   menu: no meio da abertura sai pelo menu; "Continuar" volta à Subida com o portal fechado; anda até ele e atravessa.
var modo := ""; var pasta := ""; var q := 0; var t := 0.0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; pasta = a[1] if a.size() > 1 else ""
	if pasta != "": DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if pasta != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n])
func _a(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 4; e.fase_id = "zeus"; e.dificuldade = 0; e.salvar()
		change_scene_to_file("res://cenas/areas/subida_olimpo.tscn"); return false
	var c := current_scene
	if c == null: return false
	if t > 60.0: print("RESULTADO %s: tempo esgotado %s" % [modo, d]); return true
	var n: String = c.scene_file_path.get_file()
	if n == "menu_inicial.tscn":
		if not d.has("menu_t"): d["menu_t"] = t
		if t > d.menu_t + 0.6 and not d.has("cont"): d["cont"] = true; c.continuar()
		return false
	if n == "chefe_zeus.tscn":
		_a("mover_direita", false)
		print("RESULTADO %s (%s FPS): fechado no início=%s | parede segurou o herói em x=%s (vão começa em %.0f) | abriu ao chegar=%s | passagem livre com folga %s px (herói 146 px) aos %s s da abertura | atravessou → %s | retomada=%s" % [
			modo, OS.get_environment("FPS"), d.get("fechado"), d.get("x_parede", "-"), d.get("vao_x", -1.0), d.get("abriu"), d.get("folga_livre", "-"), d.get("t_livre", "-"), n, d.get("retomada", "-")])
		return true
	if n != "subida_olimpo.tscn" or c.get("portal") == null or c.jogador == null: return false
	var j = c.jogador; var p = c.portal
	if not d.has("inicio_" + str(d.get("cont", false))):
		d["inicio_" + str(d.get("cont", false))] = t
		if d.has("cont"): d["retomada"] = "subida, portal estado=%d folga=%.0f" % [p.estado, p.folga_px()]
		else: d["fechado"] = p.estado == 0 and p.folga_px() == 0.0
		d["vao_x"] = p.vao_tela().position.x
		j.global_position = Vector2(960.0, c.CAMINHO[2].y - 4.0); j.velocity = Vector2.ZERO; j._protecao = 0.0
		d.erase("t_abre")
		return false
	if t < d["inicio_" + str(d.get("cont", false))] + 0.4: _cap("01_fechado"); return false
	_a("mover_direita", true)
	if p.estado >= 1 and not d.has("t_abre"): d["t_abre"] = t; d["abriu"] = true
	if d.has("t_abre"):
		if t > d.t_abre + 0.9: _cap("02_abrindo")
		if t > d.t_abre + 1.7: _cap("03_abrindo_b")
		if modo == "menu" and not d.has("cont") and t > d.t_abre + 1.2: change_scene_to_file("res://cenas/menu_inicial.tscn"); return false
	if not p.livre(): d["x_parede"] = "%.0f" % j.global_position.x
	elif not d.has("t_livre"): d["t_livre"] = "%.2f" % (t - d.get("t_abre", t)); d["folga_livre"] = "%.0f" % p.folga_px(); _cap("04_livre")
	if c._saindo: _cap("05_atravessando")
	return false
