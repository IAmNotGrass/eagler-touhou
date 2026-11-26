# 22 · 移植版 trace 与原版逐条对照

2026-11-26。用原版录像驱动移植版宿主，输出与录制器（第 21 篇）同格式的 trace，再逐条比较脚本可见行为。第一次对照就找出并修正了 9 处移植版与原版的差异。用真人录像 `human-3` 驱动宿主，前 10 帧 12,323 条脚本记录与原版一致；第一处剩余差异是还没实现的 GIF 动画资源。

## 组成

| 文件 | 作用 |
| --- | --- |
| `tools/probe_trace.hpp` | 宿主侧 trace。宏把宿主代码里的 `sq_newclosure`/`set`/`rawset`/`newslot`/`arrayappend`/`call`/`wakeupvm` 接到记录器，对应录制器在原版里改写的 SquirrelAPI 槽位。原生函数通过模板生成的跳板包装，不占用闭包的自由变量。编码和固定规则（脚本时钟、fps、音频与液体流、加载计数）与录制器相同 |
| `tools/entry_probe.cpp` | 新增 `--trace`、`--replay`、`--startup`（下文的启动配置），并修正了下表各项行为 |
| `tools/run_entry_probe.py` | 新增 `--trace`、`--replay`、`--saves-from`（每次从同一份存档 fixture 开始）。带 `--trace` 时自动使用 `--startup` |
| `tools/run_port_oracle.py` | 一条命令完成：用 `work/oracle/inputs/<名称>.txt` 驱动宿主，再与 `work/oracle/runs/<名称>/trace.bin` 比较 |
| `tools/rectrace.py compare --port` | 移植版对照模式（规则见下） |

Squirrel 改用 `SQ_EXCLUDE_DEFAULT_MEMFUNCTIONS` 编译，由 `probe_trace.hpp` 提供内存函数。对象一释放，它的编号就作废，和录制器用 HeapFree 的做法一致。Linux 构建改用 C++17，网页构建原本就是。

## 对照规则（`--port`）

- 从第一次深度 0 的闭包调用（启动脚本）开始比较。在此之前是各插件和宿主的初始化，两边注册顺序不同，这部分只用来学习原生函数的名字。
- 原生函数按名字比较。原版名字后面的 `@模块+地址` 去掉；值里出现的原生函数按注册时的槽名比较。
- "把原生函数写进类或表"的注册记录不比较：宿主可能是第一次用到时才注册，原版是在初始化时注册。
- 返回 0 和返回 1 并压入 null，对脚本是一样的，视为相同。
- 同一原生函数的一串连续调用，如果只是顺序不同、内容一致，就接受，并在报告中计数。目前只出现过一次：BGM 那组音量调用里几个对象换了位置。推测是遍历以对象为键的表，顺序随堆地址变化，未确认。
- lang_squirrel 自己的原生函数（`_copy_table`、`_dump`、`_exec`、`_force_release`、`_get_refcount`、`newthread`、`_restore`）在原版里没有被包装，所以宿主里对应的实现也是透明的：不记录调用，但它们内部的 API 调用照常记录。宿主里代替 sqstdio 的 `file` 类和 CRT 的 `rand`/`srand` 也按这条处理（`th175_trace::TransparentScope`）。

## 对照中发现并修正的差异

| # | 原版行为 | 宿主原来 |
| --- | --- | --- |
| 1 | 入口是 game.exe 内嵌包里的启动配置（哈希 `ac407cde`）：按优先级加载插件，然后执行一段 SqFunction，依次是 `_system_enable_vsync(true)`、定义空的 `::main`、`_exec("lib/script/boot.nut")`、若 main 被替换则调用 `::main()`。宿主 `--startup` 读取这份配置并原样执行其中代码 | 直接执行 boot.nut，再从 C++ 调用 main |
| 2 | 启动完成、VM 挂起后，内核在第一次 tick 之前先唤醒一次协程 | 没有 |
| 3 | 每次 tick 唤醒前：newslot `is_skipframe`；rawset `_CLIENT_WIDTH/HEIGHT`、`_SCREEN_WIDTH/HEIGHT`；`_vpad1`–`_vpad4` 各 newslot 32 个字段（right、left、down、up、lt/rt/lx/ly/rx/ry 的正负、button1–16，即动作 0–31），值为按住帧数 | 只 rawset `_vpad1` 的 12 个字段，还多了原版没有的 `bottom` |
| 4 | `_system_enable_vsync(bool)`，无返回值 | 未注册，脚本跳过调用 |
| 5 | `_system_get_fileattributesraw("system.dat")` 返回 0x20（ARCHIVE） | 0x80 |
| 6 | `_vspace_set_viewport`/`_vspace_set_worldmetrics` 返回整数 0（液体的同类函数不返回值） | 无返回值 |
| 7 | 加载状态表依次 rawset total、active、finished；按录制器规则 total = finished = 自上次清零以来 `_composition_create_resource` 的调用次数，active = 0 | newslot，顺序为 total、finished、active，计数包含 sprite 等其他资源 |
| 8 | `_restore` 用 newslot 建表槽 | rawset |
| 9 | 脚本的 `rand()` 是 lang_squirrel 静态 CRT 的 MSVC LCG：`s = s*214013+2531011`，返回 `(s>>16)&0x7fff`，`RAND_MAX` 为 32767。另有两个隐蔽行为：lang_squirrel 加载 `data/script/scene/battle_stage.nut` 时会多调用一次 `rand()` 并丢弃结果（`0x5deb1ca` 处的字符串比较）；随机状态按线程保存，启动和第一次唤醒在内核主线程，之后的 tick 在游戏线程，从种子 1 重新开始 | glibc `rand`，`RAND_MAX` 为 2³¹−1 |

