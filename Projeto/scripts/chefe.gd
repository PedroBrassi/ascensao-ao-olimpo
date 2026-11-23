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
var _recuo: float = 0.0
var _t: float = 0.0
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
	velocity.x = _recuo
	_recuo = move_toward(_recuo, 0.0, 1600.0 * delta)
	_t += delta
	var aberto: bool = fase == Fase.RECUPERANDO and not derrotado
	sprite.modulate = Color(1, 0.6, 0.6) if _flash > 0 else (Color(0.72, 0.8, 1.0) if aberto else Color.WHITE)
	sprite.rotation = lerpf(sprite.rotation, (-lado * 0.14) if aberto else 0.0, 0.2)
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
					if tipo_ataque == "projetil": _disparar(); Audio.tocar("projetil_disparo", -2.0)
					elif tipo_ataque == "raio": Audio.tocar("raio_queda"); Efeitos.tremer(10.0, 0.35)
					else: Audio.tocar("golpe_inimigo", -2.0)
				Fase.GOLPE: fase = Fase.RECUPERANDO; tempo = recuperacao
				Fase.RECUPERANDO: fase = Fase.ESPERA; tempo = intervalo
	move_and_slide()
	sprite.flip_h = lado < 0
	if fase == Fase.RECUPERANDO:  # pose de abertura: arma baixa, corpo inclinado, cor fria
		_animar("parado", 0.25)
	elif fase != Fase.ESPERA:
		_animar("atacar", sprite.sprite_frames.get_frame_count("atacar") / sprite.sprite_frames.get_animation_speed("atacar") / (preparacao + duracao_golpe))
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
	var comum: bool = vida_maxima <= 6
	Audio.tocar("raio_aviso" if tipo_ataque == "raio" else "aviso_carga", -10.0 if comum else -3.0)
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
		if j.receber_dano(dano) and "velocity" in j:
			j.velocity.x = signf(j.global_position.x - global_position.x) * 420.0; j.velocity.y = -260.0  # empurrão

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
	var j := _jogador()
	var dir: float = signf(global_position.x - j.global_position.x) if j else -lado
	_recuo = dir * (90.0 if vida_maxima > 6 else 240.0)  # chefes recuam pouco, inimigos comuns mais
	Efeitos.impacto(global_position + Vector2(-dir * 20, -95 * escala / 0.7), Color(1, 0.85, 0.45), vida == 0)
	vida_alterada.emit(vida, vida_maxima)
	if vida == 0:
		derrotado = true
		remove_from_group(&"inimigos")
		collision_layer = 0
		fase = Fase.ESPERA
		sprite.speed_scale = 1.0
		sprite.play("derrota")
		Audio.tocar("inimigo_derrota", -2.0 if vida_maxima > 6 else -6.0)
		morreu.emit()
	return true

