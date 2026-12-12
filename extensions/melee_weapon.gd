extends "res://weapons/melee/melee_weapon.gd"

# ══════════════════════════════════════════ Variables ══════════════════════════════════════════ #
var _mgep_kill_count_scaling: Dictionary = {}
var _mgep_afterimage_timer: Timer = null
var _mgep_pending_afterimage_data: Dictionary = {}

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func on_killed_something(_thing_killed: Node, hitbox: Hitbox) -> void:
	.on_killed_something(_thing_killed, hitbox)
	WeaponService.mg_gain_stat_when_killed_scaling_single(
		effects,
		_mgep_kill_count_scaling,
		_parent,
		player_index
	)
	for effect in effects:
		if effect.get_id() == "mgep_ghost_afterimage":
			effect.mgep_handle_weapon_kill(self)

func _ready() -> void:
	_mgep_afterimage_timer = Timer.new()
	_mgep_afterimage_timer.name = "MGEPAfterimageAttackEnd"
	_mgep_afterimage_timer.wait_time = 0.03
	_mgep_afterimage_timer.connect("timeout", self, "mgep_on_afterimage_timer_timeout")
	add_child(_mgep_afterimage_timer)

func shoot() -> void:
	var afterimage_effects: Array = []
	for effect in effects:
		if effect.get_id() == "mgep_ghost_afterimage":
			afterimage_effects.append(effect)
	if afterimage_effects.empty():
		.shoot()
		return

	.shoot()
	var slash_direction: Vector2 = Vector2.RIGHT.rotated(rotation).normalized()
	var effect_attack_data: Dictionary = {
		"origin": _parent.global_position + slash_direction * 34.0,
		"direction": slash_direction,
		"damage": _hitbox.damage,
		"scaling_stats": _hitbox.scaling_stats,
		"accuracy": _hitbox.accuracy,
		"crit_chance": _hitbox.crit_chance,
		"crit_damage": _hitbox.crit_damage,
		"burning_data": _hitbox.burning_data,
		"is_healing": _hitbox.is_healing,
		"knockback_direction": _hitbox.knockback_direction,
		"knockback_amount": _hitbox.knockback_amount,
		"knockback_piercing": _hitbox.knockback_piercing,
		"effect_scale": _hitbox.effect_scale,
		"speed_percent_modifier": _hitbox.speed_percent_modifier,
		"damage_tracking_key_hash": _hitbox.damage_tracking_key_hash,
		"effects": effects
	}
	_mgep_pending_afterimage_data = effect_attack_data
	for effect in afterimage_effects:
		effect.mgep_bind_weapon(self)
		_mgep_pending_afterimage_data["afterimage_effects"] = afterimage_effects
	_mgep_afterimage_timer.start()

func mgep_on_afterimage_timer_timeout() -> void:
	if _is_shooting:
		return
	_mgep_afterimage_timer.stop()
	var afterimage_effects: Array = _mgep_pending_afterimage_data.get("afterimage_effects", [])
	for effect in afterimage_effects:
		if is_instance_valid(effect):
			effect.mgep_handle_weapon_shoot(_mgep_pending_afterimage_data)
	_mgep_pending_afterimage_data.clear()
