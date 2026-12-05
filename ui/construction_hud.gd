class_name ConstructionHud
extends Control

signal toggled
signal build_requested(definition: BuildingDefinition)
signal action_requested(action: StringName)
signal early_requested

@onready var _toggle: Button = $Right/Stack/Build
@onready var _menu: VBoxContainer = $Right/Stack/Menu
@onready var _details: VBoxContainer = $Right/Stack/Details
@onready var _summary: Label = $Right/Stack/Details/Summary
@onready var _hint: Label = $Right/Stack/Hint
@onready var _early: Button = $Early
@onready var _panel: PanelContainer = $Right

var _buttons: Dictionary[BuildingDefinition, Button] = {}


func _ready() -> void:
	_toggle.pressed.connect(toggled.emit)
	_early.pressed.connect(early_requested.emit)
	for key in [&"Upgrade", &"Repair", &"Sell"]:
		var button := _details.get_node(NodePath(key)) as Button
		button.pressed.connect(action_requested.emit.bind(key))


func set_catalog(catalog: Array[BuildingDefinition]) -> void:
	for definition in catalog:
		var button := Button.new()
		button.name = definition.title.replace(" ", "")
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(build_requested.emit.bind(definition))
		_menu.add_child(button)
		_buttons[definition] = button


func show_menu(open: bool) -> void:
	_menu.visible = open
	_fit_panel.call_deferred()


func set_phase(preparation: bool, active: bool) -> void:
	visible = active
	_early.visible = preparation
	_toggle.disabled = not preparation
	if not preparation:
		_menu.hide()


func show_placement(definition: BuildingDefinition) -> void:
	_hint.visible = definition != null
	if definition != null:
		_hint.text = "%s\nLeft-click to build · Esc to cancel" % definition.title
	_fit_panel.call_deferred()


func refresh(gold: int, building: DefenseBuilding, can_manage: bool, repair: int, resale: int, price_for: Callable) -> void:
	for definition in _buttons:
		var button := _buttons[definition]
		var price: int = price_for.call(definition)
		var details := "%d dmg · %.1f range" % [definition.damage, definition.attack_range]
		if definition.damage == 0:
			details = "%d HP" % definition.max_health
		button.text = "%s   %d g\n%s · %s" % [definition.title, price, details, definition.description()]
		button.disabled = gold < price
	_details.visible = building != null
	_fit_panel.call_deferred()
	if building == null:
		return

	var stats := "\n%d dmg · %.1f range · %.2fs attack" % [
		building.damage(), building.reach(), building.attack_interval()
	] if building.damage() > 0 else ""
	var status := " · Dormant" if building.dormant else (" · Marked" if building.betrayal_marked else "")
	_summary.text = "%s   Lv %d%s\n%d / %d HP%s" % [
		building.definition.title, building.level, status, building.health.current_health, building.health.max_health, stats
	]
	var upgrade := $Right/Stack/Details/Upgrade as Button
	var restore := $Right/Stack/Details/Repair as Button
	var sell := $Right/Stack/Details/Sell as Button
	upgrade.visible = building.can_upgrade()
	upgrade.text = "Upgrade   %d g" % building.upgrade_cost()
	upgrade.disabled = not can_manage or gold < building.upgrade_cost()
	restore.text = "Repair   %d g" % repair
	restore.disabled = not can_manage or repair <= 0 or gold < repair
	sell.text = "Sell   +%d g" % resale
	sell.disabled = not can_manage


func _fit_panel() -> void:
	_panel.size.y = _panel.get_combined_minimum_size().y
