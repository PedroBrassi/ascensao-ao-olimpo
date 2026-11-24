extends Node2D
## Portal do Jardim dos Espelhos (fase 1) em três estados bem diferentes:
##  0 APAGADO  — arco acinzentado, abertura de vidro escuro parado; o encaixe no topo espera a luz.
##  1 DESPERTO — o receptor acendeu: luz rosa desce pelas bordas do arco e um redemoinho lento aparece.
##  2 LIBERADO — Espinheiro vencido: redemoinho claro e rápido, coluna de luz e pétalas sendo sugadas.
## A origem do nó é o centro da base do arco (no chão).
const ALTURA := 210.0
var estado: int = 0
var _arco: Sprite2D
var _interior: Sprite2D
var _mat: ShaderMaterial
var _t := 0.0
var _energia := 0.0
var _flash := 0.0
var _petalas: Array = []

func _ready() -> void:
	_interior = Sprite2D.new(); _interior.texture = load("res://assets/cenario/afrodite/arco_interior.png")
	var e: float = ALTURA / _interior.texture.get_height()
	_interior.scale = Vector2.ONE * e; _interior.position = Vector2(0, -ALTURA / 2.0)
	_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/portal_interior.gdshader")
	_mat.set_shader_parameter("proporcao", float(_interior.texture.get_width()) / _interior.texture.get_height())
	_interior.material = _mat; add_child(_interior)
	_arco = Sprite2D.new(); _arco.texture = load("res://assets/cenario/afrodite/arco.png")
	_arco.scale = Vector2.ONE * e; _arco.position = Vector2(0, -ALTURA / 2.0); add_child(_arco)
	for i in 10: _petalas.append([randf() * TAU, randf(), randf_range(0.7, 1.2)])
	definir_estado(estado, false)

## Topo do arco (encaixe do receptor), em coordenadas locais.
func encaixe() -> Vector2: return Vector2(-2, -ALTURA + 16.0)

func definir_estado(n: int, animar: bool = true) -> void:
	estado = n
	var alvo_e: float = [0.0, 0.42, 1.0][n]
	var cor: Color = [Color(0.72, 0.7, 0.78), Color(0.95, 0.9, 0.96), Color(1.08, 1.04, 1.06)][n]
	if animar:
		_flash = 1.0
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "_energia", alvo_e, 1.0).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_arco, "modulate", cor, 0.8)
		if n == 2: Audio.tocar("portal_abre", -2.0)
	else:
		_energia = alvo_e; _arco.modulate = cor

func _process(dt: float) -> void:
	_t += dt; _flash = maxf(_flash - dt * 0.7, 0.0)
	_mat.set_shader_parameter("energia", _energia)
	queue_redraw()

func _draw() -> void:
	var topo := encaixe()
	var abertura := Rect2(-31, -ALTURA * 0.88, 62, ALTURA * 0.76)  # região aproximada da abertura
	if _energia > 0.2:
		# luz descendo pelas bordas internas do arco, do encaixe até a base
		var n := 7
		for lado in [-1.0, 1.0]:
			for i in n:
				var f: float = fmod(i / float(n) + _t * 0.35, 1.0)
				var p: Vector2
				if f < 0.35: p = topo + Vector2(lado * 36.0 * sin(f / 0.35 * PI / 2.0), 30.0 * (f / 0.35) + 12.0)
				else: p = Vector2(lado * 37.0, lerpf(topo.y + 42.0, -22.0, (f - 0.35) / 0.65))
				draw_circle(p, 3.2, Color(1, 0.78, 0.9, 0.75 * minf(_energia * 2.0, 1.0) * sin(f * PI)))
	if _energia > 0.6:
		var k: float = (_energia - 0.6) / 0.4
		# coluna de luz suave subindo do portal
		for i in 5:
			var w: float = 70.0 - i * 12.0
			draw_rect(Rect2(-w / 2.0, -ALTURA - 140.0, w, ALTURA + 140.0 - 8.0), Color(1, 0.92, 0.96, 0.035 * k))
		# pétalas sendo sugadas em espiral
		for p in _petalas:
			var f: float = fmod(p[1] + _t * 0.25 * p[2], 1.0)
			var raio: float = 110.0 * (1.0 - f)
			var ang: float = p[0] + f * 5.0
			var c := abertura.get_center() + Vector2(cos(ang) * raio, sin(ang) * raio * 0.8)
			var pet := PackedVector2Array()
			for a in 9: pet.append(c + Vector2(cos(TAU * a / 8.0) * 5.0, sin(TAU * a / 8.0) * 2.4).rotated(ang * 2.0))
			draw_colored_polygon(pet, Color(1, 0.65, 0.8, 0.9 * k * sin(f * PI)))
	if _flash > 0.0:
		draw_circle(abertura.get_center(), 40.0 + 80.0 * (1.0 - _flash), Color(1, 0.9, 0.96, 0.35 * _flash))
