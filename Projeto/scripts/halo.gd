class_name Halo
## Textura de halo radial (branco → transparente, queda suave) compartilhada pelos brilhos de luz aditivos.
static var _tex: GradientTexture2D

static func textura() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new(); _tex.gradient = g; _tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5); _tex.fill_to = Vector2(1.0, 0.5); _tex.width = 128; _tex.height = 128
	return _tex
