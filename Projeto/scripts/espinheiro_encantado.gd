extends CharacterBody2D
signal morreu
@export_group("Vida")
@export var vida_maxima: int = 3
@export var protecao_apos_acerto: float = 0.3
var vida: int
var derrotado: bool = false
var atordoamento: float = 0.0
var _protecao: float = 0.0
## Patrulha horizontal. A posição inicial é o centro do percurso.

@export var velocidade: float = 45.0
@export var alcance: float = 150.0
@export var pausa: float = 1.0
@export var sprite_olha_para_direita: bool = true
@export_group("Perseguição")
@export_range(1.0, 200.0, 1.0) var velocidade_perseguicao: float = 65.0
@export_range(70.0, 150.0, 1.0) var distancia_parada: float = 90.0
@export_range(1.0, 50.0, 1.0) var margem_retomada: float = 20.0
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
@onready var chao_adiante: RayCast2D = $ChaoAdiante
@onready var combate = $Combate

var origem_x: float
var direcao: float = 1.0
var esperando: bool = false
var em_alerta: bool = false
var perseguindo: bool = false
var limite_seguro: bool = false
var _aproximando: bool = false
var _moveu_em_alerta: bool = false
var _direcao_alerta: float = 1.0
var gravidade: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))

func _ready() -> void:
	vida = vida_maxima
	origem_x = global_position.x
	timer.one_shot = true
	timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	timer.timeout.connect(_on_timer_timeout)
	sprite.frame_changed.connect(_alinhar_sprite)
	deteccao.entrou_em_alerta.connect(_entrar_em_alerta)
	deteccao.saiu_de_alerta.connect(_sair_de_alerta)
	_atualizar_animacao(false)

func _physics_process(delta: float) -> void:
	_protecao = maxf(_protecao - delta, 0.0)
	atordoamento = maxf(atordoamento - delta, 0.0)
	sprite.modulate = Color(0.4, 0.4, 0.4, 0.45) if derrotado else (Color(1, 0.55, 0.55) if _protecao > 0 else (Color(0.72, 0.8, 1.0) if combate.fase == 3 else Color.WHITE))
	if not is_on_floor():
		velocity.y += gravidade * delta
	else:
		velocity.y = 0.0
	velocity.x = 0.0
	perseguindo = false
	limite_seguro = false
	if derrotado or atordoamento > 0 or combate.ocupado:
		pass
	elif em_alerta:
		_calcular_perseguicao(delta)
	elif not esperando:
		var destino: float = origem_x + direcao * alcance
		var distancia: float = absf(destino - global_position.x)
		# Reduz o último passo para não ultrapassar o limite.
		velocity.x = direcao * minf(velocidade, distancia / delta)
	move_and_slide()
	if em_alerta and absf(get_position_delta().x) > 0.001:
		perseguindo = true
		if not _moveu_em_alerta:
			# Uma pausa antiga não deve reaparecer no meio do caminho.
			timer.stop()
			esperando = false
			_moveu_em_alerta = true
	if not derrotado and not esperando and not em_alerta and not combate.ocupado:
		var destino: float = origem_x + direcao * alcance
		if absf(global_position.x - destino) <= 0.01 or is_on_wall():
			esperando = true
			velocity.x = 0.0
			timer.start(pausa)
	_atualizar_animacao(absf(get_position_delta().x) > 0.001 and not esperando)

func _calcular_perseguicao(delta: float) -> void:
	var jogador: Node2D = deteccao.alvo
	if not is_instance_valid(jogador) or jogador.is_queued_for_deletion():
		return
	var distancia_x: float = jogador.global_position.x - global_position.x
	var distancia: float = absf(distancia_x)
	if distancia <= distancia_parada + 0.05:
		_aproximando = false
	elif distancia >= distancia_parada + margem_retomada:
		_aproximando = true
	if not _aproximando or not is_on_floor():
		return
	# Esta etapa acompanha no chão; não tenta saltar atrás do jogador.
	if absf(jogador.global_position.y - global_position.y) > 110.0:
		return
	var lado: float = signf(distancia_x)
	var destino: float = clampf(jogador.global_position.x - lado * distancia_parada, origem_x - alcance, origem_x + alcance)
	var restante: float = (destino - global_position.x) * lado
	if restante <= 0.01:
		limite_seguro = distancia > distancia_parada + 0.1
		return
	# Testa além da frente da colisão e do próximo passo, somente contra o piso.
	var forma: RectangleShape2D = $CollisionShape2D.shape
	chao_adiante.position.x = lado * (forma.size.x * 0.5 + velocidade_perseguicao * delta + 8.0)
	chao_adiante.force_raycast_update()
	if not chao_adiante.is_colliding():
		limite_seguro = true
		return
	velocity.x = lado * minf(velocidade_perseguicao, restante / delta)

func _entrar_em_alerta(_jogador: Node2D) -> void:
	em_alerta = true
	_aproximando = false
	_moveu_em_alerta = false
	_direcao_alerta = direcao
	# Se a pausa da extremidade já começou, conserva seu tempo restante.
	timer.paused = true
	velocity.x = 0.0
	_atualizar_animacao(false)

func _sair_de_alerta() -> void:
	em_alerta = false
	perseguindo = false
	limite_seguro = false
	_aproximando = false
	timer.paused = false
	# A direção e o centro da patrulha não são alterados ao encarar o jogador.
	_atualizar_animacao(false)

func _on_timer_timeout() -> void:
	if derrotado:
		return
	direcao *= -1.0
	esperando = false
	_atualizar_animacao(false)

func _atualizar_animacao(andando: bool) -> void:
	var direcao_visual: float = direcao
	if combate.ocupado:
		direcao_visual = combate.lado_golpe
	elif em_alerta:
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
	sprite.speed_scale = (fps_walk / fps_base) * (absf(velocity.x) / 45.0) if andando else 1.0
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

func receber_dano(quantidade: int) -> bool:
	if derrotado or _protecao > 0 or quantidade <= 0:
		return false
	vida = maxi(vida - quantidade, 0)
	_protecao = protecao_apos_acerto
	atordoamento = 0.2
	velocity.x = 0.0
	combate.interromper()
	if vida == 0:
		derrotado = true
		remove_from_group(&"inimigos")
		em_alerta = false
		esperando = false
		perseguindo = false
		timer.stop()
		combate.habilitado = false
		combate.queue_redraw()
		deteccao.set_physics_process(false)
		deteccao.mostrar_area = false
		deteccao.set_deferred("monitoring", false)
		deteccao.alerta = false
		deteccao.alvo = null
		deteccao.get_node("Alerta").hide()
		deteccao.queue_redraw()
		collision_layer = 0
		morreu.emit()
	_atualizar_animacao(false)
	return true
