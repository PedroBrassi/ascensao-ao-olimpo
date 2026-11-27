extends Node2D
## Portão do cenário final dos Portões (pintura s41). Camadas, de trás para a frente:
##   fundo limpo (corredor atrás do vão, na cena) → luz da sala de trás → GRADE 3D → arco/muralha (a pintura com o vão
##   recortado) → correntes que se movem.
## A grade (assets/modelos/grade_s41.glb) é renderizada DE FRENTE numa SubViewport e projetada no vão por uma
## homografia (shader homografia.gdshader): os 4 cantos do plano da grade na pintura vêm das faixas rebitadas e das
## pontas pintadas, então barras, faixas e pontas ficam na perspectiva da imagem. Subindo, ela passa por trás do arco.
## abrir(): ferrolho solta → correntes esticam → grade sobe e assenta com peso. A colisão libera (sinal
## `passagem_livre`) quando a folga VISÍVEL no lado por onde o herói entra passa de ALTURA_LIVRE_PX.
## Coordenadas em pixels da tela (1280×720): o nó fica na origem.
signal passagem_livre
signal aberto
const ALTURA_LIVRE_PX := 122.0
const W := 2.94                      # plano da grade (m): u 0..1 ↔ x −W/2..W/2
const H := 4.6                       #                     v 0..1 ↔ y 0..H  (v = 1 ↔ 420 px no batente esquerdo)
const SUBIDA := 2.85                 # quanto a grade sobe (m)
const CANTOS := [Vector2(873, 582), Vector2(1108, 636), Vector2(1108, 94), Vector2(873, 162)]   # (u,v) = (0,0) (1,0) (1,1) (0,1)
const U_ENTRADA := 0.12              # onde o herói passa (perto do batente esquerdo)
const RES := 2.0
const FRENTE := "res://assets/cenario/ares/entrada_s41_frente.png"
const FRENTE_POS := Vector2(800, 0)
const LUZ := "res://assets/cenario/ares/entrada_s41_luz.png"
const CORRENTE := "res://assets/cenario/ares/corrente_s41.png"
## correntes: topo (fora da tela) → gancho no arco, onde entram na pedra
const CORRENTES := [[Vector2(880, -12), Vector2(880, 166)], [Vector2(1095, -12), Vector2(1095, 150)]]
const ELO := 37.0                    # período da textura da corrente (px)
var abertura: float = 0.0
var tensao: float = 0.0
var trava: float = 0.0
var luz: float = 0.0
var estado: int = 0
var _livre := false
var _t := 0.0
var _tremor := 0.0
var _vp: SubViewport
var _grade: Node3D
var _trava3d: Node3D
var _trava_x0: float
var _luz_spr: Sprite2D
var _linhas: Array[ColorRect] = []
var _poeira: CPUParticles2D

