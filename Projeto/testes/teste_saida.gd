extends SceneTree
## Saída normal do jogo: abre o menu (música tocando), espera e aperta "Sair" (Audio.sair). Com --verbose, o log não
## deve listar instâncias vazadas nem recursos em uso. Uso: godot --path Projeto -s res://testes/teste_saida.gd --verbose
var q := 0
func _initialize() -> void: pass
func _process(_d: float) -> bool:
	q += 1
	if q == 2: change_scene_to_file("res://cenas/menu_inicial.tscn")
	if q == 120: current_scene.get_node("Sair").pressed.emit(); print("SAIR apertado")
	return false
