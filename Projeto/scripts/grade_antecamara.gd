extends Node2D
## Grade e engrenagem da Antecâmara em camadas PINTADAS (v12, 30/11): substitui a parede 3D (portao_ares_3d, modelo
## "antecamara"), que parecia uma imagem colada sobre o corredor pintado. O fundo (antecamara_fundo_v12.png) já tem a
## parede, os pilares, a corrente, a seteira vazia e o vão aberto com a passagem iluminada; aqui ficam só as peças que
## se movem, recortadas pelas aberturas da pintura:
##  · a grade (antecamara_grade_v12.png) sobe por dentro do vão (some atrás da verga);
##  · a engrenagem (antecamara_engrenagem_v12.png) gira dentro da seteira;
##  · a sala de trás começa na penumbra e acende quando a grade sobe.
## Mesma interface que a antecâmara usava: abrir(), estado, abertura, sinais `passagem_livre` e `aberto`.
signal passagem_livre
signal aberto
const C := "res://assets/cenario/ares/"
const VAO := Rect2(1062, 265, 180, 327)        # abertura entre os batentes, da verga à soleira (medida na pintura)
const SETEIRA := Rect2(856, 373, 92, 93)        # abertura da seteira (medida na pintura)
const CENTRO_ENGRENAGEM := Vector2(902, 440)
const RAIO_ENGRENAGEM := 54.0
const ALTURA_LIVRE_PX := 150.0                  # herói ≈ 146 px de colisão: só então a passagem libera
var estado: int = 0                             # 0 fechada · 1 abrindo · 2 aberta
var abertura: float = 0.0                       # 0 fechada · 1 aberta (fração do curso)
var giro_engrenagem: float = 0.0
var luz: float = 0.0
var _tremor: float = 0.0
var _livre := false
var _curso: float = 0.0
var _grade: Sprite2D
var _grade_y0: float
var _escuro: ColorRect
var _engr: Sprite2D

func _ready() -> void:
	# vão: penumbra da sala de trás e a grade, recortadas na abertura
	var vao := Control.new(); vao.position = VAO.position; vao.size = VAO.size; vao.clip_contents = true; vao.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(vao)
	_escuro = ColorRect.new(); _escuro.color = Color(0.03, 0.02, 0.02, 0.72); _escuro.size = VAO.size; _escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE; vao.add_child(_escuro)
	_grade = Sprite2D.new(); _grade.texture = load(C + "antecamara_grade_v12.png"); _grade.centered = false
	var k: float = (VAO.size.y + 10.0) / _grade.texture.get_height()
	_grade.scale = Vector2.ONE * k; _grade.modulate = Color(0.62, 0.58, 0.56)
	_grade.position = Vector2((VAO.size.x - _grade.texture.get_width() * k) / 2.0, -6.0); _grade_y0 = _grade.position.y; vao.add_child(_grade)
	_curso = VAO.size.y + 12.0
	# seteira: a engrenagem gira por trás da abertura
	var set_ := Control.new(); set_.position = SETEIRA.position; set_.size = SETEIRA.size; set_.clip_contents = true; set_.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(set_)
	var fundo_set := ColorRect.new(); fundo_set.color = Color(0.02, 0.015, 0.01); fundo_set.size = SETEIRA.size; set_.add_child(fundo_set)
	_engr = Sprite2D.new(); _engr.texture = load(C + "antecamara_engrenagem_v12.png")
	_engr.scale = Vector2.ONE * (RAIO_ENGRENAGEM * 2.0 / _engr.texture.get_width()); _engr.position = CENTRO_ENGRENAGEM - SETEIRA.position
	_engr.modulate = Color(0.78, 0.7, 0.62); set_.add_child(_engr)
	var sombra := ColorRect.new(); sombra.size = SETEIRA.size; sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gt := GradientTexture2D.new(); var g := Gradient.new(); g.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.35)]); g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	var tr := TextureRect.new(); tr.texture = gt; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.size = SETEIRA.size; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; set_.add_child(tr)   # a borda de cima da seteira faz sombra

func abrir(rapido: bool = false) -> void:
	if estado != 0: return
	estado = 1
	if rapido:
		abertura = 1.0; luz = 1.0; estado = 2; _aplicar(); _liberar(); aberto.emit(); return
	var tw := create_tween()
	tw.tween_callback(func(): Audio.tocar("escudo_bloqueio", -4.0, 0.0); _tremor = 0.4)
	tw.tween_property(self, "giro_engrenagem", 0.9, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)   # a engrenagem pega
	tw.tween_callback(func(): Audio.tocar("correntes_irromper", -3.0, 0.0); _tremor = 0.25)
	tw.tween_interval(0.5)                                                                                      # a corrente estica
	tw.tween_callback(func(): Audio.tocar("portal_abre", -4.0, 0.0))
	tw.tween_property(self, "abertura", 1.04, 2.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)    # sobe (pesada)
	tw.parallel().tween_property(self, "giro_engrenagem", 6.5, 2.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(self, "luz", 1.0, 1.6).set_delay(0.3)
	tw.tween_callback(func(): _tremor = 0.6; Audio.tocar("escudo_bloqueio", -8.0, 0.0); Efeitos.faiscas(Vector2(VAO.get_center().x, VAO.position.y + 4.0), Color(0.8, 0.7, 0.6), 10))
	tw.tween_property(self, "abertura", 0.985, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)     # o peso desce um pouco…
	tw.tween_property(self, "abertura", 1.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)     # … e assenta
	tw.tween_callback(func(): estado = 2; aberto.emit())

func altura_livre_px() -> float:
	return maxf(abertura * _curso - 6.0, 0.0)

func _liberar() -> void:
	if not _livre: _livre = true; passagem_livre.emit()

func _aplicar() -> void:
	var tremor := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 2.0 * _tremor
	_grade.position = Vector2(_grade.position.x, _grade_y0 - abertura * _curso) + Vector2(0, tremor.y)
	_engr.rotation = giro_engrenagem
	_escuro.color.a = 0.72 * (1.0 - luz)

func _process(d: float) -> void:
	_tremor = maxf(_tremor - d * 1.5, 0.0)
	_aplicar()
	if not _livre and altura_livre_px() >= ALTURA_LIVRE_PX: _liberar()
