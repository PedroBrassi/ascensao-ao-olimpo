extends SceneTree
## Vitória sobre Hades (atalho; o desfecho completo por teclas está em teste_hades_narrativa.gd): com 1 de vida ele se
## rende; o exame dos registros e o golpe final são chamados direto → essência salva → "Continuar" → o salão → a
## passagem atrás do trono leva à área 07 (Ruínas Alagadas).
var q := 0; var d := {}
func _initialize() -> void: change_scene_to_file("res://cenas/chefes/chefe_hades.tscn")
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene
	if c == null: return q > 1500
	var n = c.get("_narr")
	if n and n.estado == "luta" and q > 40 and not d.has("bateu"):
		d["bateu"] = true; var a = c.chefe; a.vida = 2; a._protecao = 0.0
		print("golpe na abertura aceito=", a.receber_dano(1))
	if n and n.estado == "rendicao" and n.dialogo.ativo: n.dialogo.pular()
	if n and n.estado == "ler": n._exame()
	if n and n.estado == "exame": n._avancar_quadro(true)
	if n and n.estado == "palavras" and n.dialogo.ativo: n.dialogo.pular()
	if n and n.estado == "armado": n._golpe_final()
	if n and c.hud._resultado.visible and not d.has("painel"):
		d["painel"] = true
		var e = root.get_node("/root/EstadoTeste")
		print("RESULTADO vitoria Hades: essencia=", e.fase_essencia, " resultado=", c.resultado, " cena salva = ", e.cena_atual)
		c._continuar()
	if n and n.estado == "saida": n._sair()
	if c.scene_file_path.ends_with("area07_poseidon.tscn") and not d.has("fim"):
		d["fim"] = true; print("RESULTADO vitoria Hades: cena depois = ", c.scene_file_path); return true
	return q > 1500
