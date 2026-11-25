extends Node2D
## Escudo de Ares (filho do protagonista): poder roubado de Ares, ativo só na fase de Hades (EstadoTeste.poder_atual()).
## Segurar a ação "magia" (K) ergue o escudo de bronze por até DURACAO s: nesse tempo QUALQUER golpe é bloqueado
## (sem dano; faíscas, som de metal e um leve recuo). Soltar ou esgotar → recarga. Com o escudo erguido o herói anda
## devagar e não ataca: o poder pede tempo certo, não dá para andar protegido o tempo todo.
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
	visible = _erguer > 0.01
	queue_redraw()

func _baixar() -> void:
	ativo = 0.0; recarga = RECARGA

## Chamado pelo protagonista quando um golpe o atingiria: bloqueia se o escudo estiver erguido.
func tentar_bloquear() -> bool:
	if ativo <= 0.0: return false
	_flash = 1.0
	var lado: float = signf(jogador.get_node("Visual").scale.x)
	Audio.tocar("escudo_bloqueio", 0.0, 0.06)
	Efeitos.faiscas(jogador.global_position + Vector2(lado * 34, -80), Color(1, 0.75, 0.35), 18)
	Efeitos.tremer(4.0, 0.12)
	if jogador.has_method("empurrar"): jogador.empurrar(Vector2(-lado * 160.0, -60.0), 0.15)
	bloqueou.emit()
	return true

func _draw() -> void:
	if _tex == null: return
	var lado: float = signf(jogador.get_node("Visual").scale.x)
	var d: float = 74.0 * (0.6 + 0.4 * _erguer)
	var c := Vector2(lado * (22.0 + 12.0 * _erguer), -78.0)
	if _flash > 0.0: draw_circle(c, d * 0.62, Color(1, 0.8, 0.45, 0.45 * _flash))
	draw_texture_rect(_tex, Rect2(c - Vector2(d, d) / 2.0, Vector2(d, d)), false, Color(1, 1, 1, 0.95 * _erguer))
