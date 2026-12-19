# 幽魂初始武器：逐角色配置依据

配置位于 [`NewContentData.tres`](../NewContentData.tres) 的 `extra_starting_weapons`，只增加角色选择界面的可选初始武器，不代表同时发放数组内的所有武器。原版角色资源、原有初始武器、武器能力和解锁规则保持原样。

## 配置归属

本 Mod 只登记 74 个官方角色：原版 50 个、Abyssal Terrors（DLC1）14 个、Primal Dread（DLC2）10 个。YzTato 的 13 个角色由 [`Yoko-YzTato/NewContentData.tres`](../../Yoko-YzTato/NewContentData.tres) 自己登记；Fantasy 和 Dbear-Capybara 的角色不在本 Mod 的字典中，由各自内容集维护。这样第三方角色的开局规则与内容发布节奏保持在所属 Mod 内。

NCL 会遍历已注册内容集，按 `character.my_id` 合并 `extra_starting_weapons`，跳过重复、空字符串、未知武器 ID 和未启用内容集。YzTato 只保存幽魂武器的字符串 ID，因此未启用 MoreGhostExpansionPack 时不会产生资源加载依赖；启用两个内容集后，YzTato 的 13 个角色即可获得下表中的选项。

## 官方角色

74 个官方角色的字典键以三份官方内容集的 `characters` 数组为覆盖基线。72 个角色增加现有幽魂武器选项；公牛和驯兽师因原生禁止武器显式配置空数组。国王、骑士、矮人、水手沿用 II 级开局，其余使用 I 级。角色的近远程限制、武器槽数量、最低品阶和原有开局武器仍由原版系统执行。

幽魂弹弓 I（`weapon_ghost_slingshot_1`）额外加入 28 个官方原本含弹弓 I 的角色，以及幽灵。其余角色不会因为这项配置获得弹弓。幽魂镰刀和幽魂太刀只在已经登记的官方角色条目中按角色特性提供选项。

## YzTato 兼容

YzTato 的配置位于 YzTato 自己的 `NewContentData.tres`，角色 ID 使用完整的 `character_yztato_` 前缀。全部使用 I 级；炸弹人和牛头怪物的 `weapon_slot = 0`，保留空数组。

| 角色 ID | 幽魂武器选项 |
| --- | --- |
| `character_yztato_arsonist` | 电击枪 I |
| `character_yztato_baseball_player` | 剑 I、尖刺盾 I、太刀 I、镰刀 I |
| `character_yztato_berserker` | 修枝剪 I、三叉戟 I、骑枪 I、镰刀 I |
| `character_yztato_blade_dancer` | 剑 I、三叉戟 I、太刀 I |
| `character_yztato_bomber` | 空数组 |
| `character_yztato_chi_sword_wielder` | 剑 I、骑枪 I |
| `character_yztato_fanatic` | 电击枪 I、扳手 I、魔杖 I |
| `character_yztato_gluttony` | 修枝剪 I、尖刺盾 I |
| `character_yztato_jiangchen` | 修枝剪 I、尖刺盾 I |
| `character_yztato_minotaur` | 空数组 |
| `character_yztato_stitch_freak` | 尖刺盾 I、修枝剪 I |
| `character_yztato_sword_immortal` | 剑 I、太刀 I |
| `character_yztato_xiake` | 骑枪 I、尖刺盾 I |

这些条目仍遵守 YzTato 角色的禁用近战／远程、武器槽和特殊攻击规则。迁移只改变 `extra_starting_weapons` 的内容集归属，不修改角色特质、`starting_weapons` 或武器资源。

## 武器机制

| 武器 | 机制摘要 |
| --- | --- |
| 幽魂修枝剪 | 近战伤害与收获缩放，生成产果花园，击杀增加收获。 |
| 幽魂剑 | 近战伤害与等级缩放，横扫，击杀增加经验获取。 |
| 幽魂三叉戟 | 近战缩放，快速三连刺，击杀成长增加敌人数。 |
| 幽魂扳手 | 工程缩放，生成幽魂炮塔，击杀增加工程。 |
| 幽魂尖刺盾 | 护甲与闪避缩放，击退，击杀增加闪避。 |
| 幽魂骑枪 | 近战伤害与速度缩放，击杀增加速度，静止时有伤害惩罚。 |
| 幽魂弓 | 远程伤害与暴击率缩放，暴击穿透，击杀增加暴击率。 |
| 幽魂手枪 | 远程伤害与范围缩放，带穿透和击退，击杀增加范围。 |
| 幽魂火箭筒 | 远程伤害缩放，概率触发自定义爆炸，击杀增加爆炸范围。 |
| 幽魂电击枪 | 元素与工程缩放，减速，击杀增加元素。 |
| 幽魂魔杖 | 幸运缩放，弹射和击退，击杀增加幸运。 |
| 幽魂太刀 | 近战伤害与攻速缩放，快速单发挥击，击杀增加攻速。 |
| 幽魂弹弓 | 60% 远程伤害缩放；I 级自带一次弹射，击杀成长增加弹射伤害。 |
| 幽魂镰刀 | 近战伤害与暴击伤害加成缩放，击杀增加暴击伤害加成。 |

## 幽魂镰刀与虚影

幽魂镰刀每次命中增加共享虚影进度，四个品阶的增加值依次为 **3% / 6% / 9% / 12%**。进度满 100% 后获得对应镰刀的虚影储备，下一次攻击前消耗一次并召出附着在武器上的虚影。

镰刀本体的暴击伤害增益为 **50% / 60% / 70% / 80%**，虚影保留 **100% 暴击伤害增益**，并按同品阶保留 **50% / 60% / 70% / 80% 近战伤害**加成。虚影属性展示顺序为近战伤害在前、暴击伤害增益在后；两项属性都使用完整本地化。虚影携带来源武器的效果，命中、暴击和击杀仍归属来源武器。

镰刀虚影效果使用继承自 `Effect` 的 `value` 作为基础伤害，并使用效果资源的 `scaling_stats` 缩放，不使用独立的全局 `weapon.gd` 扩展。虚影挂在来源武器 Sprite 下，随武器移动、转向、挥动和缩放；对象池只复用已经结束的虚影，不限制同屏的实际虚影数量。

## 左侧计数栏

幽魂太刀的魂数、幽魂镰刀的虚影储备和共享虚影进度显示在 HUD 左侧的生命容器内，每个玩家一份。进入升级（属性选择）页面或宝箱选择页面时计数栏隐藏，避免与选择界面重叠；选项处理完毕、选择界面关闭后恢复显示。

隐藏由 [`upgrades_ui.gd`](../extensions/upgrades_ui.gd) 在 `show_options()` 与 `hide()` 时调用计数栏的 `mgep_set_hidden()` 完成。`ghost_counter_hud.gd` 只记录隐藏状态，不覆盖原有的“无计数行即隐藏”规则，也没有为此扩展其他全局脚本。

## 检查方法

复核时应确认 MGEP 的 `extra_starting_weapons` 恰好包含 74 个官方角色键，YzTato 的资源恰好包含 13 个 `character_yztato_` 键；所有非空武器 ID 必须已注册，数组内部不得重复。还应核对零武器槽、近远程限制、最低品阶以及 YzTato 未启用 MGEP 时的未知 ID 跳过行为。

资源解析、NCL 注册和实际游戏试玩属于不同层次的验证。静态检查能确认字典结构和引用关系，不能替代目标引擎版本中的完整资源导入、多人游戏、碰撞和数值平衡验证。
