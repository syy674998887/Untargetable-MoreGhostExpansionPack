extends RangedWeaponStats

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func get_bouncing_text(base_stats: Resource) -> String:
	if bounce_dmg_reduction >= 0.0:
		return .get_bouncing_text(base_stats)
	if bounce <= 0 or not can_bounce:
		return ""

	return "\n" + Text.text("MGEP_BOUNCE_DAMAGE_GAIN_FORMATTED", [
		get_col_a() + tr("BOUNCE") + col_b,
		get_signed_col_a(bounce, base_stats.bounce) + str(bounce) + col_b,
		get_signed_col_a(-bounce_dmg_reduction, -base_stats.bounce_dmg_reduction)
			+ str(round(-bounce_dmg_reduction * 100.0)) + col_b,
	])
