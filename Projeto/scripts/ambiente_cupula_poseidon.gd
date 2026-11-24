extends Node2D
## Cúpula de Atlântida (arena de Poseidon): agora estamos DENTRO da água — raios de luz filtrados descendo da cúpula
## (somem antes da faixa de combate, para a crista da onda não sumir no brilho), cáustica na piscina/chão, bolhas
## subindo, partículas em suspensão e bordas mais escuras que fecham o quadro. O pilar de luz central é atenuado
## na faixa de combate (`atenuar` na cena).
const TELA := Vector2(1280, 720)
var _t := 0.0
var _bolhas: Array = []
var _neve: Array = []

func _ready() -> void:
	z_index = -8
	var raios := ColorRect.new(); raios.size = TELA; raios.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/raios_agua.gdshader"); m.set_shader_parameter("limite_y", 0.66); m.set_shader_parameter("forca", 2.4); raios.material = m
	add_child(raios)
	# cáustica: filha do chão (desenhada logo depois do piso, antes dos personagens)
	for s in get_parent().find_children("*", "Sprite2D", true, false):
		if s.texture and s.texture.resource_path.ends_with("poseidon/piso.png"):
			var c := ColorRect.new(); c.position = Vector2(10, -30); c.size = Vector2(900, 90); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mc := ShaderMaterial.new(); mc.shader = load("res://shaders/raios_agua.gdshader"); mc.set_shader_parameter("causticas", 1.0); c.material = mc
			s.get_parent().add_child(c); break
		if s.texture and s.texture.resource_path.ends_with("area08_L1_fundo.png"):
			var mf := ShaderMaterial.new(); mf.shader = load("res://shaders/mar_vivo.gdshader")
			mf.set_shader_parameter("forca", 0.35); mf.set_shader_parameter("escurecer", 0.1); mf.set_shader_parameter("tingir", Vector4(0.12, 0.38, 0.62, 0.28)); mf.set_shader_parameter("area", Vector4(0.0, 0.0, 1.0, 1.0)); s.material = mf
	for i in 26: _bolhas.append([randf() * TELA.x, randf() * TELA.y, randf_range(18, 46), randf_range(1.5, 4.0)])
	for i in 60: _neve.append([randf() * TELA.x, randf() * TELA.y, randf_range(0.4, 1.4)])

func _process(dt: float) -> void:
	_t += dt
	for b in _bolhas:
		b[1] -= b[2] * dt; b[0] += sin(_t * 2.0 + b[3] * 3.0) * 8.0 * dt
		if b[1] < -10: b[1] = TELA.y + 10; b[0] = randf() * TELA.x
	for n in _neve:
		n[0] += 6.0 * dt * n[2]; n[1] += 4.0 * dt * n[2]
		if n[1] > TELA.y: n[1] = -4.0
		if n[0] > TELA.x: n[0] = 0.0
	queue_redraw()

func _draw() -> void:
	for n in _neve: draw_circle(Vector2(n[0], n[1]), n[2], Color(0.8, 0.92, 1.0, 0.25))
	for b in _bolhas:
		draw_arc(Vector2(b[0], b[1]), b[3], 0, TAU, 12, Color(0.85, 0.95, 1.0, 0.45), 1.2, true)
		draw_circle(Vector2(b[0] - b[3] * 0.35, b[1] - b[3] * 0.35), b[3] * 0.3, Color(1, 1, 1, 0.5))
	# bordas escuras (vinheta lateral e superior): fecha o quadro como um lugar fechado e fundo
	for i in 12:
		var a: float = 0.075 * (1.0 - i / 12.0)
		draw_rect(Rect2(0, 0, 26 + i * 14, TELA.y), Color(0.0, 0.04, 0.1, a))
		draw_rect(Rect2(TELA.x - 26 - i * 14, 0, 26 + i * 14, TELA.y), Color(0.0, 0.04, 0.1, a))
		draw_rect(Rect2(0, 0, TELA.x, 14 + i * 9), Color(0.0, 0.04, 0.1, a * 0.8))
