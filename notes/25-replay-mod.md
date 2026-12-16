# 25 · 录像 mod（玩家用的录制与回放）

2026-11-26。原版没有录像。第 21 篇的录制器已经能让同样的输入得到逐条一致的脚本 trace，本篇把它做成玩家可以直接用的录像 mod：玩的时候自动录下一个很小的录像文件，把录像文件拖到启动器上就能回放。录像同时可以拿回来做对照：`rectrace.py replay-input` 把它转成输入脚本，在本地重跑原版就能得到完整 trace（PLAN.md E）。同一份录像也能在 touhouonline 启动器的录像工作区里用移植版播放，有进度条、倍速和跳转（见"touhouonline 启动器里播放"）。

游戏本身不改。`th175rec.exe` 启动原版 `game.exe` 并注入 `th175rec.dll`，固定规则与第 21 篇相同。只有原版模式下录的录像能用来验证反编译；在 mod 新增模式里录的录像只能验证 mod 自己。

## 组成

| 文件 | 作用 |
| --- | --- |
| `tools/recorder/launcher.c` | `th175rec.exe`：解析命令行、计算游戏版本哈希、检查录像、准备回放用的存档副本、启动并注入、结束后报告 |
| `tools/recorder/recorder.c` | `th175rec.dll`：固定规则、trace、录制时捕获输入和结果流、回放时送回、同步哈希、存档重定向 |
| `tools/recorder/dinput_replay.h` | DirectInput 手柄的录制（`DINP`）和回放用的假设备；`dinput_diagnostic.h` 是 `--dinput-log` 的调用记录 |
| `tools/vpad.c` | Linux 上的虚拟手柄（uinput），测试 DirectInput 录制用 |
| `tools/recorder/replay.h` | 录像格式常量、读写辅助、CRC-32、SHA-256，启动器和 DLL 共用 |
| `tools/build_recorder.py` | 构建；`--dist` 打包玩家下载 `work/recorder/dist/th175-replay-mod.zip`（两个二进制和 README.txt） |
| `tools/run_recorder.py` | Linux 下经 Proton 和 Steam Linux Runtime 容器运行，传给启动器的命令行与 Windows 玩家相同 |
| `tools/rectrace.py` | `replay-info`（检查并显示录像）、`replay-from-trace`（由 trace 生成录像）、`replay-input`（录像转输入脚本）、`replay-diff`（比较两份录像的内容） |

## 用法

玩家（Windows，不需要 Python，也不需要 Steam 在运行）：

1. 把 `th175rec.exe` 和 `th175rec.dll` 放到游戏目录，和 `game.exe` 放在一起。
2. **录制**：用 `th175rec.exe` 代替 `game.exe` 启动，正常游玩。关闭游戏后录像保存在 `replays\th175_<日期>_<时间>.rpy`。录制默认开着液体固定调度（`INFO` 标志 `0x10`），水也能逐位重现，见"录制默认固定液体调度"。游戏运行中每 3,600 帧（约 1 分钟）重写一次录像，游戏崩溃时也能留下到最近一次的内容，文件标记为 partial。
3. **回放**：把 `.rpy` 或旧版 `.th175r` 拖到 `th175rec.exe` 上，或者 `th175rec.exe 文件.rpy`。游戏按录像运行，到录像最后一帧自动关闭，然后弹窗报告结果。版本或存档不对时直接弹窗拒绝，不启动游戏。

回放期间真实键盘和手柄不操作游戏，关窗口可以随时退出。游戏窗口在前台时，按 P 暂停/继续，按住 Tab 以 `--speed` 的 4 倍播放（最多 16 倍）；`--speed N` 让整段回放以 N 倍速进行。回放使用录像自带的存档副本，玩家自己的存档不会被读写。

开发者选项（`th175rec.exe --help`）：`--trace 目录` 写完整 trace 和日志，`--record 文件`、`--no-record`、`--play 文件`、`--frames N`、`--speed N`、`--input 脚本`、`--pins 十六进制`、`--steam`、`--game-dir`、`--log-dir`、`--batch`（不弹窗）、`--liquid-frame-sync`/`--no-liquid-frame-sync`（新录制默认开；回放按录像的标志）。回放时可以同时 `--record`，把回放重新录一遍，用来检查录制和回放是否互逆。

Linux 用 `run_recorder.py`，Windows 用 `run_recorder_windows.py`。两者默认保存小型录像和日志。仅在需要脚本逐条对照时显式加 `--trace` 生成体积很大的 `trace.bin`。可以先录一份 `.rpy`，需要诊断时再用 `--play 文件.rpy --no-record --trace` 重放。

```bash
python3 -I tools/build_recorder.py              # --dist 同时打包玩家下载
python3 -I tools/run_recorder.py human-4         # 玩到关窗，保存 runs/human-4/replay.rpy
python3 -I tools/run_recorder.py human-4-play --play work/oracle/runs/human-4/replay.rpy --no-record
python3 -I tools/run_recorder.py p1 --player     # 和玩家完全一样的命令行，录像在 work/oracle/game/replays/
python3 -I tools/rectrace.py replay-info work/oracle/runs/human-4/replay.rpy --game-dir ~/.local/share/Steam/steamapps/common/th175
python3 -I tools/rectrace.py replay-from-trace work/oracle/runs/human-3/trace.bin work/oracle/replays/human-3.th175r
python3 -I tools/rectrace.py replay-input work/oracle/replays/human-3.th175r work/oracle/inputs/human-3-from-replay.txt
python3 -I tools/rectrace.py replay-diff A.th175r B.th175r
```

