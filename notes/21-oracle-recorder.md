# 21 · 原版录制器与确定性对照（oracle）

2026-11-25。th175 原版没有录像功能，行为对照缺少基准。本篇做了一个外部录制器：在 Proton 下运行未修改的原版，记录脚本与原生函数之间的全部数据往来，并把所有会影响脚本的不确定来源固定下来。**同样的输入跑两次，脚本可见的记录逐条一致**，包括进入教程关后的碰撞、液体和对象生成。

思路与 th075 的录像格式相同：th075 原版录像把输入、每次随机数结果、计时器和事件分别记成流，回放时按顺序取回。th175 的游戏逻辑全是原版字节码，不确定性只能经由原生函数和引擎对 VM 的写入进入，所以在这一层固定和记录即可。

## 组成

| 文件 | 作用 |
| --- | --- |
| `tools/recorder/launcher.c` | `th175rec.exe`：挂起创建 `game.exe`，入口点写入 `jmp $` 等加载器完成，远程线程注入 DLL，恢复原两字节后放行 |
| `tools/recorder/recorder.c` | `th175rec.dll`：钩子、固定规则和 trace 写出 |
| `tools/recorder/win32.h`、`util.h` | 不依赖 SDK 的最小声明和辅助函数 |
| `tools/recorder/replay.h` | 录像文件格式（第 25 篇），启动器和 DLL 共用 |
| `tools/build_recorder.py` | clang `--target=i686-pc-windows-msvc` + lld，按 `win32.h` 生成导入库；输出 `work/recorder/build/` |
| `tools/run_recorder.py` | 在 `work/oracle/game/` 隔离运行：原版四个文件为符号链接，每次从 `work/oracle/fixture/` 重置存档；结果在 `work/oracle/runs/<名称>/` |
| `tools/rectrace.py` | 解码、统计、比较 trace，并把录到的输入转成回放脚本；文件头注释即 trace 格式说明 |

只改数据，不改代码：

1. **game.exe 的 IAT**：时间、按键、窗口、线程、`CreateProcessA` 以及模块装载器用的 `LoadLibraryA`/`GetProcAddress`/`VirtualAlloc`。
2. **插件导入**：装载器 `0x414020` 用 `LoadLibraryA` + `GetProcAddress` 解析每个 `.avs` 的导入。返回地址落在装载器内时，录制器交出包装函数，所以 22 个模块的计时与输入调用都经过录制器。
3. **插件导出**：装载器第一次解析某模块导入时，节已复制且仍可写。此时改写其导出表，每个 `avs_*` 入口都先经过记录桩。lang_squirrel 的 `avs_pre_interactive` 作为帧计数。
4. **SquirrelAPI 对象**：lang_squirrel `avs_initialize_instance` 返回后，`lang_squirrel+0x77df8` 指向堆上的 API 对象（首项为虚表 `+0x622a4`，`+0x77e00` 为 VM）。函数槽顺序等于上游 `squirrel.h` 声明顺序加一，已用 10 个已知调用点核对。录制器替换 `newclosure`（38）、`set`（94）、`rawset`（97）、`newslot`（92）、`arrayappend`（101）、`call`（114）、`wakeupvm`（17）。插件注册的 265 个原生函数全部经由 10 字节跳板记录参数和返回值。

## 运行时发现

- 模块基址每次启动都不同（这次 lang_squirrel 在 `0x6a50000`，旧 dump 为 `0x5db0000`），录制器按导出名动态识别。
- 插件导出是 stdcall（`avs_initialize_instance` 为 `ret 4`）。lang_squirrel 的函数序言带栈对齐，像 clang 生成的代码，与 Rich header 中无标记的目标文件一致。
- 子进程 `game.exe <pid>` 以调试器身份附着在主进程上：先结束子进程，主进程就以 `0xC0000354` 退出。录制器只改数据，入口点在游戏代码运行前已复原。
- steam_api.avs 只用 Steam Input（`SteamInput005`），不注册脚本函数。Steam 未运行时原版会直接退出。录制默认把它的三个导出换成空实现，`--steam` 保留原样。
- 游戏逻辑与 VM 跑在单独的线程上。主线程处理消息循环，graphics_dx11 另开渲染线程。主要计时源是 `timeGetTime`，每帧约 67 次。
- **必须在 Steam Linux Runtime 容器里启动。** 在容器外直接 `proton run` 时，逻辑和 `avs_render` 照常运行，但渲染线程从不调用 Present：DXVK 不创建交换链，叠加显示也不出现，窗口全黑。用 `SteamLinuxRuntime_4/_v2-entry-point --verb=waitforexitandrun` 包一层（Steam 自己也是这样启动的）就正常出画面，注入与否都一样。运行脚本默认走容器，`--no-container` 保留旧方式。
- 关闭窗口退出时收不到 `DLL_PROCESS_DETACH`。录制器包装了 game.exe 和各插件导入的 `ExitProcess`/`TerminateProcess(自身)`，退出前先写完 trace。

## 固定的不确定来源

