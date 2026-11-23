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
	queue_redraw()

func girar() -> void:
	estado = (estado + 1) % ANGULOS.size()
	Audio.tocar("ui_navegar", 0.0, 0.1)
	if _trajeto()[1] and not resolvido:
		resolvido = true
		_disco.texture = load("res://assets/cenario/objetos/receptor_ativo.png")
		Audio.tocar("checkpoint", 0.0); Efeitos.faiscas(receptor, Color(1, 0.75, 0.85), 24)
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
	draw_line(o, fim, Color(cor, 0.18 + 0.1 * pulso), 18.0, true)
	draw_line(o, fim, Color(cor, 0.85), 4.0, true)
	draw_circle(fim, 7.0 + 3.0 * pulso, Color(cor, 0.6))
	# alvo: anel pulsando em volta do disco enquanto não acende
	if not resolvido:
		draw_arc(receptor - global_position, raio_receptor + 8.0 + 4.0 * pulso, 0, TAU, 40, Color(1, 0.85, 0.5, 0.5), 3.0, true)
	# instrução no próprio objeto
	if _perto and not resolvido:
		var p := Vector2(-90, -150)
		draw_string_outline(_fonte, p, "E  girar o espelho", HORIZONTAL_ALIGNMENT_CENTER, 180, 18, 6, Color(0.05, 0.03, 0.02))
		draw_string(_fonte, p, "E  girar o espelho", HORIZONTAL_ALIGNMENT_CENTER, 180, 18, Color(1, 0.9, 0.6))
