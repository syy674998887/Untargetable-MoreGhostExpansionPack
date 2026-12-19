extends NullEffect

export(int, 1, 999) var max_charges: int = 10
export(float, 0.0, 100.0) var progress_per_hit: float = 10.0
export(Array) var scaling_stats: Array = [["bonus_crit_damage", 0.05]]
export(float, 1.0, 10.0) var final_scale: float = 1.8
export(float, 0.05, 5.0) var duration: float = 0.84
export(float, 0.01, 2.0) var emergence_duration: float = 0.18
export(float, 0.01, 2.0) var growth_duration: float = 0.18
export(float, 0.01, 2.0) var settle_duration: float = 0.3
export(float, 0.01, 0.5) var initial_scale: float = 0.04
export(float, 0.0, 0.2) var distortion_strength: float = 0.025
export(float, 0.0, 20.0) var distortion_speed: float = 3.0
export(Color) var modulate: Color = Color(0.65, 0.9, 1.0, 0.75)
export(Color) var self_modulate: Color = Color(1, 1, 1, 1)

const MGEP_AFTERIMAGE = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/ghost_scythe/ghost_scythe_afterimage.gd")
const MGEP_COUNTER_HUD = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/shared/ghost_counter_hud.gd")
const MGEP_PROGRESS = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/shared/ghost_afterimage_progress.gd")

var _mgep_weapon: Weapon = null
var _mgep_afterimages: Array = []
var _mgep_idle_afterimages: Array = []
var _mgep_pending_afterimage_count: int = 0
var _mgep_counter_panel: VBoxContainer = null
var _mgep_shared_progress = null

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func duplicate(subresources := false) -> Resource:
	var duplication = .duplicate(subresources)
	duplication._mgep_weapon = null
	duplication._mgep_afterimages = []
	duplication._mgep_idle_afterimages = []
	duplication._mgep_pending_afterimage_count = 0
	duplication._mgep_counter_panel = null
	duplication._mgep_shared_progress = null
	return duplication

static func get_id() -> String:
	return "mgep_ghost_scythe_afterimage"

func get_args(player_index: int) -> Array:
	return [Utils.ncl_get_int_num_text_with_scaling_stats(
		value,
		Utils.convert_to_hash_array(scaling_stats.duplicate(true)),
		{"player_index": player_index}
	), str(max(1, max_charges)), str(int(progress_per_hit))]

func get_args_tool() -> Array:
	return get_args(RunData.DUMMY_PLAYER_INDEX)

func serialize() -> Dictionary:
	var serialized: Dictionary = .serialize()
	serialized.max_charges = max_charges
	serialized.progress_per_hit = progress_per_hit
	serialized.scaling_stats = scaling_stats.duplicate(true)
	serialized.final_scale = final_scale
	serialized.duration = duration
	serialized.emergence_duration = emergence_duration
	serialized.growth_duration = growth_duration
	serialized.settle_duration = settle_duration
	serialized.initial_scale = initial_scale
	serialized.distortion_strength = distortion_strength
	serialized.distortion_speed = distortion_speed
	serialized.modulate = modulate.to_html(true)
	serialized.self_modulate = self_modulate.to_html(true)
	return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	max_charges = max(1, int(serialized.get("max_charges", max_charges)))
	progress_per_hit = serialized.get("progress_per_hit", progress_per_hit) as float
	scaling_stats = serialized.get("scaling_stats", scaling_stats).duplicate(true)
	final_scale = serialized.get("final_scale", final_scale) as float
	duration = serialized.get("duration", duration) as float
	emergence_duration = serialized.get("emergence_duration", emergence_duration) as float
	growth_duration = serialized.get("growth_duration", serialized.get("windup_duration", serialized.get("hold_duration", growth_duration))) as float
	settle_duration = serialized.get("settle_duration", serialized.get("sweep_duration", settle_duration)) as float
	initial_scale = serialized.get("initial_scale", initial_scale) as float
	distortion_strength = serialized.get("distortion_strength", distortion_strength) as float
	distortion_speed = serialized.get("distortion_speed", distortion_speed) as float
	modulate = Color(serialized.get("modulate", modulate.to_html(true)))
	self_modulate = Color(serialized.get("self_modulate", self_modulate.to_html(true)))
	_mgep_weapon = null
	_mgep_afterimages = []
	_mgep_idle_afterimages = []
	_mgep_pending_afterimage_count = 0
	_mgep_counter_panel = null
	_mgep_shared_progress = null

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

