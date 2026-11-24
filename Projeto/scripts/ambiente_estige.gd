extends Node2D
## Margens do Estige: profundidade e leitura dos caminhos (decorativo, luz fria e difusa, sem traços de aviso).
## - água do fundo com reflexo lento (shader na camada de fundo)
## - barqueiro distante atravessando com uma lanterna; almas-silhueta vagando na margem oposta (atrás da névoa)
## - luz discreta na alavanca (rota lateral) e luz fria na saída da ponte principal
const TELA := Vector2(1280, 720)
@export var alavanca: Vector2 = Vector2(340, 655)
@export var saida_ponte: Vector2 = Vector2(1060, 655)
var _t := 0.0
var _halo: GradientTexture2D
var _almas: Array = []

func _ready() -> void:
	z_index = -8
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_halo = GradientTexture2D.new(); _halo.gradient = g; _halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5); _halo.fill_to = Vector2(1.0, 0.5); _halo.width = 128; _halo.height = 128
	for s in get_parent().find_children("*", "Sprite2D", true, false):
		if s.texture and "area05_L1" in s.texture.resource_path:
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/agua_estige.gdshader"); s.material = m
			m.set_shader_parameter("verde_menos", 0.8); m.set_shader_parameter("poupar", Vector4(0.56, 0.2, 0.68, 0.45))  # a porta da saída fica viva
		elif s.texture and "area05_L3" in s.texture.resource_path:  # portões das bordas: verde contido
			var m3 := ShaderMaterial.new(); m3.shader = load("res://shaders/verde_contido.gdshader"); m3.set_shader_parameter("forca", 0.95); s.material = m3
	for i in 4: _almas.append([randf_range(560, 1000), randf_range(0.6, 1.0), randf() * TAU, 1.0 if i % 2 == 0 else -1.0])

func _process(dt: float) -> void:
	_t += dt
	for a in _almas:
		a[0] += a[3] * 6.0 * dt
		if a[0] > 1040: a[3] = -1.0
		if a[0] < 560: a[3] = 1.0
	queue_redraw()

func _draw() -> void:
	# barqueiro: silhueta escura num barco, atravessando muito devagar na água do fundo, lanterna fria
	var bx: float = 380.0 + fmod(_t * 9.0, 900.0); var by: float = 392.0 + sin(_t * 0.9) * 1.5
	var cor_sil := Color(0.06, 0.08, 0.09, 0.55)
	draw_colored_polygon(PackedVector2Array([Vector2(bx - 34, by), Vector2(bx + 34, by), Vector2(bx + 26, by + 8), Vector2(bx - 28, by + 8)]), cor_sil)
	draw_colored_polygon(PackedVector2Array([Vector2(bx - 6, by), Vector2(bx + 6, by), Vector2(bx + 4, by - 26), Vector2(bx, by - 31), Vector2(bx - 4, by - 26)]), cor_sil)
	draw_line(Vector2(bx + 10, by - 2), Vector2(bx + 22, by - 40), cor_sil, 2.0)
	draw_texture_rect(_halo, Rect2(Vector2(bx + 14, by - 54), Vector2(18, 18)), false, Color(0.7, 0.85, 0.9, 0.7))
	draw_line(Vector2(bx - 20, by + 10), Vector2(bx + 20, by + 10), Color(0.5, 0.6, 0.65, 0.15), 2.0)  # reflexo
	# almas-silhueta na margem oposta (pequenas, translúcidas, frias)
	for a in _almas:
		var x: float = a[0]; var y: float = 392.0 + sin(_t * 1.2 + a[2]) * 2.0; var e: float = a[1]
		var c := Color(0.55, 0.68, 0.72, 0.16 + 0.06 * sin(_t + a[2]))
		draw_circle(Vector2(x, y - 22 * e), 4.0 * e, c)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5 * e, y - 17 * e), Vector2(x + 5 * e, y - 17 * e), Vector2(x + 7 * e, y), Vector2(x - 7 * e, y)]), c)
	# luz discreta na alavanca (rota lateral) e na saída da ponte (caminho principal)
	draw_texture_rect(_halo, Rect2(alavanca + Vector2(-70, -120), Vector2(140, 150)), false, Color(0.7, 0.9, 0.85, 0.16 + 0.04 * sin(_t * 2.0)))
	draw_texture_rect(_halo, Rect2(saida_ponte + Vector2(-90, -190), Vector2(180, 210)), false, Color(0.75, 0.88, 0.95, 0.14))
