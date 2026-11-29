extends SceneTree
## Prévia da forma do herói no Abismo de Atlântida (câmera do jogo, Poseidon parado ao fundo): anda para a direita,
## vira e anda para a esquerda, pula e ataca para os dois lados. Salva um quadro de cada ação e o x do herói (JSON).
## Uso: [REFORMA_V001=1] [REFORMA_BRILHO=0.3] godot --rendering-driver opengl3 --resolution 1280x720 --path Projeto
##      -s res://testes/captura_formas_v001.gd -- <mortal|hades> <pasta>
var forma := ""; var saida := ""; var q := 0; var t := 0.0; var d := {}; var info := {}
const ROTEIRO := [["andar_dir", 0.0, 0.9], ["andar_esq", 0.9, 1.9], ["pulo_esq", 1.9, 2.6], ["ataque_esq", 2.6, 3.4], ["vira_dir", 3.4, 3.7], ["ataque_dir", 3.7, 4.5], ["parado_dir", 4.5, 5.2]]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); forma = a[0]; saida = a[1]
	DirAccess.make_dir_recursive_absolute(saida)
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _process(dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if q == 1:
		e.limpar(); e.fase_essencia = 3 if forma == "hades" else 0; e.fase_id = "poseidon"
		change_scene_to_file("res://cenas/chefes/chefe_poseidon.tscn"); return false
	var c := current_scene
	if c == null or not ("chefe" in c) or c.chefe == null or c.get("jogador") == null: return false
	var j = c.jogador; var h = c.chefe
	h.process_mode = Node.PROCESS_MODE_DISABLED   # Poseidon parado: só a forma do herói importa aqui
	if not d.has("ini"): d["ini"] = true; j.global_position.x = 560.0; return false
	t += dt
	var etapa := ""
	for r in ROTEIRO:
		if t >= r[1] and t < r[2]: etapa = r[0]
	_acao("mover_direita", etapa in ["andar_dir", "vira_dir"]); _acao("mover_esquerda", etapa in ["andar_esq", "pulo_esq"] and t < 2.2)
	if etapa == "pulo_esq" and not d.has("pulou"): d["pulou"] = true; _acao("pular", true)
	if etapa == "ataque_esq" and not d.has("at1"): d["at1"] = q; _acao("atacar", true)
	if etapa == "ataque_dir" and not d.has("at2"): d["at2"] = q; _acao("atacar", true)
	if d.has("at1") and q == d.at1 + 2: _acao("atacar", false)
	if d.has("at2") and q == d.at2 + 2: _acao("atacar", false)
	if d.has("pulou") and t > 2.3: _acao("pular", false)
	for r in ROTEIRO:   # um quadro no meio de cada ação (no ataque, no quadro de contato)
		var meio: float = r[1] + (r[2] - r[1]) * (0.35 if r[0].begins_with("ataque") else 0.55)
		if t >= meio and not info.has(r[0]):
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [saida, forma, r[0]])
			info[r[0]] = [j.global_position.x, j.global_position.y, signf(j.get_node("Visual").scale.x)]
	if t > 5.3:
		var fa := FileAccess.open("%s/%s.json" % [saida, forma], FileAccess.WRITE); fa.store_string(JSON.stringify(info)); fa.close()
		print("FORMAS ", forma, " ", info.keys().size(), " quadros | sprite=", j.get_node("Visual/Sprite").sprite_frames.resource_path)
		return true
	return false
