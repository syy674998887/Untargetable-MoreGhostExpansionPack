# Agent Note: 全角色幽魂初始武器选项

Status: implemented

## Problem

现有幽魂武器已注册，原版和 DLC 角色需要逐角色匹配的初始选项。YzTato 的幽魂初始武器选项原先放在本 Mod 的字典中，Fantasy 与 Dbear-Capybara 也曾由本 Mod 代为登记，导致第三方角色的开局配置归属不清。

## Decision

在 [NewContentData.tres](../../../../NewContentData.tres) 的 `extra_starting_weapons` 只配置 74 个官方角色键；72 个角色增加现有幽魂武器选项，公牛和驯兽师因原生禁止武器显式留空。以官方内容集角色清单划分 50/14/10，沿用国王、骑士、矮人、水手 II 级开局，其余 I 级。

YzTato 的 13 个角色键迁移到 [Yoko-YzTato/NewContentData.tres](../../../../../Yoko-YzTato/NewContentData.tres) 的 `extra_starting_weapons`。11 个角色获得 I 级备选，炸弹人和牛头怪物因零武器槽显式留空；狂信徒的电击枪、扳手、魔杖和其余选项均由 YzTato 内容集登记。条目只保存字符串武器 ID，Yoko-NewContentLoader 会在 MoreGhostExpansionPack 未启用时跳过未知 ID，因此不形成资源加载依赖。旋转剑刃不按普通三连刺解释，剑阵使用当前武器伤害，气剑保留伤害超过 20 的触发条件。

Fantasy 的 17 个角色和 Dbear-Capybara 的 37 个唯一角色 ID 不再由 MoreGhostExpansionPack 登记。它们的初始武器配置归各自内容集维护，避免本 Mod 承担第三方角色的生命周期和规则变化。

使用 NCL 现有字符串 ID 查询和内容集过滤机制；不增加运行时扩展，不修改原版或 NCL。逐角色依据、武器机制、无法完全匹配的套装奖励与特殊限制记录在 [配置说明](../../../../docs/STARTING_WEAPONS.zh-CN.md)。

后续新增幽魂太刀（`weapon_mgep_ghost_katana`，近战、刀剑 + 幽魂套装，近战伤害与攻速缩放、击杀加攻速）后，为攻速或近战核心的角色追加该选项：官方角色为角斗士、狂人、士兵、病人、吸血鬼、骑士（II 级），以及本就覆盖全部幽魂武器族的幽灵；YzTato 为棒球手、剑舞者、剑仙。YzTato 可选总数因此由 22 变为 25。

## Alternatives considered

- 修改原角色 `starting_weapons`：直接，但违反本任务的资源边界，且容易与其他 Mod 冲突。
- 给每个角色添加全部幽魂武器：覆盖简单，但抹平角色差异，并带来等级、近远程、构筑物和负属性冲突。
- 仅迁移狂信徒的三个旧选项：可以解除直接资源依赖，但不能满足全部 YzTato 角色按特质增加选项的要求；因此迁移完整的 13 个 YzTato 键，同时为无武器角色保留空数组。
- 继续由 MoreGhostExpansionPack 登记 Fantasy 或 Dbear-Capybara：实现集中，但第三方角色的配置归属和发布节奏耦合；因此删除这两组条目。
- 为缺少徒手、医疗、舰船或精准近战的角色新增幽魂武器：可以更完整匹配，但超出使用现有武器的范围；采用明确记录代价的现有替代。

## Consequences

额外数组表示可选项，不是同时发放装备。禁用 Mod 内容集时沿用 NCL 的隐藏逻辑。斗士、医生、水手、潜水员的选项不是完整套装替代；三叉戟增加敌人数、骑枪静止惩罚和火箭筒概率爆炸均保留。

旧记录中的 `tools/validate_starting_weapons.mjs` 当前未包含在仓库中，移除失效链接。本次验证 MGEP 保留 74 个官方角色键，YzTato 拥有 13 个自身角色键，所有非空武器 ID 均来自已注册的幽魂武器，角色数组无重复，零槽角色保留空数组。静态检查不替代资源导入或游戏内验证。

历史上仅含 74 个官方角色的版本记录过 Godot 3.6 隔离运行 346 项检查、0 失败，临时 GDScript 静态检查 0 错误、0 警告，以及原版角色和内容集 1,296 个文件的前后 SHA-256 一致。该运行以占位依赖隔离资源、注册列表和排序，不覆盖本次 YzTato 扩展；本次未运行 Godot 或完整游戏。环境边界详见配置说明，不能将历史证据当作本次实战或平衡测试。
