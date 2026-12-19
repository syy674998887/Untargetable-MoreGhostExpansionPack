extends "res://weapons/melee/melee_weapon.gd"

const MGEP_AFTERIMAGE_EFFECT_ID: String = "mgep_ghost_katana_slash"
const MGEP_CRIT_AFTERIMAGE_EFFECT_ID: String = "mgep_ghost_scythe_afterimage"
const MGEP_AFTERIMAGE_LAUNCH_RATIO: float = 1.0 / 3.0
const MGEP_AFTERIMAGE_MIN_DELAY: float = 0.05
const MGEP_AFTERIMAGE_ORIGIN_OFFSET: float = 34.0

# ══════════════════════════════════════════ Variables ══════════════════════════════════════════ #
var _mgep_kill_count_scaling: Dictionary = {}
var _mgep_afterimage_timer: Timer = null
var _mgep_pending_afterimage_data: Dictionary = {}

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func _ready() -> void:
	call_deferred("_mgep_bind_counter_effects")

func on_killed_something(_thing_killed: Node, hitbox: Hitbox) -> void:
	.on_killed_something(_thing_killed, hitbox)
	_mgep_apply_kill_count_scaling()
	_mgep_notify_afterimage_effects("mgep_handle_weapon_kill")

func shoot() -> void:
	var afterimage_effects: Array = _mgep_get_afterimage_effects()
	_mgep_bind_crit_afterimage_effects()
	if afterimage_effects.empty():
		.shoot()
		return
	.shoot()
	_mgep_schedule_afterimage(afterimage_effects)

# ══════════════════════════════════════════ Helpers ══════════════════════════════════════════ #

func _mgep_bind_counter_effects() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_mgep_bind_crit_afterimage_effects()
	for effect in _mgep_get_afterimage_effects():
		effect.mgep_bind_counter(self)

func _mgep_setup_afterimage_timer() -> void:
	_mgep_afterimage_timer = Timer.new()
	_mgep_afterimage_timer.name = "MGEPAfterimageLaunch"
	_mgep_afterimage_timer.one_shot = true
	_mgep_afterimage_timer.connect("timeout", self, "mgep_on_afterimage_launch")
	add_child(_mgep_afterimage_timer)

func _mgep_apply_kill_count_scaling() -> void:
	WeaponService.mg_gain_stat_when_killed_scaling_single(
		effects,
		_mgep_kill_count_scaling,
		_parent,
		player_index
	)

func _mgep_get_afterimage_effects() -> Array:
	var afterimage_effects: Array = []
	for effect in effects:
		if effect.get_id() == MGEP_AFTERIMAGE_EFFECT_ID:
			afterimage_effects.append(effect)
	return afterimage_effects

func _mgep_bind_crit_afterimage_effects() -> void:
	for effect in effects:
		if effect.get_id() == MGEP_CRIT_AFTERIMAGE_EFFECT_ID:
			effect.mgep_bind_weapon(self)

func _mgep_notify_afterimage_effects(method: String) -> void:
	for effect in effects:
		if effect.get_id() == MGEP_AFTERIMAGE_EFFECT_ID:
			effect.call(method, self)

func _mgep_build_afterimage_attack_data(slash_direction: Vector2) -> Dictionary:
	return {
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

func _mgep_schedule_afterimage(afterimage_effects: Array) -> void:
	if not is_instance_valid(_mgep_afterimage_timer):
		_mgep_setup_afterimage_timer()
	var slash_direction: Vector2 = Vector2.RIGHT.rotated(rotation).normalized()
	_mgep_pending_afterimage_data = _mgep_build_afterimage_attack_data(slash_direction)
	for effect in afterimage_effects:
		effect.mgep_bind_weapon(self)
	_mgep_pending_afterimage_data["afterimage_effects"] = afterimage_effects
	var launch_delay: float = max(MGEP_AFTERIMAGE_MIN_DELAY, _current_cooldown * MGEP_AFTERIMAGE_LAUNCH_RATIO / 60.0)
	_mgep_afterimage_timer.start(launch_delay)

func mgep_on_afterimage_launch() -> void:
	if _mgep_pending_afterimage_data.empty():
		return
	if not is_instance_valid(_parent):
		_mgep_pending_afterimage_data.clear()
		return
	_mgep_update_afterimage_origin()
	_mgep_emit_afterimage_slashes()
	_mgep_pending_afterimage_data.clear()

func _mgep_update_afterimage_origin() -> void:
	var slash_direction: Vector2 = _mgep_pending_afterimage_data.get("direction", Vector2.RIGHT)
	_mgep_pending_afterimage_data["origin"] = _parent.global_position + slash_direction * MGEP_AFTERIMAGE_ORIGIN_OFFSET

func _mgep_emit_afterimage_slashes() -> void:
	var afterimage_effects: Array = _mgep_pending_afterimage_data.get("afterimage_effects", [])
	for effect in afterimage_effects:
		if is_instance_valid(effect):
			effect.mgep_handle_weapon_shoot(_mgep_pending_afterimage_data)
