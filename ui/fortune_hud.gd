class_name FortuneHud
extends Control

signal dismissed
signal spin_requested
signal opening_slots

const ICONS := {"Blade": "†", "Wing": "›", "Heart": "♥", "Keep": "▣", "Coin": "◉", "Sun": "✦", "Flame": "◆"}

var _bar: HBoxContainer
var _curse_status: Label
var _blessings: Label
var _open_slots: Button
var _shade: ColorRect
var _page: VBoxContainer
var _wheel: FortuneWheel
var _reels: Array[Label] = []
var _body: Label
var _odds: Label
var _primary: Button
var _reveal_now: Button
var _reduce_motion := false
var _spin_tween: Tween
var _wheel_tween: Tween
var _target_angle := 0.0
var _slot_result: Dictionary = {}
var _curse_text := ""
var _rolled := false
var _screen := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := PanelContainer.new()
	add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	strip.position.y = 14
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", _style(Color("#241f25"), Color("#705136")))
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 13)
	strip.add_child(_bar)
	_curse_status = _label(_bar, "", 14, Color("#f8aca8"))
	_blessings = _label(_bar, "", 14, Color("#e7c495"))
	_blessings.mouse_filter = Control.MOUSE_FILTER_PASS
	_open_slots = _button(_bar, "Divine Slots")
	_open_slots.pressed.connect(func() -> void: opening_slots.emit())
	_shade = ColorRect.new()
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color("#101016cc")
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.hide()


func is_modal_open() -> bool:
	return _shade.visible


func is_slots_open() -> bool:
	return _screen == "slots"


func refresh(active: bool, preparation: bool, curse: String, notes: String, summary: String, blessing_notes: String) -> void:
	visible = active
	_curse_status.text = curse
	_curse_status.visible = not curse.is_empty()
	_curse_status.tooltip_text = notes
	_curse_status.mouse_filter = Control.MOUSE_FILTER_PASS
	_blessings.text = summary
	_blessings.tooltip_text = blessing_notes
	_open_slots.visible = preparation
	_bar.get_parent().visible = active
	if not preparation and _screen == "slots":
		close()


func show_curse(rows: Array[Dictionary], result: Dictionary, detail: String) -> void:
	_create_modal("Devil's Roulette", Color("#291f25"), Color("#a26053"))
	_screen = "curse"
	_rolled = false
	_curse_text = "%s\n%s" % [result.title, detail]
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	_page.add_child(columns)
	_wheel = FortuneWheel.new()
	_wheel.custom_minimum_size = Vector2(250, 230)
	_wheel.rows = rows
	columns.add_child(_wheel)
	var legend := VBoxContainer.new()
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(legend)
	var total := 0
	for row in rows:
		total += maxi(0, int(row.weight))
	for index in rows.size():
		var row := rows[index]
		_label(legend, "%d   %s   %.1f%%" % [index + 1, row.title, 100.0 * maxi(0, int(row.weight)) / maxi(1, total)], 15, Color("#edd3bd"))
	_body = _label(_page, "The wheel is turning…", 17, Color("#ffc2ad"))
	_body.custom_minimum_size.y = 56
	_primary = _button(_page, "Skip animation")
	_primary.pressed.connect(_curse_button)
	var index := rows.find(result)
	_target_angle = TAU * 3.0 - _wheel.segment_center(index)
	if _reduce_motion:
		_reveal_curse()
	else:
		_wheel_tween = create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_wheel_tween.tween_property(_wheel, "angle", _target_angle, 1.60)
		_wheel_tween.tween_callback(_reveal_curse)


