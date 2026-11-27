extends Node2D
## Chegada ao trono de Hades pela porta do templo do Estige (Áreas 05–06 da História: os registros da família foram
## enviados à Cidade dos Condenados, e a cidade responde a Hades). Antes da luta: Hades espera, o herói vê os
## registros com a folha de bronze ao pé do trono, três falas curtas e o objetivo. A vitória sobre Hades é outra etapa.
## `Esc` pula a conversa; o objetivo aparece do mesmo jeito.
const REGISTROS := Vector2(1118.0, 0.0)   # x do atril com os registros (y = chão da arena)
var arena: Node2D
var chefe: Node2D
var jogador: Node2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var estado: String = ""          # "conversa", "luta"
var falas_ditas: Array = []      # testes
var _t: float = 0.0
var _brilho: float = 0.0          # a folha acende quando o herói a vê

func iniciar(a: Node2D) -> void:
	arena = a; chefe = a.chefe; jogador = a.jogador; hud = a.hud
	z_index = -1
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	chefe.contido = true
	_conversa.call_deferred()

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

func _conversa() -> void:
	estado = "conversa"
	await get_tree().create_timer(2.4).timeout   # o nome do lugar aparece primeiro
	if not is_inside_tree(): return
	_controle(false)
	create_tween().tween_property(self, "_brilho", 1.0, 0.8)
	Audio.tocar("ui_navegar", -8.0, 0.0)
	var lista := [
		["heroi", "Os registros da minha família foram mandados para a Cidade dos Condenados."],
		["heroi", "E a cidade responde a este trono."],
		["hades", "Responde. O que ela guarda não se entrega a quem chega carregando essências roubadas."],
		["voz", "— A folha dela está ali, aos pés dele. Ele não vai devolver."]]
	falas_ditas = lista.map(func(x): return x[1])
	dialogo.falar(lista)
	await dialogo.terminou
	if not is_inside_tree(): return
	_controle(true)
	chefe.contido = false; chefe.tempo = 1.4
	estado = "luta"
	hud.mostrar_objetivo("Os registros da família estão com Hades, ao pé do trono. Ele marca uma faixa do chão e golpeia com atraso: saia da faixa e avance na abertura.", 9.0)

func _process(dt: float) -> void:
	_t += dt; queue_redraw()

## Atril de pedra com os registros amarrados e a folha de bronze no selo (ao pé do trono, à direita de Hades).
func _draw() -> void:
	var y: float = arena.y_chao if arena else 574.0
	var b := Vector2(REGISTROS.x, y)
	draw_set_transform(b + Vector2(4, 2), 0.0, Vector2(1.0, 0.22))
	for i in 3: draw_circle(Vector2.ZERO, 40.0 - i * 10.0, Color(0, 0, 0, 0.15 + 0.08 * i))
	draw_set_transform(Vector2.ZERO)
	var pedra := Color(0.16, 0.18, 0.21); var luz := Color(0.34, 0.4, 0.48)
	draw_colored_polygon(PackedVector2Array([b + Vector2(-24, 0), b + Vector2(24, 0), b + Vector2(18, -12), b + Vector2(-18, -12)]), pedra.darkened(0.2))
	draw_rect(Rect2(b.x - 9, b.y - 62, 18, 50), pedra)
	draw_line(b + Vector2(-9, -12), b + Vector2(-9, -62), Color(luz, 0.7), 2.0)
	draw_colored_polygon(PackedVector2Array([b + Vector2(-34, -62), b + Vector2(34, -70), b + Vector2(34, -60), b + Vector2(-34, -54)]), pedra.lightened(0.05))   # tampo inclinado
	# pilha de registros (rolos e um livro) presos por cordão
	for i in 3: draw_rect(Rect2(b.x - 28 + i * 2, b.y - 84 - i * 8, 52 - i * 4, 9), Color(0.62, 0.55, 0.42).darkened(0.12 * i))
	draw_line(b + Vector2(4, -100), b + Vector2(4, -62), Color(0.35, 0.18, 0.12), 2.0)
	# folha de bronze no selo: acende quando o herói chega
	var c := b + Vector2(4, -94)
	var pulso: float = 0.5 + 0.5 * sin(_t * 2.6)
	if _brilho > 0.0: draw_circle(c, 18.0 + 4.0 * pulso, Color(1.0, 0.7, 0.35, 0.18 * _brilho))
	var folha := PackedVector2Array()
	for i in 13:
		var a: float = PI * i / 12.0
		folha.append(c + Vector2(cos(a) * 11.0, 0).rotated(-0.5) + Vector2(0, -sin(a) * 5.5).rotated(-0.5))
	for i in range(12, -1, -1):
		var a2: float = PI * i / 12.0
		folha.append(c + Vector2(cos(a2) * 11.0, 0).rotated(-0.5) + Vector2(0, sin(a2) * 5.5).rotated(-0.5))
	draw_colored_polygon(folha, Color(0.78, 0.52, 0.24).lerp(Color(1.0, 0.78, 0.45), 0.4 * _brilho * pulso))
	draw_line(c + Vector2(-10, 0).rotated(-0.5), c + Vector2(10, 0).rotated(-0.5), Color(0.45, 0.28, 0.12), 1.2)
