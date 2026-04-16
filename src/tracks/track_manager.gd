class_name TrackManager
extends Node3D

## Manages track surfaces and friction coefficients.

# Surface friction multipliers
const SURFACE_FRICTION := {
	"asphalt": 1.0,
	"curb": 0.95,
	"grass": 0.4,
	"gravel": 0.5,
	"sand": 0.3,
}

func get_surface_friction(surface_name: String) -> float:
	return SURFACE_FRICTION.get(surface_name, 1.0)
