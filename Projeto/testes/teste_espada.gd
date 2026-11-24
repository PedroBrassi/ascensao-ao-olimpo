extends SceneTree
## Ataque de espada na arena de Ares: três resultados no mesmo enquadramento, para os dois lados.
## vazio (Ares longe), bloqueio (Ares de frente, em guarda), acerto (Ares na recuperação = guarda aberta).
## Confere: pose de contato (quadros 8–10) dentro da janela de acerto; resultado detectado; dano/alcance inalterados.
## Uso: godot --fixed-fps 30 --path Projeto -s res://testes/teste_espada.gd -- [pasta]
var q := 0; var saida := ""; var c: Node; var h: Node; var j: Node
var casos := [["vazio", 1.0], ["bloqueio", 1.0], ["acerto", 1.0], ["vazio", -1.0], ["bloqueio", -1.0], ["acerto", -1.0]]
var i_caso := 0; var marca := 0; var res := []; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0] if a.size() > 0 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/chefes/chefe_ares.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _process(_dt: float) -> bool:
	q += 1; c = current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return false
	h = c.chefe; j = c.jogador
	if q < 20: return false
	if i_caso >= casos.size():
		for r in res: print("RESULTADO espada: ", r)
		return true
	var caso: String = casos[i_caso][0]; var lado: float = casos[i_caso][1]
	var t := q - marca
	if marca == 0 or t == 0: marca = q; t = 0
	# encena: herói em x 560 (lado +1) ou 720 (lado −1); Ares a 130 px à frente (ou longe no vazio)
	var jx: float = 560.0 if lado > 0 else 720.0
	var hx: float = jx + lado * (130.0 if caso != "vazio" else 420.0)
	h.global_position.x = hx; h.velocity = Vector2.ZERO; h.lado = -lado; h.tempo = 5.0
	h.fase = 3 if caso == "acerto" else 0
	if t < 8: j.global_position.x = jx; j.velocity = Vector2.ZERO; j.get_node("Visual").scale.x = lado
	j._protecao = 1.0
	var at = j.get_node("Ataque"); var spr = j.get_node("Visual/Sprite")
	if t == 8: d = {"vida0": h.vida, "golpe_quadros": []}; h._protecao = 0.0; _acao("atacar", true)
	if t == 9: _acao("atacar", false)
	if at.fase == 2: d["golpe_quadros"].append(spr.frame)
	if at.fase == 2 and not d.has("cap"): d["cap"] = 1
	if at.fase == 2 and at.tempo_restante < at.duracao * 0.5 and not d.has("cap_c"): d["cap_c"] = 1; _cap("%d_%s_%s_contato" % [i_caso, caso, "dir" if lado > 0 else "esq"])
	if at.fase == 3 and not d.has("cap_e"): d["cap_e"] = 1; d["res"] = at.get("resultado")
	if d.has("cap_e") and not d.has("cap_e2") and at.recuperacao - at.tempo_restante > 0.06: d["cap_e2"] = 1; _cap("%d_%s_%s_efeito" % [i_caso, caso, "dir" if lado > 0 else "esq"])
	if t == 40:
		res.append("%s lado %s → resultado '%s' | quadros na janela %s | vida Ares %d → %d" % [caso, "dir" if lado > 0 else "esq", d.get("res", at.get("resultado")), str(d.get("golpe_quadros")), d.vida0, h.vida])
		h.vida = h.vida_maxima; i_caso += 1; marca = 0
	return q > 2000
