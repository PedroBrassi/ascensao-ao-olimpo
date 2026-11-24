extends Node
## Bênção de Afrodite (filho do protagonista): ação "magia" (K) dispara um projétil mágico reto na direção
## em que o herói olha. Desbloqueada para sempre ao absorver a essência de Afrodite (EstadoTeste.tem_bencao()).
## Equilíbrio: 1 de dano, alcance ~520 px, recarga 1,4 s → útil à distância; a espada (1 de dano, sem recarga)
## continua melhor de perto.
signal disparou
const RECARGA := 1.4
var recarga: float = 0.0
@onready var jogador: CharacterBody2D = get_parent()

func pronto() -> bool:
	return EstadoTeste.tem_bencao() and recarga <= 0.0

func fracao() -> float:  # 1 = pronto
	return 1.0 - clampf(recarga / RECARGA, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	var antes := recarga
	recarga = maxf(recarga - delta, 0.0)
	if antes > 0.0 and recarga <= 0.0 and EstadoTeste.tem_bencao():
		Audio.tocar("ui_navegar", -10.0, 0.0)  # pronto de novo (sutil)
	if not EstadoTeste.tem_bencao() or jogador.derrotado or not jogador.is_physics_processing(): return
	if Input.is_action_just_pressed("magia") and recarga <= 0.0:
		_disparar()

func _disparar() -> void:
	recarga = RECARGA
	var lado: float = signf(jogador.get_node("Visual").scale.x)
	var p := Area2D.new(); p.set_script(load("res://scripts/projetil_magico.gd"))
	p.direcao = lado
	p.global_position = jogador.global_position + Vector2(lado * 40, -95)
	jogador.get_parent().add_child(p)
	Audio.tocar("projetil_disparo", -4.0, 0.1)
	disparou.emit()
