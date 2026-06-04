# Architecture

This document explains *how* the data-driven design from the GDD is implemented,
so you can add content without reading the whole codebase.

## The core idea

Game content is **data**, not code. Every character, enemy, weapon and upgrade
is a Godot `Resource` (a `.tres` file) living under `data/`. At startup, the
`ContentRegistry` autoload scans those folders and indexes everything by `id`.

```
data/enemies/merge_conflict.tres   ──scanned at boot──▶   ContentRegistry.enemies["merge_conflict"]
```

Nothing registers content manually. Dropping a valid `.tres` in the right folder
is enough. That is the whole point of the **litmus test**: *adding a data-only
enemy must not require editing any existing file.*

## Autoloads (global singletons)

| Autoload | File | Responsibility |
|----------|------|----------------|
| `ContentRegistry` | `scripts/systems/content_registry.gd` | Discovers & indexes all `data/` content. Read-only at runtime. |
| `MetaProgress` | `scripts/systems/meta_progress.gd` | Persistent currency, permanent upgrades, unlocks (saved to `user://`). |
| `RunState` | `scripts/systems/run_state.gd` | State of the current run: level, XP, timer, picked cards. Reset each run. |

## Data resource types

| Resource | File | Fields |
|----------|------|--------|
| `CharacterData` | `scripts/data/character_data.gd` | health, speed, starting weapon, sprite, ability |
| `EnemyData` | `scripts/data/enemy_data.gd` | stats + a `behavior` enum + behavior tuning |
| `WeaponData` | `scripts/data/weapon_data.gd` | damage, fire rate, range, count + a `fire_pattern` enum |
| `UpgradeData` | `scripts/data/upgrade_data.gd` | `layer` (RUN/PERMANENT) + `effect` enum + value |

The two key indirections that keep content data-only:

- **`EnemyData.behavior`** → a small branch in `scripts/enemies/enemy.gd::_apply_behavior()`.
  Reusing a behavior is data-only. A *new* behavior adds one enum value + one branch.
- **`WeaponData.fire_pattern`** → a strategy in `scripts/weapons/weapon_system.gd::_fire()`.
  Same deal: reuse is data-only; a new pattern adds one branch.
- **`UpgradeData.effect`** → applied in `scripts/systems/upgrade_service.gd`.
  Adding a new stat modifier is one `match` branch — the player/weapon never
  need to know about every upgrade.

## Runtime flow (one run)

```
main.tscn (_ready)
  └─ RunState.start_run(character)
  └─ Player.setup(character)            # applies Layer-B permanent stats
  └─ WaveDirector.start(player)         # spawns weighted enemies over time
       every frame:
         Player moves (joystick/WASD)
         WeaponSystem auto-fires at nearest enemy
         Enemy.take_damage → _die → drops XP orbs (+ currency for specials)
         XP orb in magnet radius → homes to player → RunState.add_xp
         RunState levels up → main pauses → LevelUpPanel shows 3 run cards
           player picks → UpgradeService.apply_run_card → unpause
         Player health 0 → RunState.end_run → currency to MetaProgress → GameOverPanel
```

## Collision layers

Defined in `project.godot`:

| Bit | Layer | Used by |
|-----|-------|---------|
| 1 | player | Player body |
| 2 | enemies | Enemy body + HitBox |
| 3 | player_projectiles | Projectiles |
| 4 | pickups | XP orbs, magnet |

## Where things are *not* yet implemented (good first PRs)

- Weapon patterns `ORBIT`, `TARGET`, `BOUNCE`, `AREA` fall back to `NEAREST`
  (`weapon_system.gd::_fire()`).
- Boss phases for Ransomware are a stub (`enemy.gd::_boss_phase()`).
- A main menu + character select + meta shop scene (currently the game boots
  straight into a run with the Sysadmin).

These are intentionally left as clearly-marked `TODO(contributors)` anchors.
