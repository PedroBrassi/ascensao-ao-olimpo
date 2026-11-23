extends CharacterBody2D
## Chefe genérico (deuses). Ciclo: aproximar → preparar (aviso visível) → golpe → recuperar.
## Tipos de ataque: "corpo" (área à frente), "projetil" (disparo em linha), "raio" (cai onde o jogador está).
signal vida_alterada(atual: int, maxima: int)
signal morreu

@export var nome_exibicao: String = "Afrodite"
@export var personagem: String = "afrodite"
@export var indice_essencia: int = 1
@export var vida_maxima: int = 12
@export var escala: float = 0.95
@export var velocidade: float = 70.0
@export var tipo_ataque: String = "projetil"
@export var distancia_preferida: float = 300.0
@export var alcance_corpo: float = 150.0
@export var preparacao: float = 0.8
@export var duracao_golpe: float = 0.2
@export var recuperacao: float = 1.0
@export var intervalo: float = 0.9
@export var dano: int = 1
@export var cor_ataque: Color = Color(1, 0.45, 0.8)
@export var velocidade_projetil: float = 420.0

enum Fase { ESPERA, PREPARANDO, GOLPE, RECUPERANDO }
var vida: int
var derrotado: bool = false
var fase: Fase = Fase.ESPERA
var tempo: float = 0.6
var lado: float = -1.0
var alvo_raio: Vector2
var _protecao: float = 0.0
var _flash: float = 0.0
var _atingidos: Dictionary = {}
var sprite: AnimatedSprite2D
var gravidade: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))

func _ready() -> void:
	add_to_group(&"inimigos")
	collision_layer = 4
	collision_mask = 1
	vida = vida_maxima
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://assets/characters/%s/personagem.tres" % personagem)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/essencia.gdshader")  # realce de leitura (fase 0)
	sprite.material = mat
	sprite.scale = Vector2(escala, escala)
	sprite.position = Vector2(0, -(128 - 16) * escala)
	add_child(sprite)
	sprite.play("parado")
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new(); r.size = Vector2(56, 150 * escala / 0.7)
	forma.shape = r; forma.position = Vector2(0, -r.size.y / 2)
	add_child(forma)

func _jogador() -> Node2D:
	return get_tree().get_first_node_in_group(&"jogador")

func _physics_process(delta: float) -> void:
	_protecao = maxf(_protecao - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	velocity.y = 0.0 if is_on_floor() else velocity.y + gravidade * delta
	velocity.x = 0.0
	sprite.modulate = Color(1, 0.6, 0.6) if _flash > 0 else Color.WHITE
	if derrotado:
		move_and_slide(); return
	var j := _jogador()
	if j == null:
		_animar("parado"); move_and_slide(); return
	var dx: float = j.global_position.x - global_position.x
	if fase == Fase.ESPERA:
		lado = signf(dx) if absf(dx) > 4 else lado
		var desejada: float = alcance_corpo * 0.8 if tipo_ataque == "corpo" else distancia_preferida
		if absf(absf(dx) - desejada) > 30.0:
			velocity.x = signf(dx) * velocidade * (1.0 if absf(dx) > desejada else -1.0)
		tempo -= delta
		var pronto: bool = absf(dx) <= alcance_corpo if tipo_ataque == "corpo" else true
		if tempo <= 0 and pronto and is_on_floor():
			_iniciar(j)
	else:
		tempo -= delta
		if fase == Fase.GOLPE:
			_aplicar_golpe(j)
		if tempo <= 0:
			match fase:
				Fase.PREPARANDO:
					fase = Fase.GOLPE; tempo = duracao_golpe
					if tipo_ataque == "projetil": _disparar()
				Fase.GOLPE: fase = Fase.RECUPERANDO; tempo = recuperacao
				Fase.RECUPERANDO: fase = Fase.ESPERA; tempo = intervalo
	move_and_slide()
	sprite.flip_h = lado < 0
	if fase != Fase.ESPERA:
		_animar("atacar", sprite.sprite_frames.get_frame_count("atacar") / sprite.sprite_frames.get_animation_speed("atacar") / (preparacao + duracao_golpe + recuperacao))
	elif _flash > 0.05:
		_animar("dano", 2.0)
	else:
		_animar("andar" if absf(velocity.x) > 1 else "parado")
	queue_redraw()

func _animar(nome: String, vel: float = 1.0) -> void:
	sprite.speed_scale = vel
	if sprite.animation != nome:
		sprite.play(nome)

func _iniciar(j: Node2D) -> void:
	fase = Fase.PREPARANDO; tempo = preparacao; _atingidos.clear()
	alvo_raio = Vector2(j.global_position.x, global_position.y)

func _zona_golpe() -> Rect2:
	if tipo_ataque == "raio":
		return Rect2(alvo_raio.x - 45 - global_position.x, -400, 90, 400)
	return Rect2(20 if lado > 0 else -20 - alcance_corpo, -110 * escala / 0.7, alcance_corpo, 110 * escala / 0.7)

func _aplicar_golpe(j: Node2D) -> void:
	if tipo_ataque == "projetil" or _atingidos.has(j.get_instance_id()):
		return
	var z := _zona_golpe(); z.position += global_position
	var cj := Rect2(j.global_position + Vector2(-25, -146), Vector2(50, 146))
	if z.intersects(cj) and j.has_method("receber_dano"):
		_atingidos[j.get_instance_id()] = true
		j.receber_dano(dano)

func _disparar() -> void:
	var p := preload("res://scripts/projetil.gd").new()
	p.direcao = lado; p.velocidade = velocidade_projetil; p.cor = cor_ataque; p.dano = dano
	p.global_position = global_position + Vector2(lado * 60, -70 * escala / 0.7)
	get_parent().add_child(p)

func receber_dano(quantidade: int) -> bool:
	if derrotado or _protecao > 0 or quantidade <= 0:
		return false
	vida = maxi(vida - quantidade, 0)
	_protecao = 0.35; _flash = 0.25
	vida_alterada.emit(vida, vida_maxima)
	if vida == 0:
		derrotado = true
		remove_from_group(&"inimigos")
		collision_layer = 0
		fase = Fase.ESPERA
		sprite.speed_scale = 1.0
		sprite.play("derrota")
		morreu.emit()
	return true

func _draw() -> void:
	if derrotado or fase == Fase.ESPERA:
		return
	var z := _zona_golpe()
	if fase == Fase.PREPARANDO:
		var k: float = 1.0 - tempo / maxf(preparacao, 0.01)
		if tipo_ataque == "projetil":
			draw_circle(Vector2(lado * 60, -70 * escala / 0.7), 6 + 14 * k, Color(cor_ataque, 0.35 + 0.5 * k))
		else:
			draw_rect(z, Color(cor_ataque, 0.12 + 0.2 * k))
			draw_rect(z, Color(cor_ataque, 0.9), false, 2)
	elif fase == Fase.GOLPE and tipo_ataque != "projetil":
		draw_rect(z, Color(cor_ataque, 0.55))
		if tipo_ataque == "raio":
			var x: float = z.position.x + z.size.x / 2
			draw_polyline(PackedVector2Array([Vector2(x, -400), Vector2(x - 20, -260), Vector2(x + 15, -150), Vector2(x - 10, 0)]), Color(1, 1, 0.8), 6)
