extends Node2D
## Fogo em 3D (Godot): línguas de chama (quads com shader de ruído, mistura aditiva) nascendo de um sulco de brasas,
## fumaça leve e fagulhas, numa SubViewport própria mostrada como sprite na cena 2D. A posição deste nó é o ponto do
## chão onde o fogo cruza o plano do jogo (z = 0). Estados: acesa (loop) · abertura em volta do projétil · apagando →
## só brasas. modo "braseiro": a mesma chama, pequena e mais fraca, em anel (bocas dos braseiros).
@export var modo: String = "muralha"
@export var px_por_m: float = 62.0      # escala do jogo: herói ≈ 1,8 m ≈ 110 px
@export var brilho: float = 1.0
@export var semente: int = 1
const SHADER_CHAMA := "res://shaders/chama_3d.gdshader"
const SHADER_BRASAS := "res://shaders/brasas_3d.gdshader"
const SHADER_FUMACA := "res://shaders/fumaca_3d.gdshader"
@export var elev: float = 14.0           # câmera de cima: o sulco recua para o fundo do pátio (mais alto = recua mais na tela)
@export var z_perto: float = 1.2         # o sulco vai de z_perto (perto da câmera) a z_longe (fundo do pátio), em m
@export var z_longe: float = -3.3
@export var n_linguas: int = 13
@export var giro: float = 0.0           # graus: o sulco atravessa o pátio na diagonal (vê-se a largura da muralha)
const RES := 1.0                        # chama é macia: 1× basta (e custa 4× menos)
var forca: float = 1.0                  # 1 acesa · 0 brasas
var furo: float = 0.0                   # abertura atual em volta do projétil
var _furo_alvo: float = 0.0
var _furo_pos := Vector3(0, 1.5, 0)
var _vp: SubViewport
var _cam: Camera3D
var _spr: Sprite2D
var _chamas: Array[ShaderMaterial] = []
var _brasas: ShaderMaterial
var _fumaca: CPUParticles3D
var _fumaca_apaga: CPUParticles3D
var _fagulhas: CPUParticles3D
var _rng := RandomNumberGenerator.new()
var _tw: Tween

func _ready() -> void:
	_rng.seed = semente
	var muralha := modo == "muralha"
	var tam_m := Vector2(8.0, 8.0) if muralha else Vector2(1.3, 2.1)
	_vp = SubViewport.new(); _vp.size = Vector2i(int(tam_m.x * px_por_m * RES), int(tam_m.y * px_por_m * RES))
	_vp.transparent_bg = true; _vp.own_world_3d = true; _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR
	var we := WorldEnvironment.new(); we.environment = env; _vp.add_child(we)
	_cam = Camera3D.new(); _cam.projection = Camera3D.PROJECTION_ORTHOGONAL; _cam.size = tam_m.y; _vp.add_child(_cam)
	var alvo := Vector3(0, tam_m.y * 0.42, 0)
	var e := deg_to_rad(elev)
	_cam.look_at_from_position(alvo + Vector3(0, sin(e), cos(e)) * 12.0, alvo, Vector3.UP); _cam.current = true
	var sh: Shader = load(SHADER_CHAMA)
	if muralha:
		# sulco de brasas atravessando o pátio (de perto, z +1,3, até o fundo, z −3,4)
		var sulco := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(0.5, z_perto - z_longe + 0.4); sulco.mesh = pm
		var dz := Vector3(sin(deg_to_rad(giro)), 0, cos(deg_to_rad(giro)))   # direção do sulco no chão
		sulco.position = dz * ((z_perto + z_longe) / 2.0) + Vector3(0, 0.01, 0); sulco.rotation.y = deg_to_rad(giro); _brasas = ShaderMaterial.new(); _brasas.shader = load(SHADER_BRASAS); _brasas.render_priority = -10; sulco.material_override = _brasas
		_vp.add_child(sulco)
		var n := n_linguas
		for i in n:
			var z: float = lerpf(z_perto, z_longe, float(i) / (n - 1)) + _rng.randf_range(-0.1, 0.1)
			var longe: float = clampf(inverse_lerp(z_perto, z_longe, z), 0.0, 1.0)
			var k: float = lerpf(1.0, 0.62, longe)   # as do fundo menores (a câmera é ortográfica: a perspectiva vem daqui)
			var h: float = _rng.randf_range(4.0, 6.0) * k
			if i % 4 == 1: h *= 0.62   # línguas baixas entre as altas
			var dz2 := Vector3(sin(deg_to_rad(giro)), 0, cos(deg_to_rad(giro)))
			_lingua(sh, dz2 * z + Vector3(_rng.randf_range(-0.25, 0.25) * k, 0, 0), Vector2(_rng.randf_range(1.2, 1.6) * k, h), i)
	else:
		for i in 5:
			var a: float = TAU * i / 5.0
			_lingua(sh, Vector3(cos(a) * 0.14, 0, sin(a) * 0.14), Vector2(_rng.randf_range(0.32, 0.42), _rng.randf_range(0.55, 0.85)), i)
	_fumaca = _particulas_fumaca(muralha, false); _vp.add_child(_fumaca); _fumaca.rotation.y = deg_to_rad(giro); _fumaca.position = _fumaca.position.rotated(Vector3.UP, deg_to_rad(giro))
	if muralha:
		_fumaca_apaga = _particulas_fumaca(true, true); _vp.add_child(_fumaca_apaga); _fumaca_apaga.rotation.y = deg_to_rad(giro); _fumaca_apaga.position = _fumaca_apaga.position.rotated(Vector3.UP, deg_to_rad(giro))
	_fagulhas = _particulas_fagulhas(muralha); _vp.add_child(_fagulhas); _fagulhas.rotation.y = deg_to_rad(giro); _fagulhas.position = _fagulhas.position.rotated(Vector3.UP, deg_to_rad(giro))
	_spr = Sprite2D.new(); _spr.texture = _vp.get_texture(); _spr.centered = false; add_child(_spr)
	var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; _spr.material = cm   # a SubViewport sai pré-multiplicada (chama aditiva)
	var k := 1.0 / RES; _spr.scale = Vector2.ONE * k
	_spr.position = -_cam.unproject_position(Vector3.ZERO) * k   # o pé do fogo (0,0,0) fica na posição deste nó
	_aplicar()

