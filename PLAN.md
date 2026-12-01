# th175 移植计划（接手说明）

最后更新：2026-12-01。没完成的在前，完成的放在后面的"已完成"。完成一项后把它从"待办"移到"已完成"；细节写进 `notes/` 下的分篇。

## 目标

把東方剛欲異聞（th175）移植到网页（eagler-touhou）。做法是**行为反编译，并用原版逐条对照来验证**：原版不能存录像，所以我们自己做了录制器（第 21 篇），用它录下原版的脚本可见行为，再让移植版宿主回放同一份输入、输出同格式的 trace 逐条比较（第 22 篇）。第一处不一致就是下一个要还原的地方。字节匹配重编已判断不可行（插件全部 /GL LTCG、两个 MSVC 版本、部分 clang 目标文件），长期方向是静态重编译，也同样用这套对照验证。

## 待办

字母只是分组，不是严格的先后。

### B. 录像覆盖（主线）

主线要继续，就需要覆盖更多内容的录像，每份都要对到全部一致。还没有录的：

- Hard 的通关，灵梦、魔理沙以外角色的 Normal 通关（Normal 目前只有灵梦、魔理沙，第 22 篇第十七轮）；饕餮的完整通关（autoplay 只推进到第 8 关，第 22 篇第十六轮）；魔理沙、灵梦以外的角色还没有真人录像。
- 其他结局、staff roll、通关后的解锁画面。
- 挑战（「剛欲な挑戦」，要解锁了的存档）；free battle（当前标题菜单没有找到入口）。

每份新录像的做法（第 22 篇第十一、十二轮）：

1. 原版基准：Windows 或 Linux 上录的录像用 `run_recorder.py <名字> --play <录像> --no-record --liquid-frame-sync --liquid-diagnostic-from 1 --vspace-log`；宿主上录的按键脚本用 `--input <input.txt> --saves <saves> --frames N` 代替 `--play`。录像录制时也要加 `--liquid-frame-sync`（否则有水之后回放会与实际操作分开），旧的异步录像先用 `tools/replay_without_liquid.py` 去掉液体结果流。
2. 宿主：`rectrace.py input` 把原版 trace 转成输入，`run_entry_probe.py --replay … --saves-from … --trace … --no-liquid-streams --vspace-memory <同一次原版运行的 vspace-memory.bin> --liquid-diagnostic …`，`rectrace.py compare --port` 和 `tools/compare_liquid_state.py` 对照。
3. 网页版：`tools/run_web_oracle.mjs --script-only --no-liquid-streams --vspace-memory …`，trace 应与 Linux 宿主逐字节相同。
4. 截图（第 28 篇）：原版 `--capture`，宿主 `--capture-frames`，`work/capture_match`。
5. 改了宿主之后，把全部已有录像重跑一遍（第 22 篇"回归"）。

### A. 绘制

对照方法（第 28 篇）：整帧用原版 `--capture`、宿主 `--capture-frames`、`work/capture_match`；要找哪一条绘制开始不同，用录制器 `--capture-draws F1,F2,…`（每条绘制之后的渲染目标、顶点、常量、采样器、像素着色器和输入纹理的各级 mip；可以加 `--speed 8`，截图前后自动降到 1 倍速）对宿主 `--trace-frame N1,N2,…`（每条命令之后的目标、算出的顶点、着色器文件和常量），帧先用整帧截图对准，`work/draw_match` 把两边逐条配对。

- 下一批逐条对照（第 28 篇"剩下的差异"）：七组截图合计还有 1,678,059 个不同像素，除去波纹领先、一张截图时机的问题和旋转精灵边缘经 bloom 扩散（第九轮），每张多在 3 万像素以下、差值不超过 4。
- GIF 动画的纹理（第 28 篇第六、七、九轮）：原版把多帧图竖着拼成单列的一张纹理（160×1280 等，没有换行排），第 k 帧 v = f32((k·高 + y) / 总高)；宿主每帧一张纹理。宿主改竖条后七组截图里 9 张有变化、多数变差，原因未查，仍未采用。
- 判断为两条 GPU 路径的差别、不改：原版的波纹纹理由游戏线程直接更新，渲染线程画的是几帧之前的命令，截图里波纹领先几帧（第 28 篇第六轮），领先量取决于线程快慢；旋转、缩放的点采样精灵离纹素边界极近的采样（第九轮）。

### E. 录像 mod 的剩余部分

- Steam Input 不录。DirectInput 手柄已经录（`DINP`，第 25 篇），但只在机制上验证过（回放送出的状态与录制时逐帧相同）：input.avs 只在按键设置把 DirectInput 按钮分配给动作后才交给脚本，要在脚本层验证，需要一份在按键设置里分配了 DirectInput 按钮的录像（Linux 上可以用 `tools/vpad.c` 的 `joystick` 模式造）。
- 不能按关卡切分，也不能跳转（原版没法在关卡开头重建完整状态）。
- 格式 1 的录像（2026-11-29 之前录的）没有实体边界，回放依赖进程的堆内容。

### F. 以后：联机

