<div align="center">
  <h1>Untargetable-MoreGhostExpansionPack</h1>
  <p><strong>Ghost-themed weapon and item expansion pack for Brotato, rebuilt on Godot 3.x structured resources.</strong></p>
  <p>Weapons · Items · Effects · Localization</p>
  <p>
    <a href="https://github.com/syy674998887/Untargetable-MoreGhostExpansionPack/releases"><img src="https://img.shields.io/github/v/release/syy674998887/Untargetable-MoreGhostExpansionPack?display_name=tag&sort=semver&style=flat-square&label=release" alt="Latest release"></a>
    <a href="https://github.com/syy674998887/Untargetable-MoreGhostExpansionPack/actions/workflows/release.yml"><img src="https://img.shields.io/github/actions/workflow/status/syy674998887/Untargetable-MoreGhostExpansionPack/release.yml?style=flat-square&label=build" alt="Build status"></a>
    <img src="https://img.shields.io/badge/Brotato-1.2.0.5-478CBF?style=flat-square" alt="Brotato 1.2.0.5">
    <img src="https://img.shields.io/badge/Mod%20Loader-6.3.0-5965FF?style=flat-square" alt="Mod Loader 6.3.0">
    <a href="LICENSE"><img src="https://img.shields.io/github/license/syy674998887/Untargetable-MoreGhostExpansionPack?style=flat-square" alt="License"></a>
  </p>
  <p><a href="#overview">Overview</a> · <a href="#content">Content</a> · <a href="#runtime-model">Runtime</a> · <a href="#installation">Install</a> · <a href="#credits--license">Credits</a></p>
</div>

> **Core boundary:** resources describe content, `Yoko-NewContentLoader` owns shared registration, and `extensions/` handles behavior that requires deeper Brotato integration.

## Overview

Untargetable-MoreGhostExpansionPack restores and modernizes the *More Ghost Weapons* content pack. Every weapon, item, projectile and effect is expressed as a structured Godot 3.x resource whose field layout matches the current Brotato `1.2.0.5` data schema, so the pack loads cleanly against the vanilla resource definitions instead of relying on ad-hoc scripted registration.

```text
content data → NewContentData.tres → Yoko-NewContentLoader → Brotato services
                                   ↘ extensions/ ↗
```

## Content

| Category | Location | Count |
| :--- | :--- | :--- |
| Melee weapons | `content/weapons/melee/` | 7 families × 4 tiers |
| Ranged weapons | `content/weapons/ranged/` | 6 families × 4 tiers |
| Items | `content/items/` | 1 (`ghost_tree`) |
| Projectiles | `content/projectile/player/` | 4 |
| Particles | `content/particles/` | 1 |
| Localization | `translations/` | 13 languages |

Weapon families (each with four upgrade tiers):

| Melee | Ranged |
| :--- | :--- |
| Ghost Pruner | Ghost Bow |
| Ghost Sword | Ghost Pistol |
| Ghost Trident | Ghost Rocket Launcher |
| Ghost Wrench | Ghost Taser |
| Ghost Spiky Shield | Ghost Wand |
| Ghost Jousting Lance | Ghost Slingshot |
| Ghost Katana | |

`NewContentData.tres` is the aggregate resource consumed by the loader. Item `ghost_tree` (幽魂树, tier 1) is registered through the standard item data schema.

The pack also supplies character-specific starting weapon choices through NCL's `extra_starting_weapons` for 50 base-game, 14 DLC1 and 10 DLC2 characters. YzTato keeps its ghost weapon choices in its own content resource; Fantasy and Dbear-Capybara are not registered by this pack. Native no-weapons restrictions remain in place. See the [per-character selection rationale and restrictions (简体中文)](docs/STARTING_WEAPONS.zh-CN.md).

Ghost Slingshot I is an additional choice for all 28 official characters whose native starting weapons include Slingshot I, plus Ghost. Its actual ID is `weapon_ghost_slingshot_1`, without the `mgep` segment. Existing choices and character restrictions remain unchanged.

## Runtime model

Runtime extensions stay organized around the system that owns the behavior:

| Area | Extension |
| :--- | :--- |
| Weapons | `melee_weapon.gd`, `ranged_weapon.gd` |
| Turrets / turret weapons | `turret.gd` |
| Explosions | `player_explosion.gd` |
| Run / player state | `player_run_data.gd` |
| Weapon services | `weapon_service.gd` |
| Spawning | `entity_spawner.gd` |
| Shared helpers | `utils.gd` |
| Mutation copy eligibility | `dlc_2_data.gd` |
| Custom effects | `extensions/effects/` |

