extends Node2D
## Portão de Ares em 3D (modelo procedural do Blender: ferramentas/cenarios/portao_ares_blender.py) numa SubViewport,
## mostrado como sprite na cena 2D. A posição deste nó é o centro do vão no chão (plano do jogo).
## modelo "portao": portão da saída dos Portões (estrutura, grade, travas, tambores, correntes).
## modelo "antecamara": parede da antecâmara (seteira com engrenagem, polias, trilhos, grade).
## abrir(): destrava → corrente tensiona → grade sobe → para com peso. A passagem só é liberada (sinal
## `passagem_livre`) quando a altura VISÍVEL da grade passa de ALTURA_LIVRE_PX.
signal passagem_livre
signal aberto
@export var modelo: String = "portao"
@export var px_por_m: float = 62.0
const RES := 2.0
const ALTURA_LIVRE_PX := 122.0          # herói ≈ 110 px + folga: só então a passagem abre
const YAW := -16.0                      # câmera um pouco à esquerda: vê a lateral dos pilares (encaixe na muralha)
const ELEV := 5.0
var subida_m: float = 2.2
var abertura: float = 0.0               # 0 fechada · 1 aberta (fração de subida_m)
var tensao: float = 0.0                 # 0 corrente frouxa · 1 esticada
var luz: float = 0.0                    # luz da sala de trás vista pelas barras
var trava: float = 0.0                  # 0 travada · 1 ferrolhos recolhidos
var giro_engrenagem: float = 0.0
var estado: int = 0                     # 0 fechado · 1 abrindo · 2 aberto
var _livre := false
var _t := 0.0
var _vp: SubViewport
var _cam: Camera3D
var _spr: Sprite2D
var _raiz: Node3D
var _grade: Node3D
var _grade_y0: float
var _travas: Array = []
var _travas_x0: Array = []
var _tambores: Array = []
var _engr: Node3D
var _polias: Array = []
var _fresta_sh: ShaderMaterial
var _luz_fundo: OmniLight3D
var _luz_fogo: OmniLight3D
var _elos: MultiMeshInstance3D
var _poeira: CPUParticles3D
var _enrolado: float = 0.0              # metros de corrente já recolhidos (os elos andam por isso)
var _tremor: float = 0.0

