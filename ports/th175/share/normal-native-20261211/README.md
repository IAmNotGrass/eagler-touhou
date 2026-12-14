# 芙兰与尤魔 Normal 通关录像及当前模型

两份录像均在 Windows 原版中连续完成全部故事章节、结局与成绩保存，零倒地、零续关；无 AI 控制的完整独立回放全部通过，规范化最终存档一致。

| 机体 | 完整录像 | 帧数 | 字节 | 同步检查 |
|---|---|---:|---:|---:|
| 芙兰朵露 | [flandre-normal-windows-live.rpy](replays/flandre-normal-windows-live.rpy) | 67,696 | 260,343 | 1,128 |
| 饕餮尤魔 | [toutetu-normal-windows-live.rpy](replays/toutetu-normal-windows-live.rpy) | 119,345 | 477,535 | 1,989 |

同步检查间隔为 60 帧，并非完整脚本 trace 的逐帧逐字段比较。芙兰的完整剧情入口由原版保存 Normal 成绩与新增通关计数，原版不写时间排名；验收要求全部六关及结局 B，并额外核验新增通关计数。尤魔八关、正确结局及新 Normal 成绩和时间排名均已核验。校验摘要及哈希位于 `manifest.json`。

使用本仓库 Windows replay mod 启动器的 `--play` 参数加载 `.rpy`，游戏构建必须匹配录像内的标识。录像包含回放所需初始存档；不要用当前模型重新运行来代替读取录像。

`models/<role>/practice/stage-*/` 是各章的当前权重及保留的覆盖策略；尤魔另有 `models/toutetu/campaign/model.json`。芙兰本次从各段策略建立完整连续录像，没有单独的 campaign 权重文件，保留实际存在的章节权重。两角色共 27 份权重文件，保留完整精度的 Q、访问计数、代次、身份及已有策略哈希。原始模型文件的 SHA-256、来源相对路径及导出哈希逐份列入清单。

`model.json` 为录制完成后的当前学习权重；`coverage-policy.json` 为采样时的策略快照。第七关尤魔的旧覆盖快照明确标记 `historicalRuntimeOnly`，只对应历史运行时。`legacy-model.json` 配合历史运行时使用。录像由各段策略产生的连续输入接续生成；本次完整回放验收的是录像，单一当前模型的整局稳定通关率尚未验收。

`training-source-snapshot.zip` 附带匹配当前权重的源码、历史冻结运行时及导航库；源码清单见 `training-source-manifest.json`。它不包含测试目录、测试产物、游戏资源或二进制。`training-settings.json` 保留实际训练参数，本机路径替换为配置占位符。完整训练恢复仍需本地保留的经验、去重记录、录像前缀、调度状态和原版环境。

此前其他五机体的 Normal 完整录像见 `../normal-native-20261201/`、`../normal-native-20261202/`、`../normal-native-20261203/`。较早的全部机体权重快照保留在 `../autoplay-models-20261211/`，本目录是芙兰与尤魔本轮完成后的更新。

本次训练已结束。测试日志、诊断录像、经验缓冲、独立回放过程文件、trace、游戏数据及大文件留在本地。`SHA256SUMS.json` 覆盖本目录其余全部文件。
