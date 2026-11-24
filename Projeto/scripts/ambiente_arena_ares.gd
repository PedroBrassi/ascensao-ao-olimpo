extends Node2D
## Arena de Ares: estandartes balançando, forja tremulando e luz quente nas laterais (decorativo).
## Brasas continuam pequenas e laranja (ambiente_fase.gd); faíscas de bloqueio são claras e o aviso é vermelho no chão.
const TELA := Vector2(1280, 720)
@export var estandartes: Array = [Rect2(55, 45, 85, 285), Rect2(268, 250, 50, 120), Rect2(503, 300, 40, 160), Rect2(933, 225, 60, 160), Rect2(1168, 205, 45, 150)]
@export var forja: Vector2 = Vector2(1050, 450)
var _t := 0.0
var _halo: GradientTexture2D
var _luz: Node2D

func _ready() -> void:
	z_index = -9
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_halo = GradientTexture2D.new(); _halo.gradient = g; _halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5); _halo.fill_to = Vector2(1.0, 0.5); _halo.width = 128; _halo.height = 128
	for s in get_parent().find_children("*", "Sprite2D", true, false):
		if s.texture and "area04_L2" in s.texture.resource_path:
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/estandartes.gdshader")
			for i in mini(estandartes.size(), 6):
				var r: Rect2 = estandartes[i]
				m.set_shader_parameter("r%d" % i, Vector4(r.position.x / TELA.x, r.position.y / TELA.y, r.end.x / TELA.x, r.end.y / TELA.y))
			s.material = m
	_luz = Node2D.new(); var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _luz.material = mat
	_luz.draw.connect(_desenhar_luz); add_child(_luz)

func _process(dt: float) -> void:
	_t += dt; _luz.queue_redraw()

func _desenhar_luz() -> void:
	var tremor: float = 0.85 + 0.15 * sin(_t * 8.0) * sin(_t * 5.3)
	# luz quente entrando pelas laterais (braseiros fora de quadro), baixa: ilumina o chão e os pés
	for lado in [0.0, 1.0]:
		var x: float = lerpf(-80.0, TELA.x + 80.0, lado)
		_luz.draw_texture_rect(_halo, Rect2(Vector2(x - 330, 260), Vector2(660, 520) * tremor), false, Color(0.45, 0.2, 0.05, 0.55))
	# forja tremulando
	_luz.draw_texture_rect(_halo, Rect2(forja - Vector2(150, 120) * tremor, Vector2(300, 240) * tremor), false, Color(0.6, 0.28, 0.06, 0.5))
