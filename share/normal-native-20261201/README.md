# 灵梦、魔理沙 Normal 通关录像与模型（2026-12-01）

两份录像均通过完整故事、结局与新成绩检查，以及 Windows 原版独立完整回放。实际都是零败北、零续关。

| 机体 | 完整录像 | 帧数 | 每 60 帧同步检查 | 文件大小 |
| --- | --- | ---: | ---: | ---: |
| 灵梦 | [reimu-normal-windows-live.rpy](replays/reimu-normal-windows-live.rpy) | 73,351 | 1,222 | 176,279 字节 |
| 魔理沙 | [marisa-normal-windows-live.rpy](replays/marisa-normal-windows-live.rpy) | 69,175 | 1,152 | 231,532 字节 |

两人都完整通过第一话至第六话。上传前重新核对了录像 SHA-256、全部同步检查的原始验收文件、录制/回放最终存档，以及完整故事的资格检查。具体证据见 [verification/](verification/) 和 [manifest.json](manifest.json)。这里的同步检查不是逐脚本调用的全量 trace。

录像从原版菜单的第一话开始，使用已完成操作练习的私有存档；原版 `is_start_from_beginning` 和 `is_perfect_game` 标志均为 true。最终 `.rpy` 包含从标题到结局的连续输入与必要的初始数据，可独立回放，不依赖训练机器上的分段录像。

## 当前模型权重

这是按机体、关卡隔离的 **Q-learning Q 表和访问计数**，不是神经网络权重。

- [灵梦权重](models/reimu/weights/)：当前整局模型为 [campaign/model.json](models/reimu/weights/campaign/model.json)，第 7 代，22,621 个 Q 键。
- [魔理沙权重](models/marisa/weights/)：当前整局模型为 [campaign/model.json](models/marisa/weights/campaign/model.json)，第 6 代，16,367 个 Q 键。
- 每个机体另附其各关练习模型、保留的最佳策略，以及第一关实际使用的历史冻结策略头。灵梦第一关是 `frozen-model.json`，魔理沙第一关是 `legacy-model.json`；应配套使用源码快照中的对应冻结运行时。

`q`、`visits`、模型代数及学习统计从本机已通关机体的当前模型原样导出，保留来源文件的字节 SHA-256 和版本身份。没有重新训练、重排或截断 Q 表。权重包省略经验缓存和原始训练日志，因此属于 **权重快照**，不是完整优化器检查点。

继续训练时，应使用匹配运行时初始化一个新模型，再导入 `q`/`visits`，保留新模型的首次独立回放准入。权重 JSON 的导出 schema 不是训练器完整 `model.json` 的 schema，不能直接覆盖正在运行的训练状态文件。游戏指纹、状态编码、动作语义、导航库和搜索配置需要匹配；各机体的 [training-settings.json](models/reimu/training-settings.json) 记录了配置和身份。

## 对应录像实际执行的策略

当前模型包含录制之后的学习更新，不能把它当成整份录像最初使用的一套冻结权重。为便于复现，还附了实际获胜路径中每一段的原始输入控制器及其初始 Q 字面量：

- [灵梦路径](models/reimu/recorded-route/route.json)：7 段控制器，含第六话的一个中途接管点。
- [魔理沙路径](models/marisa/recorded-route/route.json)：6 段控制器。

路径 JSON 记录父节点、原生验证接管边界、seed、epsilon、检查点、运行时类别和源码哈希。对应 `.nut` 为该段当时实际执行的原始字节；同名 JSON 的 `q` 从源码内 `AE_Q` 提取，保持生成时的有效数字精度。部分录制段的 `AE_Q` 确实为空，此时使用默认动作与记录的探索参数；这里保留实际运行值，不用录制后的非空 Q 表替换历史快照。

训练接管先从头重放并验证前缀，再输入新按键；没有通过写体力或跳过故事关卡合成通关。最终主录像已经保存了整条连续输入，不需要把这些控制器用于普通回放。

## 源码、播放器与校验

[训练源码快照](models/training-source-snapshot.zip) 包含当前训练/输入接口源码、冻结 v2/v3 策略运行时和使用的导航库；逐文件哈希见 [training-source-manifest.json](models/training-source-manifest.json)。机器路径和 Windows 原版游戏、录制器构建仍需自行配置。快照用于审阅和接手，不代表拿当前修改中的 C 源码重新编译，就一定得到当时验收的冻结 DLL。

录像使用容器格式 2、recorder 4，需要支持 `VBND` 压缩初始化块的播放器。验收用 EXE/DLL 及原版游戏指纹均列在 manifest 中。不要删除回放必需块来进一步缩小录像。

[SHA256SUMS.json](SHA256SUMS.json) 覆盖本目录其他文件的完整字节。本目录保留紧凑 `.rpy`、权重、策略源码和小型验收元数据；大型 trace、游戏资源、EXE/DLL、构建缓存和经验缓冲均留在本地。
