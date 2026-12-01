extends CharacterBody2D
## Protagonista (sprites do Tripo, ~110 px de altura; colisão 36 x 104 px).
## Movimento, salto, retorno e vida do primeiro teste de combate.

signal vida_alterada(atual: int, maxima: int)
signal morreu

@export var vida_maxima: int = 3
@export var tempo_invulneravel: float = 0.8
var vida: int
var derrotado: bool = false
var _protecao: float = 0.0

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
## Assenta o herói no piso ao entrar e ao reaparecer (v14): as cenas posicionam a origem ~52 px acima do chão e,
## com a física desligada para um diálogo, ele ficava suspenso. A origem é a base da colisão; a linha dos pés do
## sprite fica 2 px abaixo dela (sola encostada no piso). Desligue antes do add_child para entradas que sobem de
## propósito (a corrente das Fundações do Olimpo).
var assentar_ao_entrar: bool = true
const ASSENTAR_MAX := 160.0   # só assenta se houver piso até essa distância abaixo (não atravessa vãos)
var _coyote: float = 0.0
var _buffer: float = 0.0
var _no_chao: bool = true
var _passo: float = 0.0
var _empurrado: float = 0.0  # durante um empurrão o jogador não controla o movimento horizontal

func _ready() -> void:
	var sombra := Node2D.new(); sombra.set_script(load("res://scripts/sombra.gd")); sombra.name = "Sombra"
	add_child(sombra); move_child(sombra, 0)
	var spr := get_node_or_null("Visual/Sprite")
	if spr and spr.material is ShaderMaterial:  # realce dourado na silhueta do protagonista
		spr.material.set_shader_parameter("cor_realce", Color(1.0, 0.86, 0.55, 0.85))
	if assentar_ao_entrar:
		assentar()   # se o piso já está na cena (arenas); o adiado cobre cenas que montam o piso ou movem o herói depois
		assentar.call_deferred(true)
	ponto_de_retorno = global_position
	vida = vida_maxima
	var b := Node.new(); b.set_script(load("res://scripts/bencao.gd")); b.name = "Bencao"; add_child(b)
	var e := Node2D.new(); e.set_script(load("res://scripts/escudo_ares.gd")); e.name = "Escudo"; add_child(e)  # poder de Ares (fase de Hades)
	var ps := Node2D.new(); ps.set_script(load("res://scripts/passo_sombras.gd")); ps.name = "Passo"; add_child(ps)  # poder de Hades (fase de Poseidon)
	var sm := Node2D.new(); sm.set_script(load("res://scripts/salto_mare.gd")); sm.name = "Salto"; add_child(sm)  # poder de Poseidon (fase de Zeus)
	if EstadoTeste.fase_essencia >= 4:   # preço de Poseidon: o fôlego curto acompanha o herói daqui em diante (só visual)
		var fo := Node2D.new(); fo.set_script(load("res://scripts/folego_curto.gd")); fo.name = "Folego"; add_child(fo)

func _physics_process(delta: float) -> void:
	_protecao = maxf(_protecao - delta, 0.0)
	$Visual.modulate = Color(0.45, 0.45, 0.45) if derrotado else Color(1, 1, 1, 0.45 if invulneravel() and int(_protecao * 10) % 2 == 0 else 1.0)
	if has_node("Passo") and $Passo.em_nevoa() and not derrotado:  # Passo das Sombras: vira névoa e dispara reto
		$Visual.modulate = Color(0.55, 1.0, 0.8, 0.3)
		velocity = $Passo.velocidade(); move_and_slide(); return
	if derrotado:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += gravidade_na_queda * delta
		move_and_slide()
		return
	var direcao: float = Input.get_axis("mover_esquerda", "mover_direita")
	_empurrado = maxf(_empurrado - delta, 0.0)
	if _empurrado > 0.0: direcao = 0.0
	if not is_on_floor():
		var g: float = gravidade if velocity.y < 0.0 else gravidade_na_queda
		velocity.y = minf(velocity.y + g * delta, velocidade_maxima_de_queda)
	var taxa: float = aceleracao_no_ar
	if is_on_floor():
		taxa = aceleracao if direcao != 0.0 else atrito
	if _empurrado > 0.0: taxa = 300.0  # deixa o empurrão agir
	var lento: float = 0.35 if has_node("Escudo") and $Escudo.erguido() else 1.0  # escudo erguido: anda devagar
	velocity.x = move_toward(velocity.x, direcao * velocidade_maxima * lento, taxa * delta)
	_coyote = tempo_coyote if is_on_floor() else maxf(_coyote - delta, 0.0)
	_buffer = maxf(_buffer - delta, 0.0)
	if Input.is_action_just_pressed("pular"):
		_buffer = tempo_buffer_do_salto
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -velocidade_do_salto
		Audio.tocar("pulo", -6.0)
		_buffer = 0.0
		_coyote = 0.0
	elif _buffer > 0.0 and Input.is_action_just_pressed("pular") and has_node("Salto") and $Salto.pode_pular():  # Salto da Maré
		velocity.y = -velocidade_do_salto * $Salto.FORCA; $Salto.usar(); _buffer = 0.0
	elif Input.is_action_just_released("pular") and velocity.y < 0.0:
		velocity.y *= corte_do_salto
	move_and_slide()
	_pes_no_piso(is_on_floor())
	if is_on_floor() and not _no_chao and velocity.y >= 0.0: Audio.tocar("aterrissar", -4.0)
	_no_chao = is_on_floor()
	if _no_chao and absf(velocity.x) > 60.0:
		_passo -= delta
		if _passo <= 0.0: _passo = 0.3 if absf(velocity.x) > 200.0 else 0.4; Audio.tocar("passo", -14.0, 0.12)
	# Durante o golpe a direção fica travada (visual = área de acerto); o deslocamento continua livre.
	var atacando: bool = has_node("Ataque") and $Ataque.fase != 0
	if direcao != 0.0 and not atacando:
		$Visual.scale.x = 1.0 if direcao > 0.0 else -1.0
	if global_position.y > 880.0:
		reaparecer()