func _ready() -> void:
	var tam := Vector2(5.6, 7.6) if modelo == "portao" else Vector2(8.2, 9.8)
	_vp = SubViewport.new(); _vp.size = Vector2i(int(tam.x * px_por_m * RES), int(tam.y * px_por_m * RES))
	_vp.transparent_bg = true; _vp.own_world_3d = true; _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_3d = Viewport.MSAA_4X; add_child(_vp)
	_raiz = load("res://assets/modelos/%s.glb" % ("portao_ares" if modelo == "portao" else "antecamara_parede")).instantiate()
	_vp.add_child(_raiz)
	_materiais(_raiz)
	if modelo != "portao": _fresta_sh.set_shader_parameter("meia", Vector2(0.95, 1.55))
	_grade = _raiz.find_child("Grade", true, false); _grade_y0 = _grade.position.y
	if modelo == "portao":
		for n in ["Trava_E", "Trava_D"]: var t: Node3D = _raiz.find_child(n, true, false); _travas.append(t); _travas_x0.append(t.position.x)
		for n in ["Tambor_E", "Tambor_D"]: _tambores.append(_raiz.find_child(n, true, false))
	else:
		subida_m = 2.0
		_engr = _raiz.find_child("Engrenagem", true, false)
		for n in ["Polia_A", "Polia_B"]: _polias.append(_raiz.find_child(n, true, false))
	# luz
	var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.5, 0.5, 0.58); env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new(); we.environment = env; _vp.add_child(we)
	var sol := DirectionalLight3D.new(); sol.light_color = Color(0.85, 0.82, 0.9); sol.light_energy = 0.75
	sol.rotation_degrees = Vector3(-22, -40, 0); sol.shadow_enabled = false; _vp.add_child(sol)
	_luz_fogo = OmniLight3D.new(); _luz_fogo.light_color = Color(1.0, 0.5, 0.2); _luz_fogo.omni_range = 9.0; _luz_fogo.light_energy = 1.2
	_luz_fogo.position = Vector3(-4.5, 1.5, 2.5); _vp.add_child(_luz_fogo)   # braseiros e fogo do pátio, à esquerda
	if modelo != "portao":   # antecâmara: sala fechada, mais escura; uma tocha perto da seteira ilumina o mecanismo
		env.ambient_light_energy = 0.32; sol.light_energy = 0.4
		var tocha := OmniLight3D.new(); tocha.light_color = Color(1.0, 0.6, 0.3); tocha.omni_range = 4.5; tocha.light_energy = 1.6
		tocha.position = Vector3(-2.45, 2.9, 1.4); _vp.add_child(tocha); _luz_fogo.position = Vector3(-6.0, 1.2, 2.0)
	_luz_fundo = OmniLight3D.new(); _luz_fundo.light_color = Color(1.0, 0.62, 0.32); _luz_fundo.omni_range = 4.5; _luz_fundo.light_energy = 0.0
	_luz_fundo.position = Vector3(0, 1.6, -0.6); _vp.add_child(_luz_fundo)  # dentro do túnel / atrás da grade
	# corrente (elos em MultiMesh) e poeira
	_elos = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var tor := TorusMesh.new(); tor.inner_radius = 0.034; tor.outer_radius = 0.075; tor.rings = 10; tor.ring_segments = 8
	var mf := StandardMaterial3D.new(); mf.albedo_color = Color(0.32, 0.31, 0.32); mf.metallic = 0.7; mf.roughness = 0.45; tor.material = mf
	mm.mesh = tor; mm.instance_count = 160; mm.visible_instance_count = 0; _elos.multimesh = mm; _vp.add_child(_elos)
	_poeira = CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 0.25
	var mp := StandardMaterial3D.new(); mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mp.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mp.vertex_color_use_as_albedo = true; q.material = mp; _poeira.mesh = q
	_poeira.emitting = false; _poeira.one_shot = true; _poeira.explosiveness = 0.8; _poeira.amount = 30; _poeira.lifetime = 1.4
	_poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _poeira.emission_box_extents = Vector3(1.0, 0.05, 0.3)
	_poeira.direction = Vector3(0, -1, 0); _poeira.spread = 40; _poeira.initial_velocity_min = 0.2; _poeira.initial_velocity_max = 0.8
	_poeira.gravity = Vector3(0, -1.5, 0); _poeira.color = Color(0.55, 0.5, 0.45, 0.35); _vp.add_child(_poeira)
	# câmera ortográfica um pouco de lado
	_cam = Camera3D.new(); _cam.projection = Camera3D.PROJECTION_ORTHOGONAL; _cam.size = tam.y; _vp.add_child(_cam)
	var alvo := Vector3(0.0, tam.y * 0.45, 0) if modelo == "portao" else Vector3(-2.0, 4.55, 0)
	var y := deg_to_rad(YAW); var e := deg_to_rad(ELEV)
	_cam.look_at_from_position(alvo + Vector3(sin(y) * cos(e), sin(e), cos(y) * cos(e)) * 14.0, alvo, Vector3.UP); _cam.current = true
	_spr = Sprite2D.new(); _spr.texture = _vp.get_texture(); _spr.centered = false; add_child(_spr)
	var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; _spr.material = cm
	_spr.scale = Vector2.ONE / RES
	_spr.position = -_cam.unproject_position(Vector3.ZERO) / RES   # o centro do vão no chão fica na posição deste nó
	_atualizar(0.0)

