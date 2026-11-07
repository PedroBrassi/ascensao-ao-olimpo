extends CharacterBody2D
## Patrulha horizontal. A posição inicial é o centro do percurso.

@export var velocidade: float = 45.0
@export var alcance: float = 150.0
@export var pausa: float = 1.0
@export var sprite_olha_para_direita: bool = true
@export_group("Ajuste visual")
@export var escala_idle: float = 0.35
@export var escala_walk: float = 0.385
@export var fps_walk: float = 8.0
# Linha do pé de apoio em cada recorte de 512 px. PNGs preservados.
@export var apoio_idle: PackedFloat32Array = PackedFloat32Array([443, 443, 442, 443, 443, 443])
@export var apoio_walk: PackedFloat32Array = PackedFloat32Array([414, 413, 415, 409, 412, 416])

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var timer: Timer = $Timer
@onready var deteccao: Area2D = $DeteccaoJogador

var origem_x: float
var direcao: float = 1.0
var esperando: bool = false
var em_alerta: bool = false
var _direcao_alerta: float = 1.0
var gravidade: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))

func _ready() -> void:
	origem_x = global_position.x
	timer.one_shot = true
	timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	timer.timeout.connect(_on_timer_timeout)
	sprite.frame_changed.connect(_alinhar_sprite)
	deteccao.entrou_em_alerta.connect(_entrar_em_alerta)
	deteccao.saiu_de_alerta.connect(_sair_de_alerta)
	_atualizar_animacao(false)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravidade * delta
	else:
		velocity.y = 0.0
	velocity.x = 0.0
	if not esperando and not em_alerta:
		var destino: float = origem_x + direcao * alcance
		var distancia: float = absf(destino - global_position.x)
		# Reduz o último passo para não ultrapassar o limite.
		velocity.x = direcao * minf(velocidade, distancia / delta)
	move_and_slide()
	if not esperando and not em_alerta:
		var destino: float = origem_x + direcao * alcance
		if absf(global_position.x - destino) <= 0.01 or is_on_wall():
			esperando = true
			velocity.x = 0.0
			timer.start(pausa)
	_atualizar_animacao(not em_alerta and not esperando and absf(get_position_delta().x) > 0.001)

func _entrar_em_alerta(_jogador: Node2D) -> void:
	em_alerta = true
	_direcao_alerta = direcao
	# Se a pausa da extremidade já começou, conserva seu tempo restante.
	timer.paused = true
	velocity.x = 0.0
	_atualizar_animacao(false)

func _sair_de_alerta() -> void:
	em_alerta = false
	timer.paused = false
	# A direção e o centro da patrulha não são alterados ao encarar o jogador.
	_atualizar_animacao(false)

func _on_timer_timeout() -> void:
	direcao *= -1.0
	esperando = false
	_atualizar_animacao(false)

func _atualizar_animacao(andando: bool) -> void:
	var direcao_visual: float = direcao
	if em_alerta:
		var jogador: Node2D = deteccao.alvo
		if is_instance_valid(jogador) and not jogador.is_queued_for_deletion():
			var distancia_x: float = jogador.global_position.x - global_position.x
			# Evita virar repetidamente quando as origens quase se sobrepõem.
			if absf(distancia_x) > 4.0:
				_direcao_alerta = signf(distancia_x)
		direcao_visual = _direcao_alerta
	sprite.flip_h = (direcao_visual < 0.0) if sprite_olha_para_direita else (direcao_visual > 0.0)
	var animacao: StringName = &"walk" if andando else &"idle"
	if sprite.animation != animacao or not sprite.is_playing():
		sprite.play(animacao)
	# Mantém os seis desenhos; regula a cadência com a velocidade física.
	var fps_base: float = sprite.sprite_frames.get_animation_speed(&"walk")
	sprite.speed_scale = (fps_walk / fps_base) * (velocidade / 45.0) if andando else 1.0
	_alinhar_sprite()

func _alinhar_sprite() -> void:
	var caminhando: bool = sprite.animation == &"walk"
	var apoios: PackedFloat32Array = apoio_walk if caminhando else apoio_idle
	if sprite.frame >= apoios.size():
		return
	var escala: float = escala_walk if caminhando else escala_idle
	sprite.scale = Vector2(escala, escala)
	var textura: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	# O fundo transparente varia: o pé desenhado, e não a borda do PNG,
	# deve coincidir com y=0, a base do corpo físico.
	sprite.position.y = (textura.get_height() * 0.5 - apoios[sprite.frame] - 1.0) * escala
