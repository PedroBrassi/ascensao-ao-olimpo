extends Node2D
## Espelho da Galeria em 3D (modelo Tripo → Blender: "Base" fixa e "Moldura" com pivô no eixo dos pinos), renderizado
## numa SubViewport própria com câmera ortográfica e mostrado como sprite na cena 2D. A posição deste nó é o pivô
## (centro dos pinos) na tela. `angulo` = ângulo da normal do espelho na tela (graus, y para baixo), o mesmo da
## lógica do feixe (sala_espelhos.gd): a moldura gira em X até a linha visível do espelho ficar perpendicular a ele.
## O vidro existe dos dois lados (espelho de dupla face), então continua reconhecível nas posições do puzzle.
const MODELO := "res://assets/modelos/espelho_galeria.glb"
const PX := 512                 # resolução da SubViewport (quadrada)
const ORTHO := 1.5              # metros verticais visíveis (modelo com acabamento: pivô a 0,76 m, topo ~1,13 m)
const ALVO := Vector3(0, 0.6, 0)
const YAW := 28.0               # câmera quase ao longo do pino (+X), 28° de lado …
const ELEV := 30.0              # … e 30° de cima (o espelho quase deitado ainda mostra o vidro)
@export var altura_tela: float = 133.0   # pixels por metro do modelo (altura total = 1 m)
var angulo: float = 0.0: set = _set_angulo
var aceso: float = 0.0
var _vp: SubViewport
var _cam: Camera3D
var _mold: Node3D
var _spr: Sprite2D
var _theta: float = 0.0         # rotação atual da moldura (rad)
var _t: float = 0.0
var _flash: float = 0.0
var pe: Vector2 = Vector2.ZERO   # onde fica o chão do modelo (centro do fundo da base de bronze), relativo ao pivô, na tela

func _ready() -> void:
	_vp = SubViewport.new(); _vp.size = Vector2i(PX, PX); _vp.transparent_bg = true; _vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _vp.msaa_3d = Viewport.MSAA_4X; add_child(_vp)
	var cena: Node3D = load(MODELO).instantiate(); _vp.add_child(cena)
	_mold = cena.find_child("Moldura", true, false)
	var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1.0, 0.86, 0.82); env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new(); we.environment = env; _vp.add_child(we)
	var sol := DirectionalLight3D.new(); sol.light_energy = 1.35; sol.light_color = Color(1.0, 0.93, 0.8)
	sol.rotation_degrees = Vector3(-38, 40, 0); _vp.add_child(sol)   # luz quente vindo da janela (esquerda, alto)
	_cam = Camera3D.new(); _cam.projection = Camera3D.PROJECTION_ORTHOGONAL; _cam.size = ORTHO
	var y := deg_to_rad(YAW); var e := deg_to_rad(ELEV)
	_vp.add_child(_cam)
	_cam.look_at_from_position(ALVO + Vector3(cos(y) * cos(e), sin(e), sin(y) * cos(e)) * 3.0, ALVO, Vector3.UP)
	_cam.current = true
	_spr = Sprite2D.new(); _spr.texture = _vp.get_texture(); _spr.centered = false; add_child(_spr)
	var k: float = altura_tela / (PX / ORTHO)
	_spr.scale = Vector2.ONE * k
	var piv: Vector2 = _cam.unproject_position(_mold.global_position)   # o pivô do modelo fica na posição deste nó
	_spr.position = -piv * k
	pe = (_cam.unproject_position(Vector3.ZERO) - piv) * k
	_set_angulo(angulo)
	queue_redraw()

func _draw() -> void:  # sombra de contato sob a base (no chão ou no topo da coluna): o espelho parece apoiado
	var pts := PackedVector2Array()
	for i in 25: pts.append(pe + Vector2(cos(TAU * i / 24.0) * 24.0, sin(TAU * i / 24.0) * 6.0 + 1.0))
	draw_colored_polygon(pts, Color(0.12, 0.05, 0.06, 0.35))

## Ângulo da moldura (rad) que deixa a linha do espelho, vista pela câmera, perpendicular à normal `a` (graus).
## Duas soluções por volta: fica a mais próxima da atual (o giro anima pelo caminho curto).
func theta_para(a: float) -> float:
	if _cam == null: return 0.0
	var alvo := Vector2.RIGHT.rotated(deg_to_rad(a + 90.0))
	var direita := _cam.global_transform.basis.x; var cima := _cam.global_transform.basis.y
	var t0 := Vector3(0, 1, -0.24).normalized()   # eixo longo da moldura em repouso (Blender (0, .24, 1) → Godot)
	var melhor := 0.0; var erro := INF
	for i in 720:
		var th := deg_to_rad(i * 0.5)
		var t := t0.rotated(Vector3.RIGHT, th)
		var s := Vector2(t.dot(direita), -t.dot(cima))
		if s.length() < 0.05: continue
		var e: float = absf(s.normalized().cross(alvo))           # 0 = paralelos (qualquer sentido)
		var d: float = absf(wrapf(th - _theta, -PI, PI))
		var custo: float = e + d * 0.0005
		if custo < erro: erro = custo; melhor = th
	return melhor

func _set_angulo(a: float) -> void:
	angulo = a
	if _mold == null: return
	_theta = theta_para(a); _mold.rotation.x = _theta

## Compatível com o vidro 2D antigo: "aceso" (0–1) clareia o espelho; "varredura" dá um brilho rápido no giro.
func set_shader_parameter(nome: String, v: float) -> void:
	if nome == "aceso": aceso = v
	elif nome == "varredura" and v >= 0.0 and v < 0.1: _flash = 1.0

func _process(delta: float) -> void:
	_t += delta; _flash = maxf(_flash - delta * 3.0, 0.0)
	var b: float = 1.0 + 0.18 * aceso + 0.25 * _flash
	_spr.modulate = Color(b, b * (1.0 - 0.04 * aceso), b * (1.0 + 0.02 * aceso))
