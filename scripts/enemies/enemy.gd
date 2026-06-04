## A single enemy. Its stats AND its behavior come from EnemyData, so a brand
## new enemy that reuses a behavior is purely a data file (GDD §6, §11).
##
## The behaviors live here as small, self-contained branches. Adding a NEW
## behavior = add an enum value in EnemyData + a branch in _apply_behavior().
class_name Enemy
extends CharacterBody2D

signal died(enemy: Enemy)

const XpPickupScene := preload("res://scenes/enemies/xp_pickup.tscn")

var data: EnemyData
var health: float
var current_speed: float
var _age: float = 0.0
var _player: Node2D

@onready var _sprite: Node2D = $Visual
@onready var _hit_box: Area2D = $HitBox

func setup(enemy_data: EnemyData, player: Node2D) -> void:
	data = enemy_data
	_player = player
	health = enemy_data.max_health
	current_speed = enemy_data.move_speed

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_age += delta
	_apply_behavior(delta)
	var dir := (_player.global_position - global_position).normalized()
	velocity = dir * current_speed
	move_and_slide()

## Dispatches to the behavior selected in data. Each branch is intentionally
## small; complex bosses get their own scene that extends this.
func _apply_behavior(delta: float) -> void:
	match data.behavior:
		EnemyData.Behavior.CHASE:
			pass  # Plain pursuit; movement handled in _physics_process.
		EnemyData.Behavior.DUPLICATE:
			if _age >= data.duplicate_after:
				_age = 0.0  # reset so it duplicates periodically, not every frame
				_spawn_duplicate()
		EnemyData.Behavior.GROW:
			var factor := 1.0 + data.growth_per_second * delta
			current_speed = data.move_speed  # speed stays; size/strength grows
			health = min(health * factor, data.max_health * 10.0)
			_sprite.scale *= factor
		EnemyData.Behavior.HUNT:
			current_speed = min(data.hunt_max_speed,
				current_speed + data.hunt_acceleration * delta)
		EnemyData.Behavior.BOSS:
			_boss_phase(delta)

func _boss_phase(_delta: float) -> void:
	# TODO(contributors): Ransomware phases (lock part of the screen, etc.).
	# MVP keeps it as a high-health chaser so the loop is complete.
	pass

func take_damage(amount: float) -> void:
	health -= amount
	if health <= 0.0:
		_die()

func _die() -> void:
	for i in maxi(1, data.xp_value):
		_drop_xp()
	if data.currency_value > 0:
		MetaProgress.add_currency(data.currency_value)
	RunState.register_kill()
	died.emit(self)
	queue_free()

func _drop_xp() -> void:
	var pickup := XpPickupScene.instantiate()
	pickup.global_position = global_position + Vector2(
		randf_range(-12, 12), randf_range(-12, 12))
	pickup.value = 1
	get_tree().current_scene.add_child(pickup)

func _spawn_duplicate() -> void:
	var copy := (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate()
	copy.global_position = global_position + Vector2(randf_range(-24, 24), randf_range(-24, 24))
	get_tree().current_scene.add_child(copy)
	copy.setup(data, _player)

## Contact damage to the player (connected from the HitBox in the scene).
func _on_hit_box_body_entered(body: Node) -> void:
	if body is Player:
		# Apply once on touch; sustained damage is handled by the wave loop.
		body.take_damage(data.contact_damage)
