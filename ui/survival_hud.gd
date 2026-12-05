class_name SurvivalHud
extends CanvasLayer

signal restart_requested

@onready var restart_button: Button = %Restart
@onready var _wave: Label = %Wave
@onready var _phase: Label = %Phase
@onready var _detail: Label = %Detail
@onready var _hero_text: Label = %HeroAmount
@onready var _hero_bar: ProgressBar = %HeroBar
@onready var _base_text: Label = %BaseAmount
@onready var _base_bar: ProgressBar = %BaseBar
@onready var _gold: Label = %Gold
@onready var _notice: Label = %Notice
@onready var _notice_timer: Timer = $NoticeTimer
@onready var _end_overlay: ColorRect = %EndOverlay
@onready var _end_title: Label = %EndTitle
@onready var _end_detail: Label = %EndDetail


func _ready() -> void:
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	_notice_timer.timeout.connect(_notice.hide)


func set_round(number: int, total: int, phase: String, detail: String) -> void:
	_wave.text = "WAVE %d / %d" % [number, total]
	_phase.text = phase
	_detail.text = detail


func set_hero_health(current: int, maximum: int) -> void:
	_hero_text.text = "%d / %d" % [current, maximum]
	_hero_bar.max_value = maximum
	_hero_bar.value = current


func set_base_health(current: int, maximum: int) -> void:
	_base_text.text = "%d / %d" % [current, maximum]
	_base_bar.max_value = maximum
	_base_bar.value = current


func set_gold(amount: int) -> void:
	_gold.text = str(amount)


func announce(message: String) -> void:
	_notice.text = message
	_notice.show()
	_notice_timer.start()


func show_result(won: bool, reason: String) -> void:
	_end_title.text = "Victory" if won else "Defeat"
	_end_title.modulate = Color("#ffda93") if won else Color("#ff9d8b")
	_end_detail.text = reason
	_end_overlay.show()
	restart_button.grab_focus()
