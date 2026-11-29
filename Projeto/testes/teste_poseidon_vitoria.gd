extends SceneTree
## Vitória sobre Poseidon (sem teclas): golpe que zeraria a vida → fica com 1 (rendição); golpe final pela narrativa →
## essência 4 salva com as Fundações como cena de retomada → "Continuar" → a cúpula cede → entrar na corrente leva às
## Fundações do Olimpo (sem portal de Zeus nesta arena).
var q := 0
func _initialize() -> void: change_scene_to_file("res://cenas/chefes/chefe_poseidon.tscn")
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene
	if c == null: return false
	if c.scene_file_path.ends_with("fundacoes_olimpo.tscn"):
		print("RESULTADO vitoria Poseidon: cena depois = ", c.scene_file_path); return true
	if not ("_narr" in c) or c._narr == null: return q > 3000
	var n = c._narr
	if q == 90: c.chefe._protecao = 0.0; c.chefe.receber_dano(50); print("vida após o golpe=", c.chefe.vida, " portal=", c._portal_t)
	if n.estado == "rendicao" and n.dialogo.ativo: n.dialogo._fechar()
	if n.estado == "armado" and n._armar_em <= 0.0 and n.golpes_finais == 0: n._golpe_final()
	if n.estado == "preco" and n.dialogo.ativo and n.dialogo.completo(): n.dialogo._fechar()
	if c.resultado == "vitoria" and c.hud._resultado.visible and not c._mapa_visto:
		var e = root.get_node("/root/EstadoTeste")
		print("RESULTADO vitoria Poseidon: essencia=", e.fase_essencia, " cena salva=", e.cena_atual.get_file())
		c._continuar()
	if n.estado == "saida" and n._t - n._saida_desde > 1.3: c.jogador.global_position.x = n.ELEVADOR_X
	if n.estado == "saindo" and n.dialogo.ativo: n.dialogo._fechar()
	return q > 3000
