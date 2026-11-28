# AUTOPLAY：自动游玩，生成对照用的按键脚本

2026-11-28。给另一台设备上的 AI 的任务说明。

## 目的

宿主（Linux / 网页移植版）已经用四份录像与原版逐条对照，全部一致：
- human-3：标题 → 第一关 → 结算；
- Marisa 故事模式前 41,472 帧；
- reimu-1；
- reimu-2：灵梦故事模式，打到结局。

接下来要覆盖还没录过的内容。这个任务是写一个**自动游玩程序（agent）**，让它在宿主上玩，产出按键脚本。按键脚本交回后，由本机在原版上回放得到基准，再和宿主对照（`notes/22-port-trace.md` 的"在宿主上录、在原版上对照"）。

**目标是覆盖面，不是打得好。** 死掉、续关、game over、菜单里来回走都有用。优先覆盖：

1. 其他可选角色的故事模式（魔理沙打到结局，以及其他角色）；
2. free battle；
3. 挑战模式；
4. 音乐室、说明书（manual）、设置（config、按键设置）；
5. 各种结局、staff roll、通关后的解锁画面；
6. 暂停菜单、返回标题、重新开始。

## 宿主提供的接口

agent 是一个 Squirrel 脚本，由宿主加载：

```bash
python3 -I tools/run_entry_probe.py --mode sdl --main --frames 60000 --timeout 7200 \
  --saves-from <起始存档目录> --autoplay tools/autoplay/<你的agent>.nut --record work/recordings/<名字>
```

**agent 的写法：**
- 宿主把 agent 编译后，以一张自己的表为 `this` 运行一次，之后每帧在游戏读按键之前调用 `frame(n)`。
- `n` 是帧号，与按键脚本的帧号相同。
- 返回值是这一帧按住的键，返回数组或 null（不按）。
- 键可以写名字：`"Z"`、`"X"`、`"C"`、字母、`"UP"`、`"DOWN"`、`"LEFT"`、`"RIGHT"`、`"ENTER"`、`"ESC"`、`"SPACE"`；也可以写 VK 码整数。
- 宿主键盘能读到的键只有字母、方向键、Enter、Backspace、Esc、Space。
- 例子见 `tools/autoplay/example_mash.nut`。

**agent 的运行方式：**
- 运行在游戏 VM 的一个独立线程上，通过根表 `::` 读游戏状态。
- 运行时 trace 关闭：它调用的原生函数不留记录、不占对象编号。
- 它返回的键代替键盘，窗口视为在前台。

**`--record DIR`：**
- 开始前把起始存档复制到 `DIR/saves/`，按键写进 `DIR/input.txt`。
- 按对照配置运行：时间、帧率、音频位置都按原版录制器的固定值，这样同一份按键在原版里走出同一个局面。
- 不加 `--show-window` 就不限速，约 200 帧/秒；画面照样渲染，需要能用 OpenGL 的桌面会话（`--headless` 没有 GL，跑不了）。

**`--saves-from DIR`：**
- 从这份 `save.dat` / `system.dat` 开始，复制到临时目录，不会写回原处。
- 用哪份存档决定开放了哪些角色和模式。可以指向自己游戏的存档目录：宿主只读取、复制，不会写回。不加这个选项时，宿主用 `work/entry-probe/userdata`。

**读游戏状态的线索：**
- 先在 `frame(1)` 里把根表打印出来，例如 `foreach (k, v in ::getroottable()) print(k + "\n");`。
- 标题脚本用到的：`::scene`（场景栈，`::scene.contents` 以场景名为键，如 `"talk"`、`"fader"`、`"menu_frame"`、`"manual"`、`"musicroom"`、`"config"`）。
- `::_vpad1`：虚拟手柄，`button1`..`button4`、`left`、`right` 等。
- 剧情对话里有 `::scene.contents["talk"]`。
- 关卡里的自机、敌人、弹幕在 gameobject 和脚本表里，需要自己摸索。

## agent 必须遵守的规则

agent 只能**看**，不能影响游戏，否则录下的按键在没有 agent 的回放里会走出别的局面。

- 不给游戏的表、实例赋值，不调用会改变游戏状态的函数：资源、音频、画布、`setposition` 之类。
- 不跨帧保存游戏对象的引用：每帧现读现用，否则会推迟对象释放。
- **不调用 `rand()` / `srand()`**：宿主里它们就是游戏自己的随机数流（原版的 MSVC rand）。要随机就自己写一个生成器，例子里有。
- 不依赖墙上时间、文件、环境变量。agent 每次运行必须给出同样的按键（确定性）。

**每份交付的录像都要过这项检查**：带 agent 跑一遍，再不带 agent 回放它录下的按键，两份 trace 必须逐条相同。

```bash
D=work/recordings/<名字>
python3 -I tools/run_entry_probe.py --mode sdl --main --frames <帧数> --timeout 7200 --saves-from <起始存档目录> \
  --autoplay tools/autoplay/<agent>.nut --record $D --trace $D/a.bin
python3 -I tools/run_entry_probe.py --mode sdl --main --frames <帧数> --timeout 7200 --replay $D/input.txt \
  --saves-from $D/saves --trace $D/b.bin
python3 -I tools/rectrace.py compare $D/a.bin $D/b.bin      # 应输出 identical
```

trace 文件很大（每 10 万帧约 3 GB），检查完就删掉，不要提交。`tools/autoplay/example_mash.nut` 跑 6,000 帧时这项检查是 identical（5,127,151 条）。

## 交付

- **agent 代码：** 放在 `tools/autoplay/`，可以有多个 agent，各管一种内容。不要改 `tools/probe_*.hpp`、`tools/entry_probe.cpp`、`tools/run_entry_probe.py`，那是本机一直在改的文件。接口不够用时（比如要更多的键、手柄、想读某个原生对象的状态），把需求写进本文件末尾的"接口需求"，由本机来加。
- **录像：** 每段一个目录 `recordings/<内容>-<序号>/`，例如 `recordings/free-battle-1/`。里面放：
  - `input.txt`；
  - `saves/`：`--record` 复制的起始存档，两个小文件，是玩家数据，不是游戏资源；
  - `README.md`：一两行，写覆盖了什么、帧数、用的哪个 agent 和哪份起始存档、上面那项检查的结果。
- 不要提交 trace、截图或任何从游戏数据导出的文件（仓库不能包含原版资源）。
- **分支：** 在 `autoplay` 分支上工作并推送到 `origin`，本机拉取后在原版上对照。对照发现的差异由本机修。

## 环境

需要能跑 Linux 宿主（`run_entry_probe.py --mode sdl`）：
- 32 位编译工具链；
- `work/vendor` 下的 SDL3、giflib、Squirrel；
- 用 `tools/extract.py` 从自己的游戏副本解出的 `work/extract`。

准备方法见 `HANDOFF.md`。Windows 上可以用 WSL2（WSLg 提供 OpenGL）。宿主会在运行时编译，第一次较慢。

## 接口需求

（由 agent 一方填写，本机实现后删掉对应条目。）
