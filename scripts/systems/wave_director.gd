## Spawns waves of enemies around the player over the course of a run.
##
## Difficulty ramps with elapsed time. Enemies are chosen by spawn_weight from
## the registry, so adding an enemy to the rotation = adding its data file
## (its weight does the rest). Bosses (weight 0) are spawned on a timer.
extends Node

const EnemyScene := preload("res://scenes/enemies/enemy.tscn")

@export var spawn_radius: float = 560.0
@export var base_interval: float = 1.2
@export var boss_at_seconds: float = 180.0

var _player: Node2D
var _timer: float = 0.0
var _boss_spawned: bool = false

func start(player: Node2D) -> void:
	_player = player
	_timer = 0.0
	_boss_spawned = false
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	if _player == null or not RunState.active:
		return
	_timer -= delta
	if _timer <= 0.0:
		_spawn_batch()
		_timer = _current_interval()
	if not _boss_spawned and RunState.elapsed >= boss_at_seconds:
		_spawn_boss()
		_boss_spawned = true

## Spawn interval shrinks as the run goes on (more pressure over time).
func _current_interval() -> float:
	var ramp := clampf(1.0 - RunState.elapsed / 300.0, 0.35, 1.0)
	return base_interval * ramp

## How many enemies per batch grows slowly with time.
func _batch_size() -> int:
	return 2 + int(RunState.elapsed / 30.0)

func _spawn_batch() -> void:
	for i in _batch_size():
		var data := _pick_weighted_enemy()
		if data != null:
			_spawn_enemy(data)

func _spawn_enemy(data: EnemyData) -> void:
	var enemy := EnemyScene.instantiate()
	enemy.global_position = _random_ring_position()
	get_tree().current_scene.add_child(enemy)
	enemy.setup(data, _player)

func _spawn_boss() -> void:
	var boss := ContentRegistry.get_enemy(&"ransomware")
	if boss != null:
		_spawn_enemy(boss)

func _random_ring_position() -> Vector2:
	var angle := randf() * TAU
	return _player.global_position + Vector2.RIGHT.rotated(angle) * spawn_radius

## Weighted random pick across all non-boss enemies in the registry.
func _pick_weighted_enemy() -> EnemyData:
	var total := 0.0
	for e in ContentRegistry.enemies.values():
		total += e.spawn_weight
	if total <= 0.0:
		return null
	var roll := randf() * total
	for e in ContentRegistry.enemies.values():
		roll -= e.spawn_weight
		if roll <= 0.0:
			return e
	return null
