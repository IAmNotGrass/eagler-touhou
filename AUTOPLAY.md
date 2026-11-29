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

运行 Linux 宿主（`run_entry_probe.py --mode sdl`）需要：
- 32 位编译工具链；
- `work/vendor` 下的 SDL3、giflib、Squirrel；
- 用 `tools/extract.py` 从自己的游戏副本解出的 `work/extract`。

准备方法见 `HANDOFF.md`。Windows 上可以用 WSL2（WSLg 提供 OpenGL）。宿主会在运行时编译，第一次较慢。

### 直接在 Windows 上录制和对照

也可以使用 Windows 上的 Chromium 和同一份 Wasm 宿主。构建与本地资源导入见 [浏览器宿主说明](notes/15-browser-title.md)。使用 `--assets none` 构建，把产物用本地 HTTP 服务打开，再由下面的命令导入自己安装的游戏文件。需要 Node.js、Playwright 和 Chromium。Playwright 如果装在别处，用 `--playwright` 指向包的 `index.mjs`，用 `--browser` 指向本机的 Chrome。

```powershell
# 在另一终端保持此服务运行
py -I tools/build_web_probe.py --assets none --work work/web-autoplay
py -m http.server 8176 --bind 127.0.0.1 --directory work/web-autoplay
```

```powershell
$common = @('--game', 'D:/Steam/steamapps/common/th175', '--frames', '3900', '--trace')
node tools/autoplay/run_web_autoplay.mjs @common --saves recordings/menus-1/saves --agent tools/autoplay/menu_tour.nut --out work/autoplay/menus-a
node tools/autoplay/run_web_autoplay.mjs @common --saves work/autoplay/menus-a/saves --input work/autoplay/menus-a/input.txt --out work/autoplay/menus-b
py -I tools/rectrace.py compare work/autoplay/menus-a/trace.bin work/autoplay/menus-b/trace.bin
```

`--out` 每次用新目录。用 `--agent` 录制时输出 `input.txt` 和起始存档副本。用 `--input` 回放时只用按键和起始存档。快速摸索路线时可以省略 `--trace`，验收时两遍都加上。在网页宿主中 `--speed 4` 最多每次提交推进四帧，游戏的对照时钟仍由宿主固定，默认按正常速度运行。

