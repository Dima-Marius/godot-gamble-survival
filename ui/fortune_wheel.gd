class_name FortuneWheel
extends Control

var angle := 0.0:
	set(value):
		angle = value
		queue_redraw()

var rows: Array[Dictionary] = []


func segment_center(index: int) -> float:
	var total := _total_weight()
	var before := 0
	for i in range(index):
		before += maxi(0, int(rows[i].weight))
	return TAU * (before + maxi(0, int(rows[index].weight)) * 0.5) / maxi(1, total)


func _draw() -> void:
	if rows.is_empty():
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.43
	var font := ThemeDB.fallback_font
	var total := _total_weight()
	var start := angle - PI * 0.5
	draw_circle(center, radius + 4.0, Color("#90704e"))
	for index in rows.size():
		var width := TAU * maxi(0, int(rows[index].weight)) / maxi(1, total)
		if width <= 0.0:
			continue
		var points := PackedVector2Array([center])
		for step in range(25):
			points.append(center + Vector2.from_angle(start + width * step / 24.0) * radius)
		var fill := Color("#464449") if rows[index].id == "skip" else Color("#662d38")
		if index % 2 == 1:
			fill = fill.lightened(0.13)
		draw_colored_polygon(points, fill)
		draw_line(center, points[1], Color("#ac875e"), 1.5, true)
		var marker := str(index + 1)
		var position := center + Vector2.from_angle(start + width * 0.5) * radius * 0.73
		draw_string(font, position - Vector2(6.0, -6.0), marker, HORIZONTAL_ALIGNMENT_CENTER, 12, 18, Color("#fff0d6"))
		start += width
	draw_circle(center, radius * 0.19, Color("#241f25"))
	draw_arc(center, radius * 0.19, 0.0, TAU, 24, Color("#b99568"), 2.0, true)
	draw_polyline(PackedVector2Array([center + Vector2(-10, -8), center + Vector2(-6, 6),
		center, center + Vector2(6, 6), center + Vector2(10, -8)]), Color("#e6bc7e"), 2.0, true)
	var tip := center - Vector2(0, radius - 8.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -24), tip + Vector2(10, -24)]), Color("#e6bc7e"))


func _total_weight() -> int:
	var total := 0
	for row in rows:
		total += maxi(0, int(row.weight))
	return total
