extends Node2D
## Santuário de Afrodite: vida e luz da arena (decorativo; nada aqui parece perigo nem rosa-choque como a esfera).
## - braseiros de bronze nas laterais (fora da faixa de combate) com chama animada e luz tremulando no chão
## - a rosácea "respira": brilho dourado pulsando devagar atrás da estátua
## - fachos de sol baixos vindos da direita (fim de tarde), poeira dourada e pétalas vermelho-escuras caindo
const TELA := Vector2(1280, 720)
const ROSACEA := Vector2(640, 215)
@export var braseiros: Array = [Vector2(148, 596), Vector2(1132, 596)]  # base de cada braseiro
@export var altura_braseiro: float = 150.0
var _t := 0.0
var _halo: GradientTexture2D
var _poeira: Array = []
var _petalas: Array = []
var _brasas: Array = []
var _fogo: Node2D  # chamas e brilhos em modo aditivo (luz soma, não cobre)

func _ready() -> void:
	z_index = -8
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_halo = GradientTexture2D.new(); _halo.gradient = g; _halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5); _halo.fill_to = Vector2(1.0, 0.5); _halo.width = 128; _halo.height = 128
	var tex: Texture2D = load("res://assets/cenario/afrodite/braseiro.png") if ResourceLoader.exists("res://assets/cenario/afrodite/braseiro.png") else null
	for b in braseiros:
		if tex:
			var s := Sprite2D.new(); s.texture = tex; s.scale = Vector2.ONE * (altura_braseiro / tex.get_height())
			s.position = b - Vector2(0, altura_braseiro / 2.0); add_child(s)
	for i in 40: _poeira.append([Vector2(randf() * TELA.x, randf() * 560.0), randf() * TAU, randf_range(0.6, 1.6)])
	for i in 9: _petalas.append([Vector2(randf() * TELA.x, randf() * 560.0), randf() * TAU, randf_range(0.6, 1.0)])
	_fogo = Node2D.new(); var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _fogo.material = mat
	_fogo.draw.connect(_desenhar_fogo); add_child(_fogo)
	for i in 18: _brasas.append([randi() % braseiros.size(), randf(), randf_range(-1, 1)])

func _process(dt: float) -> void:
	_t += dt
	for p in _petalas:
		p[0] += Vector2(-18.0 + 10.0 * sin(_t + p[1]), 26.0 * p[2]) * dt; p[1] += dt * 1.4
		if p[0].y > 600.0 or p[0].x < -20.0: p[0] = Vector2(randf_range(200.0, 1320.0), -10.0)
	queue_redraw(); _fogo.queue_redraw()

func _chama(base: Vector2, escala: float, fase: float) -> void:
	# três línguas de fogo sobrepostas (vermelho → laranja → amarelo) oscilando em alturas diferentes
	var cores := [Color(0.85, 0.28, 0.06, 0.9), Color(1.0, 0.55, 0.12, 0.92), Color(1.0, 0.85, 0.45, 0.95)]
	for k in 3:
		var h: float = (34.0 - k * 9.0) * escala * (1.0 + 0.18 * sin(_t * (7.0 + k * 2.3) + fase + k))
		var w: float = (17.0 - k * 4.5) * escala
		var topo := base + Vector2(3.0 * sin(_t * 5.0 + fase + k * 1.3) * escala, -h)
		var pts := PackedVector2Array()
		for a in 13:
			var u: float = a / 12.0
			var y: float = lerpf(0.0, -h, u)
			var larg: float = w * sin(PI * (1.0 - u) * 0.5 + PI * 0.5 * (1.0 - u)) * (1.0 - u * 0.85) * (1.0 + 0.12 * sin(_t * 13.0 + u * 9.0 + fase))
			pts.append(base + Vector2(-larg + (topo.x - base.x) * u * u, y))
		for a in range(12, -1, -1):
			var u: float = a / 12.0
			var y: float = lerpf(0.0, -h, u)
			var larg: float = w * sin(PI * (1.0 - u) * 0.5 + PI * 0.5 * (1.0 - u)) * (1.0 - u * 0.85) * (1.0 + 0.12 * sin(_t * 11.0 + u * 7.0 + fase))
			pts.append(base + Vector2(larg + (topo.x - base.x) * u * u, y))
		draw_colored_polygon(pts, cores[k])

