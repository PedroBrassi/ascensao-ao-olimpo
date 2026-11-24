extends Node2D
## Jardim dos Espelhos: vida e luz do cenário (decorativo; nada aqui parece perigo).
## - fachos de sol diagonais (mesma direção do feixe que cai no espelho) com poeira dourada flutuando
## - halos de "palco" atrás do que é interativo (espelho, portal) para achar os objetos de relance
## - pétalas soltas atravessando a tela com o vento
## - folhagem do primeiro plano balançando (shader)
@export var destaques: Array = []   # [Vector2 posição, raio, Color]
const TELA := Vector2(1280, 720)
const SOL := Vector2(0.4157, 1.0)
var _t := 0.0
var _poeira: Array = []
var _petalas: Array = []
var _halo: GradientTexture2D

func _ready() -> void:
	z_index = -9  # entre o fundo (cenário z -10) e o palco do jogo
	for i in 46: _poeira.append([Vector2(randf() * TELA.x, randf() * 600.0), randf() * TAU, randf_range(0.6, 1.8)])
	for i in 14: _petalas.append(_nova_petala(true))
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_halo = GradientTexture2D.new(); _halo.gradient = g; _halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5); _halo.fill_to = Vector2(1.0, 0.5); _halo.width = 128; _halo.height = 128

func _nova_petala(espalhar: bool) -> Array:
	var p := Vector2(randf() * TELA.x if espalhar else -20.0, randf_range(60.0, 520.0))
	return [p, randf() * TAU, randf_range(30.0, 60.0), randf_range(0.7, 1.2)]

func _process(dt: float) -> void:
	_t += dt
	for p in _petalas:
		p[0] += Vector2(p[2], 14.0 + 10.0 * sin(_t * 1.3 + p[1])) * dt; p[1] += dt * 1.6 * p[3]
		if p[0].x > TELA.x + 30.0 or p[0].y > 600.0: p.assign(_nova_petala(false))
	queue_redraw()

func _draw() -> void:
	var dir := SOL.normalized(); var ort := dir.orthogonal()
	# fachos de sol: faixas largas e suaves, intensidade respirando devagar
	for k in 4:
		var x0: float = -120.0 + k * 230.0; var larg: float = 70.0 + 35.0 * (k % 2)
		var a: float = 0.055 + 0.03 * sin(_t * 0.5 + k * 1.7)
		var topo := Vector2(x0, -10.0); var fim := topo + dir * 760.0
		for f in [1.0, 0.66, 0.33]:  # faixas aninhadas = borda suave
			var w: float = larg * f
			draw_colored_polygon(PackedVector2Array([topo - ort * w * 0.5, topo + ort * w * 0.5, fim + ort * w, fim - ort * w]), Color(1.0, 0.93, 0.7, a * 0.4))
	# poeira dourada nos fachos
	for m in _poeira:
		var pos: Vector2 = m[0] + Vector2(sin(_t * 0.3 + m[1]) * 12.0, fmod(_t * 6.0 * m[2], 600.0))
		pos.y = fmod(pos.y, 600.0)
		draw_circle(pos, m[2], Color(1.0, 0.95, 0.7, 0.25 + 0.25 * sin(_t * 2.0 + m[1])))
	# halos de palco
	for d in destaques:
		var c: Color = d[2]; var r: float = d[1] * (1.0 + 0.04 * sin(_t * 1.5))
		draw_texture_rect(_halo, Rect2(d[0] - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
	# pétalas ao vento
	for p in _petalas:
		var pet := PackedVector2Array()
		for a in 9: pet.append(p[0] + Vector2(cos(TAU * a / 8.0) * 5.5 * p[3], sin(TAU * a / 8.0) * 2.6 * p[3]).rotated(p[1]))
		draw_colored_polygon(pet, Color(1.0, 0.66, 0.78, 0.85))
