# 神奈子、村纱 Normal 通关录像与模型（2026-12-02）

两份录像均完整通过第一话至第七话，零败北、零续关；正确结局、新增结局计数和 Normal 成绩均已检查，并通过 Windows 原版独立完整回放。

| 机体 | 完整录像 | 帧数 | 每 60 帧同步检查 | 文件大小 |
| --- | --- | ---: | ---: | ---: |
| 神奈子 | [kanako-normal-windows-live.rpy](replays/kanako-normal-windows-live.rpy) | 81,819 | 1,363 | 350,786 字节 |
| 村纱 | [murasa-normal-windows-live.rpy](replays/murasa-normal-windows-live.rpy) | 88,257 | 1,470 | 223,242 字节 |

上传前重新读取原始回放验收状态，核对全部同步检查、录像 SHA-256、录制与回放的最终存档，并重新执行完整故事与结局资格检查。验收详情见 [verification/](verification/)；游戏和播放器指纹见 [manifest.json](manifest.json)。本次没有重新运行游戏，也没有生成全量 trace。

`.rpy` 是从菜单至结局的连续输入录像，含必要初始数据和同步检查，可独立回放，不依赖训练机器的分段文件。它不是逐脚本调用的全量 trace，也不是游戏画面视频。需要支持容器格式 2、recorder 4 以及 `VBND` 压缩初始化块的播放器；不要删除回放必需块来缩小文件。

## 模型与实际获胜策略

- [神奈子模型](models/kanako/weights/)：整局模型第 11 代，31,456 个 Q 键；另附各关练习权重和保留的最佳策略。
- [村纱模型](models/murasa/weights/)：整局模型第 17 代，27,047 个 Q 键；另附各关练习权重、第一关的历史 v2 策略头和第二关的冻结 v3 策略头。
- [神奈子实际路线](models/kanako/recorded-route/route.json)包含 10 段原始控制器；[村纱实际路线](models/murasa/recorded-route/route.json)包含 13 段。每段记录真实接管边界、seed、epsilon、原始控制器及其源码哈希，并导出当时实际执行的 `AE_Q` 字面量。

模型是 **Q-learning 的 Q 表与访问计数**，不是神经网络权重。此处导出保留在旧训练目录中的已通关版本及其原始身份，未使用迁移后的新身份替换历史记录。`q` 和 `visits` 保持原值，省略经验缓存和原始训练日志；因此是权重快照，不是完整优化器检查点，不能直接覆盖训练器的 `model.json`。

当前模型包含录制后的学习更新，不能冒充录像当时的整套冻结权重。复现具体获胜路径时应查看 `recorded-route` 中的实际控制器；普通录像回放只需要 `.rpy`。训练接管使用已验证的输入前缀，没有通过写体力或跳关合成通关。

各机体的 `training-settings.json` 记录动作、状态、配置和模型身份所需的设置。[源码快照](models/training-source-snapshot.zip)保留调度修复前的匹配训练源码、历史冻结运行时、导航库和先前发布的依赖快照；逐文件哈希见 [training-source-manifest.json](models/training-source-manifest.json)。Windows 原版游戏和冻结 EXE/DLL 需自行配置，快照不保证用当前 C 源码重新编译能生成相同二进制。

[SHA256SUMS.json](SHA256SUMS.json)覆盖本目录其余文件。只上传紧凑 `.rpy`、模型权重、策略源码和小型验收元数据；大型 trace、游戏资源、EXE/DLL、构建缓存及经验缓冲均未上传。

此前的灵梦、魔理沙录像与模型见 [normal-native-20261201](../normal-native-20261201/)。