## Desce o herói até o piso logo abaixo (teste de movimento da própria colisão, sem esperar a física).
## Com `retorno`, também leva o ponto de retorno para o lugar assentado, se ele era o ponto de entrada.
func assentar(retorno: bool = false) -> bool:
	if not is_inside_tree(): return false
	var antes := global_position
	var col := KinematicCollision2D.new()
	if not test_move(global_transform, Vector2(0, ASSENTAR_MAX), col, 0.08): return false
	if col.get_normal().y > -0.7: return false   # parede ou teto: não é piso
	global_position += col.get_travel()
	# encosta de verdade (atualiza is_on_floor): com a física desligada num diálogo, o visual escolhia o quadro de
	# salto, com as pernas recolhidas, e o herói parecia suspenso mesmo já no piso
	velocity = Vector2(0.0, 1.0); move_and_slide(); velocity = Vector2.ZERO; _no_chao = true
	_pes_no_piso(true)
	if retorno and ponto_de_retorno.distance_to(antes) < 1.0: ponto_de_retorno = global_position
	return true

## Em rampa, a caixa de colisão apoia numa quina e o centro fica acima do piso (até ~16 px na escadaria do Olimpo):
## o sprite desce até a superfície sob o centro, para a sola não flutuar. No plano a diferença é 0.
func _pes_no_piso(no_chao: bool) -> void:
	var dy: float = 0.0
	if no_chao and is_inside_tree():
		var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -8), global_position + Vector2(0, 26), collision_mask & 1, [get_rid()])
		var h := get_world_2d().direct_space_state.intersect_ray(q)
		if not h.is_empty(): dy = clampf(h.position.y - global_position.y, 0.0, 22.0)
	$Visual.position.y = dy

func reaparecer() -> void:
	if derrotado:
		return
	global_position = ponto_de_retorno
	assentar()
	velocity = Vector2.ZERO
	_coyote = 0.0
	_buffer = 0.0

## Empurrão (onda, escudo): aplica a velocidade e tira o controle horizontal por um instante.
func empurrar(v: Vector2, tempo: float = 0.35) -> void:
	velocity = v; _empurrado = tempo

func invulneravel() -> bool:
	return _protecao > 0.0 or (has_node("Passo") and $Passo.em_nevoa())

func receber_dano(quantidade: int) -> bool:
	if derrotado or invulneravel() or quantidade <= 0:
		return false
	if has_node("Escudo") and $Escudo.tentar_bloquear():  # Escudo de Ares erguido: golpe bloqueado
		_protecao = 0.25
		return false
	vida = maxi(vida - quantidade, 0)
	_protecao = tempo_invulneravel
	Efeitos.impacto(global_position + Vector2(0, -90), Color(1, 0.3, 0.25), true)
	Audio.tocar("jogador_dano")
	vida_alterada.emit(vida, vida_maxima)
	if vida == 0:
		derrotado = true
		velocity = Vector2.ZERO
		remove_from_group(&"jogador")
		morreu.emit()
	return true