每一条都是两次运行比较时实际暴露出来、修正后重新验证过的。

| 来源 | 现象 | 处理 |
| --- | --- | --- |
| 异步加载 | 加载进度、资源尺寸（第 1 帧起；真人录像第 2,566 帧读到 width 0） | composition 先把加载任务交给内核线程池（game.exe 虚表 `0x46ce64`，`+0x10` Submit），再给计数加一，完成与计数互相竞争。录制器只包装 Submit：回调若是 composition 的两个加载器（`+0xe0d0`/`+0xf3f0`，跳到线程池为空时直接调用的 `+0xda40`/`+0xf230`），就地同步执行。创建资源的原生函数返回时加载已经完成 |
| 资源缓存 | 两次运行的加载次数不同（556 vs 565），total 差 3 | 缓存是否命中取决于渲染线程何时释放引用。加载状态按脚本行为回报：total = finished = 自上次清零以来 `_composition_create_resource` 的调用次数，active = 0 |
| 跳帧 | 内核每帧写 `::is_skipframe`，取决于真实速度 | 固定为 false；逻辑仍每 tick 执行一次 |
| 窗口尺寸 | 每帧写 `_CLIENT_*`/`_SCREEN_*`，窗口被遮挡时会变 0 | 固定 1280×720 / 1920×1080 |
| 脚本时钟 | `_system_get_time`（`subtitle.nut` 用作 `srand` 种子） | 1000000 + 帧号×1000/60 |
| 帧率显示 | `_system_get_updatefps`/`_system_get_renderfps` | 固定 60 |
| 随机种子 | random.avs 唯一的系统调用是 QPC，用于给无种子的生成器取种子 | 仅对 random.avs 返回按帧号计算的值 |
| 输入 | 键盘走 `GetAsyncKeyState`，并先检查前台窗口 | 合成模式下按键、焦点、光标、XInput 都来自脚本；失焦帧用 `UNFOCUS` 行回放 |
| 音频时钟 | 音乐室的 `_audio_get_freqamount`（频谱）、`_audio_get_position`、`_audio_get_looptimes` | 回放时按调用顺序送回录到的结果（`S` 行，同 th075 录像里的随机数流）；合成运行没有录制值时固定为 -100.0 / 0.0 / 0 |
| 液体 | 同一输入两次回放，第 8,444 帧 `_liquid_hitcount` 1 vs 2 | 第 22 篇确认原版有专用液体工作线程，跨帧处理命令的进度会分叉。回放时送回录到的 `_liquid_hitcount`/`_liquid_kill`/`_liquid_hittest`/`_liquid_get_*count` 结果，游戏其余部分因此保持同步；合成运行不改动 |

这些规则改变的只是脚本看到的环境值，方向与网页移植版一致，例如网页版的加载本来就是同步完成的。trace 中的对象编号按对象生命周期分配：`HeapFree` 会作废该地址的编号。`_vspace_regist` 把实体堆指针当整数句柄返回，比较时按首次出现重新编号；由内核分配器管理的原生对象（userpointer）被 `newslot` 写入时，比较工具也视为新的生命周期。

## 验证结果

| 运行 | 内容 | 结果 |
| --- | --- | --- |
| `idle-a` / `idle-b` | 无输入，1,800 帧，停在标题 | 1,082,354 条脚本记录一致 |
| `mash-a` / `mash-b` | 标题 → STORY MODE → NORMAL → 灵梦 → 教程关，之后左右、跳跃、X，4,600 帧 | 3,906,105 条一致 |
| `mash-replay` | 由 `mash-a` 录到的输入转换成脚本后重放 | 与 `mash-a` 3,906,105 条一致 |
| `mash-c` | 同一脚本，在容器内运行，画面正常显示 | 与无画面时录的 `mash-a` 3,906,105 条一致 |
| `cont-a` / `cont-b` | 容器内空闲 1,500 帧 | 896,098 条一致 |

`mash-c` 与 `mash-a` 一致，说明画面是否真正提交不影响脚本流。上表前三行是在容器外录的，当时窗口全黑。改成同步加载后脚本看到的加载计数变了，`mash-sync` / `mash-sync-b` 在新规则下重新验证：3,906,105 条一致。

**真人录像 `human-2`**：约 5 分 40 秒，20,419 帧，键盘操作，进过音乐室和带水的关卡。它是在同步加载之前录的：

| 比较 | 结果 |
| --- | --- |
| 录像 vs 回放（仅音频流） | 一致到第 3,113 帧（256 万条）；第 3,114 帧录像本身读到了未加载完的资源 |
| 新规则下两次回放，不送回液体结果 | 一致到第 8,443 帧（920 万条），随后 `_liquid_hitcount` 不同 |
| 新规则下回放 A，再用 A 的输入、音频与液体结果回放 B | **20,418 帧、26,883,164 条全部一致** |