func _materiais(n: Node) -> void:
	var pedra := StandardMaterial3D.new()
	pedra.albedo_texture = load("res://assets/cenario/ares/%s.png" % ("pedra_textura" if modelo == "portao" else "pedra_antecamara"))
	pedra.uv1_triplanar = true; pedra.uv1_scale = Vector3.ONE * 0.7; pedra.vertex_color_use_as_albedo = true; pedra.roughness = 0.92
	pedra.albedo_color = Color(0.56, 0.57, 0.6) if modelo == "portao" else Color(0.9, 0.9, 0.9)
	var rug := NoiseTexture2D.new(); rug.noise = FastNoiseLite.new(); rug.noise.frequency = 0.08; rug.as_normal_map = true; rug.bump_strength = 6.0; rug.seamless = true
	pedra.normal_enabled = true; pedra.normal_texture = rug; pedra.normal_scale = 0.6
	var ferro := StandardMaterial3D.new(); ferro.albedo_color = Color(0.2, 0.2, 0.22); ferro.metallic = 0.75; ferro.roughness = 0.55
	var bronze := StandardMaterial3D.new(); bronze.albedo_color = Color(0.62, 0.42, 0.2); bronze.metallic = 0.85; bronze.roughness = 0.35
	bronze.normal_enabled = true; bronze.normal_texture = rug; bronze.normal_scale = 0.25
	var interior := StandardMaterial3D.new(); interior.albedo_color = Color(0.12, 0.1, 0.1); interior.roughness = 1.0
	_fresta_sh = ShaderMaterial.new(); _fresta_sh.shader = load("res://shaders/fresta_luz.gdshader")
	var por_nome := {"Pedra": pedra, "Ferro": ferro, "Bronze": bronze, "Interior": interior, "Fresta": _fresta_sh}
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var me: Mesh = mi.mesh
		for i in me.get_surface_count():
			var nome := String(me.surface_get_material(i).resource_name) if me.surface_get_material(i) else ""
			for k in por_nome: if nome.begins_with(k): mi.set_surface_override_material(i, por_nome[k])

## Sequência completa de abertura (com sons). `rapido` = pula direto para aberta (retomada / testes).
func abrir(rapido: bool = false) -> void:
	if estado != 0: return
	estado = 1
	if rapido:
		trava = 1.0; tensao = 1.0; abertura = 1.0; luz = 1.0; estado = 2; _atualizar(0.0); _liberar(); aberto.emit(); return
	var tw := create_tween()
	tw.tween_callback(func(): Audio.tocar("escudo_bloqueio", -4.0, 0.0); _tremor = 0.4)
	if modelo == "antecamara":   # a engrenagem gira e puxa a corrente antes de tudo
		tw.tween_property(self, "giro_engrenagem", 0.9, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "trava", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)          # destrava
	tw.tween_callback(func(): Audio.tocar("correntes_irromper", -3.0, 0.0))
	tw.tween_property(self, "tensao", 1.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)    # corrente estica
	tw.parallel().tween_property(self, "_tremor", 0.25, 0.1)
	tw.tween_callback(func(): Audio.tocar("portal_abre", -4.0, 0.0))
	tw.tween_property(self, "abertura", 1.04, 2.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)  # sobe (pesada)
	tw.parallel().tween_property(self, "luz", 1.0, 1.6).set_delay(0.3)
	tw.tween_callback(func(): _poeira.position = Vector3(0, subida_m + 3.3, -1.2); _poeira.restart(); _poeira.emitting = true; _tremor = 0.6; Audio.tocar("escudo_bloqueio", -8.0, 0.0))
	tw.tween_property(self, "abertura", 0.985, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)   # o peso desce um pouco…
	tw.tween_property(self, "abertura", 1.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)   # … e assenta
	tw.tween_callback(func(): estado = 2; aberto.emit())

func altura_livre_px() -> float:
	return abertura * subida_m * px_por_m

func _liberar() -> void:
	if not _livre: _livre = true; passagem_livre.emit()

func _process(d: float) -> void:
	_t += d; _tremor = maxf(_tremor - d * 1.5, 0.0)
	# parado (fechado ou aberto) o portão não muda: a SubViewport só redesenha durante a animação (ou 1× por segundo,
	# para a luz da sala de trás respirar); poupa muito quando a cena tem outras peças 3D
	var animando: bool = estado == 1 or _tremor > 0.0
	if animando: _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif _vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS or fmod(_t, 1.0) < d:
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_atualizar(d)
	if not _livre and altura_livre_px() >= ALTURA_LIVRE_PX: _liberar()

