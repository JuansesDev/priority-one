## Auto-discovers all data-driven content at startup.
##
## This is the backbone of the "content is data, not code" pillar (GDD §3).
## It scans the res://data/ folders for .tres resources and indexes them by id.
## Adding a new character/enemy/weapon/upgrade = dropping a file in the right
## folder. No registration call, no editing this file.
##
## Litmus test (GDD §11): can I add a data-only enemy without editing any
## existing file? With this registry, yes.
extends Node

const CHARACTERS_DIR := "res://data/characters/"
const ENEMIES_DIR := "res://data/enemies/"
const WEAPONS_DIR := "res://data/weapons/"
const UPGRADES_DIR := "res://data/upgrades/"

var characters: Dictionary = {}  ## id -> CharacterData
var enemies: Dictionary = {}     ## id -> EnemyData
var weapons: Dictionary = {}     ## id -> WeaponData
var upgrades: Dictionary = {}    ## id -> UpgradeData

func _ready() -> void:
	characters = _load_dir(CHARACTERS_DIR)
	enemies = _load_dir(ENEMIES_DIR)
	weapons = _load_dir(WEAPONS_DIR)
	upgrades = _load_dir(UPGRADES_DIR)
	print("[ContentRegistry] %d characters, %d enemies, %d weapons, %d upgrades"
		% [characters.size(), enemies.size(), weapons.size(), upgrades.size()])

## Loads every .tres in a directory and indexes it by its `id` field.
func _load_dir(path: String) -> Dictionary:
	var result: Dictionary = {}
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("[ContentRegistry] Missing data dir: %s" % path)
		return result
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and _is_resource(file_name):
			var res: Resource = load(path + file_name)
			if res != null and "id" in res and res.id != &"":
				result[res.id] = res
			else:
				push_warning("[ContentRegistry] Skipped %s (no valid id)" % file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	return result

func _is_resource(file_name: String) -> bool:
	# .remap suffix appears in exported builds for imported resources.
	return file_name.ends_with(".tres") or file_name.ends_with(".tres.remap")

func get_character(id: StringName) -> CharacterData:
	return characters.get(id)

func get_enemy(id: StringName) -> EnemyData:
	return enemies.get(id)

func get_weapon(id: StringName) -> WeaponData:
	return weapons.get(id)

func get_upgrade(id: StringName) -> UpgradeData:
	return upgrades.get(id)

## All run cards (Layer A) currently unlocked, for the level-up draft pool.
func get_run_cards() -> Array[UpgradeData]:
	var pool: Array[UpgradeData] = []
	for u in upgrades.values():
		if u is UpgradeData and u.is_run_card():
			pool.append(u)
	return pool

## All permanent upgrades (Layer B), for the meta shop.
func get_permanent_upgrades() -> Array[UpgradeData]:
	var pool: Array[UpgradeData] = []
	for u in upgrades.values():
		if u is UpgradeData and u.is_permanent():
			pool.append(u)
	return pool