The custom `mgep_gain_stat_when_killed_single_scaling` effect scales a stat when enemies are killed and is implemented cooperatively across `weapon_service.gd`, `entity_spawner.gd`, `melee_weapon.gd` and `ranged_weapon.gd`.

The DLC2 extension excludes this effect by its effect ID at the shared mutation-copy eligibility check. This covers both the inventory-wide candidate pool and direct item-to-tumor copying, including cursed effects. Ordinary resource duplication, cursing, and other effects' native mutation rules remain unchanged.

`mod_main.gd` is the runtime entry point and installs every extension above. `MGEPNewContent.gd` extends the loader's `NewContent.gd` base.

Ghost Trident and Ghost Bow use scene-local `content/weapons/melee/ghost_melee_weapon.gd` and `content/weapons/ranged/ghost_ranged_weapon.gd`, inheriting the vanilla melee and ranged scripts respectively. Whenever the game switches to `custom_on_cooldown_sprite`, these scripts hide `Sprite/aura` and `outline_sprite` when present. Returning to the attack texture restores the aura and shows the outline only for upgraded weapons with weapon highlighting enabled. Highlight refreshes during cooldown keep the outline hidden. Ghost Trident retains its two short attack intervals before the third attack's long cooldown; Ghost Bow switches after each shot. The bow scene currently has neither optional visual node.

Ghost Katana's flying slash and soul charge are implemented by the `mgep_ghost_katana_slash` Effect under `extensions/effects/ghost_katana/`. Ghost Scythe's weapon-attached afterimage uses the separate `mgep_ghost_scythe_afterimage` Effect under `extensions/effects/ghost_scythe/`; its damage comes from Effect `value` with the configured `scaling_stats`. Each Scythe tier scales its weapon damage with 50/60/70/80% bonus critical damage, while the afterimage scales with 50/60/70/80% melee damage and 100% bonus critical damage. Bonus critical damage is registered as a secondary stat whose name is localized in `translations/mgep_translation.csv`. Shared afterimage progress and counter HUD scripts live under `extensions/effects/shared/`. The shared `melee_weapon.gd` extension dispatches Katana attacks and kill events; Ghost Scythe binds its effect, consumes a stored charge before attacking, and records hit progress in its scene-local `ghost_scythe.gd`. Katana attacks launch a pooled, crescent-shaped slash; the scythe spawns a collidable afterimage attached to its weapon. Both effects credit hits and kills to their source weapon.

## Installation

Requirements: **Brotato 1.2.0.5**, **Brotato Mod Loader 6.3.0**, and [Yoko-NewContentLoader](https://github.com/CYoJkoY/Yoko-NewContentLoader).

1. Install the required game and loader versions.
2. Install the matching NewContentLoader release.
3. Download the latest `MoreGhostExpansionPack-*.zip` from [Releases](https://github.com/syy674998887/Untargetable-MoreGhostExpansionPack/releases).
4. Place the ZIP in the Mod Loader `mods` directory.
5. Launch Brotato and verify the dependency chain loads.

For development, the intended unpacked layout is:

```text
mods-unpacked/
├── Yoko-NewContentLoader/
└── Untargetable-MoreGhostExpansionPack/
```

## Development

Resources are authored to match the current Godot 3.x data schema field order (`item_data.gd`, `weapon_data.gd`, `weapon_stats.gd`, `melee_weapon_stats.gd`, `ranged_weapon_stats.gd`, `effect.gd`, `structure_effect.gd`, `turret_effect.gd`). When editing content, keep `[resource]` fields ordered as declared by the owning script and let `load_steps` follow the actual `ext_resource` + `sub_resource` count.

`manifest.json` is authoritative for the version number, dependencies, and the declared Brotato / Mod Loader compatibility. Tagging `vX.Y.Z` triggers `.github/workflows/release.yml`, which validates the tag against the manifest, imports resources headlessly with Godot 3.7, and publishes `MoreGhostExpansionPack-<version>.zip` with a matching `.sha256`.

## Credits & License

Content derives from **Untargetable's More Ghost Weapons**, with contributions from **Flowers**, **Mengbao**, **Untargetable** and **Yoko**. Shared registration is provided by `Yoko-NewContentLoader`.

This pack is licensed under the [Yoko Restricted Source License](LICENSE).

<div align="center"><sub>Untargetable-MoreGhostExpansionPack · Brotato ghost weapon expansion.</sub></div>
