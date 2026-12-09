extends "res://weapons/ranged/ranged_weapon.gd"

var _mgep_is_on_cooldown: bool = false

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func update_highlighting() -> void:
    .update_highlighting()
    moregep_update_highlighting()

func update_sprite(new_sprite: Texture) -> void:
    .update_sprite(new_sprite)
    moregep_update_sprite(new_sprite)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #

func moregep_update_highlighting() -> void:
    mgep_sync_cooldown_visuals()

func moregep_update_sprite(new_sprite: Texture) -> void:
    _mgep_is_on_cooldown = (
        stats != null
        and stats.custom_on_cooldown_sprite != null
        and new_sprite == stats.custom_on_cooldown_sprite
    )
    mgep_sync_cooldown_visuals()

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

func mgep_sync_cooldown_visuals() -> void:
    var aura: Sprite = get_node_or_null("Sprite/aura")
    aura.visible = not _mgep_is_on_cooldown
    outline_sprite.visible = (
            not _mgep_is_on_cooldown
            and tier > 0
            and ProgressData.settings.weapon_highlighting
        )
