extends CharacterBody2D
## Patrulha horizontal. A posição inicial é o centro do percurso.

@export var velocidade: float = 45.0
@export var alcance: float = 150.0
@export var pausa: float = 1.0
@export var sprite_olha_para_direita: bool = true

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var timer: Timer = $Timer

var origem_x: float
var direcao: float = 1.0
var esperando: bool = false
var gravidade: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))

func _ready() -> void:
	origem_x = global_position.x
	timer.one_shot = true
	timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	timer.timeout.connect(_on_timer_timeout)
	_atualizar_animacao(false)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravidade * delta
	else:
		velocity.y = 0.0
	velocity.x = 0.0
	if not esperando:
		var destino: float = origem_x + direcao * alcance
		var distancia: float = absf(destino - global_position.x)
		# Reduz o último passo para não ultrapassar o limite.
		velocity.x = direcao * minf(velocidade, distancia / delta)
	move_and_slide()
	if not esperando:
		var destino: float = origem_x + direcao * alcance
		if absf(global_position.x - destino) <= 0.01 or is_on_wall():
			esperando = true
			velocity.x = 0.0
			timer.start(pausa)
	_atualizar_animacao(not esperando and absf(get_position_delta().x) > 0.001)

func _on_timer_timeout() -> void:
	direcao *= -1.0
	esperando = false
	_atualizar_animacao(false)

func _atualizar_animacao(andando: bool) -> void:
	sprite.flip_h = (direcao < 0.0) if sprite_olha_para_direita else (direcao > 0.0)
	var animacao: StringName = &"walk" if andando else &"idle"
	if sprite.animation != animacao or not sprite.is_playing():
		sprite.play(animacao)
