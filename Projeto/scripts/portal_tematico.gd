extends Node2D
## Portal temático (cena reutilizável `cenas/portal_tematico.tscn`): um objeto construído no cenário que carrega o
## símbolo do deus do DESTINO. A lógica de desbloqueio e de troca de cena fica com a cena que o usa:
##   portal.abrir()                → fechado → abrindo → liberado
##   portal.cair()                 → (com `escondido`) desce do céu e crava no chão; sinal `pousou`
##   portal.entrou (sinal)         → o herói entrou na passagem liberada (a cena decide o que fazer)
## Arte por destino em res://assets/portais/<destino>/: moldura.png (batente com a passagem transparente),
## folha_esq.png / folha_dir.png (as duas metades da porta), emblema.png. A origem do nó é o chão, no centro da passagem.
## Luz e partículas daqui são decorativas: quentes/suaves, sem contorno branco nem pulso de alerta (isso é dos avisos).
signal entrou
signal liberou
signal pousou
enum Estado { FECHADO, ABRINDO, LIBERADO }
@export_enum("afrodite", "ares", "hades", "poseidon", "zeus") var destino: String = "ares"
@export var altura: float = 300.0          # altura do portal em px na tela (a moldura escala para caber)
@export var tempo_abrir: float = 1.3
@export var escondido: bool = false        # começa fora de cena; aparece caindo com cair()
var estado: Estado = Estado.FECHADO
var _t := 0.0
var _abre := 0.0                            # 0 fechado → 1 aberto
var _moldura: Sprite2D; var _esq: Sprite2D; var _dir: Sprite2D; var _emb: Sprite2D; var _emb_portas: Sprite2D
var _vao := Rect2()                         # passagem (local), medida na arte
var _fagulhas: Array = []
var _area: Area2D
var _halo: GradientTexture2D
var _larg := 0.0                            # largura da moldura na tela
var _caindo := false
var _poeira: Array = []                     # [pos, vel, vida, raio]
var _marca := 0.0                           # brasa no chão onde o portão cravou

const CORES := {  # luz da passagem quando liberada (cor do destino) e brilho das brasas/detalhes
	"afrodite": [Color(1.0, 0.78, 0.86), Color(1.0, 0.85, 0.6)],
	"ares": [Color(1.0, 0.55, 0.25), Color(1.0, 0.45, 0.15)],
	"hades": [Color(0.55, 0.9, 0.7), Color(0.4, 0.8, 0.6)],
	"poseidon": [Color(0.5, 0.85, 1.0), Color(0.8, 0.95, 1.0)],
	"zeus": [Color(1.0, 0.95, 0.7), Color(0.75, 0.9, 1.0)],
}
## Passagem dentro da moldura, em fração da imagem (x0, y0, x1, y1) — ajustada por destino quando a arte entra.
@export var vao_uv: Rect2 = Rect2(0.30, 0.33, 0.40, 0.67)  # Ares v001: medido na moldura (x 245–591 de 833, topo 276 de 837)

func _ready() -> void:
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_halo = GradientTexture2D.new(); _halo.gradient = g; _halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5); _halo.fill_to = Vector2(1.0, 0.5); _halo.width = 128; _halo.height = 128
	var base := "res://assets/portais/%s/" % destino
	var tm: Texture2D = load(base + "moldura.png")
	var esc: float = altura / tm.get_height()
	var tam: Vector2 = tm.get_size() * esc
	_vao = Rect2(-tam.x / 2 + vao_uv.position.x * tam.x, -tam.y + vao_uv.position.y * tam.y, vao_uv.size.x * tam.x, vao_uv.size.y * tam.y)
	# folhas atrás da moldura, cobrindo a passagem (um pouco mais largas: as bordas ficam sob o batente)
	for lado in [-1, 1]:
		var s := Sprite2D.new(); s.texture = load(base + ("folha_esq.png" if lado < 0 else "folha_dir.png")); s.centered = false
		var larg: float = _vao.size.x / 2.0 + 10.0
		s.scale = Vector2(larg / s.texture.get_width(), (_vao.size.y + 6.0) / s.texture.get_height())
		s.position = Vector2(_vao.get_center().x - (larg if lado < 0 else 0.0) + (5.0 if lado < 0 else -5.0) * 0.0, _vao.position.y - 2.0)
		add_child(s)
		if lado < 0: _esq = s
		else: _dir = s
	_moldura = Sprite2D.new(); _moldura.texture = tm; _moldura.scale = Vector2(esc, esc); _moldura.position = Vector2(0, -tam.y / 2); add_child(_moldura)
	var te: Texture2D = load(base + "emblema.png")
	# emblema grande no centro das portas (divide-se ao abrir) e um menor no lintel (fica sempre visível)
	_emb_portas = Sprite2D.new(); _emb_portas.texture = te; var de: float = minf(_vao.size.x * 0.62, 120.0)
	_emb_portas.scale = Vector2.ONE * de / te.get_width(); _emb_portas.position = Vector2(_vao.get_center().x, _vao.position.y + _vao.size.y * 0.42)
	_emb_portas.material = _material_metade(); add_child(_emb_portas)
	_emb = Sprite2D.new(); _emb.texture = te; _emb.scale = Vector2.ONE * (tam.x * 0.2) / te.get_width()
	_emb.position = Vector2(0, -tam.y + tam.y * maxf(vao_uv.position.y * 0.5, 0.06)); add_child(_emb)
	_area = Area2D.new(); _area.collision_layer = 0; _area.collision_mask = 2; add_child(_area)
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(_vao.size.x * 0.6, _vao.size.y); c.shape = r; c.position = _vao.get_center(); _area.add_child(c)
	_area.body_entered.connect(func(b): if estado == Estado.LIBERADO and b.is_in_group(&"jogador"): entrou.emit())
	_larg = tam.x
	if escondido: visible = false
	_aplicar()

