## End-of-run screen: shows survival time + currency earned, and offers a
## restart. (The meta shop is reached from the main menu.)
extends Control

@onready var result_label: Label = $Panel/VBox/ResultLabel
@onready var retry_button: Button = $Panel/VBox/RetryButton

func _ready() -> void:
	retry_button.pressed.connect(_on_retry)

func show_result(survived: float, earned: int) -> void:
	var total := int(survived)
	result_label.text = "You went down.\n\nSurvived %02d:%02d\n+%d currency" % [
		total / 60, total % 60, earned]

func _on_retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
