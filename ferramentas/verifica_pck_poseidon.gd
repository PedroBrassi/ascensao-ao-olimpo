extends SceneTree
## Roda contra o .pck exportado: carrega as 8 texturas aprovadas e abre a travessia e a praia, contando os sprites.
var q := 0; var res := []
func _initialize() -> void:
	for n in ["altar_tridente","plataforma_curta","portal_atlantida","bloco_praia","coluna_quebrada","coluna_caida","casco_barco","destrocos_anforas"]:
		var t = load("res://assets/cenario/poseidon/modelos3d/%s.png" % n)
		res.append("%s=%s" % [n, ("%dx%d" % [t.get_width(), t.get_height()]) if t else "FALHOU"])
	print("TEXTURAS ", res)
	change_scene_to_file("res://cenas/areas/travessia_poseidon.tscn")
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		var c = current_scene
		var plats := 0
		for n in c.get_children():
			if n is StaticBody2D:
				for s in n.get_children():
					if s is Sprite2D and s.texture and s.texture.resource_path.contains("modelos3d"): plats += 1
		print("TRAVESSIA plataformas_3d=%d portal=%s altar=%s" % [plats, c.get_node_or_null("Peca_portal_atlantida") != null, (c.get_node("Altar").texture.resource_path as String).get_file()])
		change_scene_to_file("res://cenas/areas/area07_poseidon.tscn")
	if q == 45:
		var c = current_scene
		var pecas = c.get_children().filter(func(n): return n.name.begins_with("Peca_")).map(func(n): return n.name)
		print("PRAIA pecas=", pecas, " onda=", c.get_node_or_null("Onda") != null)
		return true
	return false
