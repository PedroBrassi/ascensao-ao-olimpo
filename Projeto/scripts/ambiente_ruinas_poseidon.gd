extends Node2D
## Ruínas Alagadas (área 07): mar agitado no fundo (shader nas camadas pintadas), arrebentação periódica nas rochas,
## borrifo levado pelo vento e chuva fina. Tudo decorativo, sem contorno escuro nem crista alta (isso é da onda perigosa).
## A faixa de combate fica legível com `atenuar` na cena (fundo um pouco mais escuro atrás dos personagens).
const TELA := Vector2(1280, 720)
const ROCHAS := [Vector2(505, 368), Vector2(800, 338), Vector2(1110, 395), Vector2(1000, 262)]  # pontos de arrebentação na pintura (praia v004)
var _t := 0.0
var _gotas: Array = []

func _ready() -> void:
	z_index = -8
	for s in get_parent().find_children("*", "Sprite2D", true, false):
		if s.texture == null: continue
		var p: String = s.texture.resource_path
		if "area07_L1" in p or "area07_L2" in p:
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/mar_vivo.gdshader")
			m.set_shader_parameter("area", Vector4(0.0, 0.28 if "L1" in p else 0.36, 1.0, 1.0)); m.set_shader_parameter("forca", 1.0)
			m.set_shader_parameter("tingir", Vector4(0.62, 0.7, 0.68, 0.16))  # luz de tempestade: cinza-esverdeado
			s.material = m
	for i in 70: _gotas.append(Vector2(randf() * TELA.x, randf() * TELA.y))

func _process(dt: float) -> void:
	_t += dt
	for i in _gotas.size():
		_gotas[i] += Vector2(-160.0, 520.0) * dt
		if _gotas[i].y > TELA.y: _gotas[i] = Vector2(randf() * (TELA.x + 200), -10)
		if _gotas[i].x < -20: _gotas[i].x += TELA.x + 40
	queue_redraw()

func _draw() -> void:
	# chuva fina inclinada (bem apagada)
	for g in _gotas: draw_line(g, g + Vector2(-5, 16), Color(0.82, 0.9, 1.0, 0.26), 1.2)
	# arrebentação: cada rocha, em seu ritmo, solta um leque de espuma que sobe e cai
	for i in ROCHAS.size():
		var r: Vector2 = ROCHAS[i]
		var ciclo: float = fmod(_t / (2.6 + i * 0.55) + i * 0.31, 1.0)
		if ciclo > 0.45: continue
		var s: float = ciclo / 0.45
		for k in 11:
			var ang: float = -PI / 2 + (k / 10.0 - 0.5) * 1.7
			var v: float = 70.0 + 30.0 * sin(k * 2.3 + i)
			var p := r + Vector2(cos(ang) * v * s, sin(ang) * v * s + 120.0 * s * s)
			draw_circle(p, 3.6 - 2.2 * s, Color(0.92, 0.97, 1.0, 0.55 * (1.0 - s)))
	# borrifo levado pelo vento sobre o mar (faixa alta, atrás da área de combate)
	for k in 16:
		var x: float = fmod(k * 97.0 - _t * 140.0, TELA.x + 100.0)
		if x < 0: x += TELA.x + 100.0
		var y: float = 360.0 + 40.0 * sin(k * 1.7) + 6.0 * sin(_t * 3.0 + k)
		draw_circle(Vector2(x, y), 1.6 + fmod(k * 0.37, 1.2), Color(0.9, 0.96, 1.0, 0.28))
