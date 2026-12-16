extends "res://singletons/weapon_service.gd"

const GhostSlingshotStats = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/content/weapons/ranged/ghost_slingshot/ghost_slingshot_stats.gd")

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func init_ranged_stats(
	from_stats: RangedWeaponStats,
	player_index: int,
	is_special_spawn: = false,
	args: WeaponServiceInitStatsArgs = _init_stats_args_service
) -> RangedWeaponStats:
	var new_stats: RangedWeaponStats = .init_ranged_stats(
		from_stats,
		player_index,
		is_special_spawn,
		args
	)
	return moregep_apply_bounce_damage_cap_breaker(new_stats, from_stats, player_index, args)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #

func moregep_apply_bounce_damage_cap_breaker(
	new_stats: RangedWeaponStats,
	from_stats: RangedWeaponStats,
	player_index: int,
	args: WeaponServiceInitStatsArgs
) -> RangedWeaponStats:
	for effect in args.effects:
		if effect.get_id() != "mgep_bounce_damage_cap_breaker":
			continue

		var bounce_damage_bonus: float = Utils.get_stat(Keys.bounce_damage_hash, player_index) / 100.0
		new_stats.bounce_dmg_reduction = min(
			from_stats.bounce_dmg_reduction - bounce_damage_bonus,
			1.0
		)
		if new_stats.bounce_dmg_reduction < 0.0 and new_stats.bounce > 0 and new_stats.can_bounce:
			var slingshot_stats: RangedWeaponStats = GhostSlingshotStats.new()
			for property in new_stats.get_property_list():
				if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
					slingshot_stats.set(property.name, new_stats.get(property.name))
			return slingshot_stats
		break
	return new_stats

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

func mg_gain_stat_when_killed_scaling_single(
	effects: Array,
	kill_count_dict: Dictionary,
	player: Player,
	player_index: int
) -> void:
	for effect_index in range(effects.size()):
			var effect = effects[effect_index]
			if effect.get_id() != "mgep_gain_stat_when_killed_single_scaling":
				continue

			kill_count_dict[effect_index] = kill_count_dict.get(effect_index, 0) + 1
			var scaling_value: int = effect.value + Utils.get_stat(
				effect.scaling_stat_hash,
				player_index
			) * effect.scaling_percent as int
			if scaling_value <= 0 or kill_count_dict[effect_index] % scaling_value != 0:
				continue

			kill_count_dict[effect_index] = 0
			RunData.add_stat(effect.stat_hash, effect.stat_nb, player_index)
			RunData.ncl_add_effect_tracking_value(
				effect.tracking_key_hash,
				effect.stat_nb,
				player_index
			)
			if effect.stat_hash == Keys.hit_protection_hash:
				player._hit_protection += effect.stat_nb
