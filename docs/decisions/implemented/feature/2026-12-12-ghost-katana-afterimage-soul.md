# Ghost Katana afterimage and soul charge

- **Status:** Implemented
- **Date:** 2026-12-12
- **Scope:** `weapon_mgep_ghost_katana`

## Decision

Give each Ghost Katana attack a flying, crescent-shaped slash that travels forward from the player, with its convex arc facing the direction of travel. The regular slash uses its configured color and the tier's `value` as its damage ratio, stops after its first hit, and does not grow while traveling. When its cooldown is ready and enough souls are stored, the next slash consumes the configured soul cost, changes color, deals 50 percentage points more damage than the regular slash, pierces targets, and grows continuously with travel distance until vanilla's map-boundary cleanup removes it. Empowered slash cooldowns range from 2.8 seconds at tier I to 2.2 seconds at tier IV. The Effect description shows normal and empowered damage, cooldown, and soul cost; the CSV text leaves `{0}` and `{1}` without a literal `%`, and `NewContentData.tres` lists them under `translation_keys_needing_percent` (`"effect_mgep_ghost_afterimage": [ 0, 1 ]`), which `NewContent.gd` merges into `Text.keys_needing_percent` so the game appends the percent sign. Cursing is treated as a positive outcome: the Effect keeps `Sign.POSITIVE` before and after cursing, so vanilla curse processing increases the damage `value` once. The custom rule only divides the empowered soul cost using `Utils.ncl_curse_effect_value()` with `is_negative: true` (never below 1); it must not boost `value` a second time.

Katana kills add one soul to the player's reserve, shown in an animated counter above the player. Each weapon's Effect instance tracks its own empowered cooldown; the timer runs between empowered slashes and is reset only when one is actually fired. Once the timer is ready, every shot checks the reserve: enough souls produces an empowered slash, while too few souls produces a normal slash without restarting the timer, so the next shot becomes empowered as soon as the reserve is sufficient. An empowered shot consumes the cost, changes to the configured empowered color, and pierces enemies. Each tier has an independent Effect resource: damage values rise from 35% to 70%, empowered cooldown falls from 2.8 to 2.2 seconds, and the empowered slash's soul cost falls from 13 to 10. Slash colors, cooldown, soul cost, speed, and regular slash range are editable per tier. The crescent uses cached polygon geometry and pooled hitboxes to avoid rebuilding shape data or creating nodes on each attack. The counter pulses teal when souls are collected and amber when they are spent, with a larger scale bounce while the visible count animates from its old value to the new one.

The slash launches from a one-shot signal, not a poll loop. `shoot()` schedules a one-shot `Timer` for one third of the weapon's current cooldown (`_current_cooldown`, in frames at 60 fps, clamped to at least 0.05 s). When the timer times out, the slash fires with its origin recomputed from the player's current position, so the crescent starts where the player is now rather than where the swing began; its direction stays the attack direction captured at swing start.

## Performance and implementation

- A four-slot pool pre-creates slash hitboxes with layered polygon drawing; slots are reused rather than spawning nodes for each attack. No per-frame target scans are used.
- Immutable crescent vertex arrays and the collision shape are shared across all slash instances. Each instance retains its own transform, tint, hit history, damage arguments, and collision node. Geometry resolution, layer opacity, edge antialiasing, and collision extents are unchanged.
- Inactive pooled slashes disable physics processing. Launches reuse each hitbox's existing argument object and request new drawing commands only when its tint changes. Flight transforms and opacity still update at the original physics frequency.
- The launch timer is created only for weapons using the afterimage Effect. Soul indicators share the existing font resource, and the animated label changes text only when its rounded integer changes. Weapon exit releases its slash pool and removes the Effect from the player's shared registry.
- The slash hitbox uses a compact rectangular area and the weapon's attack metadata. Per-hit callbacks retain weapon damage tracking, lifesteal, critical feedback, and kill attribution.
- The effect uses no `_process` loop, target-list scans, particle emitters, or shaders. Hitboxes are disabled outside their short sweep windows.
- Afterimage logic and tuning live in the attachable `mgep_ghost_afterimage` Effect. Its curse rule raises the damage ratio and lowers the empowered soul cost, and it stays a positive-sign Effect after cursing. Each Katana tier mounts its own Effect resource so the damage, cooldown, and soul cost progress with upgrades. The shared `melee_weapon.gd` extension dispatches attacks and kills; the Katana scene uses the existing shared Ghost melee script.

## Verification limits

An isolated benchmark on Godot `3.7.dev1.official.0a9011743`, GLES2 / Intel Iris Xe, compared the implementation immediately before these allocation optimizations with the optimized script. Three fresh processes per version created 1,000 slash instances and exercised 20,000 launches; timings below are medians. The Hitbox and game services were stubbed, so these figures measure the isolated implementation rather than Brotato frame rate or whole-game memory.

| Measurement | Before | After |
| --- | ---: | ---: |
| Initialize 1,000 instances | 123,649 us | 20,807 us |
| Retained static allocation for those instances | 11,303,296 bytes | 9,197,008 bytes |
| Physics callbacks per idle tick | 1,000 | 0 |
| 20,000 launches | 143,257 us | 115,467 us |
| 20,000 active flight steps | 19,108 us | 19,586 us |

Initialization is approximately 5.94 times faster, retained allocation falls by 18.63%, and launch time falls by 19.40%; active-flight timing is approximately unchanged. These measurements do not establish 100-times overall speed or 99% overall memory savings. All 150 crescent vertices match exactly. Six offscreen frame comparisons (regular and empowered slashes at 10, 150, and 580 units of travel) are pixel-identical between versions.

Godot 3.6 static validation passes for the three changed scripts with zero errors or warnings. The full 1,976-file scan reports 174 errors and 76 warnings elsewhere in the project; it is not a clean full-project pass. The isolated Godot 3.7 run parses and executes the actual slash scripts with stubbed game dependencies. A separate Effect harness stubs indicator rendering and external services, and verifies independent weapon cooldowns, readiness retained when souls are insufficient, a shared soul reserve, and pool/registry cleanup on weapon exit. Full-game collision callbacks, multiplayer behavior, balance, and frame-time spikes still require testing in Brotato with the target Godot 3.x game build. Translation binaries must be regenerated from the CSV by the Godot import pipeline when the source text changes.