网页选择器接受 `.rpy` 和旧的 `.th175r`。启动本地网页服务后，以下测试先检查版本不符和文件损坏能否被拒绝，再检查正常录像能否准确停在 INFO 指定的帧数。省略 `--complete` 只检查起播和前 600 帧。两种测试都不写完整 trace，也不校验 Windows 原版的 SYNC 哈希。

```bash
node tools/test_web_replay.mjs --game <游戏目录> --replay <录像.rpy> --complete
```

`--no-trace` 只写录像和日志；其他选项见第 21 篇。

## 文件格式

`TH175RPL` + u32 格式版本（2；格式 1 是没有 `VBND` 的格式 2，照样能读），后面是块：u32 标签（4 个 ASCII 字符）、u32 长度、内容。不认识的块跳过。最后一块是 `END `，内容是它之前所有字节的 CRC-32。整数小端；var 是无符号 LEB128；str 是 u16 长度 + 字节。`replay.h` 的文件头注释与这里一致。

| 块 | 内容 |
| --- | --- |
| `INFO` | u32 录制器版本、u32 固定规则（下表）、u32 帧数、u32 标志、6×u16 开始录制的本地时间（年月日时分秒） |
| `GAME` | u32 个数，每项 str 文件名、u64 大小、32 字节 SHA-256：`game.exe`、`data.cga`、`data.cgb` |
| `SAVE` | u32 个数，每项 str 文件名、u32 大小（`0xFFFFFFFF` 表示文件不存在）、32 字节 SHA-256、u8 是否内嵌、内嵌时的文件内容：`save.dat`、`system.dat` |
| `KEYS` | u32 个数，每项 var 起始帧与上一项之差、var 键（虚拟键码 0–255，`0x100` 表示游戏窗口不在前台）、var 持续帧数；按起始帧排序 |
| `PADS` | u32 个数，每项 var 帧与上一项之差、u8 槽位 \| 已连接时 `0x80`、已连接时 16 字节 `XINPUT_STATE`。状态保持到同一槽位的下一项；四个槽位开始时都未连接 |
| `STRM` | 每个原生函数一块：str 名字、u32 调用次数、u32 段数，每段 var 重复次数、u8 类型、值。类型 `i` zigzag var，`f` u32 浮点位，`b` u8，`s` str，`n` null，`k` 保留游戏自己的结果（不是普通值） |
| `SYNC` | u32 间隔（60）、u32 个数、每间隔一个 u32 同步哈希 |
| `VBND` | 格式 2。u32 版本 1、u32 个数 n、u32 原始字节数 n×24、u32 方法 1（LZ4 块），后面是原始记录的 LZ4 块。原始记录是 n 条 6 个 u32：帧号、vspace 实体构造函数的第二个参数、构造函数没有初始化的边界 [0x19..0x1c]；每个字存成 zigzag(值 − 上一条记录的同一个字)，按字节平面排列（先是每条记录的第 0 个字节，依次到第 23 个）。见下面"实体边界" |
| `DINP` | DirectInput 游戏控制器（2026-12-01）。u32 版本 1、u32 设备数，每台 u32 长度 + `DIDEVICEINSTANCEA`（580 字节）；u32 条数，每条 u8 设备、u8 方法（`IDirectInputDevice8` 虚表序号）、var 调用序号与同一设备同一方法上一条之差、u32 HRESULT、var 长度、返回的字节。只记与同一方法上一次不同的结果。见下面"DirectInput 手柄" |
| `END ` | u32 CRC-32 |

标志：`0x1` 由 trace 转换、`0x2` 录制时 steam_api.avs 是真的（Steam Input 没有录下）、`0x4` 输入来自脚本或另一份录像、`0x8` 中途写的检查点（游戏没有正常退出）、`0x10` 在液体固定调度下录的（2026-12-06：液体结果不录，回放时自动打开固定调度）、`0x20` `VBND` 存的是绝对右、下边界（录制器版本 5，见"Windows 录像兼容"）。

游戏版本用 `game.exe`、`data.cga`、`data.cgb` 的 SHA-256 表示。22 个 `.avs` 插件不在磁盘上，它们在 `game.exe` 的内嵌包里，`game.exe` 的哈希已经覆盖；脚本字节码在 `data.cga`。启动器计算这三个哈希（共 3.6 亿字节，这台机器在 Wine 下约 2.4 秒），结果按文件大小和修改时间缓存（见"哈希缓存"）。

体积：`human-3`（9,004 帧，2 分 30 秒，键盘）转换后 8,781 字节；同样内容的文本输入脚本是 129,973 字节，完整 trace 2.65 亿字节。多数空间是液体查询结果（5,043 个值）。`_system_is_fullscreen` 每帧一次，按段压缩后只占几个字节。

## 固定规则