func _draw() -> void:
	var pulso := 0.5 + 0.5 * sin(_t * 0.9)
	# rosácea respirando
	draw_texture_rect(_halo, Rect2(ROSACEA - Vector2(230, 230), Vector2(460, 460)), false, Color(1, 0.8, 0.55, 0.16 + 0.08 * pulso))
	# fachos de sol baixos vindos da direita
	var dir := Vector2(-0.55, 1.0).normalized(); var ort := dir.orthogonal()
	for k in 3:
		var topo := Vector2(1000.0 + k * 170.0, -10.0); var fim := topo + dir * 700.0
		var a: float = 0.04 + 0.025 * sin(_t * 0.4 + k * 2.0)
		for f in [1.0, 0.6, 0.3]:
			var w: float = (90.0 + 30.0 * k) * f
			draw_colored_polygon(PackedVector2Array([topo - ort * w * 0.5, topo + ort * w * 0.5, fim + ort * w, fim - ort * w]), Color(1.0, 0.82, 0.5, a * 0.45))
	for m in _poeira:
		var pos: Vector2 = m[0] + Vector2(sin(_t * 0.25 + m[1]) * 14.0, -fmod(_t * 5.0 * m[2], 560.0))
		pos.y = fposmod(pos.y, 560.0)
		draw_circle(pos, m[2], Color(1.0, 0.9, 0.6, 0.22 + 0.22 * sin(_t * 1.7 + m[1])))
	for p in _petalas:  # vermelho-escuras (rosas do santuário), nunca o rosa claro da esfera de Afrodite
		var pet := PackedVector2Array()
		for a in 9: pet.append(p[0] + Vector2(cos(TAU * a / 8.0) * 5.0 * p[2], sin(TAU * a / 8.0) * 2.4 * p[2]).rotated(p[1]))
		draw_colored_polygon(pet, Color(0.72, 0.16, 0.22, 0.85))
	for i in braseiros.size():  # chamas opacas (laranja; o brilho aditivo fica no nó _fogo)
		_chama(braseiros[i] - Vector2(0, altura_braseiro * 0.9), 1.6, i * 2.0)

func _desenhar_fogo() -> void:
	# braseiros: luz tremulando + chama + fagulhas subindo
	for i in braseiros.size():
		var b: Vector2 = braseiros[i]; var boca := b - Vector2(0, altura_braseiro * 0.9)
		var tremor: float = 0.85 + 0.15 * sin(_t * 9.0 + i * 3.0) * sin(_t * 5.3 + i)
		_fogo.draw_texture_rect(_halo, Rect2(boca - Vector2(110, 110) * tremor, Vector2(220, 220) * tremor), false, Color(0.55, 0.25, 0.05, 0.4))
		var chao := PackedVector2Array()
		for a in 24: chao.append(Vector2(b.x, 580.0) + Vector2(cos(TAU * a / 24.0) * 120.0 * tremor, sin(TAU * a / 24.0) * 14.0))
		_fogo.draw_colored_polygon(chao, Color(0.4, 0.22, 0.08, 0.35))
	for e in _brasas:
		var b: Vector2 = braseiros[e[0]] - Vector2(0, altura_braseiro * 0.9)
		var f: float = fmod(e[1] + _t * 0.5, 1.0)
		var pos: Vector2 = b + Vector2(e[2] * 14.0 + sin(_t * 3.0 + e[1] * 9.0) * 6.0 * f, -20.0 - f * 90.0)
		_fogo.draw_circle(pos, 1.8 * (1.0 - f) + 0.6, Color(1, 0.75, 0.3, 1.0 - f))