- `menu_tour.nut` 默认遍历设置和说明书。`--profile musicroom` 选择音乐室，进入前会检查所需的音频接口。
- `story_route.nut` 默认演示魔理沙的故事流程。`--profile kanako` 等角色名可换人，`--profile pause` 遍历暂停流程，`--profile challenge` 尝试启动挑战。角色与挑战都取决于起始存档。Linux 宿主可先在 agent 副本的首行加 `autoplay_profile <- "kanako";` 等配置，再用原有 `--autoplay` 加载。
- 已验收的样本和帧数见 [recordings](recordings/)。目前的严格对照在同一个 Wasm 宿主内完成。Windows 原版对照可直接使用各样本的按键与存档，参照 [原版录制流程](notes/22-port-trace.md#在宿主上录在原版上对照)。

### 自动练习

`train_web_autoplay.mjs` 每轮都从同一份起始存档运行。它改动指定帧区间内的移动、攻击、擦弹和吸水组合（默认键位为方向键、X、Z、C），读取故事事件、教程计数和战斗状态给尝试评分，再从表现更好的按键继续探索。训练可以从内置 agent、上轮的 `input.txt` 或已有的键盘录像起步。已有录像提供普通按键，游戏状态和同步结果由每次新运行重新计算。每次训练生成的按键和评分留在本地输出目录。

```powershell
$common = @('--game', 'D:/Steam/steamapps/common/th175', '--saves', 'recordings/story-marisa-1/saves')
node tools/autoplay/train_web_autoplay.mjs @common --seed-replay share/story-marisa-1/story-marisa-1.rpy --out work/autoplay/practice-marisa --frames 5100 --from 3920 --to 4233 --target tutorial:1 --trials 4 --seed 5
```

- `--from` 和 `--to` 限制允许改动的帧段（含起点）。`--seed-prefix N` 只保留种子在第 N 帧前的按键。从上一轮继续练习时，用 `--seed-input` 加载它输出的 `input.txt`，为新一轮指定输出目录和随机种子。
- 长路线可以用 `--focus N` 把变动集中在当前最佳路线卡住的附近，用 `--edits N` 让一次尝试可以改动多个动作段。
- 默认训练目标是当前角色的结局事件，例如 `ending/marisa`。`--target marisa_stage1` 可以先练进第一关，`--target tutorial:3` 可以先练教程计数。长路线宜按可实测的检查点推进。
- `history.json` 记录各次试跑与分数。训练结束后重新用获选的 agent 录制，再仅用按键回放一次，脚本 trace 必须逐条一致。改良路线达到指定目标且通过对照才导出到 `sample/`。其余已通过对照的最佳路线保留在 `best-partial/`。两者均附有 `result.json`，其中 `reachedTarget` 是本轮指定目标的结果。
- Windows 可以加 `--windows-recorder C:/录制器/th175rec.exe`。找到达标的改良路线后，它会从隔离的原版游戏副本生成 `original/sample.rpy`，再用原版回放核对同步检查，并保存原版与宿主的对照结果。也可对已有的 `sample/` 单独运行 `tools/autoplay/export_windows_sample.mjs`。安装目录和起始存档只用于读取。

### 减少倒地

`--defensive` 从 `--from` 指定的帧开始，按自机、敌人和附近弹体的位置与速度选动作。之前的输入保持一致，便于从同一个关卡比较路线。通关样本按倒地、续关、受击、失血和耗时排序。倒地以战斗中生命值降到零为准，续关计数也用于补计未采到零血的情况。`--max-knockdowns N` 可设硬上限，例如设为 0 时只有零倒地达标路线可进入 `sample/`。

`--collect-risk` 可在基线路线的日志里记录实际受击和预测弹道。`calibrate_dodge_gpu.mjs --observations <run.log> --out <model.json>` 使用 Chromium WebGPU 批量拟合闪避阈值，再用留出的帧评估。`--defensive --dodge-model <model.json>` 可以用该模型参加试跑。最终选路仍以实际通关和倒地计数为准。

## 接口需求

（由 agent 一方填写，本机实现后删掉对应条目。）

2026-11-29 已实现并与原版对照（第 22 篇第十二轮），原来的四条已删掉：

- 音乐室：`_audio_enable_analyze`、`_audio_get_freqamount`。对照运行里频谱固定为 −100.0（与录制器相同）；普通运行时 Linux 宿主按原版公式算，网页版返回 0。
- 按键设置：`_input_get_char`、`_input_get_devicename`（键盘 "Keyboard"，手柄 "XInput Device #N"），`_input_assign` 支持 2–4 号 pad，`_input_getstate` 改为现在按着的键数（与原版相同）。
- 暂停后重新开始：`_composition_hold_resourcecache`、`_composition_unhold_resourcecache`。
- 网页版声音到 256 个上限时停掉最早的音效，不再报错。

用 `menu_tour.nut`（默认和 `--profile musicroom`）、`story_route.nut --profile pause` 在宿主上录的三段（`recordings/menus-2`、`musicroom-1`、`pause-marisa-2`）与原版逐条一致，网页版 trace 与 Linux 宿主逐字节相同。agent 里"缺接口就跳过"的检查现在都会通过。

录像格式 2（`VBND`）：本机的录制器现在也写、也读这个块，编码与你的实现相同，你录的村纱 `.rpy` 可以直接回放（第 25 篇"实体边界"）。格式 1 的录像照样能放。

本次使用的起始存档尚未解锁「剛欲な挑戦」。当前原版资源的标题菜单也未发现可进入自由对战的入口。魔理沙通关、其他结局、staff roll 和通关解锁画面仍待录制。
