extends SceneTree
## Auditoria das entradas e retornos do herói. Uma cena por execução:
##   godot --headless --fixed-fps 30 --path Projeto -s res://testes/auditoria_entradas.gd -- <cena> <essencia> <fase_id> <entrada_pendente|-> [retorno]
## Mede a folga entre os pés (origem do CharacterBody = base da colisão) e a superfície abaixo (raio na camada 1):
##   AUD <cena> <modo> f0=<folga no 1º quadro> f1=<folga após 1 s> queda=<deslocamento até assentar> fisica=<ligada em 1 s>
## modo "retorno": depois de assentar, chama reaparecer() (o mesmo caminho da queda num vão) e mede de novo.
var q := 0; var t := 0.0; var a: PackedStringArray; var d := {}; var held := {}

func _initialize() -> void:
	a = OS.get_cmdline_user_args()

func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)

func _folga(j) -> float:
	var sp: PhysicsDirectSpaceState2D = j.get_world_2d().direct_space_state
	var p := PhysicsRayQueryParameters2D.create(j.global_position + Vector2(0, -20), j.global_position + Vector2(0, 600), 1, [j.get_rid()])
	var r := sp.intersect_ray(p)
	if r.is_empty(): return INF
	return r.position.y - j.global_position.y - j.get_node("Visual").position.y   # folga dos pés do sprite

func _process(dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = int(a[1]); e.fase_id = a[2]
		e.entrada_pendente = "" if a[3] == "-" else a[3]
		if int(a[1]) >= 2: e.corrente_estige = true
		change_scene_to_file("res://cenas/" + a[0] + ".tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with(a[0] + ".tscn"): return q > 300
	var j = c.get("jogador")
	if j == null or not is_instance_valid(j) or not j.is_inside_tree(): return q > 300
	t += dt
	var modo: String = ("continuar" if a[3] == "-" else "entrada") if a.size() < 5 else "retorno"
	# o diálogo inicial segue sozinho (como quem lê), sem mover o herói
	for dl in c.find_children("*", "CanvasLayer", true, false).filter(func(x): return x.has_method("completo") and x.get("ativo") == true):
		if dl.completo() and q % 25 == 0: _acao("ui_accept", true); d["solta"] = q + 2
	if d.has("solta") and q >= d.solta: _acao("ui_accept", false); d.erase("solta")
	if not d.has("f0"): d["f0"] = _folga(j); d["y0"] = j.global_position.y
	if modo == "retorno":
		if t > 1.5 and not d.has("re"):
			d["re"] = true; j.global_position.y = 2000.0; j.reaparecer(); d["f0"] = _folga(j); d["y0"] = j.global_position.y; d["tr"] = t
		if d.has("tr") and t > d.tr + 1.0 and not d.has("fim"):
			d["fim"] = true
			print("AUD %s retorno f0=%.1f f1=%.1f queda=%.1f fisica=%s" % [a[0], d.f0, _folga(j), j.global_position.y - d.y0, j.is_physics_processing()])
			return true
		return t > 8.0
	if t > 1.0 and not d.has("fim"):
		d["fim"] = true
		print("AUD %s %s f0=%.1f f1=%.1f queda=%.1f fisica=%s" % [a[0], modo, d.f0, _folga(j), j.global_position.y - d.y0, j.is_physics_processing()])
		return true
	return t > 8.0