func _ready() -> void:
	position = Vector2.ZERO
	# grade 3D de frente
	_vp = SubViewport.new(); _vp.size = Vector2i(int(268 * RES), int(420 * RES)); _vp.transparent_bg = true; _vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X; _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_vp)
	var cena: Node3D = load("res://assets/modelos/grade_s41.glb").instantiate(); _vp.add_child(cena)
	_grade = cena.find_child("Grade", true, false); _trava3d = cena.find_child("Trava", true, false); _trava_x0 = _trava3d.position.x
	# cores tiradas da grade pintada: ferro marrom-escuro enferrujado, faixas de bronze escuro com brilho nas bordas
	var ferro := StandardMaterial3D.new(); ferro.albedo_color = Color(0.2, 0.15, 0.12); ferro.metallic = 0.55; ferro.roughness = 0.55
	var bronze := StandardMaterial3D.new(); bronze.albedo_color = Color(0.48, 0.3, 0.16); bronze.metallic = 0.75; bronze.roughness = 0.32
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var nm := String(mi.mesh.surface_get_material(i).resource_name) if mi.mesh.surface_get_material(i) else ""
			mi.set_surface_override_material(i, bronze if nm.begins_with("Bronze") else ferro)
	var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.5, 0.45, 0.45); env.ambient_light_energy = 0.35
	var we := WorldEnvironment.new(); we.environment = env; _vp.add_child(we)
	var sol := DirectionalLight3D.new(); sol.light_color = Color(1.0, 0.72, 0.5); sol.light_energy = 1.5
	sol.rotation_degrees = Vector3(-34, -62, 0); _vp.add_child(sol)   # luz quente das tochas, rasante pela esquerda (como na pintura)
	var contra := DirectionalLight3D.new(); contra.light_color = Color(0.55, 0.6, 0.75); contra.light_energy = 0.35
	contra.rotation_degrees = Vector3(-10, 60, 0); _vp.add_child(contra)   # contraluz fria do corredor, à direita
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = H; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.position = Vector3(0, H / 2.0, 20); _vp.add_child(cam); cam.current = true
	# luz da sala de trás (atrás da grade, dentro do vão)
	_luz_spr = Sprite2D.new(); _luz_spr.texture = load(LUZ); _luz_spr.centered = false; _luz_spr.position = Vector2(840, 180); _luz_spr.modulate.a = 0.0
	var ca := CanvasItemMaterial.new(); ca.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _luz_spr.material = ca; add_child(_luz_spr)
	# grade projetada no vão
	var r := ColorRect.new(); r.position = Vector2(850, 80); r.size = Vector2(285, 580); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/homografia.gdshader")
	m.set_shader_parameter("textura", _vp.get_texture()); m.set_shader_parameter("origem", r.position)
	m.set_shader_parameter("hinv", _homografia_inversa()); r.material = m; add_child(r)
	# arco e muralha da pintura por cima da grade
	var fr := Sprite2D.new(); fr.texture = load(FRENTE); fr.centered = false; fr.position = FRENTE_POS; add_child(fr)
	# correntes (textura recortada da própria pintura; os elos andam quando enrolam)
	var tex: Texture2D = load(CORRENTE)
	for c in CORRENTES:
		var a: Vector2 = c[0]; var b: Vector2 = c[1]
		var r2 := ColorRect.new(); r2.position = Vector2(a.x - 14.0 - 12.0, a.y); r2.size = Vector2(28.0 + 24.0, b.y - a.y)
		r2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/corrente_rolando.gdshader")
		sm.set_shader_parameter("textura", tex); sm.set_shader_parameter("periodo", ELO)
		sm.set_shader_parameter("comprimento", b.y - a.y); sm.set_shader_parameter("largura", 52.0)
		r2.material = sm; add_child(r2); _linhas.append(r2)
	_poeira = CPUParticles2D.new(); _poeira.emitting = false; _poeira.one_shot = true; _poeira.explosiveness = 0.85; _poeira.amount = 40
	_poeira.lifetime = 1.3; _poeira.position = Vector2(990, 215); _poeira.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_poeira.emission_rect_extents = Vector2(110, 8); _poeira.direction = Vector2(0, 1); _poeira.spread = 30; _poeira.gravity = Vector2(0, 160)
	_poeira.initial_velocity_min = 10; _poeira.initial_velocity_max = 60; _poeira.scale_amount_min = 1.5; _poeira.scale_amount_max = 3.5
	_poeira.color = Color(0.6, 0.55, 0.5, 0.55); add_child(_poeira)
	_atualizar()

## Homografia (u,v) → tela a partir dos 4 cantos; devolve a inversa (tela → u,v) para o shader.
func _homografia_inversa() -> Basis:
	var src := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var a: Array = []; var b: Array = []
	for i in 4:
		var u: float = src[i].x; var v: float = src[i].y; var x: float = CANTOS[i].x; var y: float = CANTOS[i].y
		a.append([u, v, 1.0, 0.0, 0.0, 0.0, -u * x, -v * x]); b.append(x)
		a.append([0.0, 0.0, 0.0, u, v, 1.0, -u * y, -v * y]); b.append(y)
	var h: Array = _resolver(a, b)
	# Basis guarda colunas: shader usa mat3(hinv) * vec3(x, y, 1)
	var mh := Basis(Vector3(h[0], h[3], h[6]), Vector3(h[1], h[4], h[7]), Vector3(h[2], h[5], 1.0))
	return mh.inverse()