录像按录制时的固定规则回放（`INFO` 里的位），启动器的 `--pins` 只影响新录制。默认 `0xBF`：除 nodinput 外全开，DirectInput 手柄照常可用并录进 `DINP`（2026-12-01 之前默认 `0xFF`）。输入脚本（`--input`）没有 DirectInput 数据，没给 `--pins` 时另加 nodinput。

| 位 | 名字 | 内容（详见第 21 篇） |
| --- | --- | --- |
| `0x01` | loads | composition 加载就地同步执行，等待 delayload 落定，加载状态按规范值回报 |
| `0x02` | clock | `_system_get_time` = 1000000 + 帧号 × 1000 / 60 |
| `0x04` | fps | 更新/渲染帧率固定 60 |
| `0x08` | random | random.avs 的 QPC 按帧号给值 |
| `0x10` | globals | `::is_skipframe` 为 false，窗口尺寸 1280×720 / 1920×1080 |
| `0x20` | cursor | 录制时光标读数也是 0（回放本来就是 0） |
| `0x40` | nodinput | DirectInput 游戏控制器对 input.avs 不可见 |
| `0x80` | audio | 合成运行中没有录制值的音频流用固定值 |

旧的 `TH175REC_SETTLE=0` 仍然等于关掉前五项和 audio。

## 录下什么

都在 DLL 里捕获，不需要 trace；规则与 `rectrace.py input` 从 trace 推出输入脚本的规则相同，所以两条路得到同一个文件（见验证）。

- **键盘**：任何模块的 `GetAsyncKeyState`/`GetKeyState` 读到按下，就算这一帧按着；input.avs 本帧已经看到别的窗口在前台时不算。连续的帧合并为一段。
- **窗口焦点**：input.avs 的 `GetForegroundWindow` 返回的不是游戏窗口，这一帧记为 `0x100` 段。回放时按段返回游戏窗口或 null，玩家切走窗口不影响回放。
- **手柄**：input.avs 每帧轮询 XInput 四个槽位，四个都录，取每帧第一次读到的状态，只记变化。旧输入脚本只有槽位 0（`PAD`）；`PAD1`–`PAD3` 是新增的行。端口宿主读这四种行，也读 `replay-input` / `rectrace.py input --dinput` 写出的 DirectInput 行（`DIDEV`、`DI`，第 22 篇第二十轮）。
- **结果流**：下列原生函数的结果按调用顺序录下，回放时送回。

| 原生函数 | 原因 |
| --- | --- |
| `_audio_get_position`、`_audio_get_freqamount`、`_audio_get_looptimes`、`_audio_is_playing`、`is_playing` | 跟随真实音频时钟 |
| `_liquid_hitcount`、`_liquid_kill`、`_liquid_hittest`、`_liquid_get_dynamiccount`、`_liquid_get_staticcount` | 液体内部状态在多次运行之间不逐位一致（第 21 篇） |
| `_system_get_systemmetrics` | 显示器尺寸（这台机器 3120×2080），换一台电脑就不同 |
| `_system_is_fullscreen` | 真实窗口状态 |
| `_system_get_fileattributes`、`_system_get_fileattributesraw` | 文件系统属性（脚本查询 `system.dat`） |
| `_system_get_env`、`_input_get_devicename` | 环境变量、设备名 |
| `_input_get_char`、`_keybuffer_getchar`、`_keybuffer_getevent` | 文字输入走窗口消息，不经过按键读取 |

`human-3` 里实际调用过的环境类原生函数只有 `_system_get_systemmetrics`（2 次）、`_system_is_fullscreen`（每帧 1 次）、`_system_get_fileattributesraw`（1 次）。`_system_find_file`/`_find_next`/`_get_filename` 只列包内的 `data/` 目录，由游戏版本决定，不录。

- **同步哈希**：每个原生函数返回时，把原生函数编号、返回码和返回值（对象只取类型，`_vspace_regist` 返回的堆指针句柄不取值）按 32 位字做 FNV-1a，每 60 帧存一个。回放时逐个比较，第一处不同的区间写进日志和 `status.txt`，启动器弹窗告诉玩家从哪一帧开始不同步。`rectrace.py` 能从 trace 算出同样的哈希，所以由 trace 转换的录像也带同步检查。

## DirectInput 手柄（`DINP`，2026-12-01）

原来录制和回放都把 DirectInput 游戏控制器藏起来（nodinput），用 DirectInput 的手柄（不是 XInput 的普通 USB 手柄、部分 PS 手柄）在录像 mod 里不能用。现在照常可用并录下来。

**input.avs 怎么用 DirectInput**（录制器 `--dinput-log` 记下每个调用，配合 Linux 上 `tools/vpad.c` 建的虚拟手柄）：建 `IDirectInput8A`，启动时枚举一次已连接的游戏控制器（`EnumDevices(4, ATTACHEDONLY)`）；回调里对每台 `CreateDevice`、`SetDataFormat`（`DIJOYSTATE`，80 字节）、`SetCooperativeLevel`（非独占、后台）、给 X、Y 轴设 −1000..1000 的范围、`Acquire`、`GetDeviceInfo`、`Acquire`、`Poll`、`GetDeviceState`；之后每帧在逻辑线程上 `Acquire`、`Poll`、`GetDeviceState` 各一次。设备编号接在键盘（0）和 XInput 四个槽位（1–4）之后；按钮只有在按键设置里分配给动作之后才影响游戏。

