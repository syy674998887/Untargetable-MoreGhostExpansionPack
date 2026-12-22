extends NullEffect

export(Color) var slash_color: Color = Color("#6beaff")
export(Color) var empowered_slash_color: Color = Color("#d984ff")
export(float, 0.1, 60.0) var empowered_cooldown: float = 2.8
export(int, 1, 99) var empowered_soul_cost: int = 13
export(float, 0.01, 2.0) var slash_speed: float = 680.0
export(float, 100.0, 2000.0) var slash_distance: float = 620.0

const MGEP_SLASH_POOL_SIZE: int = 4
const MGEP_SLASH_PROJECTILE = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/ghost_katana/ghost_katana_slash_projectile.gd")
const MGEP_SOUL_TEXTURE = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/content/weapons/melee/ghost_katana/ghost_katana_soul_icon.webp")
const MGEP_COUNTER_HUD = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/shared/ghost_counter_hud.gd")

var _mgep_next_slash_slot: int = 0
var _mgep_slashes: Array = []
var _mgep_weapon: Weapon = null
var _mgep_shared_state: Dictionary = {}
var _mgep_next_empowered_at_msec: int = 0

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func duplicate(subresources := false) -> Resource:
	var duplication = .duplicate(subresources)
	duplication.mgep_reset_runtime_state()
	return duplication

static func get_id() -> String:
	return "mgep_ghost_katana_slash"

func get_args(_player_index: int) -> Array:
	return [
		str(max(1, value)),
		str(int(round(mgep_get_empowered_damage_ratio() * 100.0))),
		str(stepify(empowered_cooldown, 0.1)),
		str(max(1, empowered_soul_cost)),
	]

func get_args_tool() -> Array:
	return get_args(RunData.DUMMY_PLAYER_INDEX)

func serialize() -> Dictionary:
	var serialized: Dictionary = .serialize()
	serialized.slash_color = slash_color.to_html(true)
	serialized.empowered_slash_color = empowered_slash_color.to_html(true)
	serialized.empowered_cooldown = empowered_cooldown
	serialized.empowered_soul_cost = empowered_soul_cost
	serialized.slash_speed = slash_speed
	serialized.slash_distance = slash_distance
	return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	slash_color = Color(serialized.get("slash_color", slash_color.to_html(true)))
	empowered_slash_color = Color(serialized.get("empowered_slash_color", empowered_slash_color.to_html(true)))
	empowered_cooldown = serialized.get("empowered_cooldown", empowered_cooldown) as float
	empowered_soul_cost = serialized.get("empowered_soul_cost", empowered_soul_cost) as int
	slash_speed = serialized.get("slash_speed", slash_speed) as float
	slash_distance = serialized.get("slash_distance", slash_distance) as float
	mgep_reset_runtime_state()

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

func mgep_reset_runtime_state() -> void:
	_mgep_next_slash_slot = 0
	_mgep_slashes = []
	_mgep_weapon = null
	_mgep_shared_state = {}
	_mgep_next_empowered_at_msec = 0

func mgep_get_slash_damage_ratio() -> float:
	return float(max(1, value)) / 100.0

func mgep_get_empowered_damage_ratio() -> float:
	return mgep_get_slash_damage_ratio() + 0.5

func mgep_bind_weapon(weapon: Weapon) -> void:
	mgep_bind_counter(weapon)
	if _mgep_next_empowered_at_msec == 0:
		_mgep_next_empowered_at_msec = OS.get_ticks_msec() + int(max(0.1, empowered_cooldown) * 1000.0)
	mgep_create_slash_pool()

