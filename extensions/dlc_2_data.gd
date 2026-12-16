extends "res://dlcs/dlc_2/dlc_2_data.gd"

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func can_effect_be_copied_by_mutation(effect: Effect, player_index: int = -1) -> bool:
	if effect.get_id() == "mgep_gain_stat_when_killed_single_scaling":
		return false
	return .can_effect_be_copied_by_mutation(effect, player_index)