第 3、9 项正常游玩时也生效，第 1、2 项只在 `--startup` 下生效。加载画面的光点位置是 `rand() % 700 - 60`，绘制时再加 `rand() % 5` 的抖动，第 9 项就是靠它逐步定位出来的。

## 第二轮：推进到第 1,222 帧

| # | 发现 | 处理 |
| --- | --- | --- |
| 10 | 每个 GIF 资源都会创建一个动画实例，并用 `sq_set` 挂到资源对象的 `animation` 成员上（本局 301/301；PNG 和 def 都没有）。这局里动画实例之后再没出现在任何原生调用中 | 资源类声明 `animation` 成员，GIF 创建最小动画实例并挂上。动画方法留给 FramePointer |
| 11 | 宿主每建一个 canvas 都新建类并重新注册方法，到第 975 帧把 2,048 个跳板用完，之后的方法调用不再记录，看起来像脚本走了另一条分支 | 同一函数指针加同一名字只包装一次；表满时在 stderr 报警 |
| 12 | 故事菜单的关卡列表在一段文字里用了多种颜色（`\C[220,0,0]操作練習` 加两行白色），宿主报 "mixed textbox colors are not implemented" | 逐字记录颜色；出现多种颜色时按颜色拆成同尺寸、同原点的几层纹理，绘制时逐层乘各自颜色。单色文字走原路径 |
| 13 | 标题缓动的 `blend` 透明度与原版差 1 ULP。脚本用了 `sin`/`cos`，原版是 32 位 MSVC CRT（SSE2 版 Intel libm），宿主是 glibc，个别输入下结果最后一位不同 | Linux 构建改为 `-msse2 -mfpmath=sse`，与原版和 wasm 的单精度语义一致，但这处差异仍在。比较工具加 `--ulps`（`run_port_oracle.py` 默认 1），被容忍的浮点单独计数。要逐位一致，需要让宿主用原版的 libm 实现 |

比较工具新增：写入目标是类的记录不比较（建类过程）；浮点 ULP 容忍；报告按函数名列出被重排的调用串。

## 第三轮：进入第一关加载

证据来自 composition.avs 的 RTTI 类（`AnimationSet_GIF`、`TimeLine`、`FramePointer`）、tilemap.avs 与 regex.avs 的反编译，报告留在 work 下。