func mgep_bind_counter(weapon: Weapon) -> void:
	if _mgep_weapon == weapon:
		return
	_mgep_weapon = weapon
	var player: Node = weapon._parent
	if not player.has_meta("mgep_ghost_soul_state"):
		player.set_meta("mgep_ghost_soul_state", {
			"soul_count": 0,
			"effects": [],
			"counter_panel": null
		})
	_mgep_shared_state = player.get_meta("mgep_ghost_soul_state")
	if not _mgep_shared_state["effects"].has(self):
		_mgep_shared_state["effects"].append(self)
	if not weapon.is_connected("tree_exiting", self, "mgep_on_weapon_tree_exiting"):
		weapon.connect("tree_exiting", self, "mgep_on_weapon_tree_exiting", [weapon])
	mgep_register_soul_counter()

func mgep_handle_weapon_kill(weapon: Weapon) -> void:
	mgep_bind_weapon(weapon)
	_mgep_shared_state["soul_count"] += 1
	mgep_update_soul_counter()

func mgep_handle_weapon_shoot(attack_data: Dictionary) -> void:
	if not is_instance_valid(_mgep_weapon):
		return
	var soul_count: int = _mgep_shared_state["soul_count"]
	var is_empowered: bool = OS.get_ticks_msec() >= _mgep_next_empowered_at_msec and soul_count >= max(1, empowered_soul_cost)
	var slash_tint: Color = empowered_slash_color if is_empowered else slash_color
	var damage_ratio: float = mgep_get_empowered_damage_ratio() if is_empowered else mgep_get_slash_damage_ratio()
	var launch_distance: float = 0.0 if is_empowered else slash_distance
	if is_empowered:
		_mgep_shared_state["soul_count"] -= max(1, empowered_soul_cost)
		_mgep_next_empowered_at_msec = OS.get_ticks_msec() + int(max(0.1, empowered_cooldown) * 1000.0)
		mgep_update_soul_counter()

	var slot_index: int = _mgep_next_slash_slot
	_mgep_next_slash_slot = (_mgep_next_slash_slot + 1) % _mgep_slashes.size()
	_mgep_slashes[slot_index].mgep_launch(
		_mgep_weapon,
		attack_data,
		is_empowered,
		slash_tint,
		damage_ratio,
		slash_speed,
		launch_distance
	)

func mgep_create_slash_pool() -> void:
	if not _mgep_slashes.empty():
		return
	var scene: Node = Utils.get_scene_node()
	for slot_index in range(MGEP_SLASH_POOL_SIZE):
		var slash = MGEP_SLASH_PROJECTILE.new()
		slash.name = "MGEPGhostSlash%d" % slot_index
		slash.mgep_initialize(_mgep_weapon)
		scene.add_effect(slash)
		_mgep_slashes.append(slash)

func mgep_register_soul_counter() -> void:
	var panel = MGEP_COUNTER_HUD.mgep_get_for_player(_mgep_weapon._parent)
	_mgep_shared_state["counter_panel"] = panel
	if is_instance_valid(panel):
		panel.mgep_register_counter("souls", MGEP_SOUL_TEXTURE, "MGEP_COUNTER_SOULS", _mgep_shared_state["soul_count"])

func mgep_update_soul_counter() -> void:
	var panel = _mgep_shared_state.get("counter_panel")
	if is_instance_valid(panel):
		panel.mgep_set_count("souls", _mgep_shared_state["soul_count"])

func mgep_clear_slash_pool() -> void:
	for slash in _mgep_slashes:
		if is_instance_valid(slash):
			slash.mgep_deactivate()
			slash.queue_free()
	_mgep_slashes.clear()
	_mgep_next_slash_slot = 0

# ══════════════════════════════════════════ Signals ══════════════════════════════════════════ #

func mgep_on_weapon_tree_exiting(weapon: Weapon) -> void:
	if weapon == _mgep_weapon:
		mgep_clear_slash_pool()
		_mgep_shared_state["effects"].erase(self)
		_mgep_weapon = null
		var panel = _mgep_shared_state.get("counter_panel")
		if _mgep_shared_state["effects"].empty() and is_instance_valid(panel):
			panel.mgep_unregister_counter("souls")