func _atualizar(d: float) -> void:
	if _grade == null: return
	var trep: float = sin(_t * 47.0) * 0.012 * _tremor
	_grade.position.y = _grade_y0 + abertura * subida_m - (0.03 * (1.0 - trava) if trava > 0.0 and tensao < 0.05 else 0.0) + trep
	for i in _travas.size():   # ferrolhos saem da grade para os lados
		var sx: float = -1.0 if i == 0 else 1.0
		_travas[i].position.x = _travas_x0[i] + sx * 0.3 * trava
	_fresta_sh.set_shader_parameter("luz", luz * (0.93 + 0.07 * sin(_t * 3.0) * sin(_t * 1.7)))
	_luz_fundo.light_energy = 1.8 * luz
	_luz_fogo.light_energy = 0.9 + 0.2 * sin(_t * 7.3) * sin(_t * 3.1)
	_correntes()

## Elos da corrente ao longo do caminho (frouxo = curva caída; esticado = reto). Os elos andam quando a corrente enrola.
func _correntes() -> void:
	var caminhos: Array = []   # listas de pontos (cada uma uma corrente)
	var topo_grade: float = _grade.position.y + 3.45
	if modelo == "portao":
		for i in 2:
			var sx: float = -1.0 if i == 0 else 1.0
			var olhal := Vector3(sx * 0.73, topo_grade + 0.02, _grade.position.z + 0.1)
			var tambor: Vector3 = _tambores[i].position + Vector3(0, -0.02, 0.22)   # sai pela frente do tambor
			caminhos.append(_curva(olhal, tambor, Vector3(sx * 0.35, -0.55, 0.25)))
			_tambores[i].rotation.x = -abertura * subida_m / 0.22
	else:
		var top: float = _grade.position.y + 3.25
		var pa: Vector3 = _polias[0].position; var pb: Vector3 = _polias[1].position
		var eng: Vector3 = _engr.position + Vector3(0.0, 0.6, 0.1)
		var c1: Array = _curva(eng, pa + Vector3(-0.17, 0, 0), Vector3(-0.25, -0.3, 0))
		var c2: Array = [pa + Vector3(0, 0.17, 0), pb + Vector3(0, 0.17, 0)]
		var c3: Array = _curva(pb + Vector3(0.17, 0, 0), Vector3(0.17, top, _grade.position.z + 0.08), Vector3(0.3, -0.2, 0))
		caminhos.append(c1 + c2 + c3)
		_engr.rotation.z = -giro_engrenagem * TAU * 0.25 - abertura * subida_m / 0.3
		for p in _polias: p.rotation.z = -abertura * subida_m / 0.17
	var mm: MultiMesh = _elos.multimesh; var k := 0
	var passo := 0.16
	for pts in caminhos:
		var acum := 0.0; var fase: float = fmod(abertura * subida_m, passo * 2.0)
		for j in range(pts.size() - 1):
			var a: Vector3 = pts[j]; var b: Vector3 = pts[j + 1]; var seg := a.distance_to(b)
			if seg < 0.001: continue
			var dir := (b - a) / seg
			var s: float = fmod(passo - fmod(acum + fase, passo), passo)
			while s < seg and k < mm.instance_count:
				var lado := Vector3.FORWARD if absf(dir.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
				var n1 := dir.cross(lado).normalized(); var n2 := dir.cross(n1)
				var eixo: Vector3 = n1 if (int(floor((acum + s + fase) / passo)) % 2 == 0) else n2
				var bx := dir * 1.6; var by := eixo; var bz := dir.cross(eixo)
				mm.set_instance_transform(k, Transform3D(Basis(bx, by, bz), a + dir * s)); k += 1
				s += passo
			acum += seg
	mm.visible_instance_count = k

## Corrente de a até b: esticada = reta; frouxa = barriga para o lado `queda` (curva de Bézier).
func _curva(a: Vector3, b: Vector3, queda: Vector3) -> Array:
	var m: Vector3 = (a + b) * 0.5 + queda * (1.0 - tensao)
	var out := []
	for i in 13:
		var t := i / 12.0
		out.append(a.lerp(m, t).lerp(m.lerp(b, t), t))
	return out
