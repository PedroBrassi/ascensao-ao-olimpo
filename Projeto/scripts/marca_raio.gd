class_name MarcaRaio
## Aviso no chão do raio de Zeus (arena e Subida): ONDE cai e QUANDO cai, legível mesmo sobre o piso iluminado.
## Base comum: sombra escura larga sob a marca (contraste com o dourado e com os feixes de luz), contorno preto por
## baixo de toda linha clara, bordas da área real (meia = 45 px) e coluna fraca de onde o raio desce.
## 1º raio — alvo REDONDO, ritmo contínuo: o preenchimento cresce do centro até a borda (cheio = cai) e um anel se
##            fecha até a borda; pulso lento.
## 2º raio — LOSANGO violeta, ritmo em 3 batidas: o preenchimento sobe em degraus e quatro colchetes saltam para dentro
##            a cada batida (a cena toca um tique em cada uma); um raio em zigue-zague atravessa o losango.
## Nos últimos 12% a marca inteira acende em branco: "agora".
const MEIA := 45.0
const BATIDAS := 3

static func batida(k: float) -> int: return mini(int(k * BATIDAS), BATIDAS - 1)

static func _elipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 25: pts.append(c + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry))
	ci.draw_colored_polygon(pts, cor)

static func _anel(ci: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33: pts.append(c + Vector2(cos(TAU * i / 32.0) * rx, sin(TAU * i / 32.0) * ry))
	ci.draw_polyline(pts, cor, w, true)

static func _linha(ci: CanvasItem, pts: PackedVector2Array, cor: Color, w: float) -> void:
	ci.draw_polyline(pts, Color(0, 0, 0, 0.75 * cor.a), w + 4.0, true)
	ci.draw_polyline(pts, cor, w, true)

static func _losango(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-rx, 0), c + Vector2(0, -ry), c + Vector2(rx, 0), c + Vector2(0, ry), c + Vector2(-rx, 0)])

static func desenhar(ci: CanvasItem, c: Vector2, k: float, t: float, segundo: bool, cor: Color) -> void:
	var meia := MEIA
	var agora: bool = k > 0.88
	# coluna de luz fraca: de onde desce
	ci.draw_rect(Rect2(c.x - meia, c.y - 420, meia * 2, 420), Color(cor, 0.03 + 0.07 * k))
	# sombra escura larga: lê sobre o piso claro e sob os feixes de luz
	_elipse(ci, c, meia + 30, 21.0, Color(0.0, 0.0, 0.05, 0.42 + 0.2 * k))
	_elipse(ci, c, meia + 12, 15.0, Color(0.0, 0.0, 0.06, 0.45))
	if not segundo:
		var pulso: float = 0.5 + 0.5 * sin(t * 9.0)
		_elipse(ci, c, maxf(meia * k, 3.0), maxf(11.0 * k, 1.5), Color(cor, 0.55 + 0.3 * pulso))   # enche até a borda
		var rf: float = meia + 70.0 * (1.0 - k)
		_linha(ci, _anel_pts(c, rf, 11.0 + 6.0 * (1.0 - k)), Color(1, 1, 1, 0.9), 2.5)          # anel que se fecha
		_linha(ci, _anel_pts(c, meia, 11.0), Color(cor.lerp(Color.WHITE, 0.3), 0.95), 3.5)        # borda real
		for v in [Vector2(1, 0), Vector2(-1, 0)]:   # mira: tiques para dentro
			_linha(ci, PackedVector2Array([c + v * (meia + 10), c + v * (meia - 8)]), Color(1, 1, 1, 0.95), 2.5)
		_linha(ci, PackedVector2Array([c + Vector2(0, -19), c + Vector2(0, -6)]), Color(1, 1, 1, 0.95), 2.5)
	else:
		var b: int = batida(k)
		var kb: float = float(b + 1) / BATIDAS   # preenchimento em degraus
		var salto: float = clampf((k * BATIDAS - b) * 6.0, 0.0, 1.0)   # cada batida: estalo rápido
		_ci_poly(ci, _losango(c, (meia + 4) * kb, 16.0 * kb), Color(cor, 0.5 + 0.35 * (1.0 - salto)))
		_linha(ci, _losango(c, meia + 4, 16.0), Color(cor.lerp(Color.WHITE, 0.25), 0.95), 3.5)
		var dist: float = 70.0 * (1.0 - kb) + 6.0   # colchetes: saltam para dentro a cada batida
		for s in [-1.0, 1.0]:
			var p := c + Vector2(s * (meia + 4 + dist), 0)
			_linha(ci, PackedVector2Array([p + Vector2(s * 12, -12), p, p + Vector2(s * 12, 12)]), Color(1, 1, 1, 0.95), 3.0)
		var zz := PackedVector2Array()
		for i in 7: zz.append(c + Vector2(-meia * 0.7 + i * meia * 0.7 / 3.0, 5.0 if i % 2 == 0 else -5.0))
		_linha(ci, zz, Color(1, 1, 1, 0.6 + 0.4 * (1.0 - salto)), 2.0)
		for i in BATIDAS:   # contador de batidas acima da marca
			var pp := c + Vector2((i - 1) * 14.0, -30.0)
			_elipse(ci, pp, 4.5, 4.5, Color(0, 0, 0, 0.7))
			_elipse(ci, pp, 3.2, 3.2, Color(1, 1, 1, 0.95) if i <= b else Color(cor, 0.35))
	for sx in [-1.0, 1.0]:   # bordas da área
		ci.draw_line(c + Vector2(sx * meia, -18), c + Vector2(sx * meia, 6), Color(0, 0, 0, 0.7), 6.0)
		ci.draw_line(c + Vector2(sx * meia, -18), c + Vector2(sx * meia, 6), Color(1, 1, 1, 0.95), 2.5)
	if agora and int(t * 20.0) % 2 == 0:   # agora: tudo acende
		if segundo: ci.draw_polyline(_losango(c, meia + 4, 16.0), Color(1, 1, 1, 1), 4.0, true)
		else: ci.draw_polyline(_anel_pts(c, meia, 11.0), Color(1, 1, 1, 1), 4.0, true)

static func _anel_pts(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 33: pts.append(c + Vector2(cos(TAU * i / 32.0) * rx, sin(TAU * i / 32.0) * ry))
	return pts

static func _ci_poly(ci: CanvasItem, pts: PackedVector2Array, cor: Color) -> void:
	var p := pts.duplicate(); p.remove_at(p.size() - 1)
	ci.draw_colored_polygon(p, cor)
