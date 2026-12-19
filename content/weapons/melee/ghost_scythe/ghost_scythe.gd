extends "res://mods-unpacked/Untargetable-MoreGhostExpansionPack/content/weapons/melee/ghost_melee_weapon.gd"

const MGEP_PROGRESS = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/shared/ghost_afterimage_progress.gd")

var _mgep_afterimage_progress_per_hit: float = 0.0

func shoot() -> void:
	mgep_prepare_afterimages()
	.shoot()

func on_weapon_hit_something(thing_hit: Node, damage_dealt: int, hitbox: Hitbox) -> void:
	.on_weapon_hit_something(thing_hit, damage_dealt, hitbox)
	mgep_record_afterimage_hit(thing_hit, damage_dealt)

func mgep_prepare_afterimages() -> void:
	mgep_bind_afterimage_effects()
	for effect in effects:
		if effect.get_id() == "mgep_ghost_scythe_afterimage":
			effect.mgep_handle_weapon_attack()

func mgep_record_afterimage_hit(thing_hit: Node, damage_dealt: int) -> void:
	if damage_dealt <= 0 or not thing_hit is Enemy or not is_instance_valid(_parent):
		return
	if _parent.has_meta(MGEP_PROGRESS.MGEP_META) and _mgep_afterimage_progress_per_hit > 0.0:
		_parent.get_meta(MGEP_PROGRESS.MGEP_META).mgep_record_hit(_mgep_afterimage_progress_per_hit)

func mgep_bind_afterimage_effects() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_mgep_afterimage_progress_per_hit = 0.0
	for effect in effects:
		if effect.get_id() == "mgep_ghost_scythe_afterimage":
			_mgep_afterimage_progress_per_hit = max(
				_mgep_afterimage_progress_per_hit,
				effect.mgep_get_progress_per_hit()
			)
			effect.mgep_bind_weapon(self)
