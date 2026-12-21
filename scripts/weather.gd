class_name Weather
extends CanvasLayer
## La rung, tuyet roi, cat bay... theo zone.

const KINDS := {  # zone -> [mau, huong, toc do, trong luc, co, so hat]
	"city": [Color(1, 0.85, 0.9, 0.8), Vector2(-1, 0.3), 40.0, 8.0, 4.0, 30],
	"forest": [Color(0.55, 0.85, 0.3, 0.9), Vector2(-0.6, 1), 45.0, 18.0, 5.0, 45],
	"sea": [Color(0.9, 0.97, 1, 0.6), Vector2(-1, 0), 90.0, 0.0, 3.0, 30],
	"snow": [Color(1, 1, 1, 0.95), Vector2(-0.3, 1), 60.0, 20.0, 4.0, 180],
	"industrial": [Color(0.45, 0.42, 0.4, 0.7), Vector2(-0.4, -0.2), 30.0, -4.0, 3.0, 50],
	"desert": [Color(1, 0.85, 0.5, 0.7), Vector2(-1, 0.05), 260.0, 0.0, 3.0, 90],
}

var zone := ""
var rain: CPUParticles2D


func set_zone(name_: String) -> void:
	if name_ == zone:
		return
	zone = name_
	if rain:
		rain.queue_free()
	var k: Array = KINDS[name_]
	rain = Fx.particles(k[5], 9.0, k[0], k[4])
	rain.position = Vector2(760, 260)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(860, 340)
	rain.direction = k[1]
	rain.spread = 20.0
	rain.initial_velocity_min = k[2] * 0.6
	rain.initial_velocity_max = k[2] * 1.4
	rain.gravity = Vector2(0, k[3])
	rain.preprocess = 9.0
	add_child(rain)
