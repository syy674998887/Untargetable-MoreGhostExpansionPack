# azskills-mod: MoreGhostExpansionPack
extends NullEffect

export(Color) var slash_color: Color = Color("#6beaff")
export(Color) var empowered_slash_color: Color = Color("#d984ff")
export(float, 0.1, 60.0) var empowered_cooldown: float = 2.8
export(int, 1, 99) var empowered_soul_cost: int = 13
export(float, 0.01, 2.0) var slash_speed: float = 680.0
export(float, 100.0, 2000.0) var slash_distance: float = 620.0

const MGEP_SLASH_POOL_SIZE: int = 4
const MGEP_SLASH_PROJECTILE = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/ghost_slash_projectile.gd")
const MGEP_SOUL_TEXTURE = preload("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/content/particles/ghost_fire/ghost_fire.webp")
const MGEP_SOUL_FONT = preload("res://resources/fonts/actual/base/font_26_outline.tres")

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
	return "mgep_ghost_afterimage"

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

func mgep_set_displayed_soul_count(value: float) -> void:
	if _mgep_shared_state.empty():
		return
	_mgep_shared_state["displayed_soul_count"] = value
	var soul_label = _mgep_shared_state.get("label")
	if is_instance_valid(soul_label):
		var displayed_text: String = str(int(round(value)))
		if soul_label.text != displayed_text:
			soul_label.text = displayed_text

func mgep_get_slash_damage_ratio() -> float:
	return float(max(1, value)) / 100.0

func mgep_get_empowered_damage_ratio() -> float:
	return mgep_get_slash_damage_ratio() + 0.5

func mgep_bind_weapon(weapon: Weapon) -> void:
	if _mgep_weapon == weapon:
		return
	_mgep_weapon = weapon
	var player: Node = weapon._parent
	if not player.has_meta("mgep_ghost_soul_state"):
		player.set_meta("mgep_ghost_soul_state", {
			"soul_count": 0,
			"effects": [],
			"displayed_soul_count": 0.0,
			"indicator": null,
			"icon": null,
			"label": null,
			"tween": null,
			"hide_timer": null
		})
	_mgep_shared_state = player.get_meta("mgep_ghost_soul_state")
	if _mgep_next_empowered_at_msec == 0:
		_mgep_next_empowered_at_msec = OS.get_ticks_msec() + int(max(0.1, empowered_cooldown) * 1000.0)
	if not _mgep_shared_state["effects"].has(self):
		_mgep_shared_state["effects"].append(self)
	if not weapon.is_connected("tree_exiting", self, "mgep_on_weapon_tree_exiting"):
		weapon.connect("tree_exiting", self, "mgep_on_weapon_tree_exiting", [weapon])
	mgep_create_slash_pool()
	mgep_create_soul_indicator()
	mgep_refresh_indicator_visibility()

func mgep_handle_weapon_kill(weapon: Weapon) -> void:
	mgep_bind_weapon(weapon)
	var previous_soul_count: int = _mgep_shared_state["soul_count"]
	_mgep_shared_state["soul_count"] += 1
	mgep_update_soul_indicator(previous_soul_count, false)

func mgep_handle_weapon_shoot(attack_data: Dictionary) -> void:
	if not is_instance_valid(_mgep_weapon):
		return
	var soul_count: int = _mgep_shared_state["soul_count"]
	var is_empowered: bool = OS.get_ticks_msec() >= _mgep_next_empowered_at_msec and soul_count >= max(1, empowered_soul_cost)
	var slash_tint: Color = empowered_slash_color if is_empowered else slash_color
	var damage_ratio: float = mgep_get_empowered_damage_ratio() if is_empowered else mgep_get_slash_damage_ratio()
	var launch_distance: float = 0.0 if is_empowered else slash_distance
	if is_empowered:
		var previous_soul_count: int = _mgep_shared_state["soul_count"]
		_mgep_shared_state["soul_count"] -= max(1, empowered_soul_cost)
		_mgep_next_empowered_at_msec = OS.get_ticks_msec() + int(max(0.1, empowered_cooldown) * 1000.0)
		mgep_update_soul_indicator(previous_soul_count, true)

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

