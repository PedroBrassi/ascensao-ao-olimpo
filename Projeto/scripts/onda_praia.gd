extends Node2D
## Primeiro uso do Passo das Sombras (roteiro aprovado, 28/11): a arrebentação na passagem entre dois blocos da praia
## das Ruínas Alagadas, antes dos afogados. Ciclo fixo de CICLO s:
##  · aviso (AVISO s): a água RECUA da passagem e a CRISTA se forma à direita — a passagem fica andável;
##  · quebra (QUEBRA s): a crista varre a passagem da direita para a esquerda; quem ela cruzar fora da névoa é jogado
##    de volta para trás do bloco (sem dano no Fácil, 1 de vida no Médio e no Difícil);
##  · água alta (o resto): a passagem fica cheia (parede de água) — não dá para entrar.
## Andando, partindo parado, só se percorre ~230 px no aviso; a passagem tem 300: é preciso atravessar a crista em névoa (Passo das
## Sombras: duração e recarga atuais, sem mudança). Atrás do bloco da esquerda dá para assistir uma onda inteira.
## Depois de 2 erros: dica com a tecla configurada (qualquer dificuldade). Atravessou → a água baixa de vez, salva
## EstadoTeste.onda_praia e emite `atravessou` (a arena chama os afogados).
signal atravessou
const CICLO := 3.2
const AVISO := 1.0
const QUEBRA := 0.5
const X0 := 560.0          # começo da passagem (borda do bloco da esquerda)
const X1 := 860.0          # fim da passagem (300 px: andando ~230 px no aviso não basta; andando + Passo ~410 px sobra)
const BLOCO_ESQ := 528.0
const BLOCO_DIR := 892.0
var arena: Node2D
var jogador: Node2D
var hud: CanvasLayer
var y_chao: float = 600.0
var erros: int = 0
var ondas: int = 0
var passou: bool = false
var usou_passo_na_travessia: bool = false
var pronto_no_aviso: Array = []   # testes: o Passo estava pronto no começo de cada aviso?
var _t: float = -2.4               # espera o nome do lugar
var _fase: float = 0.0
var _atingido: bool = false
var _lado_antes: float = 0.0
var _parede: StaticBody2D
var _col: CollisionShape2D
var _baixa: float = 0.0            # 1 → a água baixou de vez (depois da travessia)

func iniciar(a: Node2D) -> void:
	arena = a; jogador = a.jogador; hud = a.hud; y_chao = a.y_chao
	z_index = 1
	if passou: _baixa = 1.0; return   # já atravessada (retomada): só os blocos ficam
	_parede = StaticBody2D.new(); _parede.position = Vector2((X0 + X1) / 2.0, y_chao - 200.0)
	_col = CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(X1 - X0, 400.0); _col.shape = r; _parede.add_child(_col); add_child(_parede)
	if jogador.has_node("Passo"): jogador.get_node("Passo").usou.connect(func(): if _dentro(jogador.global_position.x + 40.0) or _dentro(jogador.global_position.x - 40.0): usou_passo_na_travessia = true)
	hud.mostrar_objetivo("Uma onda varre a passagem entre as pedras. Quando a água recuar, avance; quando a crista quebrar, atravesse-a com o Passo das Sombras.", 9.0)

func _passo() -> Node: return jogador.get_node_or_null("Passo")
func _dentro(x: float) -> bool: return x > X0 and x < X1

func _process(d: float) -> void:
	queue_redraw()
	if passou:
		_baixa = minf(_baixa + d * 0.8, 1.0); return
	_t += d
	if _t < 0.0:
		_col.disabled = false; return
	var antes: float = _fase
	_fase = fmod(_t, CICLO)
	if _fase < antes or (antes == 0.0 and ondas == 0 and pronto_no_aviso.is_empty()):   # começou um aviso
		var p := _passo(); pronto_no_aviso.append(p != null and p.pronto())
		_atingido = false; usou_passo_na_travessia = false
		Audio.tocar("onda_quebrar", -16.0, 0.0)
	var x: float = jogador.global_position.x
	var nevoa: bool = _passo() != null and _passo().em_nevoa()
	# parede de água só na água alta (no aviso e na quebra a passagem fica aberta)
	_col.disabled = _fase < AVISO + QUEBRA
	if _fase >= AVISO and _fase < AVISO + QUEBRA:
		if antes < AVISO: ondas += 1; Audio.tocar("onda_quebrar", -2.0, 0.05); Efeitos.tremer(5.0, 0.25)
		var xc: float = crista_x()
		var lado: float = signf(xc - x)
		if _lado_antes != 0.0 and lado != _lado_antes and _dentro(x) and not nevoa and not _atingido: _pegou()
		_lado_antes = lado
	else:
		_lado_antes = 0.0
		if not _col.disabled and _dentro(x) and not _atingido: _pegou()   # a água subiu com o herói dentro
	if x > X1 + 8.0 and jogador.is_on_floor(): _atravessar()

## Posição da crista durante a quebra: da direita (X1) para a esquerda (X0).
func crista_x() -> float:
	var k: float = clampf((_fase - AVISO) / QUEBRA, 0.0, 1.0)
	return lerpf(X1 + 10.0, X0 - 10.0, k)