已确认所有脚本只读 `_vpad1`，原版没有任何双人模式，所以联机对战和合作都要先新做一个双人模式，这是游戏改造，不只是网络同步。延迟锁步可以建立在现有的确定性输入注入上；原版的液体在多次运行间不确定，移植版的液体按固定调度计算，是确定的。回滚需要完整的状态快照，在闭源二进制上很难，在完成反编译的移植版上容易得多。建议等主线完成后，在移植版上做。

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
- 不写 Steam 存档目录。录制和回放都从存档副本开始（`work/oracle/fixture`、录像内嵌的存档、宿主录像的 `saves/`）。
- 只在用户要求时提交、推送；远程是 `origin`（github.com/IAmNotGrass/th175）。
- 比较规则（哪些差异被视为相同）写在第 22 篇，改 `rectrace.py compare --port` 时同步更新。

## 已完成

| 项 | 状态 |
| --- | --- |
| 录制器：确定性录制、回放脚本、对照工具 | 完成（第 21 篇） |
| 移植版 trace 与对照 | 完成（第 22 篇） |
| human-3（帧号 0–9,004）对齐 | 全部一致：12,591,449 条，浮点容忍 0（第 22 篇第六轮） |
| story-marisa-1（Windows 上录，帧号 0–41,471）对齐 | 关闭液体结果流、对固定调度基准：粒子状态与脚本 74,622,031 条全部逐位一致（第 22 篇第八轮） |
| reimu-2（Linux 上录的灵梦故事模式，帧号 0–93,615）对齐 | 关闭液体结果流、带原版的 vspace 内存记录、对固定调度基准 `reimu-2-sync2`：粒子状态与脚本 135,319,540 条全部逐位一致（第 22 篇第十轮） |
| autoplay 分支的八份录像（第 22 篇第十一轮） | 全部一致：芙兰 Easy 通关 50,267 帧 66,745,475 条、村纱 Easy 通关 69,204 帧 94,004,005 条（Windows 原版录、Proton 回放），宿主录像 menus-1、pause-marisa-1、practice-marisa-1/2、story-kanako-1、story-marisa-1；粒子状态逐位一致，网页版 trace 与 Linux 宿主逐字节相同 |
| 依神姐妹、神奈子、饕餮的四份录像（第 22 篇第十六轮） | 全部一致：依神姐妹 Easy 通关 95,072 帧 164,672,688 条、神奈子 Easy 通关 92,143 帧 158,223,075 条、饕餮最远的一局 123,169 帧 184,098,488 条、饕餮第 8 关 22,948 帧 40,478,200 条，粒子状态逐位一致。改了两处：对象回调出错时与原版一样不中止（gameobject.avs 不看回调结果）；四叉树格子超过 48 个实体时的遍历快照（移到根格不清快照）。网页版逐字节相同 |
| 灵梦、魔理沙 Normal 通关（第 22 篇第十七轮） | 全部一致：灵梦 73,351 帧 99,928,243 条、魔理沙 69,175 帧 106,042,943 条，粒子状态逐位一致。改了一处：画布参数和原版一样接受 NaN（魔理沙第 45,714 帧 `translate(NaN, NaN)`）。网页版逐字节相同 |
| 音乐室、按键设置、暂停后重新开始（第 22 篇第十二轮） | 全部一致：按 `AUTOPLAY.md` 的接口需求补了 8 个原生函数的原版行为（含四个 pad 的按键分配、`_input_getstate` 为按着的键数），宿主录的 menus-2、musicroom-1、pause-marisa-2 与原版逐条一致，网页版逐字节相同 |
| 液体求解器 | 完成（第 27 篇）：`tools/probe_liquid.hpp`。原版的不确定性来自工作线程的调度（积压决定步长），录制器 `--liquid-frame-sync` 固定后逐位可复现；宿主按同样的调度实现，粒子状态逐位一致 |
| plang 剧情脚本 VM | 完成（第 23 篇）；气泡和立绘的绘制也已完成（第 28 篇第三轮），reimu-2 的对话帧与原版逐像素相同 |
| vspace 碰撞 | 完成（第 24 篇）；全部录像的查询与原版一致（第十一轮改正了层数循环跑满时的格子单位）。新实体前两次查询的单向 barrier 取决于原版未初始化的堆内存，对照时用录制器的 vspace 内存记录（`--vspace-log` / `--vspace-memory`） |
| 录像 mod（E） | 完成（第 25 篇）：DirectInput 手柄录进 `DINP`，回放时用假设备送回（2026-12-01，默认固定规则改为 `0xBF`）；`.th175r` 录像、录制与回放、Windows 启动器（`python3 -I tools/build_recorder.py --dist` 打包）；格式 2 记下 vspace 新实体未初始化的边界（`VBND`）并在回放时写回，与另一台设备的实现兼容；human-3 回放与原录像逐条一致。Windows 本机已验证：Windows 上录的 Marisa 在 Linux 上回放 691/691 个同步检查通过。只有原版模式下录的录像对反编译有用 |
| libm 逐位一致 | 完成：原版的数学函数把 float 转成 double 调用 CRT 再舍入，宿主同样按 double 调用；Linux 宿主与网页版都与原版相同，`--ulps` 默认 0 |
| 网页版对照（D） | 完成：`--trace`/`--replay` 已接进网页构建；Chrome 中 Marisa 全程、reimu-2 全程以及之后的每份录像，trace 都与 Linux 宿主逐字节相同（第 22 篇第八、十、十一、十二轮）。网页版编译带 `-mno-nontrapping-fptoint`（越界的浮点转整数与 x86 相同），内存上限 2 GB |
| 内存 | 完成（第 29 篇）：BGM 只保留最近两首的解码结果、销毁的 vspace 节点按原版在下一帧释放、SDL 音频队列封顶。reimu-2 峰值常驻 1,529 → 775 MiB；网页版 wasm 堆峰值 382 MiB |
| 绘制（A）已对上的部分 | 纹素边界的取舍在 0 号纹理的每次取样里做，游戏着色器（液体画布等）也按原版取舍（第 28 篇第九轮）；着色器里读前没有赋值的局部变量从 0 开始（SPIRV-Cross 一律初始化；结局水墨插画的显现）；固定（STATIC）气泡的文字按 textbox 的宽、高和对齐放在框里（第 28 篇第八轮）；整数着色器常量按整数的位写入（composition 的 `pushconst` 对整数不转 float；`int frame` 的烟雾、蒸汽、波纹着色器因此与原版一致）；从图片文件读进来的纹理带 mip 链，着色器在 1–3 号槽按三线性读，各级按原版的 float32 算法在 CPU 上算（火球、太阳、体力球）；点采样正好落在纹素边界上时按原版取精确的那一格（半像素位置的立绘、门窗）——七组截图的不同像素合计从 7,274 万降到 256 万（第七轮），第八轮再到 187 万、第九轮 168 万；着色器的第 2–4 张纹理用 D3D11 的默认采样器（线性、clamp；composition 只设 0 号槽），水的折射因此与原版一致；波纹（dynamictexture）的随机数按线程保存，预热的 128 次 step 之后从种子 1 重新开始，标题球体因此与原版一致（第 28 篇第六轮）；液体（水块形状）、画线、GIF 资源的 Sprite 几何、文字基线与逐字取整、注音（默认字体、粗细 0）、开场标志（RGB 的 PNG 补 alpha 255）、plang 气泡和立绘、tilemap 的 Frameset 图块（原版只画第 0 帧）、屏幕尺寸取配置的分辨率（`--resolution`）、内置着色器先把顶点颜色钳到 [0,1]（第 28 篇第二到四轮） |
| Squirrel 表的初始大小 | 完成（第 22 篇第十三轮）：原版的新表从 32 个节点开始（Squirrel 源码是 4），`foreach` 的顺序因此不同；构建时改本地 Squirrel 后，全部录像都不再有换序的调用，对照默认不再放过换序 |
| 录像 mod 的回放控制与启动速度 | 完成（第 25 篇）：回放时 P 暂停、按住 Tab 加速，`--speed N` 整段加速（对照基准也能用，8 倍时 trace 与 1 倍相同）；启动器缓存游戏文件的哈希（2.5 秒 → 2 毫秒） |
| 宿主录像与 autoplay | 完成：`run_entry_probe.py --record` 记下宿主上玩的按键和起始存档，`--autoplay agent.nut` 接 autoplay（`AUTOPLAY.md`）；`AUTOPLAY.md` 的接口需求已全部实现 |