func mgep_bind_weapon(weapon: Weapon) -> void:
	if _mgep_weapon == weapon:
		return
	_mgep_weapon = weapon
	if not weapon.is_connected("tree_exiting", self, "mgep_on_weapon_tree_exiting"):
		weapon.connect("tree_exiting", self, "mgep_on_weapon_tree_exiting", [weapon])
	_mgep_counter_panel = MGEP_COUNTER_HUD.mgep_get_for_player(weapon._parent)
	if is_instance_valid(_mgep_counter_panel):
		_mgep_counter_panel.mgep_register_counter(str(get_instance_id()), weapon.sprite.texture, "MGEP_COUNTER_AFTERIMAGES", _mgep_pending_afterimage_count, weapon)
	_mgep_shared_progress = MGEP_PROGRESS.mgep_get_for_player(weapon._parent)
	_mgep_shared_progress.mgep_register(self, _mgep_counter_panel)

func mgep_add_charges(charges: int) -> void:
	if not is_instance_valid(_mgep_weapon) or not _mgep_weapon.is_inside_tree():
		return
	_mgep_pending_afterimage_count = min(max(1, max_charges), _mgep_pending_afterimage_count + max(0, charges))
	mgep_update_counter()

func mgep_get_progress_per_hit() -> float:
	return progress_per_hit

func mgep_handle_weapon_attack() -> void:
	if _mgep_pending_afterimage_count <= 0 or not is_instance_valid(_mgep_weapon):
		return
	if not _mgep_weapon.is_inside_tree():
		return
	_mgep_pending_afterimage_count -= 1
	mgep_update_counter()
	while not _mgep_idle_afterimages.empty():
		var afterimage = _mgep_idle_afterimages.pop_back()
		if not is_instance_valid(afterimage) or afterimage.is_queued_for_deletion():
			continue
		if not afterimage.mgep_is_running():
			afterimage.mgep_launch(_mgep_weapon, self)
			return
	var afterimage = MGEP_AFTERIMAGE.new()
	afterimage.name = "MGEPWeaponAfterimage"
	_mgep_weapon.sprite.add_child(afterimage)
	afterimage.mgep_initialize(_mgep_weapon, self)
	_mgep_afterimages.append(afterimage)

func mgep_recycle_afterimage(afterimage: Hitbox) -> void:
	if not is_instance_valid(afterimage) or afterimage.is_queued_for_deletion():
		return
	if not _mgep_afterimages.has(afterimage) or _mgep_idle_afterimages.has(afterimage):
		return
	_mgep_idle_afterimages.append(afterimage)

func mgep_update_counter() -> void:
	if is_instance_valid(_mgep_counter_panel):
		_mgep_counter_panel.mgep_set_count(str(get_instance_id()), _mgep_pending_afterimage_count)

# ══════════════════════════════════════════ Signals ══════════════════════════════════════════ #

func mgep_on_weapon_tree_exiting(weapon: Weapon) -> void:
	if weapon != _mgep_weapon:
		return
	if _mgep_shared_progress != null:
		_mgep_shared_progress.mgep_unregister(self)
		_mgep_shared_progress = null
	if is_instance_valid(_mgep_counter_panel):
		_mgep_counter_panel.mgep_unregister_counter(str(get_instance_id()))
	for afterimage in _mgep_afterimages:
		if is_instance_valid(afterimage):
			afterimage.mgep_deactivate()
			afterimage.queue_free()
	_mgep_afterimages.clear()
	_mgep_idle_afterimages.clear()
	_mgep_counter_panel = null
	_mgep_weapon = null
