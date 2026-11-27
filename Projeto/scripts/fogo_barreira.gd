extends StaticBody2D
## Muralha de fogo (Ares): bloqueia o jogador (camada 8) mas deixa passar projéteis. Apaga quando o vigia cai.
## Visual em 3D (muralha_fogo_3d.gd): línguas de chama nascendo de um sulco de brasas, fumaça, fagulhas e luz quente
## pulsando nas pedras. A Bênção abre as chamas em volta de si ao cruzar; apagada, restam brasas.
## Sem setas nem mira permanentes: o ensino é a posição do vigia; o guia (faixa e setas até o vigia) só aparece junto
## com a dica tardia (`mostrar_guia`, chamado pela arena quando o jogador demora).
const LARG := 60.0
const ALT := 330.0
const Y_MAGIA := -95.0           # altura do projétil da Bênção (relativa ao chão)
var _t: float = 0.0
var _apagando: float = -1.0      # < 0 acesa · 1 → 0 apagando · 0 só brasas
var alvo: Node2D = null          # vigia atrás do fogo
var _reacao: float = 0.0          # 1 → 0: a magia acabou de atravessar
var atravessaram: int = 0
var guia: float = 0.0             # 0..1 faixa/setas/mira (só depois da dica tardia)
var _guia_alvo: float = 0.0
var fogo: Node2D                  # muralha 3D
var _luz: Sprite2D
var _chao: Sprite2D               # brilho no piso em volta do sulco

func _ready() -> void:
	collision_layer = 8; collision_mask = 0; z_index = -1   # atrás do herói, do vigia e do projétil
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(LARG, ALT); c.shape = r; c.position = Vector2(0, -ALT / 2); add_child(c)
	fogo = Node2D.new(); fogo.set_script(load("res://scripts/muralha_fogo_3d.gd")); fogo.semente = 3
	fogo.show_behind_parent = true; add_child(fogo)
	# luz quente nas pedras em volta (afeta o fundo pintado), pulsando com as chamas
	# (halo aditivo, mais barato que Light2D, que redesenha o fundo inteiro a cada luz)
	_luz = Sprite2D.new(); _luz.texture = Halo.textura(); _luz.position = Vector2(0, -70); _luz.show_behind_parent = true
	var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _luz.material = cm; add_child(_luz)
	_chao = Sprite2D.new(); _chao.texture = Halo.textura(); _chao.position = Vector2(0, 6); _chao.scale = Vector2(3.4, 0.55)
	_chao.show_behind_parent = true; var cm2 := CanvasItemMaterial.new(); cm2.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _chao.material = cm2; add_child(_chao)

func apagar() -> void:
	if _apagando >= 0.0: return
	_apagando = 1.0; Audio.tocar("portal_abre", -2.0); Efeitos.faiscas(global_position + Vector2(0, -80), Color(1, 0.6, 0.2), 18)
	get_child(0).set_deferred("disabled", true)
	fogo.apagar(2.2); _guia_alvo = 0.0

## Faixa e setas até o vigia + mira (aparecem aos poucos; usado junto com a dica tardia).
func mostrar_guia() -> void:
	if _apagando < 0.0: _guia_alvo = 1.0

func _process(d: float) -> void:
	_t += d
	_reacao = maxf(_reacao - d * 1.8, 0.0)
	guia = move_toward(guia, _guia_alvo, d * 1.5)
	for n in get_parent().get_children():  # projétil da Bênção cruzando a muralha: as chamas se abrem em volta dele
		if n is Area2D and n.get("direcao") != null and n.has_method("_sumir"):
			var loc: Vector2 = n.global_position - global_position
			if absf(loc.x) < 95.0 and _apagando < 0.0: fogo.furo_em(loc)
			if not n.has_meta("cruzou") and absf(loc.x) < 20.0:
				n.set_meta("cruzou", true); _reacao = 1.0; atravessaram += 1
				Audio.tocar("raio_dissipar", -14.0, 0.1)
	if _apagando >= 0.0: _apagando = maxf(_apagando - d / 2.2, 0.0)
	var f: float = fogo.forca
	var pulso: float = 0.85 + 0.15 * sin(_t * 9.0) * sin(_t * 3.7)
	var cor: Color = Color(1.0, 0.5, 0.2).lerp(Color(0.8, 0.2, 0.06), 1.0 - f)
	_luz.modulate = Color(cor, (0.08 + 0.26 * f) * pulso + 0.15 * _reacao); _luz.scale = Vector2.ONE * (2.2 + 2.2 * f)
	_chao.modulate = Color(cor, (0.18 + 0.3 * f) * pulso)
	if guia > 0.0 or _reacao > 0.0: queue_redraw()

func _draw() -> void:
	if guia <= 0.0 or _apagando >= 0.0 or not EstadoTeste.tem_bencao(): return
	# guia (só depois da dica tardia): faixa clara atravessando o fogo na altura do projétil, setas até o vigia, mira
	var y := Y_MAGIA; var pulso: float = 0.5 + 0.5 * sin(_t * 4.0)
	var fim_x: float = (alvo.global_position.x - global_position.x) if is_instance_valid(alvo) else 200.0
	draw_line(Vector2(-LARG, y), Vector2(LARG, y), Color(1, 0.75, 0.95, (0.25 + 0.2 * pulso) * guia), 10.0, true)
	for k in 5:
		var fx: float = fmod(k / 5.0 + _t * 0.5, 1.0); var x: float = lerpf(-LARG - 60.0, fim_x - 30.0, fx)
		var al: float = sin(fx * PI) * 0.8 * guia
		draw_polyline(PackedVector2Array([Vector2(x - 7, y - 8), Vector2(x + 4, y), Vector2(x - 7, y + 8)]), Color(1, 0.8, 0.95, al), 3.0, true)
	if is_instance_valid(alvo) and not alvo.derrotado:
		var c := Vector2(fim_x, y); var rr: float = 24.0 + 4.0 * pulso
		draw_arc(c, rr, 0, TAU, 36, Color(1, 0.75, 0.95, 0.85 * guia), 2.5, true)