## 从哪里读起

- `notes/21-oracle-recorder.md`：录制器、确定性固定项、录像格式。
- `notes/22-port-trace.md`：宿主 trace、比较规则、每一轮发现的差异、当前结果和回归命令。
- `notes/23-plang-vm.md`：剧情脚本 VM 的格式与执行规则。
- `notes/24-vspace.md`：碰撞空间（几何、形状测试、四叉树顺序、推回、方向探测），以及"影子对照"的做法：先用录像结果驱动、统计宿主结果的不一致，降到 0 再切换。
- `notes/25-replay-mod.md`：玩家用的录像 mod：`.th175r` 格式（含 `VBND`）、录制与回放、同步哈希、存档隔离、Windows 启动器。
- `notes/26-liquid-solver-handoff.md`：Windows 上的会话交接液体对照时的记录（固定调度基准、浏览器对照命令）。
- `notes/27-liquid.md`：液体引擎：工作线程调度、原生函数、粒子与网格、每一步的计算顺序、粒子快照对照。
- `notes/28-frame-capture.md`：逐帧截图对照：录制器截原版后备缓冲、宿主截图、帧的对应、液体绘制的结果和剩下的画面差异。
- `notes/29-memory.md`：宿主内存：`TH175_MEMSTAT` 测量、BGM 解码、vspace 节点释放、音频队列。
- `AUTOPLAY.md`：给另一台设备的 autoplay 任务说明与接口需求。
- `HANDOFF.md`：从项目开始到现在的阶段记录。