**录制**：录制器把枚举到的每台控制器的 `DIDEVICEINSTANCEA` 存下；它的设备对象上每个方法的调用按（设备、方法）编号，结果（HRESULT 和返回的字节：状态、设备信息、能力……）只在与该方法上一次不同时存一条。1,500 帧里按了 5 次键，`DINP` 只有 18 条。

**回放**：`EnumDevices` 只列录下的控制器（不碰真实的），`CreateDevice` 给出假设备，第 n 次调用某方法时返回该方法序号不超过 n 的最后一条结果。没有 `DINP` 的录像（旧录像、或 nodinput）不列任何控制器。input.avs 没用到的方法（效果、动作映射等）返回 `E_NOTIMPL`。

**测试工具**：`tools/vpad.c` 在 Linux 上通过 `/dev/uinput` 建虚拟手柄，按脚本（毫秒、按键/轴、值）操作。普通模式的按键是手柄键（BTN_SOUTH…），Wine 会同时把它当 XInput 手柄；`joystick` 模式用摇杆键（BTN_TRIGGER…），只出现在 DirectInput 里。录制器 `--dinput-log`：不录不放时记下每个 DirectInput 调用；录制和回放时记下每次送给 input.avs 的状态变化（帧号、轴、POV、按钮）。

**验证**（`joystick` 模式，标题画面 1,500 帧，第 533、713、893、1,073、1,253 帧附近按两个键、推摇杆、按十字键、按第 8 个键）：

- 回放送出的状态与录制时 11 处变化逐字节、逐帧相同，没有一次调用找不到录下的结果；去掉 `DINP` 的同一份录像回放时不出现控制器。
- 脚本 trace：回放与录制 896,098 条一致（有没有 `DINP` 都一致，因为没分配按钮，见"边界与下一步"）。
- 旧录像（带 nodinput）和输入脚本运行不受影响：饕餮第 8 关回放 40,478,893 条、menus-1 输入脚本 2,519,788 条与原来的基准一致。

**脚本层的验证（2026-12-02）**：按键设置存在 `system.dat`（`config.nut`：se_volume、bgm_volume、screen_effect、screen_mode、`pad` 8 个、`key` 8 个、first_tutorial，各一个 32 位整数，后面补 0 到 208 字节），`restore_config` 把每一项 `_input_assign` 给 1 号 pad 的 UP、DOWN、LEFT、RIGHT、BUTTON0–3。键码是 `设备 << 8 | 码`；DirectInput 设备（input.avs 虚表 0130a2b0，查询 012f24f0、每帧更新 012f2a60）的码与 XInput 一样排：0–3 是 POV（0 右 4500..13499、1 左 ≥22500、2 下 13500..22499、3 上 <4501 或 >31499，POV 为 −1 时都不算），4–7 是 Z、Rz 轴相对启用后第一次读数超过 ±500，8–15 是 X、Y、Rx、Ry 轴相对第一次读数超过死区（默认 500；第一次读数的绝对值超过 999 时取它的 10%、至少 500，X 与 Rx、Y 与 Ry 再取较大的），0x10 + i 是第 i 个按钮（`rgbButtons[i]`，i < 16）。第一台 DirectInput 控制器是设备 5。

在 autoplay 的存档副本上把 `pad` 改成 0x503、0x502、0x501、0x500（POV 上下左右）和 0x510–0x513（按钮 0–3），`vpad joystick` 在标题画面依次按 POV 下、下、上、按钮 0、按钮 1、POV 右、左、按钮 2、按钮 3，录 4,500 帧（`run_recorder.py … --saves <副本> --frames 4500 --pins bf --dinput-log`）：

- 八个分配都进了脚本：`_vpad1` 的 down、up、right、left、button1–4 在按下的那一帧变 1（游戏另把同一个键给了 button5–7）。
- 回放与录制 2,745,740 条一致、75/75 个同步哈希通过，送出的状态逐帧相同；去掉 `DINP` 的回放在第 1,904 帧（第一次 POV 下）与录制分开，5 个同步哈希不同。

这次找到并改了回放的一个错误：返回 HRESULT 的宏 `DI_HR(e)` 把参数用了两次，`DI_HR(di_play(…))` 每次 `Acquire`、`Poll`、`SetProperty`……都取走两个调用序号，回放比录制快一倍地走完这些方法的结果。第十九轮的录像里这些结果一直不变，所以没有显出来；这次录制末尾虚拟手柄被移除，`Acquire` 从第 3,058 次调用起失败，回放在第 1,529 帧就走到这条，input.avs 不再读状态，按键全部丢失。改成函数后第十九轮的录像回放仍是 896,098 条一致。录制器结束时记下每台控制器的 `Acquire`、`Poll`、`GetDeviceState` 调用次数，录制和回放可以对照。

## 实体边界（`VBND`）

vspace 的实体构造函数（01324650）不写当前边界，新实体前两次查询的单向 barrier 判断用的是这块堆内存原来的内容（第 24 篇）。这些内容取决于整个进程的堆历史：同一份 reimu-2 在本机回放两次，30,610 个新实体中有 2,812 个起始边界不同；Windows 与 Wine 的堆也不同。只要有一次判断落在这种差别上，回放就会与录制分开。所以格式 1 的录像可能在别的机器（或同一台机器的另一次运行）上不同步——另一台设备在 Windows 上实际遇到，加了 `VBND`。

