extends Node2D
## Vitrine: personagens animados (linha 1) e os 7 estágios de essência do protagonista (linha 2).
## Teclas 1-7 mudam a animação de todos na linha 1.
const PERSONAGENS := ["protagonista", "afrodite", "ares", "hades", "poseidon", "zeus"]
const ESTAGIOS := ["Mortal", "Afrodite", "Ares", "Hades", "Poseidon", "Zeus", "Cronos"]
const ANIMS := ["parado", "andar", "atacar", "dano", "derrota", "correr", "pular"]
var _sprites: Array[AnimatedSprite2D] = []

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.16, 0.17, 0.2))
	var shader: Shader = load("res://shaders/essencia.gdshader")
	for i in PERSONAGENS.size():
		var s := _criar(PERSONAGENS[i], Vector2(110 + i * 210, 330), 0.75)
		_sprites.append(s)
		_rotulo(PERSONAGENS[i].capitalize(), Vector2(60 + i * 210, 340))
	for f in 7:
		var s := _criar("protagonista", Vector2(95 + f * 180, 640), 0.6)
		var m := ShaderMaterial.new(); m.shader = shader; m.set_shader_parameter("fase", f); s.material = m
		_rotulo("%d · %s" % [f, ESTAGIOS[f]], Vector2(45 + f * 180, 650))

func _criar(nome: String, pos: Vector2, esc: float) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load("res://assets/characters/%s/personagem.tres" % nome)
	s.scale = Vector2(esc, esc); s.position = pos - Vector2(0, (128 - 16) * esc)
	s.play("parado"); add_child(s); return s

func _rotulo(texto: String, pos: Vector2) -> void:
	var l := Label.new(); l.text = texto; l.position = pos; add_child(l)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_7:
		for s in _sprites:
			var a: String = ANIMS[e.keycode - KEY_1]
			if s.sprite_frames.has_animation(a): s.play(a)
