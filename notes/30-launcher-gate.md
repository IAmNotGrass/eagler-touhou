# 30 · 启动器验收（eagler-touhou `docs/adaptation/reconstruction.md`）

2026-12-04。eagler-touhou 的 [reconstruction.md](https://github.com/Ritosa2333/eagler-touhou/blob/main/docs/adaptation/reconstruction.md) 规定进入启动器适配前的门槛：底层用 SDL3 + GLES 3；按原版列全验收项；每项用 5 份未见的原版 Replay 在冻结的候选构建上一次通过；原版与候选都从正常入口直接播放同一个原始 Replay，逻辑和画面逐帧一致。本篇记录这些要求在 th175 上怎么落实、做到哪里。

| 要求 | 状态 |
| --- | --- |
| SDL3 + GLES 3 | 已符合（第 06、15 篇，下面"底层登记"） |
| 列全验收项 | 已列（下面"验收项"） |
| 正常入口直接播放原始 Replay | 宿主 `run_entry_probe.py --play`、原版 `th175rec.exe` 都直接读 `.th175r`（下面"直接播放"）；网页版的页面还不能选录像文件 |
| 逻辑逐帧一致 | 现有 28 份录像全部逐条一致（第 22 篇）；`--play` 直接播放 11 份 Windows 原版录像也逐条一致 |
| 画面逐帧一致 | 工具已有（下面"逐帧画面"）；饕餮第 8 关 22,932 帧里 21,935 帧相同（第 28 篇第十六轮），还没有做到每帧相同 |
| 每项 5 份未见 Replay | 没有：现有录像都已用于对照和修复，只能做回归样本；缺 Hard、第四难度、芙兰和饕餮 Normal 以上、挑战模式的原版录像 |

## 底层登记

| 项 | 桌面 | 网页 |
| --- | --- | --- |
| SDL | 3.4.16（Arch `lib32-sdl3-3.4.16`，32 位，`work/vendor/sdl3-32`，第 04 篇） | Emscripten 的 SDL3 port 3.4.2（`--use-port=sdl3`） |
| 渲染 API | SDL 的 GLES 2 渲染器（`opengles2`）上的 OpenGL ES 3.2 上下文，着色器 ESSL 3.20；本机 Mesa iris（Intel Arc） | WebGL 2（`-sMIN_WEBGL_VERSION=2 -sMAX_WEBGL_VERSION=2`），请求 GLES 3.0，ESSL 3.00 |
| 构建入口 | `python3 -I tools/run_entry_probe.py --mode sdl --build-only`：g++ `-m32 -O2 -msse2 -mfpmath=sse -ffp-contract=off`，Squirrel 3.1（`squirrel_as_original` 补丁）、FreeType 2.10.4、giflib 6.1.3；着色器运行前由 SPIRV-Cross 1.4.357 翻译（`probe_shaders.py`） | `tools/build_web_probe.py`（emsdk，`--use-port=sdl3 --use-port=vorbis`） |

接入点（`tools/entry_probe.cpp` 的帧循环，网页是 `browser_frame`，顺序相同）：

1. **逻辑帧**：每个渲染帧唤醒一次脚本主协程（`sq_wakeupvm`），即原版一次 `avs_pre_interactive`…`avs_post_interactive`。逻辑与显示频率无关：桌面窗口按 60 Hz 等待（`SDL_DelayNS`），隐藏窗口和 `--batch` 不等待，走的都是同一串帧；脚本看到的时间固定为 1000000 + 帧号 × 1000 / 60（第 21 篇的 clock）。
2. **输入采样**：唤醒之前 `update_input`：平时读 SDL 键盘、手柄（XInput、DirectInput 按原版 input.avs 的规则模拟，第 22 篇第二十轮）；回放时读录像的按键、精确按键读数、手柄状态和 DirectInput 结果（`probe_trace.hpp`）。
3. **呈现**：`composition.flush` 画上一逻辑帧排下的命令，`ProbeSDL::present`。第 r 个渲染帧画的是第 r − 1 逻辑帧的命令。
4. **音频**：每帧 `ProbeAudio::mix(800)`（48 kHz 立体声 float，800 帧 = 1/60 秒）交给 SDL 音频流（第 15 篇）。
5. **文件**：资源经挂载表读 `data.cga`/`data.cgb` 解出的文件（`run_entry_probe.py` 的 `mount_table`）；存档在 `--user-data`（`save.dat`、`system.dat`）；`--play` 时录像自带的起始存档写到 `<user-data>/playback/`，玩家自己的存档不读不写。

eagler-touhou `build.md` 里的 BUILD-01…06 是它自己仓库的工具链（`workspace.mjs`、`runtime-builds.json`），移进启动器时再按那边的格式登记；交付记录按 `record-template.md` 的字段（提交、构建、环境、操作、结果、附件）写。

## 验收项

原版没有道具或能力卡。按 reconstruction.md "机体和道具分别遍历"，列机体和与角色无关的系统选项：

| 类别 | 项 | 原版条件 |
| --- | --- | --- |
| 机体（7） | 灵梦、魔理沙、神奈子、村纱、依神姐妹、芙兰、饕餮 | 故事模式选人（`story_select.nut` 的 `charname_tbl`）；饕餮要先打出芙兰的 C 结局（`is_toutetsu_selectable = "flandreC" in ending_count`） |
| 难度（4） | Easy、Normal、Hard、第四难度 | 标题菜单（`title/difficulty.png` 四格，第四格未解锁时显示为"??????"） |
| 模式（3） | 故事、关卡练习、「強欲な挑戦」 | 练习在故事选关里；挑战要先用饕餮通关（第 22 篇第二十轮） |

标题菜单另有 MANUAL、MUSIC ROOM、CONFIG，不影响对局，不单列；它们的流程已在菜单截图组和 musicroom 录像里对照。`lib.screen.select_liquid_type` 是绘制用的液体样式，不是玩家选项（PLAN 原来把它列为选项，已更正）。

现有原版录像（全部已用过，只能做回归样本）覆盖：灵梦、魔理沙、神奈子、村纱、依神姐妹的 Easy 和 Normal，芙兰 Easy，饕餮故事（到第 8 关）和第 8 关练习。没有 Hard、第四难度、芙兰和饕餮的 Normal 以上、挑战模式（只有宿主录的 `ap-challenge-1`）。

**原版 Replay 是什么**：th175 原版不能存录像。这里的"原版 Replay"是录像 mod（第 25 篇）在原版上录的 `.th175r`：按键、手柄、窗口焦点、环境结果流、起始存档、vspace 实体边界，加每 60 帧一个同步哈希。这个定义已与 eagler-touhou 维护方说明。

## 直接播放

两边都从正常入口直接读同一个 `.th175r`，不再转换：

- **原版**：`th175rec.exe 录像.th175r`（Linux 下 `run_recorder.py --play`）。对照时另加 `--liquid-frame-sync`（autoplay 交来的录像都是开着它录的，不带液体结果流）和下面的 `--render-sync --frame-hashes`。
- **宿主**：`python3 -I tools/run_entry_probe.py --play 录像.th175r`（`--batch` 不弹窗口、不按 60 Hz 等待，`--trace`、`--frame-hashes` 照常可加）。`tools/probe_replay.hpp` 读录像：先核对 `game.exe`、`data.cga`、`data.cgb` 的大小和 SHA-256 与本机游戏目录一致（启动器在 Python 里核对，哈希按大小和修改时间缓存在 `work/game-hashes.json`），再按 th175rec.exe 回放时的规则送回按键（`KEYS`、`KRAW`）、手柄（`PADS`）、DirectInput（`DINP`）和结果流（`STRM`；液体结果流在录像里有就送回，没有就由宿主的求解器回答，与原版开 `--liquid-frame-sync` 时相同），起始存档写到 `<user-data>/playback/`，`VBND` 的实体边界交给 vspace（与 `--vspace-memory` 相同）。只有哈希没有内嵌存档的录像、固定规则少于 0x3F 的录像拒绝播放。宿主不核对 `SYNC`：同步哈希按原版原生函数的模块地址编号，宿主没有这张表；逻辑一致改由完整 trace 逐条比较。

验证（`work/autoplay-in/play_all.sh`）：11 份 Windows 原版录像用 `--play` 直接播放，与各自的原版基准 trace 严格比较全部一致，条数与原来转换成按键脚本的回放相同（饕餮第 8 关 40,478,200 条……饕餮最远 184,098,488 条），包括不带 `VBND` 的芙兰 Easy。损坏的、版本不同的、内嵌存档被改的、只有存档哈希的录像都在启动前拒绝。

## 逐帧画面

### 原版的画面本来不逐帧确定

game.exe 的 `AVS::GameLoop`（构造 00417b80，`Run` 00418630）开两个线程：

- 逻辑线程（00417e30）按 60 Hz 的定时器（00419910）跑逻辑帧：到点就在定时器里把该跑的帧连着跑完（落后时一次跑好几帧），这期间一直拿着循环的互斥锁；然后如果上一趟绘制已经结束，就唤醒渲染线程。定时器读 `timeGetTime`（`AVS::Time` 的 +0xc，00417ad0）。
- 渲染线程（00418250）被唤醒后拿互斥锁调各模块的 `avs_pre_render`（composition 在这里取走已发布的画布），放开锁，再调 `avs_render`、`avs_post_render`；graphics_dx11 的另一个线程随后 Present。

所以渲染线程画的是最近一次发布的内容，逻辑线程可能已经领先好几帧，游戏线程直接改的纹理（dynamictexture 的波纹）比命令新，落后时还会整帧不画（第 28 篇"截图时机"）。原版自己两次运行的截图就可能不同。

### 渲染同步（录制器 `--render-sync`）

让原版每个逻辑帧恰好画一次、画完再走下一帧：逻辑帧 f 的 `avs_post_interactive` 之后，逻辑线程的 `timeGetTime` 停住，直到画 f 的那一趟 Present 返回。定时器看不到新的到点帧，逻辑循环照常反复放开互斥锁，渲染线程得以拿锁画这一趟。不能直接让逻辑线程等：它在帧里和轮询时间时都拿着互斥锁，等它就把渲染也卡住了（第一版这样做，每帧都等满超时）。

细节（`tools/recorder/recorder.c` 的 `render_sync_clock`、`logic_clock`）：

- 停住的时间不计入：逻辑时钟只按两次读之间的真实时间（乘 `--speed`）从上次给出的值往前走，停住时不走，所以放开后不会跳。
- 一帧的逻辑在跑时，时钟最多走到这一帧开始后 17 ms：下一帧在 16.7 ms 内到点（帧不会早于到点开始），再下一帧不会；加载这类很慢的帧不会让后面的帧积压。
- 两帧之间每次读最多走 12 ms：定时器靠轮询发现到点，步长小于一帧，越过一个到点时刻但不会越过两个，即使 `--speed 8`（真实的 2 ms 就是一整帧）唤醒晚了，或者定时器在落后太多时自己重置后要等好几帧。
- 画这一趟算"画完"要等 Present 返回，不是进入 Present：渲染线程在 Present 返回之后才把这一趟标为结束，逻辑线程只在上一趟结束时才唤醒渲染。曾经在进入 Present 时就放开，下一帧的逻辑偶尔赶在这之间结束，那一帧就没有人画，时钟又停着，只能等满 1 秒超时。
- 启动时的加载帧（第 1–10 帧渲染还没开始，第 12–16 帧是定时器加载后一次补跑的几帧）没有画面，原版任何一次运行都不画它们；之后每一帧都恰好画一次。
- 超时 1 秒（渲染开始前 0.1 秒），超时的帧记进 recorder.log。

### 帧哈希

原版 `--frame-hashes`（要 `--render-sync`）在每次 Present 之前读回后备缓冲，写 `frame-hashes.txt`："<逻辑帧> <哈希>"，哈希是 MurmurHash3 x86_32 在种子 0 和 0x9747b28c 下对每个像素一个 u32（R | G << 8 | B << 16，忽略 alpha，逐行从上到下）的结果。读回用缓存的 staging 纹理和 16 字节的流式读取（SSE4.1 `MOVNTDQA`）：映射出来的显存是写合并的，逐字节读每帧要 150 ms，流式读取 5 ms。宿主 `--frame-hashes FILE` 在每个渲染帧 present 之前用同样的算法写同样的行（第 r 个渲染帧记为第 r − 1 逻辑帧）。`tools/frame_hashes.py compare 原版 宿主` 按逻辑帧比较，报告相同、不同、某一边缺的帧和第一处不同。

验证：

- 原版逐帧确定：饕餮第 8 关前 3,000 帧，1 倍速、8 倍速、带截图（截图附近降到 1 倍速）的几次运行，同一帧的哈希全部相同（2,980 帧），每帧恰好一次，没有超时。
- 两边的哈希算法一致：原版 `frame-000100.cap`、宿主 `frame-000101.png` 用 Python 按同一算法算出的值与各自 `frame-hashes` 里的相同。
- 速度：原版 8 倍速约 70 帧/秒（读回和哈希每帧约 15 ms）；宿主的读回改成异步（两个 pixel pack buffer 轮换，读这一帧、映射上一帧，`ProbeGL::hash_window_async`）之后约 170 帧/秒，原来同步读回约 35 帧/秒，两种读回的哈希逐帧相同。

第一份全程逐帧结果（`work/autoplay-in/frame_compare.sh`，饕餮第 8 关练习 22,948 帧）：原版画了第 11 帧和第 17–22,947 帧，共 22,932 帧，没有超时，同步检查 382/382；宿主 11,289 帧相同、11,643 帧不同，第一处不同是第 11 帧（第一帧画面）。不同的帧分成 1,593 段，多是短段，与以前截图统计里大量"零散 ±1"的那几类相符（第 28 篇末），要逐帧截图分类。比较工具把原版启动时没有画面的第 12–16 帧列为"原版缺"，这几帧原版任何一次运行都不画。

点采样的坐标截断改对之后（第 28 篇第十六轮），同一份录像 21,935 帧相同、997 帧不同，没有一帧变差；剩下的抽查全是 ±1 的零散像素，另有关卡标题的线段圆和第 14,614 帧的光柱两类。灵梦 Normal 全程（73,351 帧）：原版画了 73,329 帧（启动的 5 帧之外，有 6 帧因为同时在跑别的任务超时没画），宿主 71,903 帧相同（98.1%）、1,426 帧不同；神奈子 Normal 全程（81,819 帧）：原版画了 81,798 帧，宿主 80,044 帧相同（97.9%）、1,754 帧不同。

## 下一步

1. 画面：按逐帧哈希找出不同的帧，用截图和逐条绘制对照修（PLAN 的 A）。以前每 600 帧截一张、允许错开几帧，现在每一帧都有确定的原版画面，"波纹领先""偶然截到旧画面"这两类在渲染同步下不再出现，要重新统计。
2. 样本：冻结候选构建（提交 SHA、二进制哈希）后，为每项登记 5 份新的原版录像（录像 SHA-256、覆盖的验收项、此前未用过），按登记顺序各跑一次原版和宿主，保存比较帧数、逻辑报告和画面比较结果。新录像需要在原版上录（autoplay 分支或真人），开 `--liquid-frame-sync`。
3. 网页版的页面加选择 `.th175r` 的入口（C++ 已经能读）。
