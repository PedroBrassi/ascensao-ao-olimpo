extends Node2D
## Marcas do mapa da rota (sobre assets/cenario/afrodite/mapa_rota.png, gerado no ComfyUI sem texto): rótulos, rota e
## legenda são desenhados pela Godot. Coordenadas em pixels da imagem (1324×716), medidas na arte; o nó pai (Control
## com a imagem esticada) define a escala. Revisão de 30/11: o anel e a rota apontam para o castelo pintado, cada rótulo
## fica numa faixa de pergaminho legível e a legenda vai para a área livre de baixo, numa cártula própria.
const IMG := Vector2(1324, 716)
const SANTUARIO := Vector2(222, 352)       # templo das rosas
const PORTA_SANTUARIO := Vector2(222, 400)
const FORTALEZA := Vector2(680, 292)       # castelo de Ares (bandeiras e muralha)
const PORTA_FORTALEZA := Vector2(692, 330) # portão do castelo, no alto da estrada pintada
const MONTANHAS := Vector2(900, 300)
const OLIMPO := Vector2(1112, 258)         # palácio dourado no pico
const LEGENDA := "A estrada para o Olimpo passa pela fortaleza de Ares."
## rota em tinta vermelha: sai do templo, desce à estrada, atravessa a planície e sobe a estrada do castelo até o portão
const ROTA := [Vector2(250, 412), Vector2(300, 462), Vector2(420, 478), Vector2(560, 468), Vector2(660, 430), Vector2(720, 380), Vector2(708, 350), Vector2(694, 336)]
const RESTO := [Vector2(770, 318), Vector2(880, 352), Vector2(990, 330), Vector2(1080, 290), Vector2(1105, 270)]
var _t := 0.0
var _trilha := 0.0   # 0 → 1: a rota até a fortaleza se desenha ao abrir
var _fonte: Font
var _fonte_texto: Font

func _ready() -> void:
	_fonte = UiEstilo.fonte_titulo(700)
	_fonte_texto = UiEstilo.fonte_titulo(600)
	create_tween().tween_property(self, "_trilha", 1.0, 1.4).set_delay(0.4).set_trans(Tween.TRANS_SINE)

func _k() -> Vector2:
	var p := get_parent() as Control
	return p.size / IMG if p else Vector2.ONE

func _process(delta: float) -> void:
	_t += delta; queue_redraw()

func _p(v: Vector2) -> Vector2: return v * _k()

## Rótulo numa faixa de pergaminho claro com borda de tinta: legível sobre qualquer parte da pintura.
func _rotulo(centro: Vector2, txt: String, tam: int, cor: Color, fonte: Font = null) -> void:
	var f: Font = fonte if fonte else _fonte
	var sz: Vector2 = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
	var c := _p(centro)
	var caixa := Rect2(c - Vector2(sz.x / 2.0 + 10.0, tam * 0.95), Vector2(sz.x + 20.0, tam * 1.45))
	draw_rect(caixa, Color(0.95, 0.89, 0.74, 0.92))
	draw_rect(caixa, Color(0.36, 0.22, 0.1, 0.8), false, 1.5)
	draw_string(f, Vector2(c.x - sz.x / 2.0, c.y + tam * 0.22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _draw() -> void:
	var tinta := Color(0.3, 0.17, 0.08)
	var vermelho := Color(0.66, 0.1, 0.05)
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	# rota até a fortaleza (contínua, se desenhando)
	var pts := PackedVector2Array()
	var total := float(ROTA.size() - 1)
	for i in range(ROTA.size() - 1):
		for k in 10:
			var f := float(k) / 10.0
			if (i + f) / total > _trilha: break
			pts.append(_p(ROTA[i].lerp(ROTA[i + 1], f)))
	if _trilha >= 1.0: pts.append(_p(ROTA[-1]))
	if pts.size() > 1:
		draw_polyline(pts, Color(0.95, 0.88, 0.72, 0.9), 8.0, true)   # halo claro: a rota não some sobre a estrada pintada
		draw_polyline(pts, vermelho, 4.0, true)
	# o resto da estrada (montanhas → Olimpo): pontilhado, mais fraco
	for i in range(RESTO.size() - 1):
		var a: Vector2 = _p(RESTO[i]); var b: Vector2 = _p(RESTO[i + 1]); var n := maxi(int(a.distance_to(b) / 10.0), 1)
		for k in n:
			if k % 2 == 0: draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), Color(tinta, 0.6), 2.5, true)
	# destino imediato: anel pulsando em volta do castelo
	var c := _p(FORTALEZA); var r: float = 96.0 * _k().x
	draw_arc(c, r + 4.0 * pulso, 0, TAU, 64, Color(0.95, 0.88, 0.72, 0.8), 7.0, true)
	draw_arc(c, r + 4.0 * pulso, 0, TAU, 64, Color(vermelho, 0.9), 3.5, true)
	draw_arc(c, r + 14.0 + 10.0 * pulso, 0, TAU, 64, Color(vermelho, 0.35 * (1.0 - pulso)), 2.0, true)
	# rótulos
	_rotulo(Vector2(222, 488), "SANTUÁRIO", 16, tinta)
	_rotulo(Vector2(690, 514), "FORTALEZA DE ARES", 20, vermelho)
	_rotulo(Vector2(690, 542), "PRÓXIMO DESTINO", 13, Color(vermelho, 0.7 + 0.3 * pulso))
	_rotulo(Vector2(930, 188), "MONTANHAS", 14, tinta)
	_rotulo(Vector2(1112, 176), "OLIMPO", 18, tinta)
	# legenda numa cártula na área livre do pergaminho
	var tam := 22
	var w: float = _fonte_texto.get_string_size(LEGENDA, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var cx: float = 662.0 * _k().x; var cy: float = 610.0 * _k().y
	var caixa := Rect2(Vector2(cx - w / 2.0 - 22.0, cy - 26.0), Vector2(w + 44.0, 40.0))
	draw_rect(caixa, Color(0.93, 0.86, 0.68, 0.85))
	draw_rect(caixa, Color(0.36, 0.22, 0.1, 0.85), false, 2.0)
	draw_rect(caixa.grow(-4.0), Color(0.36, 0.22, 0.1, 0.45), false, 1.0)
	draw_string(_fonte_texto, Vector2(cx - w / 2.0, cy + 2.0), LEGENDA, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.2, 0.1, 0.04))
