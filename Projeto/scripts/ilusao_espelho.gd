extends CharacterBody2D
## Ilusão de Afrodite na Galeria dos Espelhos: sai de um espelho da parede, vai até o 1º espelho e, depois de
## ~1 s de aviso (brilho rosa, espelho tremendo, "!"), gira esse espelho uma posição. Um golpe do herói antes disso
## a desfaz e o espelho fica no lugar. Acertando ou não, ela some: o encontro acontece uma vez por tentativa.
## Fica no grupo "inimigos" e na camada 4 (a zona de ataque do herói enxerga só essa camada); não causa dano.
signal golpeou      # girou o espelho
signal desfeita     # interrompida pelo herói
signal fase_mudou(nome: String)

const AVISO := 1.0
var sala: Node2D
var espelho: int = 0          # qual espelho ela ataca (0 = o primeiro)
var alvo_x: float = 0.0
var fase: String = "surgindo" # surgindo → indo → aviso → golpe/desfeita → sumindo
var _t: float = 0.0
var _spr: AnimatedSprite2D
var _fonte: Font
var derrotado: bool = false   # compatível com quem consulta inimigos

func _ready() -> void:
	add_to_group(&"inimigos"); collision_layer = 4; collision_mask = 0; z_index = 3
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(44, 110); c.shape = r; c.position = Vector2(0, -55); add_child(c)
	_spr = AnimatedSprite2D.new(); _spr.sprite_frames = load("res://assets/characters/afrodite/personagem.tres"); _spr.play("andar")
	var h: float = _spr.sprite_frames.get_frame_texture("parado", 0).get_height()
	_spr.scale = Vector2.ONE * (150.0 / h); _spr.position = Vector2(0, -150.0 * 0.5 + 6.0)
	_spr.modulate = Color(1.25, 0.8, 1.15, 0.0); add_child(_spr)
	_fonte = UiEstilo.fonte_titulo(700)
	Audio.tocar("correntes_afundar", -12.0, 0.0); Efeitos.faiscas(global_position + Vector2(0, -70), Color(1, 0.7, 0.9), 14)
	create_tween().tween_property(_spr, "modulate:a", 0.72, 0.5)

func _physics_process(delta: float) -> void:
	_t += delta
	match fase:
		"surgindo":
			if _t > 0.5: _mudar("indo")
		"indo":
			var dx: float = alvo_x - global_position.x
			_spr.flip_h = dx < 0
			global_position.x += signf(dx) * minf(absf(dx), 170.0 * delta)
			if absf(dx) < 2.0: _mudar("aviso"); _spr.play("atacar"); _spr.speed_scale = 0.0; _spr.frame = 6
		"aviso":
			if _t > AVISO: _golpear()
		"sumindo":
			pass
	queue_redraw()

func _mudar(f: String) -> void:
	fase = f; _t = 0.0; fase_mudou.emit(f)
	if f == "aviso":
		Audio.tocar("aviso_carga", -4.0, 0.0)

func _golpear() -> void:
	_mudar("golpe"); _spr.speed_scale = 1.4
	Audio.tocar("projetil_disparo", -4.0, 0.0)
	golpeou.emit()
	_sumir(0.6)

## Um golpe do herói antes do aviso terminar desfaz a ilusão (o espelho fica no lugar).
func receber_dano(_q: int) -> bool:
	if fase in ["golpe", "sumindo", "desfeita"]: return false
	_mudar("desfeita"); derrotado = true; remove_from_group(&"inimigos"); collision_layer = 0
	Audio.tocar("vidro_partir", -8.0, 0.05); Efeitos.faiscas(global_position + Vector2(0, -70), Color(1, 0.75, 0.9), 22)
	desfeita.emit()
	_sumir(0.1)
	return true

func _sumir(atraso: float) -> void:
	var tw := create_tween(); tw.tween_interval(atraso)
	tw.tween_callback(func(): fase = "sumindo")
	tw.tween_property(_spr, "modulate:a", 0.0, 0.5); tw.tween_callback(queue_free)

func _draw() -> void:
	if fase != "aviso" or sala == null: return
	var k: float = clampf(_t / AVISO, 0.0, 1.0)
	var c: Vector2 = sala.centro_espelho(espelho) - global_position
	draw_line(Vector2(0, -95), c, Color(1, 0.5, 0.8, 0.35 + 0.4 * k), 3.0, true)
	draw_arc(c, 46.0 - 14.0 * k, 0, TAU, 40, Color(1, 0.45, 0.75, 0.5 + 0.5 * k), 4.0, true)
	var txt := "!"; var p := c + Vector2(-6, -62)
	draw_string_outline(_fonte, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 6, Color(0.1, 0.02, 0.05))
	draw_string(_fonte, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, 0.55, 0.8))
