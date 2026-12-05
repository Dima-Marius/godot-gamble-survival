class_name ExpeditionMap
extends Control

var marks: Array[Dictionary] = []


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#172421eb"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("#797452"), false, 1.0)
	var build_area := Rect2(Vector2(-10, -12) / 84 + Vector2(0.5, 0.5), Vector2(22, 16) / 84)
	draw_rect(Rect2(build_area.position * size, build_area.size * size), Color("#5b7055"), false, 1.0)
	for mark in marks:
		var at: Vector3 = mark.at
		var point := (Vector2(at.x, at.z) / 84 + Vector2(0.5, 0.5)) * size
		draw_circle(point, mark.radius, mark.color, true, -1.0, true)
