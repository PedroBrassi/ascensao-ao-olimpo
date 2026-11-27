extends Node2D
## Entrada da fortaleza de Ares: braseiros com a mesma chama da muralha (chama_2d.gdshader: forma e paleta de
## chama_3d.gdshader, mais fraca; em 2D porque uma SubViewport 3D por braseiro custava caro) e estandartes balançando. Tudo discreto; o ponto focal é a muralha de fogo no meio do pátio.
## O braseiro da direita saiu (lá fica o portão 3D da saída); as chamas pintadas foram apagadas das camadas.
const TELA := Vector2(1280, 720)
## [x, y_base, largura, altura, frente?] — y_base = boca do braseiro
## Cenário s41 (v011): três braseiros e dois estandartes da pintura.
@export var fogos: Array = [[72, 452, 120, 110, false], [346, 414, 52, 50, false], [752, 446, 52, 52, false]]
@export var estandartes: Array = [Rect2(332, 45, 52, 270), Rect2(722, 55, 50, 265)]

func _ready() -> void:
	var arena := get_parent()
	for s in arena.find_children("*", "Sprite2D", true, false):
		if s.texture and ("entrada_meio" in s.texture.resource_path or "entrada_s41_fundo" in s.texture.resource_path):
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/estandartes.gdshader"); m.set_shader_parameter("amplitude", 0.0035)
			for i in mini(estandartes.size(), 6):
				var r: Rect2 = estandartes[i]
				m.set_shader_parameter("r%d" % i, Vector4(r.position.x / TELA.x, r.position.y / TELA.y, r.end.x / TELA.x, r.end.y / TELA.y))
			s.material = m
	for i in fogos.size():
		var f: Array = fogos[i]
		var b := ColorRect.new(); b.size = Vector2(f[2] * 0.8, f[3] * 1.25); b.position = Vector2(f[0] - b.size.x / 2.0, f[1] - b.size.y + 4.0)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/chama_2d.gdshader"); m.set_shader_parameter("semente", 3.3 + i * 5.1)
		m.set_shader_parameter("brilho", 0.62 if f[4] else 0.5); b.material = m
		b.z_index = 11 if f[4] else -9   # braseiros da frente ficam na frente dos personagens, como a pintura
		add_child(b)
		# luz quente nas pedras: halo aditivo (mais barato que Light2D, que redesenha o fundo inteiro a cada luz)
		var l := Sprite2D.new(); l.texture = Halo.textura(); l.scale = Vector2.ONE * 2.2 * f[3] / 60.0
		var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; l.material = cm
		l.modulate = Color(1.0, 0.5, 0.2, 0.22); l.position = Vector2(f[0], f[1] - 6); l.z_index = -9; add_child(l); _luzes.append(l)

var _luzes: Array = []
var _t := 0.0
func _process(d: float) -> void:
	_t += d
	for i in _luzes.size():   # luz dos braseiros pulsando nas pedras (mais fraca que a da muralha)
		_luzes[i].modulate.a = 0.22 * (0.8 + 0.2 * sin(_t * (6.0 + i)) * sin(_t * 2.3 + i))