func mgep_create_soul_indicator() -> void:
	if not is_instance_valid(_mgep_weapon._parent) or is_instance_valid(_mgep_shared_state.get("indicator")):
		return
	var indicator: Node2D = Node2D.new()
	indicator.name = "MGEPGhostSoulCounter"
	indicator.position = Vector2(0.0, -82.0)
	indicator.z_index = 100
	_mgep_weapon._parent.add_child(indicator)

	var soul_icon: Sprite = Sprite.new()
	soul_icon.texture = MGEP_SOUL_TEXTURE
	soul_icon.scale = Vector2(0.34, 0.34)
	soul_icon.position = Vector2(-12.0, 0.0)
	soul_icon.modulate = Color("#9af5ff")
	indicator.add_child(soul_icon)

	var soul_label: Label = Label.new()
	soul_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	soul_label.rect_position = Vector2(0.0, -15.0)
	soul_label.rect_size = Vector2(48.0, 30.0)
	soul_label.align = Label.ALIGN_LEFT
	soul_label.valign = Label.VALIGN_CENTER
	soul_label.add_font_override("font", MGEP_SOUL_FONT)
	soul_label.add_color_override("font_color", Color("#e8fcff"))
	soul_label.rect_pivot_offset = Vector2(12.0, 15.0)
	indicator.add_child(soul_label)

	var indicator_tween: Tween = Tween.new()
	indicator.add_child(indicator_tween)
	var hide_timer: Timer = Timer.new()
	hide_timer.one_shot = true
	hide_timer.connect("timeout", self, "mgep_on_indicator_hide_timeout")
	indicator.add_child(hide_timer)
	_mgep_shared_state["indicator"] = indicator
	_mgep_shared_state["icon"] = soul_icon
	_mgep_shared_state["label"] = soul_label
	_mgep_shared_state["tween"] = indicator_tween
	_mgep_shared_state["hide_timer"] = hide_timer
	indicator.hide()

func mgep_update_soul_indicator(previous_soul_count: int = -1, is_spending: bool = false) -> void:
	var indicator: Node2D = _mgep_shared_state.get("indicator")
	var soul_icon: Sprite = _mgep_shared_state.get("icon")
	var soul_label: Label = _mgep_shared_state.get("label")
	var indicator_tween: Tween = _mgep_shared_state.get("tween")
	var hide_timer: Timer = _mgep_shared_state.get("hide_timer")
	if not is_instance_valid(indicator):
		return
	if previous_soul_count < 0:
		previous_soul_count = int(round(_mgep_shared_state["displayed_soul_count"]))
	hide_timer.stop()
	indicator_tween.stop_all()
	indicator_tween.remove_all()
	indicator.show()
	soul_label.text = str(previous_soul_count)
	_mgep_shared_state["displayed_soul_count"] = previous_soul_count
	if previous_soul_count != _mgep_shared_state["soul_count"]:
		var change_color: Color = Color("#ffb45e") if is_spending else Color("#72ffe0")
		var icon_color: Color = Color("#9af5ff")
		soul_label.modulate = change_color
		soul_icon.modulate = change_color
		indicator_tween.interpolate_method(
			self,
			"mgep_set_displayed_soul_count",
			float(previous_soul_count),
			float(_mgep_shared_state["soul_count"]),
			0.55,
			Tween.TRANS_CUBIC,
			Tween.EASE_OUT,
			0.14
		)
		indicator_tween.interpolate_property(
			soul_label,
			"rect_scale",
			Vector2(0.55, 0.55),
			Vector2.ONE,
			0.4,
			Tween.TRANS_BACK,
			Tween.EASE_OUT
		)
		indicator_tween.interpolate_property(
			soul_label,
			"modulate",
			change_color,
			Color.white,
			0.28,
			Tween.TRANS_CUBIC,
			Tween.EASE_OUT,
			0.2
		)
		indicator_tween.interpolate_property(
			soul_icon,
			"modulate",
			change_color,
			icon_color,
			0.28,
			Tween.TRANS_CUBIC,
			Tween.EASE_OUT,
			0.2
		)
		indicator_tween.start()
	if _mgep_shared_state["soul_count"] == 0:
		hide_timer.start(0.65)

func mgep_refresh_indicator_visibility() -> void:
	if _mgep_shared_state.empty():
		return
	var indicator = _mgep_shared_state.get("indicator")
	if not is_instance_valid(indicator):
		return
	if mgep_has_active_effect_weapon():
		if _mgep_shared_state["soul_count"] > 0:
			indicator.show()
	else:
		indicator.hide()

func mgep_has_active_effect_weapon() -> bool:
	var registered_effects: Array = _mgep_shared_state.get("effects", [])
	for effect in registered_effects:
		if not is_instance_valid(effect):
			continue
		var weapon = effect._mgep_weapon
		if is_instance_valid(weapon) and weapon.is_inside_tree() and weapon.effects.has(effect):
			return true
	return false

func mgep_clear_slash_pool() -> void:
	for slash in _mgep_slashes:
		if is_instance_valid(slash):
			slash.mgep_deactivate()
			slash.queue_free()
	_mgep_slashes.clear()
	_mgep_next_slash_slot = 0

# ══════════════════════════════════════════ Signals ══════════════════════════════════════════ #

func mgep_on_indicator_hide_timeout() -> void:
	if _mgep_shared_state.empty() or not mgep_has_active_effect_weapon():
		return
	if _mgep_shared_state["soul_count"] == 0:
		var indicator = _mgep_shared_state.get("indicator")
		if is_instance_valid(indicator):
			indicator.hide()

func mgep_on_weapon_tree_exiting(weapon: Weapon) -> void:
	if weapon == _mgep_weapon:
		mgep_clear_slash_pool()
		_mgep_shared_state["effects"].erase(self)
		_mgep_weapon = null
		call_deferred("mgep_refresh_indicator_visibility")