| # | 发现 | 处理 |
| --- | --- | --- |
| 14 | `_tilemap_restorefile` 返回的是表：newslot `layer`、`chip`，委托表里 `_get` 提供 cols/rows/gridsize/numlayer，其余键报 "index not found"；`_set` 一律报 "can't set value"。地下关卡用到 Frameset（多帧）图块 | 宿主改为表加委托，接受 Frameset 图块（目前只画第 0 帧） |
| 15 | `_composition_create_framepointer(resource[, name])`：资源是 GIF 时返回 FramePointer 实例，并在函数内用 `sq_set` 把一个 keyframe 对象写进它的 `keyframe` 成员；不是 GIF 的资源不返回值。本局脚本对 FramePointer 只调用 `step()`（60,237 次），再交给 `canvas.plot`（69,110 次）和 `canvas.blit`（963 次） | 新增 `tools/probe_animation.hpp`（不依赖 SDL）与宿主绑定：`_get`（frame、total_frame、width、height、tall、key_count、key_index）、`seek`、`step` |
| 16 | 时间轴：GIF 延迟（1/100 秒）换成 60 Hz 帧数为 `floor(d×0.6)`，换回毫秒对不上时再加 1；延迟为 0 的帧与下一帧同起点，图像被下一帧替换（游戏 GIF 里 5,012 帧中有 851 帧延迟为 0）。`step()` 让计数加 1 并对总长取模；当前关键帧从 `tick % 总长 + 1` 起逐段扣除时长得到 | 同上，`tools/test_animation.cpp` 覆盖这些规则 |
| 17 | 关键帧参数：读取帧之前先找 `<gif>.timeline`，没有再找 `<gif>.ini`（游戏里有 1,084 个 ini、0 个 timeline，本局 290 个 GIF 中 262 个带 ini）。`[N]` 节写 offset.x/y 和 collision.K.{shape,left,top,width,height,angle}；没写的节读取时复制第 0 节；某节第一次出现键时先继承第 0 节的 offset；只处理以换行结尾的行，9 个文件最后一行没有换行，这一行被忽略 | 解析并保存；碰撞参数尚未接到 vspace |
| 18 | 绘制：`plot`/`blit` 记下 FramePointer 当时的计数，渲染时按这个计数取关键帧，把对应 GIF 帧当作整帧 Sprite 画出，中心设为 −offset；之后脚本调用 `center(x,y)` 实际得到 `(x−offset.x, y−offset.y)` | canvas 命令增加帧号与偏移 |
| 19 | 原版 GIF 解码每帧独立：不处理 disposal，忽略 Left/Top，透明索引保留调色板颜色、alpha 为 0；没有图形控制扩展的帧沿用上一帧的延迟和透明索引。游戏里 1,805 个 GIF 全是整幅帧，但有 13 帧依赖"透明处露出上一帧"，GIFLIB 式合成会显示上一帧像素，原版不会 | 宿主解码改为原版规则 |
| 20 | `_regex_match` / `_regex_search`（regex.avs）是 MSVC `std::regex`（ECMAScript）的整串匹配和搜索，返回 bool | 用 `std::regex` 实现，按模式缓存 |
| 21 | 液体：原版内部状态本身不可逐位复现（第 21 篇），回放时用录像里的查询结果 | 仅回放模式注册替身：动作类返回 0，查询类返回录像流里的值 |

未确认：时间轴的循环标志来自 GIF 帧记录 +0x318，全模块找不到写入它的指令，按 0（不循环）处理。若为 1，三帧以上的时间轴在构建时会被打乱，所以实际应为 0；`step()` 本身总是取模，这个标志只影响构建。keyframe 对象和 `animation` 对象的方法、FramePointer 的 `create_keyframe`/`remove_keyframe` 未实现，本局没有调用。

## 第四轮：第一段剧情对话

| # | 发现 | 处理 |
| --- | --- | --- |
| 22 | 剧情脚本 VM（plang）由 game.exe、plang.avs、lang_squirrel 三处合作实现，规则见第 23 篇 | `tools/probe_plang.hpp`、`tools/test_plang.cpp` |
| 23 | `talk.nut` 把 VM 实例交给 `canvas.plot`，VM 是 composition 的可绘制对象 | 接受并排入队列，暂不绘制 |
| 24 | `canvas.line(x0,y0,x1,y1,r,g,b,a)` 排入一条 kind 2 命令，队列满时静默失败，并清掉修饰目标。加载画面的光点就是长度为 0 的线 | 排入队列，暂不绘制 |
| 25 | `_input_wait_release(手柄×32[, 帧数])` 立即把该手柄 32 个字段 newslot 为 0。此后除四个方向外的字段都读 0，直到没有任何非方向键按住，或帧数用完（帧数默认 −1，即一直到松开） | 实现 |
| 26 | `_system_get_renderfps` 返回 60 | 实现 |
| 27 | `_gameobject_overload` 的方法名为 null（或找不到）时清除对应槽位 | 实现 |
| 28 | vspace 的 `lookup_collisions`（bool）和 `direction_test`（int）宿主还没实现 | 和液体一样，回放时用录像里的结果（`rectrace.py input` 输出这两个流，录制器忽略不认识的流名） |

比较报告里 `setposition` 有 1,107 串调用只是顺序不同。`talk.nut` 遍历以对象为键的表来更新说话对象的位置，顺序随堆地址变化，和音频那几串是同一类情况。

## 第五轮：vspace 碰撞与输入保持

| # | 发现 | 处理 |
| --- | --- | --- |
| 29 | vspace 查询：接触收集、单向 barrier、形状测试、四叉树候选顺序、推回、方向探测、接触列表，以及提交时由动画关键帧生成的子形状。规则见第 24 篇 | `tools/probe_vspace.hpp` 重写。306,913 次 `lookup_collisions`、20,840 次 `direction_test` 与原版全部一致后，去掉了这两个回放流 |
| 30 | 输入的"保持"：游戏对象的保持组（`_input_set_hold_groupmask`，这里是 1）不活动时（例如 `_gameobject_limit_group(10, 24)` 冻结 10 帧），开启了保持的动作在冻结期间按下并按住不到 hold max 帧的，冻结结束时计数从 1 重新开始。宿主原来按"超过 30 帧后每 5 帧重复"猜测，是错的 | 照 input.avs 012f1a40 实现 |
| 31 | vspace 的句柄参数不是整数时，原版以默认值 0 读取，找不到实体，静默返回 | 改为静默返回 |
| 32 | 关闭 VM 时 plang 的 SqFunction 任务在引用表销毁后才释放线程，触发断言 | 关闭时跳过释放 |

