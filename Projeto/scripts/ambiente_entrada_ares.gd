extends Node2D
## Entrada da fortaleza de Ares: braseiros com fogo animado (shader) e estandartes balançando.
## Tudo decorativo e discreto; o ponto focal é a muralha de fogo no meio do pátio.
const TELA := Vector2(1280, 720)
## [x, y_base, largura, altura, frente?] — y_base = boca do braseiro
@export var fogos: Array = [[66, 470, 120, 120, true], [1212, 478, 110, 115, true], [345, 420, 60, 62, false], [920, 422, 56, 60, false], [1000, 425, 56, 60, false]]
@export var estandartes: Array = [Rect2(330, 40, 52, 260), Rect2(900, 50, 56, 250), Rect2(1085, 0, 78, 330), Rect2(1198, 0, 82, 200)]

func _ready() -> void:
	var arena := get_parent()
	for s in arena.find_children("*", "Sprite2D", true, false):
		if s.texture and "entrada_meio" in s.texture.resource_path:
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/estandartes.gdshader"); m.set_shader_parameter("amplitude", 0.0035)
			for i in mini(estandartes.size(), 6):
				var r: Rect2 = estandartes[i]
				m.set_shader_parameter("r%d" % i, Vector4(r.position.x / TELA.x, r.position.y / TELA.y, r.end.x / TELA.x, r.end.y / TELA.y))
			s.material = m
	var sh: Shader = load("res://shaders/fogo.gdshader")
	for i in fogos.size():
		var f: Array = fogos[i]
		var c := ColorRect.new(); c.size = Vector2(f[2], f[3]); c.position = Vector2(f[0] - f[2] / 2.0, f[1] - f[3] + 8); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("semente", i * 7.1); m.set_shader_parameter("velocidade", 1.7 + 0.1 * i); c.material = m
		c.z_index = 11 if f[4] else -9   # braseiros da frente ficam na frente dos personagens, como a pintura
		add_child(c)
