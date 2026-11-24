extends SceneTree
## Robô de teste de dificuldade: joga contra um chefe lendo os avisos como um jogador faria,
## com tempo de reação (padrão 0,25 s). Mede tempo de luta, dano recebido e resultado.
## Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/bots/bot_chefe.gd -- <cena> [reacao_s] [limite_s]
var cena: String; var reacao: float = 0.25; var limite: float = 120.0
var t: float = 0.0; var _fase_ant: int = -1; var _desde: float = 0.0; var _cool: float = 0.0
var _plano: String = ""; var _pulo: float = 0.0; var danos: int = 0; var _vida_ant: int = -1; var acertos: int = 0; var bloqueios: int = 0; var _vc: int = -1; var fim: String = ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	cena = a[0]; if a.size() > 1: reacao = float(a[1])
	if a.size() > 2: limite = float(a[2])
	change_scene_to_file(cena)

func _solta() -> void:
	for n in ["mover_esquerda", "mover_direita", "atacar", "pular"]: Input.action_release(n)

func _mover(d: float) -> void:
	Input.action_release("mover_esquerda"); Input.action_release("mover_direita")
	if d < 0: Input.action_press("mover_esquerda")
	elif d > 0: Input.action_press("mover_direita")

func _process(delta: float) -> bool:
	t += delta
	var sc = current_scene
	if sc == null or not ("jogador" in sc) or sc.jogador == null: return t > limite
	var j = sc.jogador; var c = sc.chefe
	if fim == "":
		if sc.resultado == "vitoria": fim = "VENCEU"
		elif j.derrotado: fim = "PERDEU"
	if fim != "":
		print("BOT %s %s em %.1fs | dano recebido %d | acertos %d | bloqueios %d | vida chefe %d/%d" % [cena.get_file(), fim, t, danos, acertos, bloqueios, c.vida, c.vida_maxima])
		return true
	if t > limite:
		print("BOT %s TEMPO ESGOTADO %.0fs | dano %d | vida chefe %d/%d" % [cena.get_file(), t, danos, c.vida, c.vida_maxima]); return true
	if _vida_ant >= 0 and j.vida < _vida_ant:
		danos += _vida_ant - j.vida; print("  dano t=%.1f ataque=%s fase=%d jx=%.0f cx=%.0f desde=%.2f" % [t, c.atual, c.fase, j.global_position.x, c.global_position.x, _desde])
	_vida_ant = j.vida
	if _vc >= 0 and c.vida < _vc: acertos += _vc - c.vida
	_vc = c.vida
	if c.fase != _fase_ant:
		if OS.get_environment("BOTLOG") != "": print("  t=%.2f fase %d->%d atual=%s jx=%.0f cx=%.0f alvo=%.0f vida=%d" % [t, _fase_ant, c.fase, c.atual, j.global_position.x, c.global_position.x, c.alvo_raio.x, c.vida])
		_fase_ant = c.fase; _desde = 0.0
		if c.fase == 0: _plano = ""
	_desde += delta; _cool = maxf(_cool - delta, 0.0)
	if OS.get_environment("BOTLOG") == "2" and c.fase in [1, 2] and Engine.get_physics_frames() % 6 == 0: print("    t=%.2f f=%d jx=%.0f vx=%.0f cx=%.0f av=%.0f" % [t, c.fase, j.global_position.x, j.velocity.x, c.global_position.x, c._avanco])
	_pulo = maxf(_pulo - delta, 0.0)
	if _pulo <= 0: Input.action_release("pular")
	Input.action_release("atacar")
	var dx: float = c.global_position.x - j.global_position.x
	var visto: bool = _desde >= reacao  # só reage depois do tempo de reação
	for n in sc.get_children():  # esferas e ondas: pular em qualquer fase
		if n is Area2D and "direcao" in n:
			var dist2: float = (j.global_position.x - n.global_position.x) * n.direcao
			if dist2 > 0 and dist2 < 130 and j.is_on_floor() and _pulo <= 0: Input.action_press("pular"); _pulo = 0.22
	match c.fase:
		1, 2:  # PREPARANDO / GOLPE: evitar
			if not visto and c.fase == 1: return false
			match c.atual:
				"projetil", "onda":
					_mover(0)
					for n in sc.get_children():
						if n is Area2D and "direcao" in n:
							var dist: float = (j.global_position.x - n.global_position.x) * n.direcao
							if dist > 0 and dist < 130 and j.is_on_floor() and _pulo <= 0: Input.action_press("pular"); _pulo = 0.22  # segura o pulo como um jogador
				"raio", "faixa":
					var z: Rect2 = c._zona_golpe(); z.position += c.global_position; z = z.grow_individual(40, 0, 40, 0)
					if j.global_position.x > z.position.x and j.global_position.x < z.end.x:
						# saída mais próxima que tenha espaço livre (paredes e corpo do chefe contam)
						var lim_esq: float = 235.0; var lim_dir: float = 1085.0
						if not c.escudo_frontal:
							if c.global_position.x > j.global_position.x: lim_dir = minf(lim_dir, c.global_position.x - 55.0)
							else: lim_esq = maxf(lim_esq, c.global_position.x + 55.0)
						var ok_esq: bool = z.position.x - lim_esq > 10.0; var ok_dir: bool = lim_dir - z.end.x > 10.0
						var d_esq: float = j.global_position.x - z.position.x; var d_dir: float = z.end.x - j.global_position.x
						var lado_livre: float = -1.0 if (ok_esq and (d_esq <= d_dir or not ok_dir)) else 1.0
						_mover(lado_livre)
					else: _mover(0)
				_:
					var alcance: float = c.alcance_corpo + (c.avanco_estocada if c.atual == "estocada" else 0.0) + 70
					if c.atual == "estocada" and _plano == "":  # decide uma vez: recuar se couber, senão passar por trás
						var ponta: float = c._x0 + c.lado * (20.0 + c._avanco + c.alcance_corpo)
						var destino: float = ponta + c.lado * 40.0
						_plano = "passar" if destino < 235.0 or destino > 1085.0 else "recuar"
					if _plano == "passar": _mover(signf(dx) if absf(dx) > 2 else c.lado * -1.0)
					else: _mover(-signf(dx) if absf(dx) < alcance else 0.0)
		3:  # RECUPERANDO: atacar
			if not visto: _mover(0); return false
			if absf(dx) > 95: _mover(signf(dx))
			else:
				_mover(0)
				if _cool <= 0: Input.action_press("atacar"); _cool = 0.3
		_:  # ESPERA: manter distância segura
			var seguro: float = 260.0 if c.tipo_ataque in ["corpo", "estocada"] else (c.alcance_corpo + 50.0 if c.ataque_perto != "" else 150.0)
			var jx: float = j.global_position.x
			if (jx < 320 or jx > 990) and (c.escudo_frontal or absf(dx) > 150):  # encurralado: volta ao centro (passa por trás de Ares)
				_mover(1 if jx < 320 else -1)
			elif absf(dx) < seguro: _mover(-signf(dx) if j.global_position.x > 280 and j.global_position.x < 1030 else signf(dx) * 0)
			elif absf(dx) > seguro + 120: _mover(signf(dx))
			else: _mover(0)
	return false