## Emblema das portas: um shader corta-o em duas metades que acompanham as folhas.
func _material_metade() -> ShaderMaterial:
	var m := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float abre = 0.0;\nvoid fragment(){ vec2 uv = UV; float lado = step(0.5, uv.x) * 2.0 - 1.0; uv.x -= lado * abre * 0.5; vec4 c = texture(TEXTURE, uv); if ((lado < 0.0 && uv.x > 0.5) || (lado > 0.0 && uv.x < 0.5) || uv.x < 0.0 || uv.x > 1.0) c.a = 0.0; COLOR = c; }"
	m.shader = sh; return m

## Queda: o portão desce do alto (acelerando, com um rastro quente), crava no chão, levanta poeira e brasas
## e treme a tela. Decorativo: tons de pedra e brasa do destino, sem contorno nem pulso de aviso.
func cair(dur: float = 0.6) -> void:
	if not escondido: return
	escondido = false; visible = true; _caindo = true
	var y0: float = position.y; position.y = y0 - 820.0
	Audio.tocar("raio_dissipar", -14.0)
	var tw := create_tween()
	tw.tween_property(self, "position:y", y0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_impacto)

func _impacto() -> void:
	_caindo = false
	Audio.tocar("aterrissar", 2.0, 0.0); Audio.tocar("onda_impacto", -5.0, 0.0); Audio.tocar("escudo_bloqueio", -9.0, 0.0)
	Efeitos.tremer(11.0, 0.4)
	var brasa: Color = CORES[destino][1]
	for lado in [-1, 1]:
		Efeitos.faiscas(global_position + Vector2(lado * _larg * 0.42, -8), brasa, 16)
		for i in 16:
			_poeira.append([Vector2(lado * randf_range(_larg * 0.2, _larg * 0.5), randf_range(-14, 0)), Vector2(lado * randf_range(90, 320), randf_range(-90, -15)), 1.0, randf_range(10, 24)])
	scale = Vector2(1.05, 0.94)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_marca = 1.0
	create_tween().tween_property(self, "_marca", 0.3, 1.6)
	pousou.emit()

func abrir() -> void:
	if estado != Estado.FECHADO: return
	estado = Estado.ABRINDO
	Audio.tocar("portal_abre", -2.0); Audio.tocar("escudo_bloqueio", -10.0, 0.0)
	var tw := create_tween()
	tw.tween_property(self, "_abre", 1.0, tempo_abrir).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): estado = Estado.LIBERADO; liberou.emit())

func _process(dt: float) -> void:
	_t += dt
	_aplicar()
	if estado == Estado.ABRINDO and randf() < 0.6:  # fagulhas caindo da junta que se abre
		var y: float = _vao.position.y + randf() * _vao.size.y
		for lado in [-1, 1]: _fagulhas.append([Vector2(_vao.get_center().x + lado * _abre * _vao.size.x * 0.5, y), Vector2(lado * randf_range(10, 40), randf_range(-30, 10)), 1.0])
	for f in _fagulhas:
		f[1].y += 260.0 * dt; f[0] += f[1] * dt; f[2] -= dt * 1.1
	_fagulhas = _fagulhas.filter(func(f): return f[2] > 0.0 and f[0].y < 0.0)
	for q in _poeira:
		q[1] *= 1.0 - 2.6 * dt; q[1].y += 30.0 * dt; q[0] += q[1] * dt; q[2] -= dt * 0.8; q[3] += 14.0 * dt
	_poeira = _poeira.filter(func(q): return q[2] > 0.0)
	queue_redraw()

