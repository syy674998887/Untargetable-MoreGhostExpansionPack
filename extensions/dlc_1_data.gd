extends "res://dlcs/dlc_1/dlc_1_data.gd"

const MGEP_EFFECT_RULES: Dictionary = {
    "id": {
        "mgep_gain_stat_when_killed_single_scaling": {
            "before_curse": Sign.POSITIVE,
            "after_curse": Sign.NEGATIVE,
            "curse": {"is_negative": true, "min_num": 1}
        }
    },
    "key_hash": {},
    "custom_key_hash": {}
}

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func curse_item(
    item_data: ItemParentData,
    player_index: int,
    turn_randomization_off: bool = false,
    min_modifier: float = 0.0
) -> ItemParentData:
    var can_be_cursed: bool = ItemService.can_item_be_cursed(item_data)
    var item_data_to_curse: ItemParentData = item_data

    if can_be_cursed and has_effect_mgep(item_data.effects):
        item_data_to_curse = item_data.duplicate()

        item_data_to_curse.effects = _mgep_set_effect_sign(
            item_data.effects,
            "before_curse"
        )

    var cursed_item_data: ItemParentData =.curse_item(
        item_data_to_curse,
        player_index,
        turn_randomization_off,
        min_modifier
    )

    if not can_be_cursed:
        return cursed_item_data

    cursed_item_data.effects = _mgep_set_effect_sign(
        cursed_item_data.effects,
        "after_curse"
    )

    return _mgep_curse_item(cursed_item_data, player_index, turn_randomization_off, min_modifier)

# ══════════════════════════════════════════ Custom ══════════════════════════════════════════ #
func _mgep_set_effect_sign(effects: Array, stage: String) -> Array:
    var new_effects: Array = []
    for effect in effects:
        var effect_sign: int = get_effect_sign_mgep(effect, stage, effect.effect_sign)
        if effect_sign == effect.effect_sign:
            new_effects.append(effect)
            continue

        var new_effect: Effect = effect.duplicate()
        new_effect.effect_sign = effect_sign
        new_effects.append(new_effect)

    return new_effects

func _mgep_curse_item(
    cursed_item_data: ItemParentData,
    _player_index: int,
    turn_randomization_off: bool,
    min_modifier: float
) -> ItemParentData:
    if not has_effect_mgep(cursed_item_data.effects):
        return cursed_item_data

    var new_item_data: ItemParentData = cursed_item_data.duplicate()
    var new_effects: Array = []

    for effect in new_item_data.effects:
        if not is_effect_mgep(effect):
            new_effects.append(effect)
            continue

        var effect_modifier: float = _get_cursed_item_effect_modifier(
            turn_randomization_off,
            min_modifier
        )

        var new_effect: Effect = effect.duplicate()
        var curse_rule: Dictionary = get_effect_rule_mgep(new_effect).get("curse", {})

        if not curse_rule.empty():
            new_effect.scaling_percent = Utils.ncl_curse_effect_value(
                new_effect.scaling_percent,
                effect_modifier,
                curse_rule
            )

        new_effects.append(new_effect)
    new_item_data.effects = new_effects
    return new_item_data

# ══════════════════════════════════════════ Method ══════════════════════════════════════════ #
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
    var id: String = effect.get_id()
    if rules_by_id.has(id):
        return rules_by_id[id]

    var rules_by_key_hash: Dictionary = MGEP_EFFECT_RULES["key_hash"]
    var key_hash: int = effect.key_hash
    if rules_by_key_hash.has(key_hash):
        return rules_by_key_hash[key_hash]

    var rules_by_custom_key_hash: Dictionary = MGEP_EFFECT_RULES["custom_key_hash"]
    var custom_key_hash: int = effect.custom_key_hash
    if rules_by_custom_key_hash.has(custom_key_hash):
        return rules_by_custom_key_hash[custom_key_hash]

    return {}

func get_effect_sign_mgep(effect: Effect, stage: String, default_sign: int) -> int:
    return get_effect_rule_mgep(effect).get(stage, default_sign)
