# th175 移植计划（接手说明）

最后更新：2026-11-29。完成一项后更新本文件的"进度"和对应条目；细节写进 `notes/` 下的分篇。

## 目标

把東方剛欲異聞（th175）移植到网页（eagler-touhou）。做法是**行为反编译，并用原版逐条对照来验证**：原版不能存录像，所以我们自己做了录制器（第 21 篇），用它录下原版的脚本可见行为，再让移植版宿主回放同一份输入、输出同格式的 trace 逐条比较（第 22 篇）。第一处不一致就是下一个要还原的地方。字节匹配重编已判断不可行（插件全部 /GL LTCG、两个 MSVC 版本、部分 clang 目标文件），长期方向是静态重编译，也同样用这套对照验证。

## 工作循环

```bash
# 1. 录原版（弹出全屏游戏窗口；默认替换 steam_api.avs，不需要 Steam 客户端）
python3 -I tools/run_recorder.py <名称>                  # 玩到关窗；--frames N 自动结束，其余选项见 notes/21；同时写 replay.th175r（notes/25）
# 2. 录像 → 回放脚本
python3 -I tools/rectrace.py input work/oracle/runs/<名称>/trace.bin work/oracle/inputs/<名称>.txt
# 3. 移植版回放并对照，报告第一处差异
python3 -I tools/run_port_oracle.py <名称>
```

看第一处差异 → 在原版插件里找对应实现（Ghidra 工程在 `work/ghidra-runtime/<模块>`，模块镜像在 `work/modules-relocated/`）→ 在宿主还原 → 重新对照。无界面查 Ghidra 用 `tools/ghidra/run.sh <工程> <模块文件> Decomp.java <输出> 0x地址…`（反编译）或 `Mem.java`（引用、虚表、字节、指令搜索，参数见文件头）。每轮做完跑一遍回归（见第 22 篇"回归"），把发现写进第 22 篇的表格。

## 规则

- 仓库里不能有原版资源或由原版资源导出的内容。`work/` 已被忽略，录像、反编译报告、解包文件都放在这里。
- 不写 Steam 存档目录。录制和回放都从 `work/oracle/fixture` 的存档副本开始。
- 只在用户要求时提交、推送；远程是 `origin`（github.com/IAmNotGrass/th175）。
- 比较规则（哪些差异被视为相同）写在第 22 篇，改 `rectrace.py compare --port` 时同步更新。

## 进度

| 项 | 状态 |
| --- | --- |
| 录制器：确定性录制、回放脚本、对照工具 | 完成（第 21 篇） |
| 移植版 trace 与对照 | 完成（第 22 篇） |
| human-3（帧号 0–9,004）对齐 | 全部一致：12,591,449 条，浮点容忍 0（第 22 篇第六轮） |
| story-marisa-1（Windows 上录，帧号 0–41,471）对齐 | 关闭液体结果流、对固定调度基准：粒子状态与脚本 74,622,031 条全部逐位一致（第 22 篇第八轮） |
| reimu-2（Linux 上录的灵梦故事模式，帧号 0–93,615）对齐 | 关闭液体结果流、带原版的 vspace 内存记录、对固定调度基准 `reimu-2-sync2`：粒子状态与脚本 135,319,540 条全部逐位一致（第 22 篇第十轮） |
| autoplay 分支的八份录像（第 22 篇第十一轮） | 全部一致：芙兰 Easy 通关 50,267 帧 66,745,475 条、村纱 Easy 通关 69,204 帧 94,004,005 条（Windows 原版录、Proton 回放），宿主录像 menus-1、pause-marisa-1、practice-marisa-1/2、story-kanako-1、story-marisa-1；粒子状态逐位一致，网页版 trace 与 Linux 宿主逐字节相同 |
| 液体求解器 | 完成（第 27 篇）：`tools/probe_liquid.hpp`，Marisa 和 human-3 的粒子状态逐帧逐位一致；绘制未做 |
| plang 剧情脚本 VM | 完成（第 23 篇）；气泡和立绘的绘制也已完成（第 28 篇第三轮），reimu-2 的对话帧与原版逐像素相同 |
| vspace 碰撞 | 完成（第 24 篇）；全部录像的查询与原版一致（第十一轮改正了层数循环跑满时的格子单位）。新实体前两次查询的单向 barrier 取决于原版未初始化的堆内存，对照时用录制器的 vspace 内存记录（`--vspace-log` / `--vspace-memory`） |
| 录像 mod（E） | 完成（第 25 篇）：`.th175r` 录像、录制与回放、Windows 启动器；human-3 回放与原录像逐条一致。Windows 本机已验证：Windows 上录的 Marisa 在 Linux 上回放 691/691 个同步检查通过 |
| libm 逐位一致 | 完成：Linux 宿主与网页版都与原版相同（按 double 调用再转 float） |
| 网页版对照（D） | 完成：Chrome 中 Marisa 全程 41,472 帧、reimu-2 全程 93,617 帧的 trace 与 Linux 宿主逐字节相同（第 22 篇第八、十轮）。网页版编译带 `-mno-nontrapping-fptoint`（越界的浮点转整数与 x86 相同），内存上限 2 GB |

