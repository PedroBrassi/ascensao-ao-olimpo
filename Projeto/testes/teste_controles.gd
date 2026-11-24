extends SceneTree
## Testes das teclas configuráveis. Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_controles.gd -- <passo1|passo2>
## passo1: redefine (atacar=L, depois atacar=K → troca com a bênção, pausa=P), confere ataque e pausa com as teclas novas.
## passo2 (nova execução): confere que as teclas foram carregadas do arquivo e restaura o padrão.
var passo := ""; var t := 0.0; var f := 0; var ok := true
func _initialize() -> void: passo = OS.get_cmdline_user_args()[0]
func _tecla(code: int, apertar: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = apertar; Input.parse_input_event(e)
func _process(dt: float) -> bool:
	t += dt
	if f == 0:
		f = 1
		if passo == "passo1":
			Controles.restaurar_padrao()
			print("antes: ", Controles.resumo())
			Controles.definir("atacar", KEY_L)
			var troca := Controles.definir("atacar", KEY_K)
			Controles.definir("pausa", KEY_P)
			print("depois: ", Controles.resumo(), " | troca com: ", troca)
			change_scene_to_file("res://cenas/chefes/chefe_ares.tscn")
		else:
			print("carregado do arquivo: ", Controles.resumo())
			Controles.restaurar_padrao(); print("restaurado: ", Controles.resumo()); return true
		return false
	var sc = current_scene
	if sc == null or not ("jogador" in sc) or sc.jogador == null: return false
	if f == 1 and t > 0.5: _tecla(KEY_K, true); f = 2
	elif f == 2 and t > 0.55: _tecla(KEY_K, false); print("ataque com K (nova tecla de atacar): golpes = ", sc.jogador.get_node("Ataque").golpes); f = 3
	elif f == 3 and t > 1.0: _tecla(KEY_P, true); f = 4
	elif f == 4 and t > 1.1: _tecla(KEY_P, false); print("pausa com P: pausado = ", paused); return true
	return t > 5
