# 暂停时的自动游玩录像与模型（2026-11-30）

训练 goal 已按用户要求暂停。这里补充依神姐妹、神奈子的完整 Easy 通关样本，以及饕餮尤魔推进最远的连续故事录像和模型快照。此前的[芙兰朵露、村纱通关录像](../easy-native-20261129/)继续保留。

| 机体 | 录像 | 实际结果 | 帧数 | 每60帧同步检查 |
| --- | --- | --- | ---: | ---: |
| 依神姐妹 | [完整 Easy](replays/yorigami_js-easy-windows-live.rpy) | 连续7关、结局及新成绩；1次败北 | 95,072 | 1,584 |
| 神奈子 | [完整 Easy](replays/kanako-easy-windows-live.rpy) | 连续7关、结局及新成绩；1次败北 | 92,143 | 1,535 |
| 饕餮尤魔 | [最远连续录像，未通关](replays/toutetu-easy-furthest-incomplete.rpy) | 连续通过1–7关，到第8关内部phase4（从0计数）失败；整局2次败北 | 123,169 | 2,052 |

饕餮这份录像没有通关，不满足原先“整局最多一次败北”的目标。选择依据是完整故事中的实际推进位置，不能把只打第8关的练习胜利冒充整局通关。它使用当时的历史组合策略；后续分段学习的最新Q表另行保存，未宣称由最新权重重新生成了同一录像。

上传前已独立完整回放这三份 `.rpy`，全部同步点均通过，实际最终存档规范化后相同。验收数字、原版游戏指纹及SHA-256见 [manifest.json](manifest.json) 与 [verification/](verification/)。完整回放运行全部游戏帧；每60帧的哈希检查不等于逐帧、逐脚本调用的全量trace。

## 模型文件

模型以分机体、分阶段的Q表、访问计数和Squirrel策略源码保存。

- [依神姐妹](models/yorigami_js/)及[神奈子](models/kanako/)：`latest-q.json` 是最后提交的训练权重；`recorded-initial-q.json` 和 `recorded-policy.nut` 保留实际获胜那次运行的初始Q、seed、epsilon及完整策略。
- [饕餮尤魔](models/toutetu/)：`furthest-recorded-policy.nut` 和 `furthest-initial-components.json` 对应上面的最远连续录像；`latest-phase1-q.json`、`latest-phase2-q.json` 是暂停时第8关两个分段的最新训练快照。第一个分段已得到70HP到达phase2的样本，第二个分段最好50HP到达phase3，均不代表完整第8关通关。
- `*-recorded-policy.nut` 对应一个固定原生输入控制器；`latest-*-q.json` 会包含之后的离线学习更新。应使用录制策略的初始Q/seed/epsilon复现该次策略，不能把latest权重当作该录像的原始模型。
- 各 `checkpoints/*.rpy` 供原来的接管帧使用。其中饕餮的phase前缀只含第8关练习；`continuous-through-stage7.rpy` 才是通过前七关的连续故事前缀。它们的名字、接管边界和虚拟时钟写在模型JSON中。另附 `stage8-practice-win.rpy`：它只打第8关，零败北通过该关（22,948帧、382项同步检查），用于后半关行为对照，不计整局通关。

饕餮phase1最后提交81份/6代，phase2最后提交97份/7代。用户要求停止时的最后一批未计入权重；没有把未完成学习的样本算作训练进度。

## 代码与运行环境

[训练源代码快照](models/training-source-snapshot.zip)附带当时的策略、采样、Q学习、并行池和原生接口源码；逐文件哈希见 [training-source-manifest.json](models/training-source-manifest.json)。源代码快照包含历史试验版本，使用时按模型的sourceSchema和上述阶段说明选择。它是审阅/接手资料；本机原版游戏、Windows原生录制器、编译工具和数据根路径仍需自行准备或重新配置。

所有主录像均为格式2，需支持`VBND`压缩初始化块的th175rec播放器；已验证的DLL指纹列在manifest中。不要删除`VBND`或其他回放必需块来缩小文件。仓库只附紧凑`.rpy`、模型和小型验收元数据；原版游戏资源、EXE/DLL、全量trace、构建缓存不在此目录。
