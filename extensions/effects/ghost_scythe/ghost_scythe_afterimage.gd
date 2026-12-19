extends Hitbox

var _mgep_weapon: Weapon = null
var _mgep_afterimage_effect: Resource = null
var _mgep_sprite: Sprite = null
var _mgep_elapsed: float = 0.0
var _mgep_duration: float = 0.84
var _mgep_final_scale: float = 1.8
var _mgep_initial_scale: float = 0.04
var _mgep_emergence_duration: float = 0.18
var _mgep_growth_duration: float = 0.18
var _mgep_settle_duration: float = 0.3
var _mgep_growth_end: float = 0.66
var _mgep_settle_end: float = 0.96
var _mgep_fade_duration: float = 0.01
var _mgep_collision: CollisionShape2D = null
var _mgep_shader_material: ShaderMaterial = null
var _mgep_base_alpha: float = 1.0
var _mgep_running: bool = false
var _mgep_last_flip_h: bool = false
var _mgep_last_flip_v: bool = false
var _mgep_last_knockback_direction: Vector2 = Vector2.ZERO
var _mgep_shader_distortion_strength: float = -1.0
var _mgep_shader_distortion_speed: float = -1.0

const MGEP_AFTERIMAGE_SHADER: Shader = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/ghost_scythe/ghost_scythe_afterimage.gdshader")

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func _init() -> void:
	_mgep_collision = CollisionShape2D.new()
	_mgep_collision.name = "Collision"
	_mgep_collision.disabled = true
	add_child(_mgep_collision)

func _ready() -> void:
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_mgep_weapon):
		mgep_deactivate()
		return
	mgep_update_animation(delta)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #

func mgep_update_animation(delta: float) -> void:
	_mgep_elapsed += delta
	var visual_scale: float = _mgep_final_scale
	var distortion_progress: float = 0.45
	var dissolve_progress: float = 0.0
	mgep_set_attacking(_mgep_elapsed < _mgep_settle_end and not _mgep_weapon._hitbox.is_disabled())
	if _mgep_elapsed < _mgep_emergence_duration:
		var emergence_progress: float = clamp(_mgep_elapsed / _mgep_emergence_duration, 0.0, 1.0)
		var eased_progress: float = 1.0 - pow(1.0 - emergence_progress, 3.0)
		visual_scale = lerp(_mgep_initial_scale, _mgep_final_scale, eased_progress)
		modulate.a = _mgep_base_alpha * smoothstep(0.0, 1.0, emergence_progress)
		distortion_progress = 1.0 - emergence_progress * 0.45
	elif _mgep_elapsed < _mgep_growth_end:
		var growth_progress: float = smoothstep(0.0, 1.0, (_mgep_elapsed - _mgep_emergence_duration) / _mgep_growth_duration)
		visual_scale *= lerp(1.0, 1.08, growth_progress)
		modulate.a = _mgep_base_alpha
		distortion_progress = lerp(0.55, 1.0, growth_progress)
	elif _mgep_elapsed < _mgep_settle_end:
		var settle_progress: float = clamp((_mgep_elapsed - _mgep_growth_end) / _mgep_settle_duration, 0.0, 1.0)
		var relax_progress: float = 1.0 - pow(1.0 - settle_progress, 2.0)
		visual_scale *= lerp(1.08, 1.0, smoothstep(0.0, 0.3, settle_progress))
		modulate.a = _mgep_base_alpha
		distortion_progress = lerp(1.0, 0.35, relax_progress)
	else:
		var fade_progress: float = clamp((_mgep_elapsed - _mgep_settle_end) / _mgep_fade_duration, 0.0, 1.0)
		var shrink_progress: float = pow(fade_progress, 1.4)
		visual_scale = lerp(_mgep_final_scale, _mgep_initial_scale, shrink_progress)
		modulate.a = _mgep_base_alpha * (1.0 - fade_progress)
		distortion_progress = 0.35 + fade_progress * 0.65
		dissolve_progress = fade_progress
	mgep_apply_pose(visual_scale)
	_mgep_shader_material.set_shader_param("animation_state", Vector3(_mgep_elapsed, distortion_progress, dissolve_progress))
	if _mgep_elapsed >= _mgep_duration:
		mgep_deactivate()

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

func mgep_initialize(weapon: Weapon, effect: Resource) -> void:
	_mgep_weapon = weapon
	_mgep_afterimage_effect = effect
	_mgep_sprite = Sprite.new()
	_mgep_sprite.name = "AfterimageSprite"
	_mgep_shader_material = ShaderMaterial.new()
	_mgep_shader_material.shader = MGEP_AFTERIMAGE_SHADER
	_mgep_sprite.material = _mgep_shader_material
	add_child(_mgep_sprite)
	monitoring = false
	monitorable = true
	collision_layer = 8
	collision_mask = 0
	active = false
	connect("hit_something", self, "mgep_on_hit")
	connect("killed_something", weapon, "on_killed_something", [self])
	connect("critically_hit_something", weapon, "_on_weapon_critically_hit_something")
	connect("tree_exiting", self, "mgep_on_tree_exiting")
	mgep_launch(weapon, effect)

func mgep_is_running() -> bool:
	return _mgep_running

