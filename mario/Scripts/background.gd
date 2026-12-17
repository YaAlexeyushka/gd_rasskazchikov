extends ParallaxBackground

const FAR_SPEED := 0  
const NEAR_SPEED := 1 


func _ready() -> void:
	var layers: Array[ParallaxLayer] = []
	for child in get_children():
		if child is ParallaxLayer:
			layers.append(child)

	for i in layers.size():
		var progress := 0.0
		if layers.size() > 1:
			progress = float(i) / (layers.size() - 1)

		var layer := layers[i]
		var speed := lerpf(FAR_SPEED, NEAR_SPEED, progress)

		layer.motion_scale = Vector2(speed, 0.0)
		layer.motion_mirroring = Vector2(_get_layer_width(layer), 0.0)


func _get_layer_width(layer: ParallaxLayer) -> float:
	for child in layer.get_children():
		if child is Sprite2D and child.texture:
			var width: float = child.texture.get_width()
			if child.region_enabled:
				width = child.region_rect.size.x
			return width * absf(child.scale.x)

	return 0.0
