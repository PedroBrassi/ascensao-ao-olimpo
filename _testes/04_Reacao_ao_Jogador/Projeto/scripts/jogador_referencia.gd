extends CharacterBody2D
## Referência controlável de 32 x 64 px, com medidas do protótipo existente.
## Apenas movimento, salto e retorno; sem vida ou combate.

@export var velocidade_maxima: float = 320.0
@export var aceleracao: float = 2200.0
@export var atrito: float = 2600.0
@export var aceleracao_no_ar: float = 1400.0
@export var velocidade_do_salto: float = 680.0
@export var gravidade: float = 1700.0
@export var gravidade_na_queda: float = 2400.0
@export var velocidade_maxima_de_queda: float = 1100.0
@export var corte_do_salto: float = 0.45
@export var tempo_coyote: float = 0.1
@export var tempo_buffer_do_salto: float = 0.12

var ponto_de_retorno: Vector2
var _coyote: float = 0.0
var _buffer: float = 0.0

func _ready() -> void:
	ponto_de_retorno = global_position

func _physics_process(delta: float) -> void:
	var direcao: float = Input.get_axis("mover_esquerda", "mover_direita")
	if not is_on_floor():
		var g: float = gravidade if velocity.y < 0.0 else gravidade_na_queda
		velocity.y = minf(velocity.y + g * delta, velocidade_maxima_de_queda)
	var taxa: float = aceleracao_no_ar
	if is_on_floor():
		taxa = aceleracao if direcao != 0.0 else atrito
	velocity.x = move_toward(velocity.x, direcao * velocidade_maxima, taxa * delta)
	_coyote = tempo_coyote if is_on_floor() else maxf(_coyote - delta, 0.0)
	_buffer = maxf(_buffer - delta, 0.0)
	if Input.is_action_just_pressed("pular"):
		_buffer = tempo_buffer_do_salto
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -velocidade_do_salto
		_buffer = 0.0
		_coyote = 0.0
	elif Input.is_action_just_released("pular") and velocity.y < 0.0:
		velocity.y *= corte_do_salto
	move_and_slide()
	if direcao != 0.0:
		$Visual.scale.x = 1.0 if direcao > 0.0 else -1.0
	if global_position.y > 880.0:
		reaparecer()

func reaparecer() -> void:
	global_position = ponto_de_retorno
	velocity = Vector2.ZERO
	_coyote = 0.0
	_buffer = 0.0