func _draw() -> void:
	if derrotado or fase == Fase.ESPERA:
		return
	if fase == Fase.RECUPERANDO:
		desenhar_abertura(self, Vector2(0, -235 * escala), tempo / maxf(recuperacao, 0.01), _t)
		return
	var z := _zona_golpe()
	var k: float = clampf(1.0 - tempo / maxf(preparacao, 0.01), 0.0, 1.0) if fase == Fase.PREPARANDO else 1.0
	var pulso: float = 0.5 + 0.5 * sin(_t * 22.0)
	var mao := Vector2(lado * 60, -70 * escala / 0.7)
	match tipo_ataque:
		"projetil":
			if fase == Fase.PREPARANDO:  # esfera que cresce na mão, com anéis
				for i in 3:
					draw_arc(mao, 10 + 22 * k + i * 6, 0, TAU, 32, Color(cor_ataque, (0.5 - i * 0.15) * k), 2.0, true)
				draw_circle(mao, 5 + 14 * k, Color(cor_ataque, 0.4 + 0.5 * k))
				draw_circle(mao, 3 + 6 * k, Color(1, 1, 1, 0.8 * k))
		"raio":
			var x: float = z.position.x + z.size.x / 2
			if fase == Fase.PREPARANDO:  # alvo no chão que se fecha + coluna fraca
				var meia: float = z.size.x / 2  # zona real de dano
				_elipse(Vector2(x, 0), meia + 50.0 * (1.0 - k), 12.0, Color(cor_ataque, 0.3 + 0.5 * k), false)
				_elipse(Vector2(x, 0), meia, 12.0, Color(cor_ataque, 0.15 + 0.35 * k * pulso), true)
				draw_rect(Rect2(z.position.x, -400, z.size.x, 400), Color(cor_ataque, 0.05 + 0.12 * k))
				draw_rect(Rect2(x - 3, -400, 6, 400), Color(cor_ataque, 0.15 + 0.2 * k))
			elif fase == Fase.GOLPE:
				var pts := PackedVector2Array([Vector2(x + 8, -420), Vector2(x - 22, -300), Vector2(x + 18, -190), Vector2(x - 16, -90), Vector2(x, 0)])
				draw_polyline(pts, Color(cor_ataque, 0.5), 18.0, true)
				draw_polyline(pts, Color(1, 1, 0.92), 6.0, true)
				_elipse(Vector2(x, 0), 80.0, 16.0, Color(1, 1, 0.8, 0.6), true)
		_:  # corpo: brilho no chão na frente do inimigo + arma acendendo
			var cx: float = z.position.x + z.size.x / 2
			if fase == Fase.PREPARANDO:  # mostra exatamente a área que vai doer
				draw_rect(z, Color(cor_ataque, 0.06 + 0.14 * k))
				draw_rect(z, Color(cor_ataque, 0.25 + 0.45 * k * pulso), false, 2.0)
				_elipse(Vector2(cx, 0), z.size.x / 2 * (0.6 + 0.4 * k), 12.0, Color(cor_ataque, 0.15 + 0.35 * k), true)
				_elipse(Vector2(cx, 0), z.size.x / 2, 12.0, Color(cor_ataque, 0.35 + 0.4 * k * pulso), false)
				draw_circle(mao, 4 + 8 * k, Color(cor_ataque, 0.5 * k))
			elif fase == Fase.GOLPE:  # arco do golpe
				var raio: float = minf(z.size.x * 0.85, z.size.y * 0.5)
				var c := Vector2(z.position.x + (0.0 if lado > 0 else z.size.x), z.position.y + z.size.y * 0.5)
				var a0: float = -PI * 0.45 if lado > 0 else PI * 1.45
				draw_rect(z, Color(cor_ataque, 0.18))
				draw_arc(c, raio, a0, a0 + lado * PI * 0.9, 24, Color(cor_ataque, 0.85), 10.0, true)
				draw_arc(c, raio, a0, a0 + lado * PI * 0.9, 24, Color(1, 1, 1, 0.7), 3.0, true)
				_elipse(Vector2(cx, 0), z.size.x / 2, 12.0, Color(cor_ataque, 0.45), true)

func _elipse(centro: Vector2, rx: float, ry: float, cor: Color, cheia: bool) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	if cheia: draw_colored_polygon(pts, cor)
	else: draw_polyline(pts, cor, 3.0, true)

## Sinal de abertura (recuperação): losango dourado pulsando + "ATAQUE!" e barra do tempo restante.
## Compartilhado com o Espinheiro (combate_espinheiro.gd).
static func desenhar_abertura(no: CanvasItem, topo: Vector2, restante: float, t: float) -> void:
	var p: float = 0.5 + 0.5 * sin(t * 14.0)
	var c := topo + Vector2(0, -18)
	var r: float = 11.0 + 3.0 * p
	var los := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	no.draw_colored_polygon(los, Color(1, 0.85, 0.3, 0.75 + 0.25 * p))
	los.append(los[0]); no.draw_polyline(los, Color(0.15, 0.08, 0.02), 2.0, true)
	var f: Font = UiEstilo.fonte_titulo(800)
	no.draw_string_outline(f, c + Vector2(-40, -20), "ATAQUE!", HORIZONTAL_ALIGNMENT_CENTER, 80, 17, 5, Color(0.1, 0.05, 0.0))
	no.draw_string(f, c + Vector2(-40, -20), "ATAQUE!", HORIZONTAL_ALIGNMENT_CENTER, 80, 17, Color(1, 0.88, 0.4))
	no.draw_rect(Rect2(c.x - 34, c.y + 20, 68, 5), Color(0.08, 0.06, 0.05, 0.9))
	no.draw_rect(Rect2(c.x - 34, c.y + 20, 68 * clampf(restante, 0.0, 1.0), 5), Color(1, 0.85, 0.3))
