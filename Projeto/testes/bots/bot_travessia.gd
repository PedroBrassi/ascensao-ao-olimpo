extends SceneTree
## Robô da travessia de Poseidon. "atento": espera a onda passar antes de entrar na plataforma longa e pula as ondas
## que vêm de frente (nota a onda com tempo de reação). "ingenuo": só corre e pula as bordas.
## Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/bots/bot_travessia.gd -- <atento|ingenuo> [reacao_s]
var modo := "atento"; var reacao := 0.25; var t := 0.0; var _pulo := 0.0; var _viu := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); if a.size() > 0: modo = a[0]
	if a.size() > 1: reacao = float(a[1])
	change_scene_to_file("res://cenas/areas/travessia_poseidon.tscn")
func _ondas(sc) -> Array:
	var r := []
	for n in sc.get_children():
		if n is Area2D and "direcao" in n: r.append(n)
	return r
func _process(d: float) -> bool:
	t += d
	var sc = current_scene
	if sc == null or not sc.has_method("_lancar_onda"): return t > 1.0 and sc != null
	var j = sc.jogador
	if t > 60: print("BOT travessia %s: NÃO CHEGOU em 60s | quedas %d | empurrões %d" % [modo, sc.quedas, sc.empurroes]); return true
	_pulo = maxf(_pulo - d, 0.0)
	if _pulo <= 0: Input.action_release("pular")
	var x: float = j.global_position.x
	var andar := true; var pular := false
	var longa: Array = sc.PLATAFORMAS[sc.LONGA]
	for n in _ondas(sc):  # a onda é anunciada 0,9 s antes de sair: conta como vista no anúncio (descontada a reação)
		if not _viu.has(n.get_instance_id()): _viu[n.get_instance_id()] = t - sc.aviso_onda
	if j.is_on_floor():
		for i in sc.PLATAFORMAS.size() - 1:
			var p: Array = sc.PLATAFORMAS[i]
			if x > p[1] - 28 and x <= p[1] + 5:
				if modo == "atento" and i + 1 == sc.LONGA:
					for n in _ondas(sc):
						if t - _viu[n.get_instance_id()] >= reacao and n.global_position.x - longa[0] < 260.0: andar = false
				if andar: pular = true
		if modo == "atento" and x >= longa[0] and x <= longa[1]:
			for n in _ondas(sc):
				if t - _viu[n.get_instance_id()] < reacao: continue
				var dist: float = (x - n.global_position.x) * n.direcao - 60.0
				var aprox: float = n.velocidade + maxf(j.velocity.x * -n.direcao, 0.0)
				if dist > 0 and dist / maxf(aprox, 1.0) <= 0.18: pular = true
	if OS.get_environment("BOTLOG") != "" and int(t * 60) % 6 == 0 and t < 8: print("  t=%.2f x=%.0f y=%.0f chao=%s andar=%s pular=%s ondas=%s emp=%d q=%d" % [t, x, j.global_position.y, j.is_on_floor(), andar, pular, str(_ondas(sc).map(func(n): return int(n.global_position.x))), sc.empurroes, sc.quedas])
	if andar: Input.action_press("mover_direita")
	else: Input.action_release("mover_direita")
	if pular and _pulo <= 0: Input.action_press("pular"); _pulo = 0.3
	return false