func _lingua(sh: Shader, pos: Vector3, tam: Vector2, i: int) -> void:
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = tam; q.center_offset = Vector3(0, tam.y / 2.0, 0); mi.mesh = q
	mi.position = pos; mi.rotation.x = -deg_to_rad(elev)   # de frente para a câmera
	var m := ShaderMaterial.new(); m.shader = sh
	m.set_shader_parameter("semente", float(semente * 13 + i) * 1.37)
	m.set_shader_parameter("velocidade", _rng.randf_range(1.5, 2.2))
	m.set_shader_parameter("altura", _rng.randf_range(0.85, 1.0))
	m.set_shader_parameter("tamanho", tam)
	m.set_shader_parameter("cam_frente", -_cam.global_transform.basis.z)
	mi.material_override = m; _vp.add_child(mi); _chamas.append(m)

func _textura_redonda(c0: Color, c1: Color) -> GradientTexture2D:
	var g := Gradient.new(); g.set_color(0, c0); g.set_color(1, c1)
	var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 64; t.height = 64; return t

func _particulas_fumaca(muralha: bool, rajada: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * (1.1 if muralha else 0.45)
	var m := ShaderMaterial.new(); m.shader = load(SHADER_FUMACA); q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.25, 0.2, (z_perto - z_longe) / 2.0) if muralha else Vector3(0.1, 0.05, 0.1)
	p.position = Vector3(0, (4.6 if not rajada else 0.8) if muralha else 0.75, (z_perto + z_longe) / 2.0 if muralha else 0.0)
	p.direction = Vector3(0.15, 1, 0); p.spread = 18.0; p.gravity = Vector3(0.2, 0.25, 0)
	p.initial_velocity_min = 0.35; p.initial_velocity_max = 0.7
	p.scale_amount_min = 0.8; p.scale_amount_max = 1.4
	var cs := Curve.new(); cs.add_point(Vector2(0, 0.6)); cs.add_point(Vector2(1, 2.0)); p.scale_amount_curve = cs
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	gr.colors = PackedColorArray([Color(0.6, 0.55, 0.52, 0.0), Color(0.58, 0.54, 0.52, 0.2 if not rajada else 0.38), Color(0.5, 0.47, 0.46, 0.0)])
	p.color_ramp = gr
	p.lifetime = 3.2 if muralha else 2.0; p.amount = (40 if rajada else 14) if muralha else 5
	if rajada: p.one_shot = true; p.emitting = false; p.explosiveness = 0.35; p.initial_velocity_max = 1.1
	return p

func _particulas_fagulhas(muralha: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 0.07
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	m.albedo_texture = _textura_redonda(Color(1, 1, 1, 1), Color(1, 1, 1, 0)); q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.2, 0.3, (z_perto - z_longe) / 2.0) if muralha else Vector3(0.1, 0.05, 0.1)
	p.position = Vector3(0, 0.8 if muralha else 0.3, (z_perto + z_longe) / 2.0 if muralha else 0.0)
	p.direction = Vector3(0, 1, 0); p.spread = 25.0; p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = 1.0; p.initial_velocity_max = 2.4 if muralha else 1.2
	var gr := Gradient.new(); gr.set_color(0, Color(1, 0.85, 0.45, 1)); gr.set_color(1, Color(1, 0.3, 0.05, 0)); p.color_ramp = gr
	p.lifetime = 1.4 if muralha else 0.9; p.amount = 26 if muralha else 6
	return p

## Projétil na posição `local` (px, relativo a este nó): a muralha se abre em volta dele.
func furo_em(local: Vector2) -> void:
	_furo_pos = Vector3(local.x / px_por_m, -local.y / px_por_m, 0.0); _furo_alvo = 1.0

## Muralha baixando até restarem brasas (o vigia caiu).
func apagar(duracao: float = 2.2) -> void:
	if _tw and _tw.is_valid(): _tw.kill()
	_tw = create_tween(); _tw.tween_property(self, "forca", 0.0, duracao).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _fumaca_apaga: _fumaca_apaga.restart(); _fumaca_apaga.emitting = true
	_fagulhas.amount = 10
	get_tree().create_timer(duracao * 0.6).timeout.connect(func():
		if is_instance_valid(_fumaca): _fumaca.position.y = 0.6; _fumaca.amount = 6
		if is_instance_valid(_fagulhas): _fagulhas.emitting = false)

func _process(d: float) -> void:
	furo = move_toward(furo, _furo_alvo, d * (9.0 if _furo_alvo > furo else 2.6))   # abre rápido, fecha logo depois
	_furo_alvo = 0.0
	_aplicar()

func _aplicar() -> void:
	for m in _chamas:
		m.set_shader_parameter("forca", forca); m.set_shader_parameter("brilho", brilho)
		m.set_shader_parameter("furo", furo); m.set_shader_parameter("furo_centro", _furo_pos)
	if _brasas: _brasas.set_shader_parameter("forca", forca)