func mgep_launch(weapon: Weapon, effect: Resource) -> void:
	_mgep_running = true
	ignored_objects.clear()
	var source_sprite: Sprite = weapon.sprite
	_mgep_sprite.texture = source_sprite.texture
	_mgep_sprite.offset = source_sprite.offset
	_mgep_sprite.centered = source_sprite.centered
	_mgep_sprite.flip_h = source_sprite.flip_h
	_mgep_sprite.flip_v = source_sprite.flip_v
	_mgep_sprite.region_enabled = source_sprite.region_enabled
	_mgep_sprite.region_rect = source_sprite.region_rect
	_mgep_sprite.hframes = source_sprite.hframes
	_mgep_sprite.vframes = source_sprite.vframes
	_mgep_sprite.frame = source_sprite.frame
	_mgep_sprite.self_modulate = effect.self_modulate
	if not is_equal_approx(_mgep_shader_distortion_strength, effect.distortion_strength):
		_mgep_shader_material.set_shader_param("distortion_strength", effect.distortion_strength)
		_mgep_shader_distortion_strength = effect.distortion_strength
	if not is_equal_approx(_mgep_shader_distortion_speed, effect.distortion_speed):
		_mgep_shader_material.set_shader_param("distortion_speed", effect.distortion_speed)
		_mgep_shader_distortion_speed = effect.distortion_speed
	modulate = effect.modulate
	_mgep_base_alpha = modulate.a

	var source_collision: CollisionShape2D = weapon._hitbox._collision
	_mgep_collision.transform = source_sprite.global_transform.affine_inverse() * source_collision.global_transform
	if _mgep_collision.shape != source_collision.shape:
		_mgep_collision.shape = source_collision.shape
	_mgep_collision.disabled = true
	active = false
	effect_scale = weapon._hitbox.effect_scale
	effects = weapon.effects
	from = weapon
	damage_tracking_key_hash = weapon.damage_tracking_key_hash
	player_attack_id = weapon._shooting_behavior._get_next_attack_id()
	_hitbox_args.scaling_stats = Utils.convert_to_hash_array(effect.scaling_stats.duplicate(true))
	_hitbox_args.accuracy = weapon._hitbox.accuracy
	_hitbox_args.crit_chance = weapon._hitbox.crit_chance
	_hitbox_args.crit_damage = weapon._hitbox.crit_damage
	_hitbox_args.burning_data = weapon._hitbox.burning_data
	_hitbox_args.is_healing = weapon._hitbox.is_healing
	var scaled_damage: int = WeaponService.apply_scaling_stats_to_damage(
		effect.value,
		_hitbox_args.scaling_stats,
		weapon.player_index
	)
	set_damage(scaled_damage, _hitbox_args)
	set_knockback(weapon._hitbox.knockback_direction, weapon._hitbox.knockback_amount, weapon._hitbox.knockback_piercing)
	_mgep_final_scale = max(1.0, effect.final_scale)
	_mgep_initial_scale = clamp(effect.initial_scale, 0.01, 0.5)
	_mgep_emergence_duration = max(0.01, effect.emergence_duration)
	_mgep_growth_duration = max(0.01, effect.growth_duration)
	_mgep_settle_duration = max(0.01, effect.settle_duration)
	_mgep_duration = max(effect.duration, _mgep_emergence_duration + _mgep_growth_duration + _mgep_settle_duration + 0.01)
	_mgep_growth_end = _mgep_emergence_duration + _mgep_growth_duration
	_mgep_settle_end = _mgep_growth_end + _mgep_settle_duration
	_mgep_fade_duration = _mgep_duration - _mgep_settle_end
	_mgep_elapsed = 0.0
	mgep_update_animation(0.0)
	show()
	set_physics_process(true)

func mgep_deactivate() -> void:
	var was_running: bool = _mgep_running
	_mgep_running = false
	mgep_set_attacking(false)
	set_physics_process(false)
	ignored_objects.clear()
	hide()
	if was_running and _mgep_afterimage_effect != null:
		_mgep_afterimage_effect.mgep_recycle_afterimage(self)

func mgep_apply_pose(visual_scale: float) -> void:
	scale = Vector2.ONE * visual_scale
	var flip_h: bool = _mgep_weapon.sprite.flip_h
	var flip_v: bool = _mgep_weapon.sprite.flip_v
	if _mgep_last_flip_h != flip_h:
		_mgep_sprite.flip_h = flip_h
		_mgep_last_flip_h = flip_h
	if _mgep_last_flip_v != flip_v:
		_mgep_sprite.flip_v = flip_v
		_mgep_last_flip_v = flip_v
	var next_knockback_direction: Vector2 = _mgep_weapon._hitbox.knockback_direction
	if _mgep_last_knockback_direction != next_knockback_direction:
		knockback_direction = next_knockback_direction
		_mgep_last_knockback_direction = next_knockback_direction

func mgep_set_attacking(attacking: bool) -> void:
	if active == attacking:
		return
	active = attacking
	_mgep_collision.set_deferred("disabled", not attacking)

# ══════════════════════════════════════════ Signals ══════════════════════════════════════════ #

func mgep_on_hit(thing_hit: Node, damage_dealt: int) -> void:
	if not is_instance_valid(_mgep_weapon) or ignored_objects.has(thing_hit):
		return
	ignored_objects.append(thing_hit)
	RunData.manage_life_steal(_mgep_weapon.current_stats, _mgep_weapon.player_index)
	_mgep_weapon.on_weapon_hit_something(thing_hit, damage_dealt, self)

func mgep_on_tree_exiting() -> void:
	if is_instance_valid(_mgep_collision):
		_mgep_collision.set_deferred("disabled", true)
