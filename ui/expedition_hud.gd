class_name ExpeditionHud
extends Control

var run: ExpeditionRun
var _resources: Label
var _gather: Label
var _hero: Label
var _map: ExpeditionMap
var _abilities: Array[Label] = []
var _draft_button: Button
var _shop_button: Button
var _modal: ColorRect
var _page: VBoxContainer
var _screen := ""


func configure(expedition: ExpeditionRun) -> void:
	run = expedition
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := VBoxContainer.new()
	add_child(left)
	left.position = Vector2(18, 188)
	left.add_theme_constant_override("separation", 5)
	_portrait(left)
	_hero = _label(left, "", 14)
	_gather = _label(left, "", 14)
	_draft_button = _button(left, "Draft [T]", func() -> void: open("draft"))
	_shop_button = _button(left, "Equipment [I]", func() -> void: open("shop"))
	_button(left, "Attributes [C]", func() -> void: open("stats"))

	var bar := PanelContainer.new()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -258
	bar.offset_right = 258
	bar.offset_top = -149
	bar.offset_bottom = -78
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", _style())
	var stack := VBoxContainer.new()
	bar.add_child(stack)
	_resources = _label(stack, "", 14)
	_resources.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resources.mouse_filter = Control.MOUSE_FILTER_PASS
	_resources.tooltip_text = "A tower uses 3 wood to cover up to 8 gold. A wall uses 3 stone for the same discount."
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 8)
	stack.add_child(keys)
	for key in ["Q", "W", "E", "R"]:
		var slot := _label(keys, key, 13)
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		_abilities.append(slot)

	_map = ExpeditionMap.new()
	add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_map.offset_left = -147
	_map.offset_right = -17
	_map.offset_top = -147
	_map.offset_bottom = -17
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_modal = ColorRect.new()
	add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.color = Color("#0a1014c5")
	_modal.hide()
	refresh()


func refresh() -> void:
	var progress := run.progress
	_hero.text = "◆  Lv %d   %d/%d XP\nSTR %d   AGI %d   INT %d" % [progress.level, progress.xp,
		progress.next_level_xp(), progress.strength, progress.agility, progress.intelligence]
	_gather.text = run.interaction_status()
	var ward := " · Ward %d" % run.hero.health.shielding if run.hero.health.shielding > 0 else ""
	_resources.text = "Mana %d/%d   ·   Wood %d   ·   Stone %d%s" % [floori(progress.mana),
		roundi(progress.max_mana()), run.wood, run.stone, ward]
	_draft_button.text = "Draft [T] · %d" % run.draft_tokens
	_draft_button.disabled = run.draft_tokens == 0
	_shop_button.text = "Equipment [I]"
	for index in _abilities.size():
		var id := run.abilities[index]
		var key: String = ["Q", "W", "E", "R"][index]
		var row := ExpeditionRun.CONTENT.abilities[id] if id >= 0 else {}
		var pending := run.cooldowns[index]
		var line := " · %.1fs" % pending if pending > 0 else ""
		_abilities[index].text = "%s\n%s%s" % [key, row.get("title", "Empty"), line]
		_abilities[index].tooltip_text = "%s\n%s mana · %.1fs cooldown" % [
			row.get("description", "Draft an active spell."), row.get("mana", 0),
			run.fortune.value("ability_cooldown", row.get("cooldown", 0.0))]
	_map.marks = run.marker_points()
	_map.queue_redraw()


func is_open() -> bool:
	return _modal.visible


func _unhandled_key_input(event: InputEvent) -> void:
	if is_open() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _screen == "pause":
			get_tree().paused = false
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	_screen = ""
	_modal.hide()
	for child in _modal.get_children():
		_modal.remove_child(child)
		child.queue_free()