## 待办

字母只是分组，不是严格的先后。当前节奏：

1. B 新录像：human-3、Marisa、reimu-2 和 autoplay 分支的八份（芙兰、村纱通关，神奈子开头，菜单、暂停、教程）都已全部一致，主线要继续就需要覆盖更多内容的录像（其他角色、Normal/Hard、free battle、挑战、结局后的解锁等）。用录像 mod 在 Windows 或 Linux 上录，**录制时加 `--liquid-frame-sync`**（否则有水之后回放会与实际操作分开，第 22 篇第九轮），交回 `.th175r`；对照前用 `tools/replay_without_liquid.py` 去掉液体结果流，原版加 `--liquid-frame-sync` 回放得到基准（第 27 篇）。灵梦故事模式 reimu-2 已全部一致（第 22 篇第十轮）。对照基准用 `run_recorder.py --play <去掉液体流的录像> --no-record --liquid-frame-sync --liquid-diagnostic-from 1 --vspace-log` 录，宿主加 `--vspace-memory <同一次运行的 vspace-memory.bin>`。
2. ~~D 网页版对照~~ 完成。每份新录像也用 `tools/run_web_oracle.mjs` 在 Chrome 里跑一遍（Linux 上 playwright-core 装在 `work/vendor/web-toolchain`）。
3. ~~内存~~ 完成（第 29 篇）：BGM 只保留最近两首的解码结果、销毁的 vspace 节点按原版在下一帧释放、SDL 音频队列封顶。reimu-2 峰值常驻 1,529 → 775 MiB，过程中稳定在 450–560 MiB；网页版 wasm 堆峰值 382 MiB（原来超过 1 GB 失败）。剩下的主要是纹理，与原版开着的资源缓存一致。
4. ~~A 的其余各项~~ 完成（第 28 篇第三轮）：开场标志、注音、plang 气泡与立绘已与原版逐像素一致，tilemap 的 Frameset 图块原版本来就只画第 0 帧。截图对照剩下的见第 28 篇"剩下的差异"：紫色烟雾等 `int frame` 着色器的大参数 sin（GPU 相关，不算宿主错误）；标题球体、火球等的细小纹路，疑为 `sphere.fx` 等超越函数在两条 GPU 路径上的精度差，未排除 ripple。
5. 宿主录像（第 22 篇"在宿主上录、在原版上对照"）：autoplay 分支交回的六份已对照完（第十一轮）。`AUTOPLAY.md` 末尾的"接口需求"还没做：音乐室的 `_audio_enable_analyze`/`_audio_get_freqamount`、按键设置的 `_input_get_char`/`_input_get_devicename`、暂停后重新开始的 `_composition_hold_resourcecache`/`unhold`、网页版高速运行时的音频声道回收。`run_entry_probe.py --title --record` 记下宿主上玩的按键和起始存档，原版用 `run_recorder.py --input … --saves …` 回放得到基准再对照。人玩的和 autoplay 程序生成的按键脚本都走这条路。autoplay 的任务说明见 `AUTOPLAY.md`（宿主 `--autoplay agent.nut` 接口已加）；建议跑在宿主上（比实时快、能直接读脚本状态），目标是覆盖面（其他角色、free battle、挑战、音乐室、设置、各角色结局），放在单独的目录，不改 `probe_*.hpp` / `entry_probe.cpp`。
6. `WINDOWS-CHECK.md` 的 human-3 部分没有交回结果；它要回答的问题已由 Marisa 回答（Windows 录、Linux 放），可以删掉。

### A. 主线：沿对照顺序补实现

完成标准：每份录像全部没有差异，然后换下一份。human-3 已达到（第 22 篇第六轮）。