func _resolver(a: Array, b: Array) -> Array:   # eliminação de Gauss 8×8
	var n := 8
	for i in n:
		var p := i
		for k in range(i + 1, n): if absf(a[k][i]) > absf(a[p][i]): p = k
		var tmp = a[i]; a[i] = a[p]; a[p] = tmp; var tb = b[i]; b[i] = b[p]; b[p] = tb
		for k in range(i + 1, n):
			var f: float = a[k][i] / a[i][i]
			for j in range(i, n): a[k][j] -= f * a[i][j]
			b[k] -= f * b[i]
	var x := []; x.resize(n)
	for i in range(n - 1, -1, -1):
		var s: float = b[i]
		for j in range(i + 1, n): s -= a[i][j] * x[j]
		x[i] = s / a[i][i]
	return x

func abrir(rapido: bool = false) -> void:
	if estado != 0: return
	estado = 1
	if rapido:
		trava = 1.0; tensao = 1.0; abertura = 1.0; luz = 1.0; estado = 2; _atualizar(); _liberar(); aberto.emit(); return
	var tw := create_tween()
	tw.tween_callback(func(): Audio.tocar("escudo_bloqueio", -4.0, 0.0); _tremor = 0.3)
	tw.tween_property(self, "trava", 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)        # ferrolho solta
	tw.tween_callback(func(): Audio.tocar("correntes_irromper", -3.0, 0.0))
	tw.tween_property(self, "tensao", 1.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)   # correntes esticam
	tw.parallel().tween_property(self, "_tremor", 0.3, 0.1)
	tw.tween_callback(func(): Audio.tocar("portal_abre", -4.0, 0.0))
	tw.tween_property(self, "abertura", 1.035, 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT) # sobe, pesada
	tw.parallel().tween_property(self, "luz", 1.0, 1.8).set_delay(0.3)
	tw.tween_callback(func(): _poeira.restart(); _poeira.emitting = true; _tremor = 0.7; Audio.tocar("escudo_bloqueio", -8.0, 0.0))
	tw.tween_property(self, "abertura", 0.985, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "abertura", 1.0, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): estado = 2; aberto.emit())

## Folga visível (px) embaixo da grade no ponto por onde o herói entra.
func altura_livre_px() -> float:
	var v: float = abertura * SUBIDA / H
	var base: Vector2 = CANTOS[0].lerp(CANTOS[1], U_ENTRADA); var topo: Vector2 = CANTOS[3].lerp(CANTOS[2], U_ENTRADA)
	return base.distance_to(topo) * v

func _liberar() -> void:
	if not _livre: _livre = true; passagem_livre.emit()

func _process(d: float) -> void:
	_t += d; _tremor = maxf(_tremor - d * 1.5, 0.0)
	var animando: bool = estado == 1 or _tremor > 0.0
	if animando: _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif _vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS: _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_atualizar()
	if not _livre and altura_livre_px() >= ALTURA_LIVRE_PX: _liberar()

func _atualizar() -> void:
	var trep: float = sin(_t * 47.0) * 0.012 * _tremor
	var cai: float = 0.04 * trava * (1.0 - tensao) if tensao < 0.5 else 0.0   # solto do ferrolho, assenta um dedo antes de esticar
	_grade.position.y = abertura * SUBIDA - cai + trep
	_trava3d.position.x = _trava_x0 - 1.8 * trava
	_luz_spr.modulate.a = luz * (0.9 + 0.1 * sin(_t * 3.0) * sin(_t * 1.7))
	var recolhido: float = abertura * SUBIDA / H * 420.0   # px de corrente puxados para cima
	for i in _linhas.size():
		var sm: ShaderMaterial = _linhas[i].material
		sm.set_shader_parameter("folga", 9.0 * (1.0 - tensao) * (1.0 if i == 0 else -1.0) + trep * 300.0)
		sm.set_shader_parameter("desloc", recolhido)
