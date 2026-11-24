extends Node2D
## Puzzle do Jardim: um feixe de sol desce sobre o espelho; o jogador gira o espelho (tecla E, ação "interagir")
## até o reflexo acender o receptor sobre o portal. Sem punição: pode girar quantas vezes quiser.
signal ativado

const ANGULOS := [0.0, 30.0, 60.0, 90.0, -60.0, -30.0]  # rotação do espelho (graus); -60 acerta o receptor
const SOL := Vector2(0.35, 1.0)        # direção do feixe que vem do céu
@export var receptor: Vector2 = Vector2(1030, 372)  # posição global do disco
@export var raio_receptor: float = 28.0
@export var alcance_interacao: float = 80.0
var estado: int = 0
var resolvido: bool = false
var _corpo: Sprite2D
var _disco: Sprite2D
var _t: float = 0.0
var _perto: bool = false
var _giro: float = 0.0
var _fonte: Font
var _flash: float = 0.0  # destaque da ativação (1 → 0)

func _ready() -> void:
	z_index = 2
	var base := Sprite2D.new(); base.texture = load("res://assets/cenario/objetos/espelho_base.png")
	base.scale = Vector2.ONE * (88.0 / base.texture.get_height()); base.position = Vector2(0, -44); add_child(base)
	_corpo = Sprite2D.new(); _corpo.texture = load("res://assets/cenario/objetos/espelho_corpo.png")
	_corpo.scale = Vector2.ONE * (66.0 / _corpo.texture.get_height()); _corpo.position = Vector2(0, -74); add_child(_corpo)
	_disco = Sprite2D.new(); _disco.texture = load("res://assets/cenario/objetos/receptor_inativo.png")
	_disco.scale = Vector2.ONE * (raio_receptor * 2.0 / _disco.texture.get_height()); _disco.top_level = true
	_disco.global_position = receptor; _disco.z_index = 3; add_child(_disco)
	_fonte = UiEstilo.fonte_titulo(700)
	_corpo.rotation_degrees = ANGULOS[estado]

func centro() -> Vector2:
	return global_position + _corpo.position

func direcao_reflexo() -> Vector2:
	var d := SOL.normalized(); var n := Vector2.RIGHT.rotated(deg_to_rad(ANGULOS[estado]))
	return d - 2.0 * d.dot(n) * n

## Ponto onde o reflexo termina (receptor, chão ou borda) e se acertou o receptor.
func _trajeto() -> Array:
	var o := centro(); var r := direcao_reflexo()
	var rel := receptor - o; var proj := rel.dot(r)
	if proj > 0.0 and (rel - r * proj).length() <= raio_receptor:
		return [o + r * proj, true]
	var fim := o + r * 1400.0
	if r.y > 0.01: fim = o + r * ((574.0 - o.y) / r.y)  # bate no chão
	return [fim, false]

func _physics_process(delta: float) -> void:
	_t += delta
	var j := get_tree().get_first_node_in_group(&"jogador")
	_perto = j != null and absf(j.global_position.x - global_position.x) < alcance_interacao and absf(j.global_position.y - global_position.y) < 60
	if _perto and not resolvido and Input.is_action_just_pressed("interagir"):
		girar()
	_corpo.rotation_degrees = lerpf(_corpo.rotation_degrees, ANGULOS[estado], 0.25)
	_flash = maxf(_flash - delta * 0.8, 0.0)
	if resolvido: _disco.modulate = Color(1, 1, 1).lerp(Color(1.5, 1.25, 1.4), 0.5 + 0.5 * sin(_t * 3.0))
	queue_redraw()

func girar() -> void:
	estado = (estado + 1) % ANGULOS.size()
	Audio.tocar("ui_navegar", 0.0, 0.1)
	if _trajeto()[1] and not resolvido:
		resolvido = true
		_disco.texture = load("res://assets/cenario/objetos/receptor_ativo.png")
		Audio.tocar("checkpoint", 0.0); Efeitos.faiscas(receptor, Color(1, 0.75, 0.85), 30); _flash = 1.0
		ativado.emit()