1. ~~libm 逐位一致~~ 完成。原因不在 libm 本身：原版的数学函数把 float 转成 double 调用 CRT，再舍入成 float；宿主的 sqstdmath 用了 float 版本（sinf 等）。宿主改为同样按 double 调用后，glibc 的结果舍入成 float 与原版完全相同，`--ulps` 已默认 0。如果网页版（D 项）发现 musl 的 double 结果舍入后不同，再考虑静态重编译原版的数学函数。
2. 绘制：用逐帧截图对照（第 28 篇。第四轮（芙兰、村纱）改了两处：composition 的屏幕是配置的分辨率、客户区只是窗口（`--resolution`），内置图片/画线着色器先把顶点颜色钳到 [0,1]；新看到的落下水滴位置、红魔馆门窗轮廓未处理。录制器 `--capture`、宿主 `--capture-frames`、`tools/capture_image.py`）。液体已画（reimu-2 第 5,000 帧水块逐像素同形）。画线、GIF 资源的 Sprite 几何、文字基线、注音粗细已按原版改好（第 28 篇第二轮）。文字按绘制位置的小数部分逐字取整后，`SCORE:` 等文字与原版逐像素一致。第三轮（第 28 篇）：开场标志（RGB 的 PNG 补 alpha 255）、注音（用默认字体）、plang 气泡和立绘（按 PLangVM 的 prepare/draw 实现）都已逐像素一致；reimu-2 每 600 帧一张的 156 张对照里，剩下的一类是 `ground_wave.fx` 等把 float 的位当 `int frame` 读、sin 参数约 10⁸，结果取决于 GPU（原版走 DXVK/Vulkan，宿主走 OpenGL），不算宿主错误；另一类是标题球体、火球内部的细小纹路，疑为着色器超越函数在两条 GPU 路径上的精度差（ripple 的 step 只用种子固定的 rand，未在真实运行里比过）。
3. ~~液体~~ 完成。原版的不确定性来自工作线程的调度（积压决定步长），录制器 `--liquid-frame-sync` 固定后逐位可复现；宿主按同样的调度实现了求解器，粒子状态逐位一致（第 27 篇）。历史上异步调度录的录像（不带固定调度）在有水之后与宿主不同，对照时要用固定调度基准。

### B. 录像覆盖

主线推进到哪里，就录哪里。需要的录像：每个可选角色的故事模式、每一关、free battle、挑战（charenge）、结局、设置与按键配置。命名用 `<内容>-<序号>`，例如 `story-marisa-1`。

### C. 精度

- 查清音频和 `setposition` 那几串调用为什么会换顺序（推测是遍历以对象为键的表，顺序随堆地址变化）。

### D. 网页版

把 `--trace`/`--replay` 接进网页构建，让对照也能在浏览器里跑。

### E. 录像 mod（给玩家）

完成，见第 25 篇。玩家把 `th175rec.exe`、`th175rec.dll` 放到游戏目录：直接运行是录制（关游戏后存到 `replays\`），把 `.th175r` 拖到 exe 上是回放。录像带游戏版本哈希、起始存档（内嵌副本）、确定性设置和每 60 帧的同步哈希，human-3 只有 8,781 字节；完整 trace 由我们在本地回放重跑得到（`rectrace.py replay-input` 也能转成输入脚本）。`python3 -I tools/build_recorder.py --dist` 打包玩家下载。

剩下的：Windows 本机实测；DirectInput 手柄和 Steam Input 不录（运行时隐藏 DirectInput 手柄）；不能按关卡切分，也没有暂停、快进。

只有原版模式下录的录像对反编译有用；mod 新增模式里录的只能验证 mod 自己。

### F. 以后：联机

已确认所有脚本只读 `_vpad1`，原版没有任何双人模式，所以联机对战和合作都要先新做一个双人模式，这是游戏改造，不只是网络同步。延迟锁步可以建立在现有的确定性输入注入上；原版的液体在多次运行间不确定，移植版的液体按固定调度计算，是确定的。回滚需要完整的状态快照，在闭源二进制上很难，在完成反编译的移植版上容易得多。建议等主线完成后，在移植版上做。

## 从哪里读起

- `notes/21-oracle-recorder.md`：录制器、确定性固定项、录像格式。
- `notes/22-port-trace.md`：宿主 trace、比较规则、每一轮发现的差异、当前结果和回归命令。
- `notes/23-plang-vm.md`：剧情脚本 VM 的格式与执行规则。
- `notes/24-vspace.md`：碰撞空间（几何、形状测试、四叉树顺序、推回、方向探测），以及"影子对照"的做法：先用录像结果驱动、统计宿主结果的不一致，降到 0 再切换。
- `notes/25-replay-mod.md`：玩家用的录像 mod：`.th175r` 格式、录制与回放、同步哈希、存档隔离、Windows 启动器。
- `notes/26-liquid-solver-handoff.md`：Windows 上的会话交接液体对照时的记录（固定调度基准、浏览器对照命令）。
- `notes/27-liquid.md`：液体引擎：工作线程调度、原生函数、粒子与网格、每一步的计算顺序、粒子快照对照。
- `notes/28-frame-capture.md`：逐帧截图对照：录制器截原版后备缓冲、宿主截图、帧的对应、液体绘制的结果和剩下的画面差异。
- `notes/29-memory.md`：宿主内存：`TH175_MEMSTAT` 测量、BGM 解码、vspace 节点释放、音频队列。
- `HANDOFF.md`：从项目开始到现在的阶段记录。
- `WINDOWS-CHECK.md`（临时）：在 Windows 原生环境构建录像 mod、回放 human-3 并与 Linux 上的原版录制逐帧对照的任务说明，数据在 `share/human-3/`。结果交回后删除。
