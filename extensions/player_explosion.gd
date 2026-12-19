extends "res://projectiles/player_explosion.gd"

const GhostWrenchTurretEffect = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/ghost_wrench/ghost_wrench_turret_effect.gd")

func set_from(from: Node) -> void:
	if not is_inside_tree():
		return
	.set_from(from)
	if not is_instance_valid(from):
		return
	if not from.has_meta(GhostWrenchTurretEffect.OWNER_META):
		return
	if not from.has_method("on_ghost_wrench_turret_killed_something"):
		return
	if not is_connected("killed_something", from, "on_ghost_wrench_turret_killed_something"):
		connect("killed_something", from, "on_ghost_wrench_turret_killed_something")
