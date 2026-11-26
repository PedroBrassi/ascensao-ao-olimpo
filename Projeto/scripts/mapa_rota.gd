extends Node2D
## Marcas do mapa da rota (sobre assets/cenario/afrodite/mapa_rota.png, gerado no ComfyUI sem texto): rótulos e
## legenda são texto da Godot (fácil de ler e de corrigir). Coordenadas em pixels da imagem (1324×716); o nó pai
## (Control com a imagem esticada) define a escala. A fortaleza de Ares é o destino imediato: anel pulsando e a
## trilha até ela mais forte; o resto da estrada (montanhas → Olimpo) fica pontilhada e mais fraca.
const IMG := Vector2(1324, 716)
const SANTUARIO := Vector2(222, 352)
const FORTALEZA := Vector2(682, 292)
const MONTANHAS := Vector2(880, 262)
const OLIMPO := Vector2(1110, 262)
const LEGENDA := "A estrada terrestre para o Olimpo passa pela fortaleza de Ares."
var _t := 0.0
var _trilha := 0.0   # 0 → 1: a trilha até a fortaleza se desenha ao abrir
var _fonte: Font
var _fonte_texto: Font

func _ready() -> void:
	_fonte = UiEstilo.fonte_titulo(700)
	_fonte_texto = ThemeDB.fallback_font
	create_tween().tween_property(self, "_trilha", 1.0, 1.2).set_delay(0.4).set_trans(Tween.TRANS_SINE)

func _k() -> Vector2:
	var p := get_parent() as Control
	return p.size / IMG if p else Vector2.ONE

func _process(delta: float) -> void:
	_t += delta; queue_redraw()

func _p(v: Vector2) -> Vector2: return v * _k()

func _rotulo(pos: Vector2, txt: String, tam: int, cor: Color) -> void:
	var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var o := _p(pos) - Vector2(w / 2.0, 0)
	draw_string_outline(_fonte, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.96, 0.9, 0.76, 0.95))
	draw_string(_fonte, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _draw() -> void:
	var tinta := Color(0.3, 0.17, 0.08)
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	# trilha: santuário → fortaleza (forte, se desenhando), depois pontilhada até o Olimpo
	var ate := [SANTUARIO + Vector2(70, 60), Vector2(420, 440), Vector2(520, 380), FORTALEZA + Vector2(10, 40)]
	var pts := PackedVector2Array()
	for i in range(ate.size() - 1):
		for k in 12:
			var f := float(k) / 12.0
			if (i + f) / (ate.size() - 1) > _trilha: break
			pts.append(_p(ate[i].lerp(ate[i + 1], f)))
	if pts.size() > 1: draw_polyline(pts, Color(0.62, 0.1, 0.06, 0.85), 4.0, true)
	var resto := [FORTALEZA + Vector2(60, 20), MONTANHAS + Vector2(0, 40), OLIMPO + Vector2(-20, 40)]
	for i in range(resto.size() - 1):
		var a: Vector2 = _p(resto[i]); var b: Vector2 = _p(resto[i + 1]); var n := int(a.distance_to(b) / 12.0)
		for k in n:
			if k % 2 == 0: draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), Color(tinta, 0.55), 2.5, true)
	# destino imediato: anel pulsando em volta da fortaleza
	var c := _p(FORTALEZA); var r: float = 70.0 * _k().x
	draw_arc(c, r + 6.0 * pulso, 0, TAU, 48, Color(0.7, 0.12, 0.06, 0.85), 3.5, true)
	draw_arc(c, r + 16.0 + 10.0 * pulso, 0, TAU, 48, Color(0.7, 0.12, 0.06, 0.35 * (1.0 - pulso)), 2.0, true)
	_rotulo(SANTUARIO + Vector2(0, 150), "SANTUÁRIO", 17, tinta)
	_rotulo(FORTALEZA + Vector2(0, 222), "FORTALEZA DE ARES", 21, Color(0.62, 0.08, 0.04))
	_rotulo(FORTALEZA + Vector2(0, 252), "PRÓXIMO DESTINO", 13, Color(0.62, 0.08, 0.04, 0.6 + 0.4 * pulso))
	_rotulo(MONTANHAS + Vector2(0, 190), "MONTANHAS", 15, Color(tinta, 0.8))
	_rotulo(OLIMPO + Vector2(0, -88), "OLIMPO", 18, tinta)
	# legenda
	var tam := 20; var w: float = _fonte_texto.get_string_size(LEGENDA, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var o := Vector2((IMG.x * _k().x - w) / 2.0, 600.0 * _k().y)
	draw_string(_fonte_texto, o, LEGENDA, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.22, 0.12, 0.05))