现在录制器在每次运行都挂上构造函数（不再只在 `--vspace-log` 时）：

- 录制时，每个新实体记下帧号、构造函数第二个参数和四个边界（如果是回放中重录，记的是写回之后的值）。
- 回放带 `VBND` 的录像时，每次构造之后，帧号和参数与下一条记录相同就把四个边界写回；第一次不符就停止写回并在 `recorder.log` 报告。结束时报告写回了多少条。
- 没有挂上（模块布局不认识）时写格式 1，`recorder.log` 报告。

编码与另一台设备的实现相同，两边的录像可以互相回放：它在 Windows 上录的村纱 Easy 通关（69,204 帧、21,503 个实体）在这里回放到第 20,000 帧，6,431 个实体的边界全部写回、`--vspace-log` 记下的值与 `VBND` 逐个相同，333/333 同步通过；同时重录的录像解出来与原录像前 6,431 条相同。`rectrace.py` 读写 `VBND`（`replay-info` 显示个数），`replay-vspace` 把它转成宿主 `--vspace-memory` 用的 `vspace-memory.bin`，`replay_without_liquid.py` 保留它。

## 加速、暂停和哈希缓存（2026-11-29）

- **加速**：game.exe 的逻辑线程按 `timeGetTime` 定步（每帧约 67 次，第 21 篇）。脚本化的运行（回放 `.th175r` 和 `--input`）里，只有逻辑线程（运行每帧导出函数的那个线程）读到一个快 N 倍的虚拟时钟，帧就来得更快。脚本看到的时间另有固定项（`_system_get_time`），所以游戏走的完全一样。game.exe 另有一个线程监视逻辑线程，它读到的时间跳得太快就 `TerminateProcess` 自己，所以它和其他线程照旧读真实时间。改速度或暂停后继续时，虚拟时钟从当时的值重新起算，不会跳。`run_recorder.py --speed N` 同样适用于对照基准。
- **暂停**：P 在逻辑线程每帧开头处把它停住，窗口和最后一帧画面照常显示；继续时虚拟时钟从暂停时的值接着走，游戏不会追帧。
- 验证：human-3 回放前 3,000 帧，1 倍和 8 倍的 trace 严格对照 3,014,771 条相同（56 秒 → 13 秒），4 倍加第 1,000 帧暂停 3 秒（`run_recorder.py --test-pause 1000,3000`，与按 P 同一条路径）也相同，50/50 同步检查都通过；menus-2 的 `--input` 基准 8 倍重录（4,800 帧 16 秒）与 1 倍的 trace 3,093,024 条相同。
- **哈希缓存**：启动器把三个游戏文件的大小、修改时间和 SHA-256 记在游戏目录的 `th175rec-hashes.txt`，大小和时间都没变的文件不再读（2.5 秒 → 2 毫秒）。删掉这个文件就全部重算。

## 回放

