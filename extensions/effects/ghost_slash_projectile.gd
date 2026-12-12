# azskills-mod: MoreGhostExpansionPack
extends Hitbox

const MGEP_CRESCENT_SEGMENTS: int = 24
const MGEP_CRESCENT_HALF_WIDTH: float = 92.0
const MGEP_EMPOWERED_GROWTH_DISTANCE: float = 900.0

var _mgep_weapon: Weapon = null
var _mgep_collision: CollisionShape2D = null
var _mgep_direction: Vector2 = Vector2.RIGHT
var _mgep_tint: Color = Color.white
var _mgep_speed: float = 680.0
var _mgep_max_distance: float = 620.0
var _mgep_infinite_distance: bool = false
var _mgep_travelled_distance: float = 0.0
var _mgep_empowered: bool = false
var _mgep_alpha: float = 1.0
var _mgep_glow_points: PoolVector2Array = PoolVector2Array()
var _mgep_main_points: PoolVector2Array = PoolVector2Array()
var _mgep_core_points: PoolVector2Array = PoolVector2Array()

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func _ready() -> void:
	set_physics_process(false)

func _draw() -> void:
	var glow_color: Color = Color(_mgep_tint.r, _mgep_tint.g, _mgep_tint.b, 0.16)
	var main_color: Color = Color(_mgep_tint.r, _mgep_tint.g, _mgep_tint.b, 0.46)
	var core_color: Color = Color(1.0, 0.97, 1.0, 0.94)
	var edge_color: Color = Color(1.0, 1.0, 1.0, 0.82)
	draw_colored_polygon(_mgep_glow_points, glow_color)
	draw_colored_polygon(_mgep_main_points, main_color)
	draw_colored_polygon(_mgep_core_points, core_color)
	draw_polyline(_mgep_core_points, edge_color, 1.5, true)

func _physics_process(delta: float) -> void:
	if not active:
		return
	if not is_instance_valid(_mgep_weapon):
		mgep_deactivate()
		return
	var travel_step: float = _mgep_speed * delta
	global_position += _mgep_direction * travel_step
	_mgep_travelled_distance += travel_step
	if not ZoneService.current_zone_max_camera_rect.has_point(position):
		mgep_deactivate()
		return
	var fade_in: float = clamp(_mgep_travelled_distance / 28.0, 0.0, 1.0)
	var fade_out: float = 1.0
	if not _mgep_infinite_distance:
		fade_out = clamp((_mgep_max_distance - _mgep_travelled_distance) / 74.0, 0.0, 1.0)
	modulate.a = min(fade_in, fade_out) * _mgep_alpha
	if _mgep_empowered:
		var growth: float = _mgep_travelled_distance / MGEP_EMPOWERED_GROWTH_DISTANCE
		scale = Vector2.ONE * (1.0 + growth)
	if not _mgep_infinite_distance and _mgep_travelled_distance >= _mgep_max_distance:
		mgep_deactivate()

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

func mgep_get_shared_geometry() -> Dictionary:
	var slash_script: Script = get_script()
	if not slash_script.has_meta("mgep_slash_geometry"):
		var slash_shape: RectangleShape2D = RectangleShape2D.new()
		slash_shape.extents = Vector2(108.0, 35.0)
		slash_script.set_meta("mgep_slash_geometry", {
			"glow": mgep_make_crescent_points(1.5),
			"main": mgep_make_crescent_points(1.0),
			"core": mgep_make_crescent_points(0.42),
			"shape": slash_shape
		})
	return slash_script.get_meta("mgep_slash_geometry")

func mgep_make_crescent_points(thickness_scale: float) -> PoolVector2Array:
	var points: PoolVector2Array = PoolVector2Array()
	points.resize((MGEP_CRESCENT_SEGMENTS + 1) * 2)
	for edge in range(2):
		for step in range(MGEP_CRESCENT_SEGMENTS + 1):
			var progress: float = float(step) / float(MGEP_CRESCENT_SEGMENTS)
			if edge == 1:
				progress = 1.0 - progress
			var x: float = (progress * 2.0 - 1.0) * MGEP_CRESCENT_HALF_WIDTH
			var center_y: float = -40.0 + 0.004 * x * x
			var taper: float = sin(progress * PI)
			var half_thickness: float = (2.0 + taper * 18.0) * thickness_scale
			var normal: Vector2 = Vector2(-0.34 * x / MGEP_CRESCENT_HALF_WIDTH, -1.0).normalized()
			var side: float = -1.0 if edge == 0 else 1.0
			points[edge * (MGEP_CRESCENT_SEGMENTS + 1) + step] = Vector2(x, center_y) + normal * half_thickness * side
	return points

