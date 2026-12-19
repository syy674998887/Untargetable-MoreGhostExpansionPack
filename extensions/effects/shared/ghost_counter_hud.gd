extends VBoxContainer

const MGEP_FONT = preload("res://resources/fonts/actual/base/font_26_outline.tres")
const MGEP_META: String = "mgep_ghost_counter_hud"
const MGEP_REFRESH_INTERVAL: float = 0.1
const MGEP_FALLBACK_TIER_COLOR: Color = Color("#85e6ef")
const MGEP_BADGE_BACKGROUND: Color = Color("#172632")

var _mgep_rows: Dictionary = {}
var _mgep_dirty_rows: Dictionary = {}
var _mgep_refresh_elapsed: float = 0.0
var _mgep_progress_header: HBoxContainer = null
var _mgep_progress_bar: ProgressBar = null
var _mgep_progress_label: Label = null
var _mgep_progress: float = 0.0
var _mgep_progress_dirty: bool = false
var _mgep_hidden: bool = false

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #

func _ready() -> void:
	set_process(false)
	connect("sort_children", self, "mgep_on_layout_changed")

func _draw() -> void:
	mgep_draw_branches()

func _process(delta: float) -> void:
	mgep_refresh_counts(delta)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		mgep_refresh_order()

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #

func mgep_refresh_counts(delta: float) -> void:
	_mgep_refresh_elapsed += delta
	if _mgep_refresh_elapsed < MGEP_REFRESH_INTERVAL:
		return
	_mgep_refresh_elapsed = 0.0
	if _mgep_progress_dirty:
		_mgep_progress_bar.value = _mgep_progress
		_mgep_progress_label.text = "%d%%" % int(floor(_mgep_progress))
		_mgep_progress_dirty = false
	for counter_key in _mgep_dirty_rows:
		mgep_animate_change(counter_key)
	_mgep_dirty_rows.clear()
	set_process(false)

func mgep_draw_branches() -> void:
	if not is_instance_valid(_mgep_progress_header) or not _mgep_progress_header.visible:
		return
	var line_color: Color = Color("#a8c2d1")
	var top: float = _mgep_progress_header.rect_position.y + _mgep_progress_header.rect_size.y
	var bottom: float = top
	for entry in _mgep_rows.values():
		if entry["title_key"] != "MGEP_COUNTER_AFTERIMAGES":
			continue
		var card: Control = entry["card"]
		var center: float = card.rect_position.y + card.rect_size.y * 0.5
		bottom = max(bottom, center)
		draw_line(Vector2(12.0, center), Vector2(28.0, center), line_color, 2.0, true)
	draw_line(Vector2(12.0, top), Vector2(12.0, bottom), line_color, 2.0, true)

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #

static func mgep_get_for_player(player: Node) -> VBoxContainer:
	if player.has_meta(MGEP_META):
		var existing = player.get_meta(MGEP_META)
		if is_instance_valid(existing) and not existing.is_queued_for_deletion():
			return existing
	var scene: Node = Utils.get_scene_node()
	if not is_instance_valid(scene):
		return null
	var host = scene.get_node_or_null("%%LifeContainerP%d" % (player.player_index + 1))
	if not host is VBoxContainer:
		return null
	var panel = load("res://mods-unpacked/Untargetable-MoreGhostExpansionPack/extensions/effects/shared/ghost_counter_hud.gd").new()
	panel.name = "MGEPGhostCounters"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = host.size_flags_horizontal
	panel.add_constant_override("separation", 4)
	host.add_child(panel)
	if player.player_index >= 2:
		host.move_child(panel, 0)
	player.set_meta(MGEP_META, panel)
	player.connect("tree_exiting", panel, "queue_free")
	return panel

