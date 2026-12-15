extends Node


const DIFFICULTIES := {
	"easy":   {"speed_scale": 1.0, "scores_to_win": 10},
	"normal": {"speed_scale": 1.5, "scores_to_win": 20},
	"hard":   {"speed_scale": 2.0, "scores_to_win": 30},
}

var difficulty := "normal"
var is_endless := false

func get_params() -> Dictionary:
	return DIFFICULTIES[difficulty]
	
	
	