func _pegou() -> void:
	_atingido = true; erros += 1
	Audio.tocar("onda_quebrar", 0.0, 0.0)
	Efeitos.faiscas(jogador.global_position + Vector2(0, -60), Color(0.8, 0.95, 1.0), 18)
	if EstadoTeste.dificuldade > 0: jogador.receber_dano(1)
	if not jogador.derrotado and jogador.has_method("empurrar"):
		var dist: float = jogador.global_position.x - (BLOCO_ESQ - 70.0)
		jogador.empurrar(Vector2(-maxf(dist, 120.0) / 0.45, -220.0), 0.45)   # de volta para trás do bloco
	if erros == 2: hud.dica("%s · vire névoa quando a crista quebrar" % Controles.tecla("magia"), 6.0, "", false, true)

func _atravessar() -> void:
	passou = true
	if is_instance_valid(_parede): _parede.queue_free()
	Audio.tocar("onda_quebrar", -6.0, 0.0)
	EstadoTeste.onda_praia = true; EstadoTeste.salvar()
	atravessou.emit()

func _draw() -> void:
	var y := y_chao
	if not passou and _t >= -0.5:
		var f: float = _fase if _t >= 0.0 else AVISO + QUEBRA + 0.5
		var alt: float   # altura da água na passagem
		if f < AVISO: alt = lerpf(110.0, 0.0, clampf(f / 0.45, 0.0, 1.0))   # recua rápido e deixa a areia molhada
		elif f < AVISO + QUEBRA: alt = 0.0
		else: alt = lerpf(0.0, 110.0, clampf((f - AVISO - QUEBRA) / 0.35, 0.0, 1.0))
		# areia molhada (escura, brilhando) por onde a água acabou de passar
		draw_rect(Rect2(X0, y - 5, X1 - X0, 5), Color(0.25, 0.22, 0.16, 0.55))
		for k in 6: draw_line(Vector2(X0 + 30 + k * 45, y - 2), Vector2(X0 + 52 + k * 45, y - 2), Color(0.85, 0.95, 1.0, 0.25), 1.5)
		if alt > 4.0: _massa(alt, f)
		if f < AVISO:   # recuando: a água escorre para o mar (direita) e a crista cresce
			var k2: float = f / AVISO
			for i in 6:
				var lx: float = X0 + fmod(i * 60.0 + _t * 300.0, X1 - X0)
				draw_line(Vector2(lx, y - 4), Vector2(lx + 26, y - 4), Color(0.9, 0.98, 1.0, 0.6 * (1.0 - k2 * 0.5)), 2.0)
			_crista(X1 + 30.0 - 20.0 * k2, 40.0 + 120.0 * k2, k2, false)
		elif f < AVISO + QUEBRA:
			var kq: float = (f - AVISO) / QUEBRA
			_crista(crista_x(), 160.0 - 50.0 * kq, 1.0, true)
	elif passou and _baixa < 1.0:
		_massa(110.0 * (1.0 - _baixa), 3.0)
	_bloco(BLOCO_ESQ, 64.0, 70.0); _bloco(BLOCO_DIR, 70.0, 82.0)

## Água cheia na passagem: as pontas afinam contra os blocos, faixa mais clara em cima, espuma e bolhas.
func _massa(alt: float, f: float) -> void:
	var y := y_chao
	var topo := PackedVector2Array(); var corpo := PackedVector2Array([Vector2(X0, y)])
	var n := 30
	for i in n + 1:
		var u: float = float(i) / n
		var px: float = lerpf(X0, X1, u)
		var h: float = alt * pow(sin(PI * clampf(u * 1.0, 0.0, 1.0)), 0.35) + 7.0 * sin(px * 0.035 + _t * 4.5) * (alt / 110.0)
		topo.append(Vector2(px, y - maxf(h, 0.0)))
	corpo.append_array(topo); corpo.append(Vector2(X1, y))
	_poli(corpo, Color(0.1, 0.32, 0.4, 0.82))
	var claro := PackedVector2Array([Vector2(X0, y)])   # faixa mais clara junto da superfície
	for p in topo: claro.append(p + Vector2(0, 0))
	for i in range(topo.size() - 1, -1, -1): claro.append(topo[i] + Vector2(0, minf(26.0, y - topo[i].y)))
	_poli(claro.slice(1), Color(0.35, 0.66, 0.72, 0.45))
	draw_polyline(topo, Color(0.95, 1.0, 1.0, 0.9), 4.0, true)
	for i in 10:   # bolhas de espuma na crista e respingos nas pontas
		var bx: float = lerpf(X0 + 10, X1 - 10, fmod(i * 0.137 + _t * 0.21, 1.0))
		var by: float = y - alt * pow(sin(PI * (bx - X0) / (X1 - X0)), 0.35) - 2.0
		draw_circle(Vector2(bx, by), 3.0 + 1.5 * sin(_t * 6.0 + i), Color(1, 1, 1, 0.7))
	for s2 in [X0 + 4.0, X1 - 4.0]:
		draw_circle(Vector2(s2, y - alt * 0.3 - 6.0 * absf(sin(_t * 5.0 + s2))), 5.0, Color(1, 1, 1, 0.5))

