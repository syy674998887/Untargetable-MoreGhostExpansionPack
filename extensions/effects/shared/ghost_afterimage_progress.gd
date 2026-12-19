extends Reference

const MGEP_META: String = "mgep_afterimage_progress"

var progress: float = 0.0
var effects: Array = []
var counter_panel = null

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

static func mgep_get_for_player(player: Node):
	if not player.has_meta(MGEP_META):
		player.set_meta(MGEP_META, load("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/shared/ghost_afterimage_progress.gd").new())
	return player.get_meta(MGEP_META)

func mgep_register(effect: Resource, panel) -> void:
	if not effects.has(effect):
		effects.append(effect)
	counter_panel = panel
	mgep_update_progress()

func mgep_unregister(effect: Resource) -> void:
	effects.erase(effect)
	if effects.empty():
		progress = 0.0
	mgep_update_progress()
	if effects.empty():
		counter_panel = null

func mgep_record_hit(progress_per_hit: float) -> void:
	if effects.empty():
		return
	progress += progress_per_hit
	var charges: int = int(floor(progress / 100.0))
	progress = fposmod(progress, 100.0)
	if charges > 0:
		for effect in effects:
			effect.mgep_add_charges(charges)
	mgep_update_progress()

func mgep_update_progress() -> void:
	if is_instance_valid(counter_panel):
		counter_panel.mgep_set_progress(progress, not effects.empty())
