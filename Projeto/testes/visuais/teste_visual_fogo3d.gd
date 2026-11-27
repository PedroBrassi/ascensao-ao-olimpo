extends SceneTree
## Prévia isolada da muralha 3D sobre o fundo dos Portões: loop, abertura (projétil fictício cruzando) e apagar.
## Uso: xvfb-run … godot --rendering-driver opengl3 --path Projeto -s res://testes/visuais/teste_visual_fogo3d.gd -- <pasta>
var t := 0.0; var saida := ""; var m: Node2D; var b: Node2D; var caps := {}; var orb: Node2D
func _initialize() -> void:
	saida = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(saida)
	var r := Node2D.new(); root.add_child(r)
	for n in ["entrada_ceu", "entrada_meio"]:
		var s := Sprite2D.new(); s.texture = load("res://assets/cenario/ares/%s.png" % n); s.centered = false; r.add_child(s)
	m = Node2D.new(); m.set_script(load("res://scripts/muralha_fogo_3d.gd")); m.position = Vector2(640, 574); r.add_child(m)
	b = Node2D.new(); b.set_script(load("res://scripts/muralha_fogo_3d.gd")); b.modo = "braseiro"; b.brilho = 0.6; b.position = Vector2(345, 420); r.add_child(b)
	orb = Node2D.new(); orb.set_script(load("res://testes/visuais/_orbe.gd")); orb.position = Vector2(-100, 479); r.add_child(orb)
func _cap(n: String) -> void:
	if caps.has(n): return
	caps[n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _process(dt: float) -> bool:
	t += dt
	if t > 1.5: _cap("1_loop")
	if t > 2.0 and t < 3.0:
		orb.position.x = lerpf(440, 840, (t - 2.0) / 0.6)
		var dx: float = orb.position.x - m.position.x
		if absf(dx) < 90: m.furo_em(orb.position - m.position)
		if absf(dx) < 6: _cap("2_furo")
	if t > 2.55: _cap("3_fechando")
	if t > 3.2 and t < 3.3: m.apagar()
	if t > 4.3: _cap("4_apagando")
	if t > 6.5: _cap("5_brasas"); return true
	return false
