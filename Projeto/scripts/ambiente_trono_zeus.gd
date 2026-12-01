extends Node2D
## Trono dos Céus (arena de Zeus): o confronto final.
## - céu tempestuoso derivando (ceu_vivo na L1) e relâmpagos distantes SÓ no céu, atrás das colunas (sem som)
## - chegada: feixe de luz desce sobre o trono (ponto focal) e assenta num brilho calmo
## - faixa de combate mais tranquila (atenuar na cena); as colunas monumentais e o mármore são os da pintura
## - fúria (meia vida): clarão violeta breve, rugido, a tempestade escurece e os relâmpagos do céu ficam mais
##   frequentes até o fim da luta
## - vitória: a queda de Zeus, a tempestade enfraquece (o violeta some, a chuva para) e luz dourada abre no céu
const TELA := Vector2(1280, 720)
const TRONO := Vector2(640, 300)
var _t := 0.0
var _chegada := 0.0          # 0 → 1 nos primeiros segundos (feixe no trono)
var _furia := 0.0            # 0..1: quanto a tempestade escureceu
var _flash_furia := 0.0
var _calmaria := 0.0         # 0..1 depois da vitória
var apagado := 0.0           # 0..1 o salão cede: a luz da vitória (raios dourados, céu quente, halo do trono) apaga
var _prox_relampago := 1.5
var _relampago := 0.0
var _rel_x := 300.0
var _chuva: Array = []
var _halo: GradientTexture2D

func _ready() -> void:
	z_index = -8
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_halo = GradientTexture2D.new(); _halo.gradient = g; _halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5); _halo.fill_to = Vector2(1.0, 0.5); _halo.width = 128; _halo.height = 128
	var arena := get_parent()
	for s in arena.find_children("*", "Sprite2D", true, false):
		if s.texture and s.texture.resource_path.ends_with("area10_L1_ceu.png"):
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/ceu_vivo.gdshader"); m.set_shader_parameter("deriva", 0.012); s.material = m
	for i in 80: _chuva.append(Vector2(randf() * TELA.x, randf() * TELA.y))
	if arena.chefe:
		arena.chefe.furia.connect(_na_furia)
		arena.chefe.morreu.connect(func(): _calmaria = 0.001)

func _na_furia() -> void:
	_flash_furia = 1.0
	Audio.tocar("zeus_furia", -2.0)

func _process(dt: float) -> void:
	_t += dt
	_chegada = minf(_chegada + dt / 3.0, 1.0)
	if _flash_furia > 0.0:
		_flash_furia = maxf(_flash_furia - dt * 1.6, 0.0)
		_furia = minf(_furia + dt * 0.8, 1.0)
	if _calmaria > 0.0: _calmaria = minf(_calmaria + dt / 2.4, 1.0)  # acompanha a queda de Zeus (~2,2 s)
	_prox_relampago -= dt * (1.0 + 2.0 * _furia) * (1.0 - _calmaria)
	if _prox_relampago <= 0.0:
		_prox_relampago = randf_range(3.0, 6.0); _relampago = 1.0
		_rel_x = [randf_range(40, 230), randf_range(1050, 1240)][randi() % 2]  # nas aberturas do céu, longe do trono
	_relampago = maxf(_relampago - dt * 4.0, 0.0)
	for i in _chuva.size():
		_chuva[i] += Vector2(-120.0, 640.0) * dt
		if _chuva[i].y > TELA.y: _chuva[i] = Vector2(randf() * (TELA.x + 150), -10)
	queue_redraw()
	for c in get_children(): if c is Node2D: c.queue_redraw()

func _draw() -> void:
	var tempestade: float = (0.35 + 0.65 * _furia) * (1.0 - _calmaria)
	# tempestade: céu mais escuro e violeta nas laterais (o centro, com o trono, fica claro)
	for i in 10:
		var w: float = 60.0 + i * 26.0
		var a: float = 0.05 * tempestade * (1.0 - i / 10.0) * (1.0 + _furia)
		draw_rect(Rect2(0, 0, w, 470), Color(0.22, 0.12, 0.35, a)); draw_rect(Rect2(TELA.x - w, 0, w, 470), Color(0.22, 0.12, 0.35, a))
	draw_rect(Rect2(0, 0, TELA.x, 470), Color(0.18, 0.1, 0.3, 0.12 * _furia * (1.0 - _calmaria)))
	# relâmpago distante (só no céu, fino, violeta-claro; o raio que fere é azul-elétrico e vai até o chão)
	if _relampago > 0.0:
		var rng := RandomNumberGenerator.new(); rng.seed = int(_rel_x * 10.0)
		var pts := PackedVector2Array([Vector2(_rel_x, 0)])
		for i in 7: pts.append(Vector2(_rel_x + rng.randf_range(-22, 22), 25.0 + i * 30.0))
		draw_polyline(pts, Color(0.88, 0.82, 1.0, 0.55 * _relampago), 2.0, true)
		draw_texture_rect(_halo, Rect2(_rel_x - 140, -60, 280, 260), false, Color(0.8, 0.75, 1.0, 0.18 * _relampago))
	# chuva fina (para na vitória)
	var ac: float = 0.18 * tempestade
	if ac > 0.01:
		for g in _chuva: draw_line(g, g + Vector2(-3, 14), Color(0.85, 0.85, 1.0, ac), 1.0)
	# trono: feixe na chegada que assenta num brilho calmo; na vitória a luz dourada cresce e abre o céu
	var feixe: float = (1.0 - _chegada) * 0.9 + 0.18
	draw_colored_polygon(PackedVector2Array([Vector2(TRONO.x - 60, -20), Vector2(TRONO.x + 60, -20), Vector2(TRONO.x + 150, TRONO.y + 220), Vector2(TRONO.x - 150, TRONO.y + 220)]), Color(1.0, 0.92, 0.7, 0.12 * feixe))
	var luz: float = 1.0 - apagado
	draw_texture_rect(_halo, Rect2(TRONO.x - 190, TRONO.y - 170, 380, 360), false, Color(1.0, 0.9, 0.6, (0.22 * feixe + 0.3 * _calmaria) * luz))
	if _calmaria > 0.0 and luz > 0.0:
		for i in 5:
			var x: float = 220.0 + i * 210.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 25, -20), Vector2(x + 25, -20), Vector2(x + 90, 560), Vector2(x - 40, 560)]), Color(1.0, 0.88, 0.55, 0.15 * _calmaria * luz))
		draw_rect(Rect2(0, 0, TELA.x, 470), Color(1.0, 0.9, 0.62, 0.12 * _calmaria * luz))  # o céu abre: luz quente
	if _flash_furia > 0.0:  # mudança de fase: clarão violeta breve
		draw_rect(Rect2(Vector2.ZERO, TELA), Color(0.7, 0.55, 1.0, 0.28 * _flash_furia))