func _aplicar() -> void:
	if _esq == null: return
	var d: float = _abre * (_vao.size.x / 2.0 + 6.0)  # as folhas correm para trás dos batentes
	var larg: float = _vao.size.x / 2.0 + 10.0
	_esq.position.x = _vao.get_center().x - larg - d
	_dir.position.x = _vao.get_center().x + d
	(_emb_portas.material as ShaderMaterial).set_shader_parameter("abre", _abre)
	_esq.visible = _abre < 0.98; _dir.visible = _abre < 0.98; _emb_portas.visible = _abre < 0.98
	# as folhas só aparecem dentro da passagem (clip simples: some o que passou do batente)
	_esq.region_enabled = true; _dir.region_enabled = true
	var w_tex: float = _esq.texture.get_width(); var vis: float = clampf(1.0 - d / larg, 0.0, 1.0)
	_esq.region_rect = Rect2(w_tex * (1.0 - vis), 0, w_tex * vis, _esq.texture.get_height()); _esq.position.x = _vao.get_center().x - larg * vis
	_dir.region_rect = Rect2(0, 0, w_tex * vis, _dir.texture.get_height()); _dir.position.x = _vao.get_center().x + larg * (1.0 - vis) - (larg - larg) + d * 0.0
	_dir.position.x = _vao.get_center().x + d

func _draw() -> void:
	var cor: Color = CORES[destino][0]; var brasa: Color = CORES[destino][1]
	var v := _vao
	if _caindo:  # rastro quente acima do portão enquanto desce
		for k in 10:
			draw_rect(Rect2(-_larg * 0.36, -altura - (k + 1) * 34.0, _larg * 0.72, 34.0), Color(brasa, 0.16 * (1.0 - k / 10.0)))
	if _marca > 0.0:  # o chão marcado onde o portão cravou
		draw_texture_rect(_halo, Rect2(-_larg * 0.65, -16, _larg * 1.3, 34), false, Color(0.08, 0.05, 0.04, 0.55 * minf(_marca * 2.0, 1.0)))
		draw_texture_rect(_halo, Rect2(-_larg * 0.55, -10, _larg * 1.1, 22), false, Color(brasa, 0.45 * _marca))
	if _emb and _abre > 0.0:  # o emblema do lintel acende ao abrir (atrás dele, sem contorno)
		var r: float = _emb.texture.get_width() * _emb.scale.x
		draw_texture_rect(_halo, Rect2(_emb.position - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(brasa, 0.6 * _abre))
	# fundo da passagem: escuro fechado → luz quente do destino quando abre (desenhado atrás das folhas)
	draw_rect(v, Color(0.05, 0.03, 0.03, 0.95))
	if _abre > 0.0:  # passagem com profundidade: brilho no fundo, sombra no batente, raios e brasas subindo
		var p: float = 0.5 + 0.5 * sin(_t * 2.0)
		draw_rect(v, Color(cor.darkened(0.7), 0.95 * _abre))
		var nucleo := Rect2(v.position.x + v.size.x * 0.12, v.position.y + v.size.y * 0.18, v.size.x * 0.76, v.size.y * 0.9)
		draw_texture_rect(_halo, nucleo, false, Color(cor, 0.85 * _abre))
		draw_texture_rect(_halo, nucleo.grow(-nucleo.size.x * 0.25), false, Color(cor.lightened(0.5), 0.7 * _abre * (0.8 + 0.2 * p)))
		for i in 4:  # raios de luz verticais andando devagar
			var x: float = v.position.x + fmod(i * 0.29 + _t * 0.06, 1.0) * v.size.x
			draw_line(Vector2(x, v.position.y + 6), Vector2(x - 8, v.end.y), Color(cor.lightened(0.4), 0.14 * _abre), 7.0, true)
		for k in 8:  # sombra interna do batente (topo e laterais): parece fundo, não um painel chapado
			var a2: float = 0.5 * (1.0 - k / 8.0) * _abre
			draw_rect(Rect2(v.position.x, v.position.y + k * 4, v.size.x, 4), Color(0, 0, 0, a2))
			draw_rect(Rect2(v.position.x + k * 3, v.position.y, 3, v.size.y), Color(0, 0, 0, a2 * 0.8))
			draw_rect(Rect2(v.end.x - (k + 1) * 3, v.position.y, 3, v.size.y), Color(0, 0, 0, a2 * 0.8))
		for i in 10:  # brasas subindo dentro da passagem
			var fy: float = fmod(i * 0.137 + _t * 0.25, 1.0)
			var bx: float = v.position.x + v.size.x * (0.15 + 0.7 * fmod(i * 0.61, 1.0)) + 6.0 * sin(_t * 2.0 + i)
			draw_circle(Vector2(bx, v.end.y - fy * v.size.y), 1.6, Color(brasa.lightened(0.3), (1.0 - fy) * 0.8 * _abre))
	if estado == Estado.LIBERADO:  # entrada fácil de achar: luz no chão saindo da passagem e brilho atrás do emblema
		draw_texture_rect(_halo, Rect2(v.position.x - 70, -22, v.size.x + 140, 40), false, Color(cor, 0.6))
	for f in _fagulhas: draw_circle(f[0], 1.8, Color(brasa, f[2]))
	for q in _poeira: draw_circle(q[0], q[3], Color(0.42, 0.37, 0.33, 0.42 * q[2]))
	# brasa viva nas juntas quando fechado (o portão respira)
	if estado == Estado.FECHADO:
		draw_texture_rect(_halo, Rect2(v.get_center().x - 30, v.position.y, 60, v.size.y), false, Color(brasa, 0.08 + 0.05 * sin(_t * 1.7)))
