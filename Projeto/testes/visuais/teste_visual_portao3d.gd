extends SceneTree
## Prévia isolada do portão 3D sobre o fundo dos Portões: fechado → abrir() → aberto (capturas por etapa).
## Uso: xvfb-run … -s res://testes/visuais/teste_visual_portao3d.gd -- <pasta> [portao|antecamara]
var t := 0.0; var saida := ""; var p: Node2D; var caps := {}; var marcas := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0]; DirAccess.make_dir_recursive_absolute(saida)
	var modelo: String = a[1] if a.size() > 1 else "portao"
	var r := Node2D.new(); root.add_child(r)
	for n in (["entrada_ceu", "entrada_meio"] if modelo == "portao" else ["antecamara_fundo"]):
		var s := Sprite2D.new(); s.texture = load("res://assets/cenario/ares/%s.png" % n); s.centered = false; r.add_child(s)
	p = Node2D.new(); p.set_script(load("res://scripts/portao_ares_3d.gd")); p.modelo = modelo
	p.position = Vector2(1150, 574) if modelo == "portao" else Vector2(1170, 574); r.add_child(p)
	p.passagem_livre.connect(func(): marcas["livre"] = t)
func _cap(n: String) -> void:
	if caps.has(n): return
	caps[n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _process(dt: float) -> bool:
	t += dt
	if t > 1.0: _cap("1_fechado")
	if t > 1.2 and not marcas.has("abriu"): marcas["abriu"] = t; p.abrir()
	if t > 1.75: _cap("2_destravado")
	if t > 2.4: _cap("3_tensao")
	if t > 3.6: _cap("4_subindo")
	if t > 6.5: _cap("5_aberto"); print("RESULTADO livre aos %.2f s após abrir (altura %.0f px)" % [marcas.get("livre", -1.0) - marcas.abriu, p.altura_livre_px()]); return true
	return false