func open(screen: String) -> void:
	if screen == "draft" and run.draft_tokens == 0:
		return
	close()
	run.host._cancel_placement()
	_screen = screen
	_modal.show()
	var center := CenterContainer.new()
	_modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 465.0
	frame.add_theme_stylebox_override("panel", _style())
	center.add_child(frame)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 6)
	frame.add_child(_page)
	match screen:
		"draft":
			_label(_page, "Draft an ability", 22)
			for id in run.roll_draft():
				var choice: int = id
				var row := ExpeditionRun.CONTENT.abilities[id]
				var suffix := " · Rank %d" % (run.ranks.get(id, 0) + 1)
				var button := _button(_page, "%s%s\n%s" % [row.title, suffix, row.description], func() -> void:
					if run.choose_ability(choice):
						close()
						refresh())
				button.tooltip_text = "%d mana · %.1fs cooldown" % [row.mana, row.cooldown]
		"stats":
			_label(_page, "Hero attributes · %d points" % run.progress.points, 22)
			_label(_page, run.host._effective_stats(), 15)
			_label(_page, "%.0f armor · %.0f%% crit · %.0f%% lifesteal" % [
				run.hero.health.armor, run.fortune.value("crit_chance", 0.05) * 100,
				run.fortune.value("lifesteal", 0.0) * 100], 14)
			var labels := ["Strength · health, armor, damage", "Agility · attack speed, critical chance, movement",
				"Intelligence · spell power, mana, gathering, construction"]
			for index in labels.size():
				var choice := index
				var button := _button(_page, labels[index], func() -> void:
					if run.progress.allocate(choice):
						run.refresh_stats()
						open("stats"))
				button.disabled = run.progress.points <= 0
		"shop":
			_shop()
		"pause":
			_label(_page, "Paused", 26)
			_button(_page, "Resume", func() -> void:
				get_tree().paused = false
				close())
			_button(_page, "Restart run", func() -> void:
				get_tree().paused = false
				get_tree().reload_current_scene.call_deferred())
			_button(_page, "Main menu", func() -> void:
				get_tree().paused = false
				get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn"))
	if screen != "pause":
		_button(_page, "Close", close)


func _shop() -> void:
	_label(_page, "Equipment · %d gold" % run.host.gold, 22)
	var slots := GridContainer.new()
	slots.columns = 2
	_page.add_child(slots)
	for index in run.equipment.size():
		var slot := index
		var item := run.equipment[index]
		var label := "%s · %s" % [ExpeditionRun.RECIPES[index], item.get("title", "Empty")]
		if not item.is_empty() and run.host.construction.enabled:
			label += " · Sell"
		var button := _button(slots, label, func() -> void:
			if run.sell(slot):
				open("shop"))
		button.disabled = item.is_empty() or not run.host.construction.enabled
		if not item.is_empty():
			button.tooltip_text = "%s\nSell for %d gold in preparation." % [_item_stats(item),
				floori(int(item.get("paid", 0)) * 0.55)]
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 185
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	var catalog := VBoxContainer.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(catalog)
	for item in ExpeditionRun.CONTENT.gear:
		var id: int = item.id
		var price := run.item_price(item)
		var button := _button(catalog, "%s · %s · %d g" % [item.title, item.rarity, price], func() -> void:
			if run.buy(id):
				open("shop"))
		button.tooltip_text = _item_stats(item)
		button.disabled = not run.host.construction.enabled or run.host.gold < price or not run.equipment[int(item.slot)].is_empty()


func _item_stats(item: Dictionary) -> String:
	var stat: String = item.stat.replace("_", " ")
	if item.has("flat") and item.stat != "armor":
		return "%s · %+d percentage points" % [stat, roundi(float(item.flat) * 100)]
	if item.has("flat"):
		return "%s · %+d" % [stat, int(item.flat)]
	return "%s · %+d%%" % [stat, roundi(float(item.add) * 100)]


func _portrait(parent: Control) -> void:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(59, 59)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(59, 59)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	holder.add_child(viewport)
	var kit := preload("res://scenes/hero_field_kit.tscn").instantiate()
	viewport.add_child(kit)
	var bust := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.40
	body.height = 1.50
	bust.mesh = body
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("#4386bd")
	bust.material_override = cloth
	viewport.add_child(bust)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-37, -37, 0)
	lamp.light_energy = 1.5
	viewport.add_child(lamp)
	var lens := Camera3D.new()
	lens.position = Vector3(2.4, 1.35, 3.2)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 1.75
	viewport.add_child(lens)
	lens.look_at(Vector3(0, 0.52, 0))
	lens.make_current()


func _label(parent: Control, content: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = content
	label.modulate = Color("#e9e3cb")
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _button(parent: Control, content: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = content
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#192328ee")
	style.border_color = Color("#776b53")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 10.0)
	return style
