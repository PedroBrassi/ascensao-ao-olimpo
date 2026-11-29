extends AnimatedSprite2D
## Escolhe a animação do protagonista a partir do estado do CharacterBody2D pai do nó Visual.
## Animações do pacote: parado, andar, correr, pular, atacar, dano, derrota.
@export var limiar_corrida: float = 200.0
@export var duracao_dano: float = 0.45
var _dano: float = 0.0
var _derrota_iniciada: bool = false
@onready var corpo: CharacterBody2D = get_parent().get_parent()
@onready var ataque = corpo.get_node_or_null("Ataque")

func _ready() -> void:
	# prévia da reforma visual (REFORMA_V001=1): com o poder de Hades, o herói usa a forma de Hades (ombreira-caveira,
	# braçadeira e espada de Hades, Tripo v001). REFORMA_BRILHO (0..1) reduz o brilho da essência para checar a silhueta.
	if OS.get_environment("REFORMA_V001") != "" and EstadoTeste.poder_atual() == "hades":
		sprite_frames = load("res://assets/characters/protagonista_hades/personagem.tres")
	if OS.get_environment("REFORMA_BRILHO") != "" and material is ShaderMaterial:
		material.set_shader_parameter("intensidade", float(OS.get_environment("REFORMA_BRILHO")))
	if corpo.has_signal("vida_alterada"):
		corpo.vida_alterada.connect(func(_a, _m): _dano = duracao_dano)
	play("parado")

func _unhandled_input(evento: InputEvent) -> void:
	# Tecla F9 (só no editor): alterna a essência (demonstração do shader na apresentação)
	if not EstadoTeste.modo_dev(): return  # atalho só no editor (fora da versão exportada)
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_F9:
		EstadoTeste.fase_essencia = (EstadoTeste.fase_essencia + 1) % 7

func _process(delta: float) -> void:
	if material is ShaderMaterial:
		material.set_shader_parameter("fase", EstadoTeste.fase_essencia)
	_dano = maxf(_dano - delta, 0.0)
	var alvo: String = "parado"
	var velocidade: float = 1.0
	if corpo.derrotado:
		if not _derrota_iniciada:
			_derrota_iniciada = true
			play("derrota")
		return
	_derrota_iniciada = false
	if ataque and ataque.fase != 0:
		# quadro escolhido pela fase do golpe (não por velocidade): a pose de contato (lâmina à frente, quadros 8–10)
		# fica exatamente na janela em que o golpe acerta. Preparo = quadros 2–7 (ergue e gira), recuperação = 11–17.
		if animation != "atacar": play("atacar")
		var dur: float = [1.0, ataque.preparacao, ataque.duracao, ataque.recuperacao][ataque.fase]
		var p: float = clampf(1.0 - ataque.tempo_restante / maxf(dur, 0.001), 0.0, 1.0)
		var faixa: Array = [[0, 0], [2, 7], [8, 10], [11, 17]][ataque.fase]
		speed_scale = 0.0
		frame = int(round(lerpf(faixa[0], faixa[1], p)))
		return
	elif _dano > 0.0:
		alvo = "dano"
		velocidade = sprite_frames.get_frame_count("dano") / sprite_frames.get_animation_speed("dano") / duracao_dano
	elif not corpo.is_on_floor():
		alvo = "pular"
	elif absf(corpo.velocity.x) > limiar_corrida:
		alvo = "correr"
	elif absf(corpo.velocity.x) > 20.0:
		alvo = "andar"
	speed_scale = velocidade
	if animation != alvo:
		play(alvo)