## Restaura o puzzle resolvido (progresso salvo).
func ja_resolvido() -> void:
	estado = ANGULOS.find(-60.0); resolvido = true; _corpo.rotation_degrees = ANGULOS[estado]
	_disco.texture = load("res://assets/cenario/objetos/receptor_ativo.png")

func _draw() -> void:
	var o := centro() - global_position
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	# feixe de sol vindo do céu
	var topo := o - SOL.normalized() * (o.y + global_position.y + 40.0) / SOL.normalized().y
	var cor_sol := Color(1, 0.95, 0.7)
	draw_line(topo, o, Color(cor_sol, 0.12), 26.0, true)
	draw_line(topo, o, Color(cor_sol, 0.55), 5.0, true)
	# reflexo
	var tr := _trajeto(); var fim: Vector2 = tr[0] - global_position; var acertou: bool = tr[1]
	var cor := Color(1, 0.7, 0.85) if acertou else Color(1, 0.92, 0.75)
	var largo: float = 18.0 + 30.0 * _flash + (6.0 if acertou else 0.0)
	var halo: float = 0.18 + 0.1 * pulso + 0.3 * _flash
	if resolvido and _flash <= 0.0: largo = 10.0; halo = 0.1  # depois de aceso, o feixe fica discreto para não disputar com o combate
	draw_line(o, fim, Color(cor, halo), largo, true)
	draw_line(o, fim, Color(cor, 0.85), 4.0 + 4.0 * _flash, true)
	if acertou: draw_line(o, fim, Color(1, 1, 1, 0.6 + 0.4 * _flash), 2.0, true)
	draw_circle(fim, 7.0 + 3.0 * pulso, Color(cor, 0.6))
	# pétalas discretas acompanhando o feixe (assinatura de Afrodite): pequenas, rosadas, sem brilho
	var dirv: Vector2 = (fim - o).normalized(); var comp: float = (fim - o).length()
	for i in 7:
		var fpos: float = fmod(i / 7.0 + _t * 0.06, 1.0)
		var pp: Vector2 = o + dirv * comp * fpos + dirv.orthogonal() * (10.0 * sin(_t * 1.7 + i * 2.1))
		var ang: float = _t * 1.3 + i
		var pet := PackedVector2Array()
		for a in 9: pet.append(pp + Vector2(cos(TAU * a / 8.0) * 7.0, sin(TAU * a / 8.0) * 3.4).rotated(ang))
		draw_colored_polygon(pet, Color(1, 0.6, 0.75, 0.85 * sin(fpos * PI)))
	if resolvido:  # receptor aceso: halo pulsando + anel que se expande na ativação
		var rc := receptor - global_position
		draw_circle(rc, raio_receptor + 14.0 + 4.0 * pulso, Color(1, 0.7, 0.85, 0.22))
		if _flash > 0.0: draw_arc(rc, raio_receptor + 10.0 + 90.0 * (1.0 - _flash), 0, TAU, 48, Color(1, 0.85, 0.95, _flash), 5.0, true)
	# alvo: anel pulsando em volta do disco enquanto não acende
	if not resolvido:
		draw_arc(receptor - global_position, raio_receptor + 8.0 + 4.0 * pulso, 0, TAU, 40, Color(1, 0.85, 0.5, 0.5), 3.0, true)
	# instrução no próprio objeto
	if _perto and not resolvido:  # "E · Girar espelho" só enquanto dá para interagir
		var txt := "Girar espelho"; var tam := 18
		var kt := Controles.tecla("interagir"); var kw: float = maxf(30.0, _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14.0)
		var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var total: float = kw + 8.0 + w
		var x0: float = -total / 2.0; var y0: float = -150.0 - 2.0 * pulso
		var tecla := Rect2(x0, y0 - 22, kw, 30)
		draw_rect(tecla.grow(2), Color(0.05, 0.03, 0.02, 0.85)); draw_rect(tecla, Color(1, 0.9, 0.6)); draw_rect(tecla, Color(0.4, 0.25, 0.1), false, 2.0)
		draw_string(_fonte, Vector2(x0 + (kw - _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) / 2.0, y0), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 0.1, 0.05))
		draw_string_outline(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.05, 0.03, 0.02))
		draw_string(_fonte, Vector2(x0 + kw + 8, y0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.92, 0.65))
