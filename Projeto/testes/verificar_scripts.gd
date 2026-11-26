extends SceneTree
## Carrega todos os scripts e cenas (com os autoloads ativos) e lista os que não compilam.
func _initialize() -> void:
	var erros := 0
	for pasta in ["res://scripts/", "res://cenas/", "res://cenas/areas/", "res://cenas/chefes/"]:
		var d := DirAccess.open(pasta)
		if d == null: continue
		for f in d.get_files():
			if f.ends_with(".gd") or f.ends_with(".tscn"):
				var r = load(pasta + f)
				if r == null: erros += 1; print("FALHOU ", pasta + f)
	print("VERIFICACAO erros=", erros)
	quit()
