extends "res://dlcs/dlc_1/dlc_1_data.gd"

const MGEP_EFFECT_RULES: Dictionary = {
    "id": {
        "mgep_gain_stat_when_killed_single_scaling": {
            "before_curse": Sign.POSITIVE,
            "after_curse": Sign.NEGATIVE,
            "curse": {
                "scaling_percent": {"is_negative": true, "min_num": 1}
            }
        },
        "mgep_ghost_katana_slash": {
            "curse": {
                "empowered_soul_cost": {"is_negative": true, "min_num": 1, "step": 1.0}
            }
        },
        "mgep_ghost_scythe_afterimage": {
            "curse": {
                "scaling_stats": {"custom_curse": "scaling_stats"}
            }
        }
    },
    "key_hash": {},
    "custom_key_hash": {}
}

# ══════════════════════════════════════════ Extensions ══════════════════════════════════════════ #
func curse_item(
    item_data: ItemParentData,
    player_index: int,
    turn_randomization_off: bool = false,
    min_modifier: float = 0.0
) -> ItemParentData:
    var can_be_cursed: bool = ItemService.can_item_be_cursed(item_data)
    if not can_be_cursed:
        return.curse_item(item_data, player_index, turn_randomization_off, min_modifier)

    var has_mgep_effect: bool = has_effect_mgep(item_data.effects)
    var item_data_to_curse: ItemParentData = item_data

    if has_mgep_effect:
        item_data_to_curse = item_data.duplicate()
        item_data_to_curse.effects = _mgep_set_effect_sign(item_data.effects, "before_curse")

    var cursed_item_data: ItemParentData =.curse_item(
        item_data_to_curse,
        player_index,
        turn_randomization_off,
        min_modifier
    )

    if not has_mgep_effect:
        return cursed_item_data

    cursed_item_data.effects = _mgep_set_effect_sign(cursed_item_data.effects, "after_curse")
    return _mgep_curse_item(cursed_item_data, turn_randomization_off, min_modifier)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _mgep_set_effect_sign(effects: Array, stage: String) -> Array:
    var updated_effects: Array = []
    for effect in effects:
        var effect_sign: int = get_effect_sign_mgep(effect, stage, effect.effect_sign)
        if effect_sign == effect.effect_sign:
            updated_effects.append(effect)
            continue

        var updated_effect: Effect = effect.duplicate()
        updated_effect.effect_sign = effect_sign
        updated_effects.append(updated_effect)

    return updated_effects

func _mgep_curse_item(
    cursed_item_data: ItemParentData,
    turn_randomization_off: bool,
    min_modifier: float
) -> ItemParentData:
    var updated_item_data: ItemParentData = cursed_item_data.duplicate()
    var updated_effects: Array = []

    for effect in cursed_item_data.effects:
        if not is_effect_mgep(effect):
            updated_effects.append(effect)
            continue

        var curse_rules: Dictionary = get_effect_rule_mgep(effect).get("curse", {})
        if curse_rules.empty():
            updated_effects.append(effect)
            continue

        var effect_modifier: float = _get_cursed_item_effect_modifier(
            turn_randomization_off,
            min_modifier
        )
        var updated_effect: Effect = effect.duplicate()
        _apply_mgep_curse_rules(updated_effect, curse_rules, effect_modifier)
        updated_effects.append(updated_effect)

    updated_item_data.effects = updated_effects
    return updated_item_data

# ══════════════════════════════════════════ Methods ══════════════════════════════════════════ #
func _apply_mgep_curse_rules(
    effect: Effect,
    curse_rules: Dictionary,
    effect_modifier: float
) -> void:
    for field in curse_rules:
        if curse_rules[field] is Dictionary and curse_rules[field].get("custom_curse", "") == "scaling_stats":
            effect.scaling_stats = _mgep_curse_scaling_stats(effect.scaling_stats, effect_modifier)
            continue

        var current_value = effect.get(field)
        var cursed_value: float = Utils.ncl_curse_effect_value(
            float(current_value),
            effect_modifier,
            curse_rules[field]
        )
        if typeof(current_value) == TYPE_INT:
            effect.set(field, int(cursed_value))
        else:
            effect.set(field, cursed_value)

func _mgep_curse_scaling_stats(scaling_stats: Array, effect_modifier: float) -> Array:
    var cursed_scaling_stats: Array = scaling_stats.duplicate(true)
    for scaling_stat in cursed_scaling_stats:
        scaling_stat[1] = Utils.ncl_curse_effect_value(
            float(scaling_stat[1]),
            effect_modifier
        )
    return cursed_scaling_stats

func has_effect_mgep(effects: Array) -> bool:
    for effect in effects:
        if is_effect_mgep(effect):
            return true
    return false

func is_effect_mgep(effect: Effect) -> bool:
    return (
        effect.get_id().begins_with("mgep")
        or effect.key.begins_with("mgep")
        or effect.custom_key.begins_with("mgep")
    )

func get_effect_rule_mgep(effect: Effect) -> Dictionary:
    var rules_by_id: Dictionary = MGEP_EFFECT_RULES["id"]
    var effect_id: String = effect.get_id()
    if rules_by_id.has(effect_id):
        return rules_by_id[effect_id]

    var rules_by_key_hash: Dictionary = MGEP_EFFECT_RULES["key_hash"]
    if rules_by_key_hash.has(effect.key_hash):
        return rules_by_key_hash[effect.key_hash]

    var rules_by_custom_key_hash: Dictionary = MGEP_EFFECT_RULES["custom_key_hash"]
    if rules_by_custom_key_hash.has(effect.custom_key_hash):
        return rules_by_custom_key_hash[effect.custom_key_hash]

    return {}

func get_effect_sign_mgep(effect: Effect, stage: String, default_sign: int) -> int:
    return get_effect_rule_mgep(effect).get(stage, default_sign)