启动器先读整份录像并检查：魔数、版本、CRC、`GAME` 三个文件的大小和哈希与本地一致、`SAVE` 内嵌副本与自己的哈希一致（只有哈希、没有内嵌副本的录像要求本地存档相同）。任一不符就拒绝，不启动游戏。然后把起始存档写到 `replays\playback\`，DLL 把游戏对 `save.dat`/`system.dat`（以及以它们开头的文件名）的 `CreateFileA/W`、`DeleteFileA/W`、`MoveFileA`/`MoveFileExW`、`GetFileAttributesA/W/ExW` 改到这个目录。存档由内核的文件接口（game.exe）读写，lang_squirrel 和 system.avs 也直接查属性；`human-3` 回放中改写了 11 次（启动时读取 6 次，游玩中写存档 5 次），全是这两个文件名本身，没有见到临时文件名。

回放到录像的帧数自动结束（`--frames` 可以改）。录像末尾就是录制时关窗的那一帧，和第 21 篇用 `--frames <录制帧数>` 回放相同。

## Windows 原生启动

`run_recorder.py` 只是在 Linux 上替玩家准备 Proton 环境，其余都在启动器里：

- 启动器所在目录就是游戏目录（`--game-dir` 可改），先把命令行里的路径转成绝对路径，再切换当前目录，所以拖放或从别的目录启动都可以。
- `game.exe` 带 DYNAMICBASE 和重定位表，Windows 下不一定装在 `0x400000`。启动器从初始线程的 ebx 取 PEB，PEB+8 是映像基址；DLL 一直按 `GetModuleHandle(NULL)` 的基址算偏移。Wine 下读到的仍是 `0x400000`。
- 默认替换 steam_api.avs（第 21 篇），并在没有设置时设 `SteamAppId`/`SteamGameId` = 1440500，Steam 不运行也能启动。
- 不带参数且已经设置 `TH175REC_DIR` 时，启动器保持第 21 篇的环境变量接口：变量原样传给 DLL，游戏从当前目录启动，`TH175REC_TRACE` 未设置时写 trace。`run_recorder_windows.py` 这类按旧接口写的脚本不用改。在 Linux 下按这种方式重跑 600 帧，trace 与 `smoke-rec` 382,906 条一致。
- 只用 kernel32 和 user32（`MessageBoxW`），不依赖 C 运行库。构建在 Linux 和 Windows 上相同：clang `--target=i686-pc-windows-msvc`、lld、llvm-dlltool（Windows 装 LLVM 即可）。`--dist` 生成玩家下载的 zip。

Windows 本机已实测：另一台设备在 Windows 上录的村纱 Easy 通关在这里回放全部同步（见"实体边界"），本仓库构建的录制器在 Windows 原版副本上回放两份录像，同步检查全部通过（见"Windows 录像兼容"）。

## 验证结果

全部在 Proton + Steam Linux Runtime 容器下运行，启动器命令行与 Windows 玩家相同（`run_recorder.py` 把选项原样传给 `th175rec.exe`）。

| 运行 | 内容 | 结果 |
| --- | --- | --- |
| `smoke-rec` → `smoke-play-a`/`-b` | 标题空闲 600 帧，录制时也写 trace | 三份 trace **382,906 条脚本记录一致**；10/10 同步检查通过；回放时重录的录像与原录像内容相同；`replay-from-trace` 由 trace 生成的录像与 DLL 录的逐字节相同（2,198 字节），说明两边的捕获规则和同步哈希一致 |
| `human-3` → `human-3-play-a`/`-b` | 第 21 篇的真人录像（9,004 帧，有水的关卡）由 trace 转成 8,781 字节录像，回放两次 | 两次回放都与原录像 **12,591,197 条一致**（`compare --until 9003`）；不加 `--until` 时一致到 12,591,198 条，剩下的是录制时关窗中断的第 9,004 帧，回放在这一帧开始时结束。150/150 同步检查通过；液体结果全部送回（3,587 + 629 + 827）；两次重录的录像相同 |
| `notrace-rec` → `notrace-play-a`/`-b` | story-mash 输入进教程 4,600 帧，**录制时不写 trace** | 两次带 trace 的回放 **3,906,105 条一致**，76/76 个同步哈希与无 trace 的录制一致；与旧录制器的 `mash-sync` trace 也 3,906,105 条一致，说明新增的固定项（光标、DirectInput）和结果流没有改变脚本行为；由回放 trace 转换的录像与无 trace 录制的录像内容相同 |
| `player-rec` → `player-play` | `--player`：只有 `--batch --frames 900`，真实键盘 | 录像写到 `work/oracle/game/replays/th175_<日期>_<时间>.rpy`（当时标志 0）；回放 15/15 同步检查通过，回放默认不重录 |
| `lsync-rec` → `lsync-play` | 2026-12-16，同上，液体固定调度成为默认之后 | 2,279 字节，标志 `0x30`；回放自动打开固定调度，900/900 帧、15/15 同步检查通过 |
| `desync-test` | `notrace-rec` 去掉第 500 帧的 Z | 日志报告第 480–539 帧开始不同步，启动器提示"went out of sync at frame 480"。之后有的区间又碰巧相同，所以只以第一处为准 |
| `refuse-*` | 损坏的文件；`data.cga` 哈希不同；内嵌存档被改；只有存档哈希且与本地不同 | 都在启动游戏前拒绝，并给出原因 |

存档：human-3 回放中游戏写了存档，全部写进 `replays\playback\`（11 次重定向，那里的 `save.dat` 已变）；游戏目录里的 fixture 副本和 Steam 原件仍为 `f020d93c…ff75f`，`system.dat` 仍为空。

`replay-input` 把 human-3 录像转回输入脚本，按键行（726）和第 21 篇的流行（5,043）与 `rectrace.py input` 原来的输出相同，另多出 9,010 行环境流（几乎都是 `_system_is_fullscreen`）。

构建可复现（lld `/Brepro`）：两次构建的 exe 和 dll 逐字节相同，玩家下载可以和自己构建的结果对照。2026-12-16 的构建：exe 33,792 字节，dll 196,096 字节，zip 109,398 字节。

## 在移植版上直接播放（2026-12-04）

宿主 `python3 -I tools/run_entry_probe.py --play 录像.th175r` 直接读录像（`tools/probe_replay.hpp`），与 th175rec.exe 拖入录像相同：核对游戏版本，起始存档写到 `<user-data>/playback/`，按键、手柄、DirectInput、结果流和 `VBND` 实体边界按回放规则送回，不再先用 `replay-input`、`replay-vspace` 转换。11 份 Windows 原版录像直接播放与原版逐条一致（第 30 篇）。

## 边界与下一步

- **Steam Input 不录。** 键盘、XInput 和 DirectInput 手柄都录（DirectInput 见上）；`--steam` 录的录像会标记出来。
- **端口宿主模拟 XInput 和 DirectInput 手柄**（2026-12-02，第 22 篇第二十轮）：手柄录的录像也能在移植版上回放对照；XInput 录像、DirectInput 按键设置录像和 DirectInput 轴的录像都与原版逐条一致。震动（XInputSetState）不录也不模拟，脚本没有用到。
- **整段录制。** 录像从启动游戏开始，到关闭游戏结束。按关卡切分需要在关卡开头重建完整游戏状态，原版做不到，暂不做。
- **跨机器浮点。** 原版 MSVC CRT 的数学函数可能按 CPU 特性走不同代码（例如 FMA），不同 CPU 上同一录像可能不同步。同步哈希会报告是否发生、从哪里开始；Windows 设备上录的录像在这里回放、这里构建的录制器在 Windows 上回放，都全部同步，更多 CPU 还没试过。
- **回放控制。** 原版回放有暂停和快进（上面），没有跳转：只能从头往后看。touhouonline 启动器在移植版上播放，可以跳转（见"touhouonline 启动器里播放"）。
- 文字输入（keybuffer、IME）的结果流已经录，但实际流程里还没有遇到调用，未实测。
- **跨机器回放要用 `.rpy` 或 `.th175r`。** 文本输入脚本（`rectrace.py input`）没有机器状态流，回放时用的是本机的真实结果：显示器尺寸不是 3120×2080 的电脑上，第 0 帧的 `_system_get_systemmetrics` 就会与这里录的 trace 不同。`.th175r` 送回录制时的值。
- 格式 1 的录像（2026-11-29 之前录的）没有实体边界，回放仍依赖进程的堆内容；同步哈希会报告分开的位置。


## Windows 录像兼容（2026-12-12）

新录制默认 `.rpy`，批量运行默认不写 trace，显式 `--trace` 才写逐调用诊断。`.rpy` 保存必要初始状态、输入与同步数据，不能将其等同于 trace。DirectInput、P/Tab 回放控制、哈希缓存与 render-sync 沿用主分支。

历史 Windows 与主分支的 VBND 都使用格式 2、编码版本 1。旧 Windows 版在差分前把右、下改成宽、高，且块位于 SYNC 之前。主分支存绝对右、下，块位于 SYNC 之后。读取器据原写入顺序兼容两类文件。新录制器版本 5 用 INFO 标志 0x20 明确标识绝对边界。Windows 原版回放、Python 和宿主读取器都能读取未压缩（方法 0）和 LZ4（方法 1）两种数据。

用本次构建的录制器在独立 Windows 原版副本回放，未写 trace。灵梦 Hard 第一关（版本 5）8,821 帧、147 个同步检查全部通过，恢复 1,214 个实体边界。仓库中的旧尤魔样本 `share/autoplay-stop-20261130/models/toutetu/checkpoints/phase2-prefix.rpy`（版本 4）12,790 帧、213 个同步检查全部通过，恢复 6,988 个实体边界。两份都是分段录像。

## 录制默认固定液体调度（2026-12-16）

`th175rec.exe` 新录制默认开液体固定调度（`launcher.c` 的 `LIQUID_SYNC_DEFAULT`，`--no-liquid-frame-sync` 关掉）。原来玩家只能用 `run_recorder.py --liquid-frame-sync` 打开，玩家录的都是异步调度的录像：液体结果按结果流录下送回，回放时脚本照样跟着录制走，但水本身每次都不一样（第 21 篇），录像也就不能直接当对照基准（第 27 篇"录制时固定调度"）。开着录的录像不带液体结果流，回放时 DLL 按 `INFO` 的 `0x10` 自动打开固定调度，水也逐位重现，录像更小。

- 回放不看这个默认：按录像的标志来。给异步录像强加 `--liquid-frame-sync` 会去掉它的液体结果流，有水之后就分开（`marisa-liquid-unforced.rpy` 从第 7,380 帧起，250 个同步检查里 90 个不同），只用于开发者对照。
- `--input` 脚本不带选项时仍然异步，原有的输入脚本基准不变。`run_recorder.py --liquid-frame-sync` 自己设置 `TH175REC_LIQUID_FRAME_SYNC`，命令行没有给选项时启动器不覆盖它；`run_recorder.py` 不带这个选项的普通录制现在也按默认开着录。`run_recorder_windows.py` 走环境变量接口，不受影响。
- 代价：逻辑线程每帧在 barrier 处等液体线程。`recorder.log` 现在记下等待的总时间、最长一次和超过 4 ms 的次数。这台机器（Proton）上芙兰 Hard 第一关 16,201 帧平均每帧等 1.09 ms（共 17.6 秒），最长 6.3 ms，超过 4 ms 9 次；标题画面 900 帧平均 1.08 ms，最长 1.2 ms。都在 16.7 ms 的帧预算里，游戏照常 60 帧。
- 验证：`lsync-rec`（`--player --frames 900`，新默认）写出标志 `0x30` 的录像，`lsync-play` 900/900 帧、15/15 同步检查通过；芙兰 Hard 第一关（标志 `0x34`）回放 270/270 通过。

## touhouonline 启动器里播放（2026-12-16）

eagler-touhou 的启动器有一个各作共用的录像工作区：录像列表、进度条、播放/暂停、倍速（0.5、1、2、4、8 倍和全速）和拖动跳转。界面在启动器（`ReplayWorkspace.tsx`、`ReplayTransport.tsx`、`ReplaySeekBar.tsx`），它通过 `playback` 命令（`inspect`、`open`、`pause`、`play`、`seek`、`rate`）指挥运行时 iframe，iframe 里由 `common/browser/local-replay.mjs` 管调度：播放节奏、倍速、跳转时快进、进度上报。th075 是第一个接入的。th175 的 `web/eagler-shell.mjs` 在 `options.replayViewer` 打开时不启动游戏，只导入原版文件，然后把录像交给 `createLocalReplay`：

- **导入**：录像放在存档同一个 IndexedDB 的 `replay/` 下。写入时检查魔数、格式版本和 CRC，最大 64 MB。启动器在工作区打开期间把文件写进正在运行的运行时，所以 `replay/` 下的写入和删除在这时也允许，存档照旧要先退出游戏。正在播放的录像被改名或移动时，启动器发 `relocate`，播放不中断；往前跳重开时，文件已经不在原处就用内存里的那份。启动器只认 `.rpy`；旧的 `.th175r` 内容格式相同，改名为 `.rpy` 就能导入。
- **列表信息**：`inspect` 只读录像头。启动器的元数据要求每份录像分关卡，th175 的录像是整段，所以只报一段"全程 m:ss"，帧数取 `INFO`，日期是开始录制的本地时间。角色和难度不知道，报 −1。
- **检查**：打开前要求录像带内嵌存档、`GAME` 三个文件的大小和 SHA-256 与导入的原版文件相同，否则拒绝并说明原因，和 th175rec.exe 一样。原版文件的哈希由 package worker 算，第一次打开时约 7 秒，之后缓存。宿主不算同步哈希，网页上回放分开了看不出来。
- **一次打开一个宿主实例**：每次打开、每次往回跳，都在新的 canvas 上新建一个宿主（新的 Wasm 内存），从游戏开头按录像跑（`--play /replay.rpy`，存档用录像内嵌的，写在实例自己的内存文件系统里，不碰玩家的存档）。Wasm 编译结果、着色器编译器和导入的原版文件各实例共用。开始播放约 3 秒。
- **宿主接口**（`entry_probe.cpp`）：`th175_replay_hold` 停掉宿主自己的主循环，之后由 `local-replay.mjs` 调 `th175_replay_step(render, audio)` 一帧一帧地走，顺序与 `browser_frame` 相同；另有 `th175_replay_frame`、`th175_replay_total`、`th175_replay_ended` 和 `th175_replay_close`。
- **跳转**：往后跳是不画画面地快进：脚本照常执行，每帧的画布命令直接清掉，不画。第 22 篇已经验证过，不画画面的运行 trace 与画画面的逐字节相同。快进约 0.7 ms/帧，5,000 帧约 3.6 秒。往前跳，或者播完后再跳，是新实例从头快进。暂停时跳转停在目标帧上。全速播放（画画面）约每秒 500～600 帧。
- **声音**：只在 1 倍播放时出声。暂停、跳转、其他倍速和页面隐藏时停住 BGM 和音效，回到 1 倍时 AudioWorklet 清空正在播的曲目，按游戏当前的位置接上（`audio-output.mjs` 的 `resync`）。
- **内存**：SDL3 的 Emscripten 鼠标代码在 `document` 上加了三个监听，`SDL_Quit` 不移除。它们会让每个结束的实例连同整个 Wasm 内存留着，每往回跳一次多占约 270 MB。shell 记下每个实例在 `window` 和 `document` 上加的监听，关闭实例时一起移除，之后旧实例都能回收。
- **构建**：`tools/build-eagler.mjs` 在 monorepo 里把 `common/browser/local-replay.mjs` 复制进运行时，启动器的产品目录在 th175 的 `runtimeAssets` 里登记了它。

验证用 `tools/test_eagler_replay.mjs`：它扮演启动器的父页面，导入录像，打开、跳转、暂停、倍速，比较宿主状态（帧号、VM 状态、加载次数、活着的画布和资源数、场景）。四份录像都通过：human-3（格式 1，由 trace 转换）、神奈子 Hard 第一章、芙兰 Hard 第一关（格式 2，固定调度）、新默认录的 `lsync-rec`。检查的内容：

- 往后跳到第 N 帧，再往前跳（重开），再往后跳回第 N 帧，状态相同；
- 画着画面全速播到结尾，与直接跳到结尾的状态相同；
- 暂停后帧号不动；
- 1 倍每 2 秒 115～119 帧；
- 连续重开后，被替换的实例全部回收。

```bash
python3 -I tools/build_web_probe.py --assets none --work work/web-replay
cp ../eagler-touhou-th175/common/browser/local-replay.mjs work/web-replay/
python3 -I tools/serve_web_probe.py --work work/web-replay --port 8191
node tools/test_eagler_replay.mjs --url http://127.0.0.1:8191/ --game <游戏目录> --replay <录像.rpy> [--replay …] \
  --playwright <playwright-core/index.mjs> --browser <chrome-headless-shell>
```

真实启动器里也走了一遍（eagler-touhou `feat/th175`，`launcher/scripts/serve.mjs`，Playwright 操作页面）：导入原版文件 → 游戏设置 → 录像"管理" → 导入神奈子 Hard 第一章 → 列表显示 60.9 KiB、录制日期和"全程 2:29" → 播放 → 暂停后点进度条 60% 处，4.4 秒到第 5,365 帧 → 点 25% 处，4.3 秒回到第 2,235 帧 → 4 倍速 2 秒 463 帧 → 重播回到第 0 帧。

还没有的：网页上录 `.rpy`（移植版宿主只播放，不录）；同步检查（见上）；按关卡分段（录像是整段的）。