## 第六轮：浮点逐位一致，human-3 全部一致

| # | 发现 | 处理 |
| --- | --- | --- |
| 33 | 脚本的数学函数（lang_squirrel 的 sin、cos、sqrt、pow、atan2 等 15 个）把 float 参数转成 double，调用 MSVC CRT 的 double 版本，再用 FSTP 舍入成 float。宿主的 sqstdmath 按 C++ 编译，选中了 float 重载（sinf 等），个别输入下最后一位不同，每帧累积，在第 3,139 帧放大到 3 ULP（第二轮第 13 项） | 宿主在标准数学库之后重新注册这 15 个函数，按 double 计算再转 float。glibc 的 double 结果舍入成 float 后与原版完全相同：整份录像 0 个浮点差异，`run_port_oracle.py` 的 `--ulps` 默认改为 0。网页版（emscripten/musl 的 double libm）还需要在浏览器里对照确认 |
| 34 | 数学修正后，第一处差异移到第 8,274 帧（之前 11,844,151 条一致）：结算画面多行文字 `char_spacing` 为 2 时原版宽 142，宿主 140。布局（composition 0f375b10）中每个字符块，除行末最后一个外，都给行宽加 `char_spacing`；`\n` 也是一个块（没有字形，宽 0），它的间距记在下一行行首。所以换行之后的每一行都比按字符算出的宽 `char_spacing`。这只影响行宽和按行宽的对齐，不影响字形位置。自动换行产生的行没有这一项 | 宿主加行首量 `lead` |
| 35 | 建块时（0f375460）`\r` 和 `\t` 的块直接释放，不进入布局 | 宿主跳过，不再报"未实现" |
| 36 | 录像的帧号从 0 开始，最后一帧号为 N 的录像需要宿主跑 N+1 帧；原来的默认值少跑一帧，最后一帧（含一次唤醒）没有对照 | `run_port_oracle.py` 默认帧数改为最后帧号加 1 |

## 当前对照结果

用真人录像 `human-3`（当前版本录制，帧号 0–9,004，覆盖标题、故事模式、第一段剧情、第一关战斗和结算画面）驱动 Linux 宿主：

- **12,591,449 条脚本记录与原版全部一致**，9,005 帧，浮点容忍为 0。vspace 碰撞全部由宿主自己计算。
- 2,145 段同一原生函数的连续调用只在顺序上不同（音频和 `setposition`，见 PLAN 的 C 项），按规则视为相同。
- 液体仍用回放流（影子对照显示宿主替身与原版不一致，这是预期的，液体尚未实现）。

回归（第六轮）：宿主检查 52 项、canvas 31 项、文字 32 项、tilemap 26 项、gameobject 28 项、vspace 原版指令对照 512 组加脚本检查 23 项全部通过；不带 trace 的标题运行 543/543 完成；网页版重新编译通过（wasm 2,948,914 字节）。plang 与时间轴的单元检查这一轮没有改动相关代码，未重跑。

## 用法

```bash
# 录像 → 回放脚本（第 21 篇）
python3 -I tools/rectrace.py input work/oracle/runs/human-3/trace.bin work/oracle/inputs/human-3.txt
# 宿主回放并对照
python3 -I tools/run_port_oracle.py human-3
# 或分步
python3 -I tools/run_entry_probe.py --mode sdl --main --frames 9005 --replay work/oracle/inputs/human-3.txt \
  --trace work/port/human-3/trace.bin --saves-from work/oracle/fixture --timeout 900
python3 -I tools/rectrace.py compare work/oracle/runs/human-3/trace.bin work/port/human-3/trace.bin --port
```

## 下一步

1. 换下一份录像（PLAN 的 B 项）：human-3 已全部一致，需要覆盖更多内容的真人录像（第一关之后、其他角色、free battle 等），从新的第一处差异继续。
2. 网页版接入 `--trace`/`--replay`（PLAN 的 D 项），在浏览器里跑同一份对照，确认 wasm 的 double libm 舍入成 float 后同样一致。
3. 绘制：plang 气泡与立绘、`canvas.line`、tilemap 动画图块按时间轴取帧。这些不进入脚本 trace，需要截图对照。液体放在最后（原版本身不逐位可复现，见第 21 篇）。