func mgep_register_counter(counter_key: String, texture: Texture, title_key: String, count: int, weapon: Weapon = null) -> void:
	if _mgep_rows.has(counter_key):
		return
	var card: PanelContainer = PanelContainer.new()
	card.name = "%s_%s" % [title_key, counter_key]
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background: StyleBoxFlat = StyleBoxFlat.new()
	background.bg_color = MGEP_BADGE_BACKGROUND
	background.bg_color.a = 0.38
	if title_key == "MGEP_COUNTER_AFTERIMAGES":
		background.bg_color.a = 0.0
	background.corner_radius_top_left = 8
	background.corner_radius_top_right = 8
	background.corner_radius_bottom_left = 8
	background.corner_radius_bottom_right = 8
	background.content_margin_left = 4.0
	background.content_margin_right = 4.0
	background.content_margin_top = 2.0
	background.content_margin_bottom = 2.0
	card.add_stylebox_override("panel", background)
	add_child(card)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_constant_override("separation", 8)
	card.add_child(row)
	if title_key == "MGEP_COUNTER_AFTERIMAGES":
		var indent: Control = Control.new()
		indent.rect_min_size.x = 16.0
		indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(indent)
	var badge: PanelContainer = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style: StyleBoxFlat = StyleBoxFlat.new()
	badge_style.bg_color = MGEP_BADGE_BACKGROUND
	badge_style.bg_color.a = 0.72
	badge_style.border_width_left = 2
	badge_style.border_width_top = 2
	badge_style.border_width_right = 2
	badge_style.border_width_bottom = 2
	badge_style.corner_radius_top_left = 7
	badge_style.corner_radius_top_right = 7
	badge_style.corner_radius_bottom_left = 7
	badge_style.corner_radius_bottom_right = 7
	badge_style.content_margin_left = 3.0
	badge_style.content_margin_right = 3.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_bottom = 3.0
	badge.add_stylebox_override("panel", badge_style)
	row.add_child(badge)
	var icon: TextureRect = TextureRect.new()
	icon.texture = texture
	icon.expand = true
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.rect_min_size = Vector2(28.0, 28.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(icon)
	var number: Label = mgep_create_label()
	number.rect_min_size.x = 44.0
	number.align = Label.ALIGN_LEFT
	row.add_child(number)
	var tween: Tween = Tween.new()
	card.add_child(tween)
	_mgep_rows[counter_key] = {"card": card, "badge_style": badge_style, "title_key": title_key, "number": number, "tween": tween, "weapon": weapon, "count": count, "displayed_count": count}
	number.text = str(count)
	card.modulate.a = 0.55 if count == 0 else 1.0
	mgep_refresh_order()
	mgep_apply_visibility()

func mgep_set_hidden(hidden: bool) -> void:
	_mgep_hidden = hidden
	mgep_apply_visibility()

func mgep_is_hidden() -> bool:
	return _mgep_hidden

func mgep_apply_visibility() -> void:
	visible = not _mgep_hidden and not _mgep_rows.empty()

func mgep_set_progress(progress: float, enabled: bool) -> void:
	if not is_instance_valid(_mgep_progress_header):
		if not enabled:
			return
		mgep_create_progress_header()
	var next_progress: float = clamp(progress, 0.0, 100.0)
	var visibility_changed: bool = _mgep_progress_header.visible != enabled
	if not visibility_changed and is_equal_approx(_mgep_progress, next_progress) and not _mgep_progress_dirty:
		return
	_mgep_progress_header.visible = enabled
	_mgep_progress = next_progress
	_mgep_progress_dirty = true
	set_process(true)

func mgep_create_progress_header() -> void:
	_mgep_progress_header = HBoxContainer.new()
	_mgep_progress_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mgep_progress_header.add_constant_override("separation", 10)
	add_child(_mgep_progress_header)
	move_child(_mgep_progress_header, 0)
	_mgep_progress_bar = ProgressBar.new()
	_mgep_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mgep_progress_bar.rect_min_size = Vector2(180.0, 30.0)
	_mgep_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mgep_progress_bar.percent_visible = false
	_mgep_progress_bar.step = 0.01
	var background: StyleBoxFlat = StyleBoxFlat.new()
	background.bg_color = Color("#14212b")
	background.set_corner_radius_all(8)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color("#256081")
	fill.set_corner_radius_all(7)
	_mgep_progress_bar.add_stylebox_override("bg", background)
	_mgep_progress_bar.add_stylebox_override("fg", fill)
	var outline: StyleBoxFlat = StyleBoxFlat.new()
	outline.bg_color = Color(0, 0, 0, 0)
	outline.border_color = Color("#b7cbd5")
	outline.set_border_width_all(2)
	outline.set_corner_radius_all(8)
	var outline_panel: Panel = Panel.new()
	outline_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline_panel.add_stylebox_override("panel", outline)
	outline_panel.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_mgep_progress_bar.add_child(outline_panel)
	_mgep_progress_header.add_child(_mgep_progress_bar)
	_mgep_progress_label = mgep_create_label()
	_mgep_progress_label.rect_min_size.x = 64.0
	_mgep_progress_label.text = "0%"
	_mgep_progress_header.add_child(_mgep_progress_label)
	mgep_refresh_order()

func mgep_create_label() -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_font_override("font", MGEP_FONT)
	label.add_color_override("font_color", Color("#ecf8ff"))
	return label

func mgep_set_count(counter_key: String, count: int) -> void:
	if not _mgep_rows.has(counter_key):
		return
	var entry: Dictionary = _mgep_rows[counter_key]
	if entry["count"] == count:
		return
	entry["count"] = count
	_mgep_dirty_rows[counter_key] = true
	set_process(true)

func mgep_animate_change(counter_key: String) -> void:
	if not _mgep_rows.has(counter_key):
		return
	var entry: Dictionary = _mgep_rows[counter_key]
	var previous: int = entry["displayed_count"]
	if previous == entry["count"]:
		return
	entry["displayed_count"] = entry["count"]
	mgep_sync_tier_color(entry)
	entry["number"].text = str(entry["count"])
	entry["card"].modulate.a = 0.55 if entry["count"] == 0 else 1.0
	var tween: Tween = entry["tween"]
	var number: Label = entry["number"]
	tween.stop_all()
	tween.remove_all()
	var tint: Color = Color("#72ffe0") if entry["count"] > previous else Color("#ffb45e")
	tween.interpolate_property(number, "modulate", tint, Color.white, 0.24, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	tween.start()

func mgep_unregister_counter(counter_key: String) -> void:
	if not _mgep_rows.has(counter_key):
		return
	var card: PanelContainer = _mgep_rows[counter_key]["card"]
	_mgep_rows.erase(counter_key)
	_mgep_dirty_rows.erase(counter_key)
	if _mgep_dirty_rows.empty() and not _mgep_progress_dirty:
		_mgep_refresh_elapsed = 0.0
		set_process(false)
	remove_child(card)
	card.queue_free()
	mgep_apply_visibility()
	update()

func mgep_refresh_order() -> void:
	var ordered: Array = _mgep_rows.values()
	ordered.sort_custom(self, "mgep_counter_before")
	for row_index in range(ordered.size()):
		var entry: Dictionary = ordered[row_index]
		mgep_sync_tier_color(entry)
		var child_index: int = row_index + (1 if is_instance_valid(_mgep_progress_header) else 0)
		if entry["card"].get_index() != child_index:
			move_child(entry["card"], child_index)
	update()

func mgep_sync_tier_color(entry: Dictionary) -> void:
	var tier_color: Color = mgep_get_tier_color(entry["weapon"])
	if entry["badge_style"].border_color != tier_color:
		entry["badge_style"].border_color = tier_color

func mgep_get_tier_color(weapon) -> Color:
	if is_instance_valid(weapon):
		var tier_value = weapon.get("tier")
		if tier_value != null and ItemService.has_method("get_color_from_tier"):
			var tier_color: Color = ItemService.get_color_from_tier(int(tier_value))
			if tier_color.a > 0.0:
				return tier_color
	return MGEP_FALLBACK_TIER_COLOR

func mgep_counter_before(first: Dictionary, second: Dictionary) -> bool:
	if first["title_key"] != second["title_key"]:
		return first["title_key"] == "MGEP_COUNTER_AFTERIMAGES"
	var first_weapon = first["weapon"]
	var second_weapon = second["weapon"]
	var first_slot: int = first_weapon.weapon_pos if is_instance_valid(first_weapon) else -1
	var second_slot: int = second_weapon.weapon_pos if is_instance_valid(second_weapon) else -1
	return first_slot < second_slot

# ══════════════════════════════════════════ Signals ══════════════════════════════════════════ #

func mgep_on_layout_changed() -> void:
	update()
