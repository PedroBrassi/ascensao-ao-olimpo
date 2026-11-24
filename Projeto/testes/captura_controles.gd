extends SceneTree
## Captura a tela de controles: no menu (normal e esperando tecla) e na pausa de uma fase.
var t := 0.0; var f := 0; var dir := ""
func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(dir)
	change_scene_to_file("res://cenas/menu_inicial.tscn")
func _foto(n: String) -> void: root.get_texture().get_image().save_png(dir + "/" + n + ".png")
func _tela() -> Node: return root.find_child("TelaControles", true, false)
func _process(dt: float) -> bool:
	t += dt
	if f == 0 and t > 1.0: _foto("menu"); current_scene.get_node("BotaoControles").pressed.emit(); f = 1
	elif f == 1 and t > 1.6:
		_foto("controles"); var b := _tela().find_children("*", "Button", true, false); b[3].pressed.emit(); f = 2
	elif f == 2 and t > 2.0:
		_foto("esperando_tecla"); _tecla(KEY_J); f = 3
	elif f == 3 and t > 2.4:
		_foto("troca"); Controles.restaurar_padrao(); change_scene_to_file("res://cenas/chefes/chefe_ares.tscn"); f = 4
	elif f == 4 and t > 4.0: _tecla(KEY_ESCAPE); f = 5
	elif f == 5 and t > 4.4:
		_foto("pausa")
		for b in root.find_children("*", "Button", true, false):
			if b.text == "Controles": b.pressed.emit(); break
		f = 6
	elif f == 6 and t > 5.0: _foto("pausa_controles"); return true
	return t > 12
func _tecla(c: int) -> void:
	var e := InputEventKey.new(); e.keycode = c; e.physical_keycode = c; e.pressed = true; Input.parse_input_event(e)
