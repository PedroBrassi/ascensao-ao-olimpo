extends SceneTree
## Páginas do epílogo com as ilustrações novas (v14b), na moldura real da história (texto, nome de quem fala, dica).
## Uso (xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_epilogo_paginas.gd -- <pasta> <cronos|romper|entregar>
var pasta := ""; var modo := ""; var q := 0; var t := 0.0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); pasta = a[0]; modo = a[1]; DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	if not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n)
func _process(dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 5
		change_scene_to_file("res://cenas/historia/epilogo.tscn"); return false
	var c := current_scene
	if c == null or c.get("fase_escolha") == null: return q > 300
	t += dt
	match modo:
		"cronos":
			if t > 0.8 and not d.has("i"): d["i"] = true; c.fase_escolha = ""; c._escolhas.hide(); c.indice = 0; c._texto.visible_ratio = 1.0; c._avancar()
			if t > 7.5: _cap("e2_cronos_pagina"); return true
		"romper", "entregar":
			if t > 0.8 and not d.has("dec"): d["dec"] = true; c._decidir(modo)
			if t > 10.0 and not d.has("p1"): d["p1"] = true; _cap("%s_pagina_1" % modo); c._texto.visible_ratio = 1.0; c._avancar()
			if t > 17.0: _cap("%s_pagina_2" % modo); return true
	return t > 30.0
