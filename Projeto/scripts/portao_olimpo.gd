extends Node2D
## Portal do Olimpo no patamar da Subida (arte aprovada por Pedro: arco s31 com águia; grade modelada no Blender).
## Camadas, de trás para a frente (todas em px da arte, sob um nó com ESCALA):
##   luz do palácio + GRADE 3D, recortadas pela máscara do vão (clip_children) → arco/colunas/águia/degraus (a arte com
##   o vão aberto, portal_olimpo_camadas.py).
## A grade (assets/modelos/grade_olimpo.glb, portao_olimpo_blender.py) é renderizada de frente numa SubViewport.
## abrir(): estalo dourado → a grade sobe por trás do arco (some pela máscara) e assenta; a luz do palácio acende.
## `passagem_livre` sai quando a folga VISÍVEL embaixo da grade passa de ALTURA_LIVRE_PX (altura do herói + folga).
## A colisão do vão (parede) só sai nesse momento. Coordenadas: o nó fica na origem da tela; o vão é medido em
## `vao_tela()`.
signal passagem_livre
signal aberto
const FRENTE := "res://assets/cenario/zeus/portal_olimpo_frente.png"
const MASCARA := "res://assets/cenario/zeus/portal_olimpo_vao.png"
const GRADE := "res://assets/modelos/grade_olimpo.glb"
const ESCALA := 0.36
const VAO := Rect2(249, 289, 228, 518)     # vão na arte recortada (x, topo do arco, largura, altura até a soleira)
const W := 2.28; const H := 5.18           # grade em metros (1 m = 100 px da arte)
const ALTURA_LIVRE_PX := 152.0             # folga visível (px da tela) para o herói (146 px de colisão) passar
const RES := 3.0
@export var soleira := Vector2(1140, 313.6)   # centro da soleira do vão na tela (linha dos pés do patamar)
var abertura: float = 0.0   # 0 fechado .. 1 grade toda dentro do arco
var luz: float = 0.15
var estado: int = 0         # 0 fechado, 1 abrindo, 2 aberto
var _livre := false
var _t := 0.0
var _tremor := 0.0
var _raiz: Node2D
var _grade_rect: TextureRect
var _luz_rect: TextureRect
var _vp: SubViewport
var _faiscas: CPUParticles2D
var _parede: StaticBody2D

func _ready() -> void:
	position = Vector2.ZERO
	_raiz = Node2D.new(); _raiz.scale = Vector2.ONE * ESCALA
	_raiz.position = soleira - Vector2(VAO.position.x + VAO.size.x / 2.0, VAO.end.y) * ESCALA; add_child(_raiz)
	# grade 3D de frente
	_vp = SubViewport.new(); _vp.size = Vector2i(int(VAO.size.x * ESCALA * RES), int(VAO.size.y * ESCALA * RES)); _vp.transparent_bg = true
	_vp.own_world_3d = true; _vp.msaa_3d = Viewport.MSAA_4X; _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_vp)
	var cena: Node3D = load(GRADE).instantiate(); _vp.add_child(cena)
	var ouro := StandardMaterial3D.new(); ouro.albedo_color = Color(0.98, 0.76, 0.34); ouro.metallic = 0.85; ouro.roughness = 0.28
	var escuro := StandardMaterial3D.new(); escuro.albedo_color = Color(0.62, 0.43, 0.16); escuro.metallic = 0.8; escuro.roughness = 0.38
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var nm := String(mi.mesh.surface_get_material(i).resource_name) if mi.mesh.surface_get_material(i) else ""
			mi.set_surface_override_material(i, escuro if nm.begins_with("OuroEscuro") else ouro)
	var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.95, 0.9, 0.82); env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new(); we.environment = env; _vp.add_child(we)
	var sol := DirectionalLight3D.new(); sol.light_color = Color(1.0, 0.92, 0.78); sol.light_energy = 1.6
	sol.rotation_degrees = Vector3(-30, -40, 0); _vp.add_child(sol)   # luz do dia vinda da esquerda, como na arte
	var contra := DirectionalLight3D.new(); contra.light_color = Color(1.0, 0.8, 0.45); contra.light_energy = 0.6
	contra.rotation_degrees = Vector3(-15, 160, 0); _vp.add_child(contra)   # brilho quente do palácio atrás da grade
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = H; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.position = Vector3(0, H / 2.0, 20); _vp.add_child(cam); cam.current = true
	# máscara do vão: só o que está dentro dela aparece (a grade some por trás do arco ao subir)
	var mascara := Sprite2D.new(); mascara.texture = load(MASCARA); mascara.centered = false
	mascara.clip_children = CanvasItem.CLIP_CHILDREN_ONLY; _raiz.add_child(mascara)
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1.0, 0.97, 0.85), Color(1.0, 0.8, 0.42), Color(0.55, 0.36, 0.14)]); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.75); gt.fill_to = Vector2(1.1, 0.0); gt.width = 64; gt.height = 128
	_luz_rect = TextureRect.new(); _luz_rect.texture = gt; _luz_rect.position = VAO.position - Vector2(0, 4); _luz_rect.size = VAO.size + Vector2(0, 8)
	_luz_rect.stretch_mode = TextureRect.STRETCH_SCALE; _luz_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; mascara.add_child(_luz_rect)
	_grade_rect = TextureRect.new(); _grade_rect.texture = _vp.get_texture(); _grade_rect.position = VAO.position; _grade_rect.size = VAO.size
	_grade_rect.stretch_mode = TextureRect.STRETCH_SCALE; _grade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; mascara.add_child(_grade_rect)
	var sombra := ColorRect.new(); sombra.color = Color(0.25, 0.16, 0.08, 0.35); sombra.position = Vector2(VAO.position.x, VAO.end.y - 10); sombra.size = Vector2(VAO.size.x, 12)
	mascara.add_child(sombra)   # sombra da grade na soleira
	var fr := Sprite2D.new(); fr.texture = load(FRENTE); fr.centered = false; _raiz.add_child(fr)
	_faiscas = CPUParticles2D.new(); _faiscas.emitting = false; _faiscas.one_shot = true; _faiscas.explosiveness = 0.8; _faiscas.amount = 36
	_faiscas.lifetime = 1.1; _faiscas.position = soleira + Vector2(0, -VAO.size.y * ESCALA); _faiscas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_faiscas.emission_rect_extents = Vector2(VAO.size.x * ESCALA * 0.5, 4); _faiscas.direction = Vector2(0, 1); _faiscas.spread = 40; _faiscas.gravity = Vector2(0, 220)
	_faiscas.initial_velocity_min = 20; _faiscas.initial_velocity_max = 70; _faiscas.scale_amount_min = 1.5; _faiscas.scale_amount_max = 3.0
	_faiscas.color = Color(1.0, 0.88, 0.5, 0.9); add_child(_faiscas)
	# parede no vão até a passagem liberar
	var r := vao_tela()
	_parede = StaticBody2D.new(); var col := CollisionShape2D.new(); var rs := RectangleShape2D.new(); rs.size = Vector2(16, r.size.y)
	col.shape = rs; _parede.position = Vector2(r.position.x + 8.0, r.position.y + r.size.y / 2.0); _parede.add_child(col); add_child(_parede)
	_atualizar()

