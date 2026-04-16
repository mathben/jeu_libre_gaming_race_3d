extends Node

## Global game state. Autoload registered as "GameState".

var selected_car_config: VehicleConfig
var selected_track: String = "res://src/tracks/test_track.tscn"
var race_active: bool = false
