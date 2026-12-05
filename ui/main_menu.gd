extends Control

var _page: VBoxContainer


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#171f22")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 385
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#202a2d")
	style.border_color = Color("#a08054")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 26.0)
	frame.add_theme_stylebox_override("panel", style)
	center.add_child(frame)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 10)
	frame.add_child(_page)
	_main()


func _main() -> void:
	_clear()
	_label("Devil's Gamble", 42, Color("#f0ca85"))
	_button("Play", func() -> void: get_tree().change_scene_to_file("res://scenes/world.tscn"))
	_button("How to Play", _help)
	_button("Settings", _settings)
	_button("Exit", func() -> void: get_tree().quit())


func _help() -> void:
	_clear()
	_label("How to Play", 32, Color("#f0ca85"))
	_label("Survive 20 waves. Right-click to move, attack or gather.\n\n"
		+ "Arrow keys pan, the mouse wheel zooms, and Space centers on your hero.\n"
		+ "B opens construction. T drafts abilities. I opens equipment. C opens attributes.\n"
		+ "Aim with the cursor and use Q, W, E or R to cast. Escape pauses.\n\n"
		+ "Read the curse before each wave. Spend gold on defenses, gear or blessings.\n"
		+ "Watch the minimap for Chaos Stones and return before the fortress falls.", 15, Color("#e8e4d7"))
	_button("Back", _main)


func _settings() -> void:
	_clear()
	_label("Settings", 32, Color("#f0ca85"))
	var fullscreen := CheckButton.new()
	fullscreen.text = "Fullscreen"
	fullscreen.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen.toggled.connect(func(enabled: bool) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED))
	_page.add_child(fullscreen)
	_label("Master volume", 16, Color("#e8e4d7"))
	var volume := HSlider.new()
	volume.max_value = 100
	volume.step = 1
	volume.value = db_to_linear(AudioServer.get_bus_volume_db(0)) * 100
	volume.value_changed.connect(func(value: float) -> void:
		AudioServer.set_bus_mute(0, value <= 0.0)
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value, 0.01) / 100.0)))
	_page.add_child(volume)
	_button("Back", _main)


func _clear() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()


func _label(text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.modulate = color
	label.add_theme_font_size_override("font_size", size)
	_page.add_child(label)


func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 36
	button.pressed.connect(action)
	_page.add_child(button)