func open_slots() -> void:
	_create_modal("Divine Slots", Color("#202735"), Color("#bd9c66"))
	_screen = "slots"
	var reels := HBoxContainer.new()
	reels.add_theme_constant_override("separation", 8)
	_page.add_child(reels)
	_reels.clear()
	for i in 3:
		var frame := PanelContainer.new()
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.add_theme_stylebox_override("panel", _style(Color("#d8c7a6"), Color("#a78444")))
		reels.add_child(frame)
		var reel := _label(frame, "·", 23, Color("#313549"))
		reel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reel.custom_minimum_size.y = 28
		_reels.append(reel)
	_body = _label(_page, "Each spin grants one blessing for this run.", 16, Color("#f5d6a5"))
	_body.custom_minimum_size.y = 45
	var odds_scroll := ScrollContainer.new()
	odds_scroll.custom_minimum_size = Vector2(0, 130)
	odds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(odds_scroll)
	_odds = _label(odds_scroll, "", 13, Color("#ddd7cc"))
	_odds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	_page.add_child(row)
	_primary = _button(row, "Spin")
	_primary.pressed.connect(func() -> void: spin_requested.emit())
	var close_button := _button(row, "Close")
	close_button.pressed.connect(close)
	_reveal_now = _button(row, "Show result")
	_reveal_now.hide()
	_reveal_now.pressed.connect(func() -> void:
		if _spin_tween != null:
			_spin_tween.kill()
		_stop_reels()
	)
	var reduce := CheckButton.new()
	reduce.text = "Reduce motion"
	reduce.button_pressed = _reduce_motion
	reduce.toggled.connect(func(enabled: bool) -> void: _reduce_motion = enabled)
	row.add_child(reduce)


func slot_odds(pool: Array[Dictionary], gold: int, cost: int, remaining: int, busy: bool) -> void:
	if _screen != "slots":
		return
	var total := 0
	for outcome in pool:
		total += int(outcome.weight)
	var lines := PackedStringArray(["%d gold · %d spin%s left this preparation" % [gold, remaining, "" if remaining == 1 else "s"]])
	for outcome in pool:
		lines.append("%s · %s · %.1f%%\n%s" % [outcome.title, outcome.rarity, 100.0 * int(outcome.weight) / maxi(1, total), outcome.description])
	_odds.text = "\n".join(lines)
	_primary.text = "Spin · %d gold" % cost
	_primary.disabled = busy or remaining == 0 or gold < cost or pool.is_empty()


func show_blessing(result: Dictionary, animate := true) -> void:
	if _screen != "slots":
		return
	_slot_result = result
	if _reduce_motion or not animate:
		_stop_reels()
		return
	_body.text = "Reels turning…"
	_reveal_now.show()
	_spin_tween = create_tween()
	for step in 7:
		_spin_tween.tween_callback(_shuffle_reels.bind(step))
		_spin_tween.tween_interval(0.05 + 0.015 * step)
	_spin_tween.tween_callback(_stop_reels)


func close() -> void:
	if _spin_tween != null:
		_spin_tween.kill()
		_spin_tween = null
	if _wheel_tween != null:
		_wheel_tween.kill()
		_wheel_tween = null
	_screen = ""
	_shade.hide()
	for child in _shade.get_children():
		_shade.remove_child(child)
		child.queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if _screen == "slots" and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _curse_button() -> void:
	if _rolled:
		dismissed.emit()
	else:
		_wheel_tween.kill()
		_reveal_curse()


func _reveal_curse() -> void:
	_rolled = true
	_wheel.angle = _target_angle
	_body.text = _curse_text
	_primary.text = "Continue to preparation"


func _shuffle_reels(step: int) -> void:
	const SYMBOLS := ["Blade", "Wing", "Heart", "Keep", "Coin", "Sun", "Flame"]
	for index in _reels.size():
		var symbol: String = SYMBOLS[(step * (index + 1) + index * 2) % SYMBOLS.size()]
		_reels[index].text = "%s %s" % [ICONS[symbol], symbol]


func _stop_reels() -> void:
	for index in _reels.size():
		var symbol: String = _slot_result.symbols[index]
		_reels[index].text = "%s %s" % [ICONS[symbol], symbol]
	_reveal_now.hide()
	_body.text = "%s · %s\n%s" % [_slot_result.title, _slot_result.rarity, _slot_result.description]


func _create_modal(title: String, tint: Color, outline: Color) -> void:
	close()
	_shade.show()
	var center := CenterContainer.new()
	_shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 515
	frame.add_theme_stylebox_override("panel", _style(tint, outline))
	center.add_child(frame)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 9)
	frame.add_child(_page)
	_label(_page, title, 26, Color("#fff0d6"))


func _style(tint: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 10.0)
	return style


func _label(parent: Control, content: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.modulate = color
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _button(parent: Control, content: String) -> Button:
	var button := Button.new()
	button.text = content
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button
