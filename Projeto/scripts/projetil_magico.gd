extends Area2D
## Projétil da Bênção de Afrodite: reto, rosa, some ao bater em parede ou após o alcance.
## Contra um escudo pela frente (Ares), é rebatido: faíscas claras + "BLOQUEADO!" e não causa dano.
signal passou_por(corpo: Node)
signal bloqueado(corpo: Node)
var direcao: float = 1.0
var velocidade: float = 640.0
var alcance: float = 520.0
var dano: int = 1
var _andado: float = 0.0
var _t: float = 0.0
var _acabou: bool = false
const COR := Color(1, 0.5, 0.85)

func _ready() -> void:
	collision_layer = 0; collision_mask = 4 | 1  # inimigos e paredes
	var f := CollisionShape2D.new(); var c := CircleShape2D.new(); c.radius = 13; f.shape = c; add_child(f)
	body_entered.connect(_tocar)
	z_index = 4

func _physics_process(delta: float) -> void:
	_t += delta
	var dx := direcao * velocidade * delta
	position.x += dx; _andado += absf(dx)
	if _andado >= alcance: _sumir(false)
	queue_redraw()

func _tocar(corpo: Node) -> void:
	if _acabou: return
	if corpo.get("deixa_passar_magia") == true and corpo.fase == 3:  # guarda curvada na recuperação: a magia passa por cima
		corpo.set_meta("passagens", int(corpo.get_meta("passagens", 0)) + 1); passou_por.emit(corpo); return
	if corpo.is_in_group(&"inimigos") and corpo.has_method("receber_dano"):
		var bloqueia: bool = "escudo_frontal" in corpo and corpo.escudo_frontal
		if corpo.receber_dano(dano):
			Efeitos.faiscas(global_position, COR, 14); Audio.tocar("acerto", -2.0)
			_sumir(true)
		elif bloqueia:
			Efeitos.faiscas(global_position, Color(1, 0.95, 0.8), 8)  # o som de metal vem do escudo (chefe.gd)
			var t := Node2D.new(); t.set_script(load("res://scripts/texto_flutuante.gd")); t.texto = "BLOQUEADO!"
			t.global_position = global_position + Vector2(0, -30); get_parent().add_child(t)
			bloqueado.emit(corpo)
			_sumir(false)
	elif corpo is StaticBody2D:
		_sumir(false)

func _sumir(acertou: bool) -> void:
	_acabou = true
	if not acertou: Efeitos.faiscas(global_position, Color(COR, 0.7), 6)
	queue_free()

func _draw() -> void:
	var d := direcao
	for i in 5:
		draw_circle(Vector2(-d * (10 + i * 9), sin(_t * 30 + i) * 2), 7 - i, Color(COR, 0.45 - i * 0.08))
	draw_circle(Vector2.ZERO, 15, Color(COR, 0.3))
	draw_circle(Vector2.ZERO, 9 + sin(_t * 25), Color(COR, 0.9))
	draw_circle(Vector2.ZERO, 4, Color(1, 1, 1, 0.95))
