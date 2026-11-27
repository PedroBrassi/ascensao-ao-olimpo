extends Node2D
## Escudo de Ares (filho do protagonista): poder roubado de Ares, ativo só na fase de Hades (EstadoTeste.poder_atual()).
## Segurar a ação "magia" (K) ergue o escudo de bronze por até DURACAO s: nesse tempo QUALQUER golpe é bloqueado
## (sem dano; faíscas, som de metal e um leve recuo). Soltar ou esgotar → recarga. Com o escudo erguido o herói anda
## devagar e não ataca: o poder pede tempo certo, não dá para andar protegido o tempo todo.
## Fora do uso o escudo fica pendurado nas costas do herói (mostra que ele carrega o poder); ao erguer ele vem para a frente.
signal bloqueou
const DURACAO := 0.9
const RECARGA := 1.6
var recarga: float = 0.0
var ativo: float = 0.0       # > 0: escudo erguido (tempo restante)
var _erguer := 0.0           # 0 → 1 animação de erguer
var _flash := 0.0
var _tex: Texture2D
@onready var jogador: CharacterBody2D = get_parent()

func _ready() -> void:
	_tex = load("res://assets/portais/ares/emblema.png"); z_index = 2

func disponivel() -> bool: return EstadoTeste.poder_atual() == "ares"
func pronto() -> bool: return disponivel() and recarga <= 0.0 and ativo <= 0.0
func erguido() -> bool: return ativo > 0.0
func fracao() -> float:  # 1 = pronto; com o escudo erguido mostra o tempo que resta
	if ativo > 0.0: return ativo / DURACAO
	return 1.0 - clampf(recarga / RECARGA, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta * 3.0, 0.0)
	if not disponivel(): ativo = 0.0; _erguer = 0.0; visible = false; return
	visible = true
	var antes := recarga
	recarga = maxf(recarga - delta, 0.0)
	if antes > 0.0 and recarga <= 0.0: Audio.tocar("ui_navegar", -10.0, 0.0)
	var pode: bool = not jogador.derrotado and jogador.is_physics_processing()
	if ativo > 0.0:
		ativo = maxf(ativo - delta, 0.0)
		if not pode or not Input.is_action_pressed("magia") or ativo <= 0.0: _baixar()
	elif pode and Input.is_action_just_pressed("magia") and recarga <= 0.0:
		ativo = DURACAO; Audio.tocar("escudo_bloqueio", -12.0, 0.05)
	_erguer = move_toward(_erguer, 1.0 if ativo > 0.0 else 0.0, delta * 9.0)
	z_index = 2 if _erguer > 0.5 else -1  # nas costas: atrás do herói; erguido: na frente
	queue_redraw()

func _baixar() -> void:
	ativo = 0.0; recarga = RECARGA

## Chamado pelo protagonista quando um golpe o atingiria: bloqueia se o escudo estiver erguido.
## firme = true (corrente do Estige): o herói finca os pés — sem o recuo que os golpes de combate dão.
func tentar_bloquear(firme: bool = false) -> bool:
	if ativo <= 0.0: return false
	_flash = 1.0
	var lado: float = signf(jogador.get_node("Visual").scale.x)
	Audio.tocar("escudo_bloqueio", 0.0, 0.06)
	Efeitos.faiscas(jogador.global_position + Vector2(lado * 34, -80), Color(1, 0.75, 0.35), 18)
	Efeitos.tremer(4.0, 0.12)
	if firme: jogador.velocity = Vector2.ZERO; Efeitos.tremer(6.0, 0.15)
	elif jogador.has_method("empurrar"): jogador.empurrar(Vector2(-lado * 160.0, -60.0), 0.15)
	bloqueou.emit()
	return true

func _draw() -> void:
	if _tex == null: return
	var lado: float = signf(jogador.get_node("Visual").scale.x)
	var k: float = _erguer * _erguer * (3.0 - 2.0 * _erguer)  # suaviza a ida das costas para a frente
	var costas := Vector2(-lado * 18.0, -90.0); var frente := Vector2(lado * 34.0, -78.0)
	var c := costas.lerp(frente, k) + Vector2(0, -10.0 * sin(PI * k))  # passa por cima do ombro
	var d: float = lerpf(52.0, 74.0, k)
	var ang: float = lerpf(-lado * 0.35, 0.0, k)  # nas costas fica inclinado
	var a: float = lerpf(0.9, 0.95, k) if jogador.get_node("Visual").modulate.a > 0.5 else 0.45
	if _flash > 0.0: draw_circle(c, d * 0.62, Color(1, 0.8, 0.45, 0.45 * _flash))
	draw_set_transform(c, ang, Vector2.ONE)
	draw_texture_rect(_tex, Rect2(-Vector2(d, d) / 2.0, Vector2(d, d)), false, Color(lerpf(0.8, 1.0, k), lerpf(0.8, 1.0, k), lerpf(0.8, 1.0, k), a))
	draw_set_transform(Vector2.ZERO)