func mgep_initialize(weapon: Weapon) -> void:
	_mgep_weapon = weapon
	monitoring = false
	monitorable = true
	collision_layer = 8
	collision_mask = 0
	active = false
	var geometry: Dictionary = mgep_get_shared_geometry()
	_mgep_glow_points = geometry["glow"]
	_mgep_main_points = geometry["main"]
	_mgep_core_points = geometry["core"]
	_mgep_collision = CollisionShape2D.new()
	_mgep_collision.name = "Collision"
	_mgep_collision.shape = geometry["shape"]
	_mgep_collision.disabled = true
	add_child(_mgep_collision)
	connect("hit_something", self, "mgep_on_hit")
	connect("killed_something", weapon, "on_killed_something", [self])
	connect("critically_hit_something", weapon, "_on_weapon_critically_hit_something")
	hide()

func mgep_launch(
		weapon: Weapon,
		attack_data: Dictionary,
		is_empowered: bool,
		tint: Color,
		damage_ratio: float,
		speed: float,
		max_distance: float
	) -> void:
	if active:
		mgep_deactivate()
	_mgep_weapon = weapon
	_mgep_empowered = is_empowered
	if _mgep_tint != tint:
		_mgep_tint = tint
		update()
	_mgep_alpha = tint.a
	_mgep_speed = max(1.0, speed)
	_mgep_max_distance = max(1.0, max_distance)
	_mgep_infinite_distance = max_distance <= 0.0
	scale = Vector2.ONE
	_mgep_travelled_distance = 0.0
	_mgep_direction = attack_data["direction"].normalized()
	global_position = attack_data["origin"]
	rotation = _mgep_direction.angle() + PI / 2.0
	_hitbox_args.scaling_stats = attack_data["scaling_stats"]
	_hitbox_args.accuracy = attack_data["accuracy"]
	_hitbox_args.crit_chance = attack_data["crit_chance"]
	_hitbox_args.crit_damage = attack_data["crit_damage"]
	_hitbox_args.burning_data = attack_data["burning_data"]
	_hitbox_args.is_healing = attack_data["is_healing"]
	set_damage(max(1, int(round(attack_data["damage"] * damage_ratio))) as int, _hitbox_args)
	set_knockback(
		attack_data["knockback_direction"],
		attack_data["knockback_amount"],
		attack_data["knockback_piercing"]
	)
	player_attack_id = weapon._shooting_behavior._get_next_attack_id()
	effects = attack_data["effects"]
	effect_scale = attack_data["effect_scale"]
	speed_percent_modifier = attack_data["speed_percent_modifier"]
	from = weapon
	damage_tracking_key_hash = attack_data["damage_tracking_key_hash"]
	ignored_objects.clear()
	active = true
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	set_physics_process(true)
	_mgep_collision.set_deferred("disabled", false)
	show()

func mgep_deactivate() -> void:
	active = false
	set_physics_process(false)
	ignored_objects.clear()
	_mgep_collision.set_deferred("disabled", true)
	hide()

# ══════════════════════════════════════════ Signals ══════════════════════════════════════════ #

func mgep_on_hit(thing_hit: Node, damage_dealt: int) -> void:
	if not is_instance_valid(_mgep_weapon) or ignored_objects.has(thing_hit):
		return
	RunData.manage_life_steal(_mgep_weapon.current_stats, _mgep_weapon.player_index)
	ignored_objects.append(thing_hit)
	_mgep_weapon.on_weapon_hit_something(thing_hit, damage_dealt, self)
	if not _mgep_empowered:
		mgep_deactivate()