## A crista: onda que cresce e tomba para a esquerda — costas, pico, lábio curvado, face côncava e espuma no topo.
func _crista(x: float, h: float, k: float, quebrando: bool) -> void:
	var y := y_chao
	var lab: float = (58.0 if quebrando else 30.0 + 18.0 * k)   # o lábio avança quando quebra
	var pts := PackedVector2Array([
		Vector2(x + 80.0, y), Vector2(x + 50.0, y - h * 0.45), Vector2(x + 18.0, y - h * 0.92), Vector2(x - 6.0, y - h),
		Vector2(x - lab * 0.6, y - h * 0.96), Vector2(x - lab, y - h * 0.8), Vector2(x - lab * 0.9, y - h * 0.62),
		Vector2(x - lab * 0.45, y - h * 0.7), Vector2(x - 4.0, y - h * 0.5), Vector2(x - 14.0, y - h * 0.22), Vector2(x - 34.0, y)])
	_poli(pts, Color(0.1, 0.36, 0.46, 0.55 + 0.4 * k))
	var face := PackedVector2Array([pts[7], pts[8], pts[9], pts[10], Vector2(x + 10.0, y), Vector2(x + 14.0, y - h * 0.5)])   # face iluminada
	_poli(face, Color(0.32, 0.64, 0.7, 0.35 + 0.3 * k))
	draw_polyline(pts.slice(1, 7), Color(0.96, 1.0, 1.0, 0.6 + 0.4 * k), 5.0, true)   # espuma do topo e do lábio
	for i in 7: draw_circle(pts[3 + i % 4] + Vector2(sin(_t * 9.0 + i) * 5.0, cos(_t * 7.0 + i) * 4.0), 3.0 + 3.0 * k, Color(1, 1, 1, 0.55 * k))
	if quebrando:   # o lábio desaba: spray à frente e espuma no chão
		for i in 10: draw_circle(Vector2(x - lab - 10.0 - fmod(i * 13.0 + _t * 140.0, 70.0), y - h * 0.6 + fmod(i * 17.0 + _t * 220.0, h * 0.6)), 2.5 + i % 3, Color(1, 1, 1, 0.6))
		draw_rect(Rect2(x - 40.0, y - 8.0, 130.0, 8.0), Color(0.95, 1.0, 1.0, 0.55))

## Bloco caído de pedra (abrigo para observar), apoiado na areia com sombra de contato.
var _tripo_bloco = null   # provisório Tripo v017 (TRIPO_V017=1): bloco da praia renderizado do modelo 3D

func _bloco(x: float, w: float, h: float) -> void:
	var y := y_chao
	if _tripo_bloco == null:
		_tripo_bloco = load("res://scripts/tripo_provisorio.gd").tex("bloco_praia")
		if _tripo_bloco == null: _tripo_bloco = false
	if _tripo_bloco is Texture2D:
		var t: Texture2D = _tripo_bloco; var larg: float = w * 1.3; var k: float = larg / t.get_width(); var alt: float = t.get_height() * k
		draw_set_transform(Vector2(x + 6, y + 2), 0.0, Vector2(1.0, 0.22))
		for i in 3: draw_circle(Vector2.ZERO, w * 0.9 - i * 10.0, Color(0, 0, 0, 0.16 + 0.08 * i))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(t, Rect2(x - larg / 2.0, y - 0.877 * alt, larg, alt), false, Color(1, 1, 1))
		return
	draw_set_transform(Vector2(x + 6, y + 2), 0.0, Vector2(1.0, 0.22))
	for i in 3: draw_circle(Vector2.ZERO, w * 0.9 - i * 10.0, Color(0, 0, 0, 0.16 + 0.08 * i))
	draw_set_transform(Vector2.ZERO)
	var pedra := Color(0.36, 0.37, 0.36); var luz := Color(0.6, 0.62, 0.6)
	draw_colored_polygon(PackedVector2Array([Vector2(x - w / 2.0, y), Vector2(x + w / 2.0, y), Vector2(x + w / 2.0 - 6, y - h), Vector2(x - w / 2.0 + 8, y - h + 6)]), pedra)
	draw_line(Vector2(x - w / 2.0 + 8, y - h + 6), Vector2(x + w / 2.0 - 6, y - h), Color(luz, 0.8), 2.5)
	draw_line(Vector2(x - 6, y - h * 0.7), Vector2(x + 4, y - h * 0.3), Color(0.15, 0.15, 0.15, 0.6), 1.5)
	for k in 3: draw_rect(Rect2(x - w / 2.0, y - 8 - k * 7, w, 7), Color(0.1, 0.2, 0.22, 0.08 * (3 - k)))   # umidade

## Polígono só se ele for triangulável (a crista animada às vezes se cruza num quadro).
func _poli(pts: PackedVector2Array, cor: Color) -> void:
	if Geometry2D.triangulate_polygon(pts).size() > 0: draw_colored_polygon(pts, cor)
