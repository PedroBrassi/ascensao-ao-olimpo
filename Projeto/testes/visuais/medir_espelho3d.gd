extends SceneTree
func _initialize() -> void: pass
var q := 0; var e
func _process(_d: float) -> bool:
	q += 1
	if q == 2:
		e = Node2D.new(); e.set_script(load("res://scripts/espelho_3d.gd")); root.add_child(e)
	if q == 5: print("PE ", e.pe); return true
	return false