## Vão do portal na tela (x, topo do arco, largura, altura até a soleira).
func vao_tela() -> Rect2:
	return Rect2(_raiz.position + VAO.position * ESCALA, VAO.size * ESCALA)

## Folga visível (px da tela) entre a soleira e a base da grade.
func folga_px() -> float: return abertura * VAO.size.y * ESCALA

func abrir(rapido: bool = false) -> void:
	if estado != 0: return
	estado = 1
	if rapido:
		abertura = 1.0; luz = 1.0; estado = 2; _atualizar(); _liberar(); aberto.emit(); return
	var tw := create_tween()
	tw.tween_callback(func(): Audio.tocar("escudo_bloqueio", -5.0, 0.0); _tremor = 0.25; _faiscas.restart(); _faiscas.emitting = true)
	tw.tween_property(self, "abertura", 0.04, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)   # destrava (pequeno salto)
	tw.tween_callback(func(): Audio.tocar("portal_abre", -4.0, 0.0))
	tw.tween_property(self, "abertura", 1.02, 2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)   # sobe por trás do arco
	tw.parallel().tween_property(self, "luz", 1.0, 1.6).set_delay(0.2)
	tw.tween_property(self, "abertura", 1.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): estado = 2; _tremor = 0.4; Audio.tocar("escudo_bloqueio", -10.0, 0.0); aberto.emit())

func _liberar() -> void:
	if _livre: return
	_livre = true
	if is_instance_valid(_parede): _parede.queue_free()
	passagem_livre.emit()

func livre() -> bool: return _livre

func _process(delta: float) -> void:
	_t += delta; _tremor = maxf(_tremor - delta, 0.0)
	if not _livre and folga_px() >= ALTURA_LIVRE_PX: _liberar()
	_atualizar()

func _atualizar() -> void:
	if _grade_rect == null: return
	var tr: float = sin(_t * 70.0) * 3.0 * _tremor
	_grade_rect.position = VAO.position + Vector2(tr, -abertura * VAO.size.y)
	# fechado: o salão atrás da grade é penumbra dourada; abrindo, a luz do palácio toma o vão
	var k: float = luz * (0.92 + 0.08 * sin(_t * 2.3))
	_luz_rect.modulate = Color(0.45, 0.36, 0.28, 0.9).lerp(Color(1, 1, 1, 1), k)
