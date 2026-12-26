# 《余烬交锋｜Clash Roguelike》Agent 必读协作指引

> **[!IMPORTANT] 必读要求（Mandatory Reading）**  
> 任何 Agent 或开发者在接手本仓库、审查代码或修改功能前，**必须先阅读以下压缩代码全景文档**：  
> 👉 **[`docs/代码速查/代码全景与模块指南.md`](docs/代码速查/代码全景与模块指南.md)**  
> 该文档将项目 GDScript 浓缩为直观的数据流图、模块职责表、关键数据结构与测试护栏，人类与 Agent 均可在 3 分钟内掌握全局，避免盲目扫盘。

---

## 1. 快速上手三步走

1. **先读架构速查**：阅读 [`docs/代码速查/代码全景与模块指南.md`](docs/代码速查/代码全景与模块指南.md)，定位你要修改的模块文件。
2. **检查工作区状态**：运行 `git status --short --branch`，确认当前是否有并行开发的未提交文件（例如角色脚本、插图资源或文档），切勿覆盖他人或并行子 Agent 的改动。
3. **遵守美术与测试护栏**：
   - **视觉一致性与卡牌化战斗 UI**：所有 UI 统一遵循 `battle-demo/scripts/map_visuals.gd`（`ForestMapVisuals`）三套光照色板 `Light { DAY, MOON, EMBER }`（默认晨曦阳光林野：胡桃木 `#33261a` + 黄铜金 `#d6a447` + 羊皮纸 `#f6edd8`；月下星猎：深海蓝灰 `#1b2f4a` + 冰银蓝 `#a2e6ef`；烬火黄昏：赤铜暗褐 + 琥珀金 `#ffb958`），禁用系统 OS Emoji 与刺眼白底块。战斗界面保持**高占比舞台（`1380×500`、`fx_layer` 加色混合 29 张特效 + 拼点聚光灯 + 悬停瞄准弧与飞牌彗尾）+ 竖版扇形绘本卡牌（`card_view.gd` / `role_hand.gd`）+ 右侧战术操作坞（`准备交锋` > `共有辅助槽` > `自动安排`）+ 默认折叠的手动下拉选择器**；10 件战术消耗品透明插图存放于 `battle-demo/art/items/` 并经 `RelicSystem.get_item_art()` 引用；42 条分层 WAV 音效存放于 `battle-demo/audio/` 并经 `synth_audio.gd` 播发。
   - **逻辑与视图分离**：战斗规则（含 11 位角色机制、弱点破防/碎甲大失衡、拼刀势能链与 Phase 0 共有辅助槽）只进 `battle_rules.gd` 及 `scripts/characters/`，自动安排只进 `auto_planner.gd`，探索与追猎状态只进 `forest_run.gd` / `hunt_run.gd`，UI 脚本只消费状态快照与事件。
   - **测试不破损**：修改 `battle_setup.gd`、`exploration_map.gd`、`planning_ui.gd`、`battle_stage.gd` 或 `card_view.gd` 时，必须保留自动化测试（含 `tests/test_battle_setup.gd`、`tests/test_expansion_ui.gd`、`tests/test_visual_combat_feedback.gd`、`tests/test_hunt.gd`）所依赖的节点名（如 `%ClearLineup`）、文本契约（如 `共有辅助槽 · 空`、`我方拼点正面率 X%`）与属性/信号引用（如 `support_slot_button`、`momentum_panel`、`ally_target_picker`、`card_dropped_on_slot`、`card_dropped_on_enemy`、`play_card_commit_fx`）。

---

## 2. 核心路径导航

| 目录 / 文件 | 说明 |
| :--- | :--- |
| [`docs/代码速查/代码全景与模块指南.md`](docs/代码速查/代码全景与模块指南.md) | **【必读】** 架构、核心脚本、角色机制、数据结构与改动导航 |
| [核心脚本定位](docs/代码速查/核心脚本定位.md) | 通过文件和函数签名定位本轮常用入口 |
| [五层远征与敌方强化](docs/代码速查/代码全景与模块指南.md#五层远征与敌方强化) | 第 1～4 层选择规则、战斗数值传参和第 5 层通关接点 |
| [拼点概率与探索奖励](docs/代码速查/代码全景与模块指南.md#拼点概率与探索奖励) | 正面率、节点与战后奖励入口，含命运石之门和全队强化方案 |
| [`battle-demo/project.godot`](battle-demo/project.godot) | Godot 4.7.2 主工程配置（主场景入口为 `res://battle_setup.tscn`） |
| [`battle-demo/scripts/`](battle-demo/scripts/) | 全部核心 GDScript 源码（探索、战斗、UI、视觉、音频与 `characters/` 8 名进阶角色模块，含最新 `minghe.gd`） |
| [`battle-demo/art/items/`](battle-demo/art/items/) | 10 件战术消耗品手绘厚涂透明插图（探索顶栏、详情弹窗与战斗道具栏共用） |
| [`battle-demo/art/fx/`](battle-demo/art/fx/) & [`battle-demo/audio/`](battle-demo/audio/) | 29 张加色混合战斗特效贴图（`fx_layer`）与 42 条分层 WAV 音效（`synth_audio.gd`）；注意 `.gitignore` 可能排除 `art/` 新子目录，打包导出前请核对导入完整 |
| [`battle-demo/tests/`](battle-demo/tests/) | 自动化回归测试脚本（**41 个** `test_*.gd`：37 个无头单进程 + 3 个 `_render.gd` 视口 + 1 个双进程联机，另支持 `-- --planning-smoke` 窗口冒烟） |
| [`asset/素材清单.md`](asset/素材清单.md) | 战斗特效（`fx/`）、音效（`sfx/`）与第三方开源参考清单 |
| [`asset/背景音乐计划.md`](asset/背景音乐计划.md) | 暗潮风格分层 BGM 规划方案 |
| [`idea/`](idea/) | 待讨论与扩展的设计想法（如阵容组合 Buff、界面演进） |

---

## 3. 并行开发与验证约定

- **地图与平衡验证**：行商每层保底一处，在第 2～5 层同时相邻两个首领入口。保留首座命运门的 2～3 步安全距离，以及第 4、5 层行商西侧的额外战前命运门。涉及战斗或节点强度时，沿用标准远征开局配置，分别报告单场、五层远征及阵容差异。
- **并行开发切分**：不同子 Agent 并行工作时，应按「主界面与联机大厅（`battle_setup.gd`）」、「角色与羁绊规则（`battle_rules.gd` + `characters/`）」、「探索事件与遗物扩展（`forest_run.gd` + `relic_system.gd`）」解耦分工。
- **验证命令**：每次完成阶段性代码更新后，使用 `.\.tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe --headless --path battle-demo --script "tests/test_xxx.gd"` 进行回归校验，确保前面功能 100% 完整。