**真人录像 `human-3`**（当前版本录制）：约 2 分 30 秒，9,004 帧，726 段按键，经过有水的关卡。转换成回放脚本后重放：**录像与回放 9,003 帧、12,591,197 条脚本记录全部一致**。回放消费了全部录制的液体结果（`_liquid_hitcount` 3,587、`_liquid_kill` 629、`_liquid_get_dynamiccount` 827），两边各同步加载 604 次资源。

教程段（864 帧起）实际执行了 105 次 `_gameobject_spawn`、45 次 `_vspace_regist`、151,530 次 `_vspace_lookup_collisions`、7,488 次 `_liquid_generate_static`、3,549 次 `_liquid_hitcount`、1,584 次 `_vspace_get_contact_list` 和 6 次 `_vspace_feedback_position`。网页版当前卡在 `_liquid_generate_static`，这份 trace 已包含它在真实玩法中的参数和返回值。

trace 约每 1,000 帧 18 MB，4,600 帧约 80 秒完成。

## 用法

```bash
python3 -I tools/build_recorder.py
# 合成输入，确定性运行
python3 -I tools/run_recorder.py mash-a --frames 4600 --input work/oracle/inputs/story-mash.txt
# 人工录制：不给 --input，正常游玩，关闭窗口结束
python3 -I tools/run_recorder.py human-1
# 把录到的输入转成回放脚本并重放
python3 -I tools/rectrace.py input work/oracle/runs/human-1/trace.bin work/oracle/inputs/human-1.txt
python3 -I tools/run_recorder.py human-1-replay --input work/oracle/inputs/human-1.txt --frames <录制帧数>
# 比较 / 统计 / 导出
python3 -I tools/rectrace.py compare work/oracle/runs/A/trace.bin work/oracle/runs/B/trace.bin
python3 -I tools/rectrace.py summary work/oracle/runs/A/trace.bin
python3 -I tools/rectrace.py dump work/oracle/runs/A/trace.bin --types ncall,nret --frames 864-900
```

输入脚本每行为 `<帧> <键> [持续帧数，默认 2]`。键可写字母、数字、`UP`/`DOWN`/`LEFT`/`RIGHT`/`ENTER`/`ESC`/`SPACE`/`SHIFT`/`F1`…或 `0x..` 虚拟键码；`UNFOCUS` 表示这些帧游戏窗口不在前台。`<帧> PAD <32 位十六进制>` 表示该帧控制器 0 的 XInput 状态，没有这一行的帧视为未连接。`S <原生函数> <f|i|b> <值>` 按调用顺序给出该函数的录制结果（f 为 8 位十六进制浮点位）。转换器会忽略原版窗口失焦时的按键。

每次运行游戏窗口都会出现在桌面上。`--screenshot 秒数` 可在运行中用 spectacle 截全屏，存为 `screen-<秒>s.png`，可重复给出；`--no-inject` 直接运行原版做对照，需要 Steam 在运行。存档只写在 `work/oracle/game/`，Steam 目录下的原件不变。

## 后续：录像 mod（第 25 篇）

2026-11-26 起录制器同时是给玩家用的录像 mod，对本篇工具的影响：

- `th175rec.exe` 改为读命令行参数（`--trace`、`--play`、`--record`、`--frames`、`--input` 等，`--help` 列出），由它设置 `TH175REC_*` 环境变量。不带参数且已经设置 `TH175REC_DIR` 时，保持本篇的环境变量接口：变量原样传给 DLL，`TH175REC_TRACE` 未设置时照旧写 trace。`run_recorder.py` 现在用命令行参数，每次运行还写 `replay.th175r` 和 `status.txt`。
- 固定规则改为位掩码 `TH175REC_PINS`（默认 `ff`），`TH175REC_SETTLE=0` 仍然有效。新增两项：录制时光标读数也为 0，DirectInput 游戏控制器对 input.avs 不可见。用新 DLL 回放 story-mash，与本篇的 `mash-sync` trace 3,906,105 条一致，这两项不改变脚本行为。
- 送回的结果流增加了机器状态（`_system_get_systemmetrics`、`_system_is_fullscreen`、`_system_get_fileattributes*`、`_system_get_env`）、`_audio_is_playing` 和文字输入。`rectrace.py input` 和它的 `S` 行不变；这些流只在 `.th175r` 录像里。
- XInput 四个槽位都会送回；输入脚本可以写 `PAD1`–`PAD3`。

## 边界与下一步

- `human-1`（容器外黑屏）已作废；`human-2` 录于同步加载之前，只能逐条复现到第 3,113 帧，以 `human-3` 为准。
- Windows 逐帧采样已将最早的液体分叉定位到专用线程的命令队列进度（第 22 篇）。`--liquid-frame-sync`（`run_recorder.py`、`run_recorder_windows.py`）固定这个边界后，原版的液体逐位可复现，宿主的求解器与之逐位一致（第 27 篇）。
- 渲染线程本身不受控，只固定了它对脚本可见的结果。比较流不含 TIME/INPUT 记录。
- **下一步**：在 Wasm/Linux 宿主里输出同格式的 trace，并实现同一组固定规则，即可用 `rectrace.py compare` 找出移植版与原版的第一处差异。
