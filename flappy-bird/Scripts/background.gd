extends Node2D

var sky: Parallax2D
var castle: Parallax2D
var village: Parallax2D
var clouds: Parallax2D

func _ready() -> void:
	sky = $Sky
	castle = $Castle
	village = $Village
	clouds = $Clouds
	
	castle.autoscroll = Vector2(-100, 0)
	clouds.autoscroll = Vector2(-100, 0)
	village.autoscroll = Vector2(-200, 0)
	
