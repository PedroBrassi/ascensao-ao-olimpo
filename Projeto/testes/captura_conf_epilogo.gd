extends SceneTree
## Confirmação do epílogo ("Entregar as cinco essências a Cronos?") navegada só pelo teclado, capturada da janela
## inteira (para ver a proporção real: 16:9 ou 4:3 com faixas). Imprime o foco em cada passo.
## Uso (xvfb): godot --fixed-fps 30 --resolution 1024x768 --path Projeto -s res://testes/captura_conf_epilogo.gd -- <pasta> <rotulo>
var pasta := ""; var rot := ""; var q := 0; var s := 0.0; var d := {}; var held := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); pasta = a[0]; rot = a[1]; DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if d.has("cap_" + n): return
	d["cap_" + n] = true
	var img: Image = DisplayServer.screen_get_image(DisplayServer.window_get_current_screen())
	if img == null or img.is_empty(): img = root.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [pasta, rot, n]); print("CAP ", n, " ", img.get_size())
func _tecla(k: Key) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _foco() -> String:
	var f := root.gui_get_focus_owner()
	return f.text if f is Button else str(f)
func _process(dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 5
		change_scene_to_file("res://cenas/historia/epilogo.tscn"); return false
	var c := current_scene
	if c == null or c.get("fase_escolha") == null: return q > 300
	s += dt
	if s > 2.0 and not d.has("esc"): d["esc"] = true; c._texto.visible_ratio = 1.0; c._mostrar_escolha()
	if s > 2.6 and not d.has("l"): d["l"] = true; _tecla(KEY_LEFT); print("FOCO escolha=", _foco())
	if s > 3.0 and not d.has("ent"): d["ent"] = true; print("FOCO antes de Enter=", _foco()); _tecla(KEY_ENTER)
	if s > 3.8 and not d.has("v"): d["v"] = true; print("FOCO confirmação=", _foco(), " fase=", c.fase_escolha); _cap("1_foco_voltar")
	if s > 4.0 and not d.has("e"): d["e"] = true; _tecla(KEY_LEFT)
	if s > 4.4 and not d.has("e2"): d["e2"] = true; print("FOCO após ←=", _foco()); _cap("2_foco_entregar")
	if s > 4.6 and not d.has("r"): d["r"] = true; _tecla(KEY_RIGHT)
	if s > 5.0 and not d.has("r2"): d["r2"] = true; print("FOCO após →=", _foco())
	if s > 5.2 and not d.has("x"): d["x"] = true; _tecla(KEY_ESCAPE)
	if s > 5.8: print("FOCO após Esc=", _foco(), " fase=", c.fase_escolha); return true
	return false
