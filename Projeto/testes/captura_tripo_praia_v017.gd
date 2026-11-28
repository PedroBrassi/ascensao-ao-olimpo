extends SceneTree
## Captura de revisão dos modelos provisórios do Tripo (v017) na praia das Ruínas Alagadas (área 07): blocos da
## passagem da onda e destroços. Quadros aos 3,0 s ("praia") e 4,4 s ("crista"), herói parado em x 420.
## Uso: [TRIPO_V017=1] godot --rendering-driver opengl3 --resolution 1280x720 --path Projeto -s res://testes/captura_tripo_praia_v017.gd -- <pasta> <prefixo>
var q := 0; var saida := ""; var pref := ""; var feitos := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0]; pref = a[1] if a.size() > 1 else "x"
	DirAccess.make_dir_recursive_absolute(saida)
	var e = root.get_node("EstadoTeste"); e.onda_praia = false; e.fase_essencia = 3
	change_scene_to_file("res://cenas/areas/area07_poseidon.tscn")
func _cap(n: String) -> void:
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [saida, pref, n]); feitos[n] = true
func _process(_dt: float) -> bool:
	q += 1
	var c := current_scene
	if c == null or c.get("jogador") == null: return false
	var j = c.jogador; j._protecao = 0.0
	if q < 20: j.global_position.x = 420.0
	if q == 90: _cap("praia")
	if q == 132: _cap("crista")
	if q > 140: print("CAPTURAS ", feitos.keys()); return true
	return false
