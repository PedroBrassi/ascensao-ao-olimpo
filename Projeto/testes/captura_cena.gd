extends SceneTree
## Capturas de uma cena para revisão visual (precisa de janela: xvfb). Uso:
## godot --path Projeto -s res://testes/captura_cena.gd -- <cena.tscn> <pasta> <t1,t2,...> [essencia] [x,y do herói]
## Com a essência 4 (padrão) o herói tem o Salto da Maré e a forma de Poseidon. O herói fica parado (protegido).
var cena := ""; var pasta := ""; var tempos: Array = []; var t := 0.0; var q := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); cena = a[0]; pasta = a[1]
	for s in a[2].split(","): tempos.append(float(s))
	DirAccess.make_dir_recursive_absolute(pasta)
var ess := 4
func _process(dt: float) -> bool:
	q += 1; t += dt
	if q == 1:
		var a := OS.get_cmdline_user_args(); var e = root.get_node("/root/EstadoTeste")
		e.limpar(); e.fase_essencia = int(a[3]) if a.size() > 3 else 4; e.fase_id = "zeus"
		change_scene_to_file(cena); t = 0.0; return false
	var c := current_scene
	if c and c.get("jogador") != null and c.jogador:
		c.jogador._protecao = 1.0
		var a := OS.get_cmdline_user_args()
		if a.size() > 4 and t < 0.5:   # [x,y] do herói
			var xy := a[4].split(","); c.jogador.global_position = Vector2(float(xy[0]), float(xy[1])); c.jogador.velocity = Vector2.ZERO
	if not tempos.is_empty() and t >= tempos[0]:
		root.get_texture().get_image().save_png("%s/t%05.2f.png" % [pasta, tempos[0]]); tempos.pop_front()
	return tempos.is_empty()
