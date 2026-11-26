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
var fase: String = "surgindo" # surgindo (sai do espelho da parede) → indo → aviso → golpe/desfeita → sumindo
const SAIDA_DUR := 1.1
const ESPELHO_PAREDE := Vector2(0, -268)   # centro do espelho pintado, relativo ao ponto de saída no chão
var _saida: float = 0.0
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
	# sai de dentro do espelho da parede: começa pequena no vidro, cresce e desce até o chão
	var base_esc: Vector2 = _spr.scale; var base_pos: Vector2 = _spr.position
	_spr.scale = base_esc * 0.45; _spr.position = ESPELHO_PAREDE + Vector2(0, 40)
	Audio.tocar("correntes_afundar", -12.0, 0.0); Efeitos.faiscas(global_position + ESPELHO_PAREDE, Color(1, 0.7, 0.9), 18)
	var tw := create_tween().set_parallel()
	tw.tween_property(_spr, "modulate:a", 0.72, 0.5)
	tw.tween_property(_spr, "scale", base_esc, SAIDA_DUR).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_spr, "position", base_pos, SAIDA_DUR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_saida", 1.0, SAIDA_DUR)

func _physics_process(delta: float) -> void:
	_t += delta
	match fase:
		"surgindo":
			if _t > SAIDA_DUR: _mudar("indo")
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
	if fase == "surgindo":  # o vidro do espelho da parede acende em rosa enquanto ela sai
		var a: float = 0.55 * (1.0 - absf(_saida * 2.0 - 1.0)) + 0.2
		var pts := PackedVector2Array()
		for k in 33: pts.append(ESPELHO_PAREDE + Vector2(cos(TAU * k / 32.0) * 46.0, sin(TAU * k / 32.0) * 120.0))
		draw_colored_polygon(pts, Color(1, 0.6, 0.85, a * 0.5)); draw_polyline(pts, Color(1, 0.8, 0.95, a), 3.0, true)
	if fase in ["indo", "aviso"] and EstadoTeste.com_dicas():  # a tecla aparece na própria ilusão
		var kt := "%s · desfazer" % Controles.tecla("atacar"); var w: float = _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(_fonte, Vector2(-w / 2.0, -168), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0.1, 0.02, 0.05))
		draw_string(_fonte, Vector2(-w / 2.0, -168), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.8, 0.92))
	if fase != "aviso" or sala == null: return
	var k: float = clampf(_t / AVISO, 0.0, 1.0)
	var c: Vector2 = sala.centro_espelho(espelho) - global_position
	draw_line(Vector2(0, -95), c, Color(1, 0.5, 0.8, 0.35 + 0.4 * k), 3.0, true)
	draw_arc(c, 46.0 - 14.0 * k, 0, TAU, 40, Color(1, 0.45, 0.75, 0.5 + 0.5 * k), 4.0, true)
	var txt := "!"; var p := c + Vector2(-6, -62)
	draw_string_outline(_fonte, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 6, Color(0.1, 0.02, 0.05))
	draw_string(_fonte, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, 0.55, 0.8))
