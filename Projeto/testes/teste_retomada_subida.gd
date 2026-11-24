extends SceneTree
## Retomada pelo menu: entra na Subida (salva a cena), vai ao menu e aperta "Continuar" → volta à Subida.
var q := 0; var d := {}
func _process(_dt: float) -> bool:
	q += 1
	if q == 1: change_scene_to_file("res://cenas/areas/subida_olimpo.tscn"); return false
	var c := current_scene
	if c == null: return false
	if q == 30: root.get_node("/root/EstadoTeste").salvar(); change_scene_to_file("res://cenas/menu_inicial.tscn")
	if q == 60: d["botao"] = c.get_node("Continuar").text; d["estado"] = c.get_node("Estado").text; c.continuar()
	if q == 100:
		print("RESULTADO retomada: menu '%s' (%s) → %s" % [d.get("botao"), d.get("estado"), c.scene_file_path]); return true
	return q > 300
