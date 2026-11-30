extends CanvasLayer
## O preço de Zeus: "o próprio silêncio". Da absorção até a escolha a VOZ interrompe o herói com frases curtas num
## canto da tela (alto à direita: longe da vida, do objetivo, das dicas, da barra do chefe, dos painéis e da caixa de
## diálogo). Cada frase aparece, fica ~2,4 s e some; o intervalo entre elas varia. Não pede resposta e não pausa nada.
## rotulo: "VOZ" (antes do nome) ou "CRONOS" (depois da revelação, no epílogo).
const FRASES := ["Mais perto.", "Não pare agora.", "Eles mentiram para você.", "Desça.", "Falta pouco.", "Só eu disse a verdade.", "Ouça.", "Você me trouxe as chaves."]
var rotulo: String = "VOZ"
var frases: Array = FRASES
var ditas: int = 0              # testes
var _ativa: bool = false
var _prox: float = 1.2
var _i: int = 0
var _caixa: Control
var _nome: Label
var _texto: Label
var _tw: Tween

func _ready() -> void:
	layer = 22; process_mode = Node.PROCESS_MODE_ALWAYS
	_caixa = Control.new(); _caixa.position = Vector2(860, 92); _caixa.size = Vector2(400, 60); _caixa.modulate.a = 0.0
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_caixa)
	_nome = Label.new(); _nome.size = Vector2(400, 20); _nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_nome.add_theme_font_size_override("font_size", 14); _nome.add_theme_color_override("font_color", Color(0.82, 0.7, 1.0, 0.9)); _caixa.add_child(_nome)
	_texto = Label.new(); _texto.position = Vector2(0, 18); _texto.size = Vector2(400, 32); _texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_texto.add_theme_font_size_override("font_size", 21); _texto.add_theme_color_override("font_color", Color(0.86, 0.74, 1.0))
	_texto.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.08, 0.95)); _texto.add_theme_constant_override("outline_size", 6); _caixa.add_child(_texto)

func iniciar_interrupcoes(primeira_em: float = 1.2) -> void:
	_ativa = true; _prox = primeira_em

func parar() -> void:
	_ativa = false
	if _tw and _tw.is_valid(): _tw.kill()
	_tw = create_tween(); _tw.tween_property(_caixa, "modulate:a", 0.0, 0.2)

## Canto alternativo (o epílogo usa o alto à esquerda: a moldura da folha fica à direita).
func posicionar(pos: Vector2, alinhamento: int) -> void:
	_caixa.position = pos; _nome.horizontal_alignment = alinhamento; _texto.horizontal_alignment = alinhamento

## Uma frase já, fora do sorteio (ex.: o epílogo e a carga do Raio).
func dizer(texto: String, dura: float = 2.4) -> void:
	_nome.text = rotulo; _texto.text = texto; ditas += 1
	Audio.tocar("correntes_afundar", -20.0, 0.05)
	if _tw and _tw.is_valid(): _tw.kill()
	_tw = create_tween(); _tw.tween_property(_caixa, "modulate:a", 1.0, 0.15); _tw.tween_interval(dura); _tw.tween_property(_caixa, "modulate:a", 0.0, 0.5)

func texto_atual() -> String: return _texto.text if _caixa.modulate.a > 0.05 else ""

func _process(delta: float) -> void:
	if not _ativa: return
	_prox -= delta
	if _prox <= 0.0:
		dizer(frases[_i % frases.size()]); _i += 1
		_prox = 4.0 + fmod(_i * 1.7, 2.5)
