## Character select — lists every CharacterData from the registry as a card.
## Unlocked characters start a run; locked ones are disabled (buy in the shop).
extends Control

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const GAME := "res://scenes/game/main.tscn"

@onready var grid: Container = $Cards
@onready var back_button: Button = $BackButton

func _ready() -> void:
	get_tree().paused = false
	back_button.pressed.connect(func(): get_tree().change_scene_to_file(MAIN_MENU))
	_populate()

func _populate() -> void:
	for child in grid.get_children():
		child.queue_free()
	for character in ContentRegistry.characters.values():
		grid.add_child(_make_card(character))

func _make_card(character: CharacterData) -> Button:
	var unlocked := MetaProgress.is_character_unlocked(character.id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(220, 260)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 20)
	var weapon := ContentRegistry.get_weapon(character.starting_weapon_id)
	var weapon_name := weapon.display_name if weapon != null else "—"
	if unlocked:
		b.text = "%s\n[%s]\n\nHP %d  ·  SPD %d\nWeapon: %s" % [
			character.display_name, character.role,
			int(character.max_health), int(character.move_speed), weapon_name]
		b.pressed.connect(func(): _choose(character.id))
	else:
		b.disabled = true
		b.text = "%s\n[%s]\n\n[ LOCKED ]\nUnlock in the Shop" % [
			character.display_name, character.role]
	return b

func _choose(id: StringName) -> void:
	RunState.character_id = id
	get_tree().change_scene_to_file(GAME)
