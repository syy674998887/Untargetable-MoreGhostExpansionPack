extends "res://ui/menus/ingame/upgrades_ui.gd"

const MGEP_COUNTER_HUD = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/shared/ghost_counter_hud.gd")

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func show_options(consumables_to_process: Array, upgrades_to_process: Array) -> bool:
	var has_options: bool = .show_options(consumables_to_process, upgrades_to_process)
	mgep_set_counter_hud_hidden(has_options)
	return has_options

func hide() -> void:
	# 升级／宝箱选择界面结束时由 main.gd 调用，此处恢复左侧计数栏。
	var was_visible: bool = visible
	.hide()
	if was_visible:
		mgep_set_counter_hud_hidden(false)

# ══════════════════════════════════════════ Helpers ══════════════════════════════════════════ #
func mgep_set_counter_hud_hidden(hidden: bool) -> void:
	var scene = Utils.get_scene_node()
	if not is_instance_valid(scene):
		return
	var players = scene.get("_players")
	if players == null:
		return
	for player_index in RunData.get_player_count():
		if player_index >= players.size():
			continue
		var player = players[player_index]
		if not is_instance_valid(player) or not player.has_meta(MGEP_COUNTER_HUD.MGEP_META):
			continue
		var panel = player.get_meta(MGEP_COUNTER_HUD.MGEP_META)
		if is_instance_valid(panel):
			panel.mgep_set_hidden(hidden)
