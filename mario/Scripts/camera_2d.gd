extends Camera2D


var player: Node2D


func _physics_process(_delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		return
	
	if player.global_position.x > global_position.x:
		global_position.x = player.global_position.x
		
		
