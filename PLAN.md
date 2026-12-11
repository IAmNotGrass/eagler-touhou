# th175 移植计划（接手说明）

最后更新：2026-12-11。没完成的在前，完成的放在后面的"已完成"。完成一项后把它从"待办"移到"已完成"；细节写进 `notes/` 下的分篇。

## 目标

把東方剛欲異聞（th175）移植到网页（eagler-touhou）。做法是**行为反编译，并用原版逐条对照来验证**：原版不能存录像，所以我们自己做了录制器（第 21 篇），用它录下原版的脚本可见行为，再让移植版宿主回放同一份输入、输出同格式的 trace 逐条比较（第 22 篇）。第一处不一致就是下一个要还原的地方。字节匹配重编已判断不可行（插件全部 /GL LTCG、两个 MSVC 版本、部分 clang 目标文件），长期方向是静态重编译，也同样用这套对照验证。

## 待办

字母只是分组，不是严格的先后。

### B. 录像覆盖（主线）

主线要继续，就需要覆盖更多内容的录像，每份都要对到全部一致。还没有录的：

- Hard 的通关；芙兰、饕餮的 Normal 通关（Normal 目前有灵梦、魔理沙、神奈子、村纱、依神姐妹，第 22 篇第十七、十九、二十一轮）；饕餮的完整通关（autoplay 只推进到第 8 关，第 22 篇第十六轮）；魔理沙、灵梦以外的角色还没有真人录像。
- 其他结局、staff roll、通关后的解锁画面。
- 挑战（「剛欲な挑戦」）赢下一场之后的流程和挑战的通关（第一场已对上，第 22 篇第十八轮；用的是补了饕餮结局的存档副本，现有 agent 打不赢）；free battle（`freebattle.nut` 没有被任何脚本引用，标题菜单没有入口）。

每份新录像的做法（第 22 篇第十一、十二轮）：

1. 原版基准：Windows 或 Linux 上录的录像用 `run_recorder.py <名字> --play <录像> --no-record --liquid-frame-sync --liquid-diagnostic-from 1 --vspace-log`；宿主上录的按键脚本用 `--input <input.txt> --saves <saves> --frames N` 代替 `--play`。录像录制时也要加 `--liquid-frame-sync`（否则有水之后回放会与实际操作分开），旧的异步录像先用 `tools/replay_without_liquid.py` 去掉液体结果流。
2. 宿主：`rectrace.py input` 把原版 trace 转成输入，`run_entry_probe.py --replay … --saves-from … --trace … --no-liquid-streams --vspace-memory <同一次原版运行的 vspace-memory.bin> --liquid-diagnostic …`，`rectrace.py compare --port` 和 `tools/compare_liquid_state.py` 对照。
3. 网页版：`tools/run_web_oracle.mjs --script-only --no-liquid-streams --vspace-memory …`，trace 应与 Linux 宿主逐字节相同。
4. 截图（第 28 篇）：原版 `--capture`，宿主 `--capture-frames`，`work/capture_match`。
5. 改了宿主之后，把全部已有录像重跑一遍（第 22 篇"回归"）。

### A. 绘制

对照方法（第 28 篇、第 30 篇）：原版 `run_recorder.py --play 录像 --liquid-frame-sync --render-sync --frame-hashes --speed 8`（每个逻辑帧恰好画一次，记下每帧哈希），宿主 `run_entry_probe.py --play 录像 --batch --frame-hashes 文件`，`tools/frame_hashes.py compare` 逐帧比较（`work/autoplay-in/frame_compare.sh` 一次跑完两边）。不同的帧用原版 `--capture`、宿主 `--capture-frames` 截图（帧号直接对应，宿主是 N+1），找哪一条绘制开始不同用原版 `--capture-draws F`（渲染同步下截的就是第 F 帧）对宿主 `--trace-frame F+1`，`work/draw_best` 配对。

- 13 份回归录像逐帧相同（第 28 篇第二十轮"重跑"）：宿主 `host_hashes.sh r23` 对按最后的录制器重录的 13 份基准（`fh3-`/`fh4-`，共 986,995 帧，没有超时、跳帧和抢跑）从第 11 帧到最后没有一帧不同，共 986,788 帧；原版只缺启动的第 12–17 帧。验收（G）已通过。

### G. 启动器验收（eagler-touhou `docs/adaptation/reconstruction.md`，第 30 篇）

门槛已通过，th175 已作为 `ports/th175` 子树接进 eagler-touhou，BUILD-01～06 已验证（2026-12-11，见"已完成"）。剩下的都在那边的适配表 `ports/th175/ADAPTATION.md` 里：

- 触摸（TOUCH-09、TOUCH-14）：启动器的触摸层按射击游戏设计（射击、慢速、炸弹、摇杆），要定下 th175 的移动、跳跃、攻击、擦弹、吸水怎么对应。现在 Runtime 接受触摸命令，但不使用。
- 手柄（INPUT-04）、画面呈现（DISPLAY-01～03）、即时音效（AUDIO-07）：共享检查要求接入 `common/` 的接口，宿主现在用自己的实现。
- CI 打包：`build-runtime-candidate.mjs` 还没有 th175 的配方，CI 拿不到依赖源码（Squirrel、giflib、FreeType、着色器工具）。
- 书架封面 `th175.webp` 是用 ImageMagick 按启动器的参数编码的；启动器的 `npm run artwork:covers` 用 Pillow 编码，字节不同，`--check` 会报过期。要在装了 Pillow 的环境里重新生成。
- 35 份验收样本已经用过，之后只当回归样本；再做一轮验收要重新录一批未见的样本。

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
| 神奈子、村纱 Normal 通关（第 22 篇第十九轮） | 全部一致：神奈子 81,819 帧 145,243,555 条、村纱 88,257 帧 129,332,859 条，粒子状态逐位一致，不用改；网页版逐字节相同，截图没有新的差异类别 |
| 依神姐妹 Normal 通关（第 22 篇第二十一轮） | 全部一致：83,182 帧 133,504,169 条，粒子状态逐位一致，不用改；网页版逐字节相同，截图 139 张没有新的差异类别 |
| 手柄（第 22 篇第二十轮） | 宿主按原版 input.avs 模拟 XInput 四个槽位和 DirectInput 控制器（码、静止位置、DirectInput 死区、`_input_get_activedevice`、第 0 帧的输入更新），回放读 `PAD` 行和 `.th175r` 的 DirectInput 结果，实时运行读 SDL 手柄。XInput 菜单与按键设置、DirectInput 按键设置和轴的四份录像与原版逐条一致，网页版逐字节相同 |
| 剛欲な挑戦的第一场（第 22 篇第十八轮） | 全部一致：解锁条件是 `ending_count` 里有饕餮（用饕餮通关一次），在灵梦 Normal 通关后的存档副本里补上，宿主用 `story_route.nut` 的 challenge 配置录 15,000 帧（进入挑战、对魔理沙一场、暂停、结算、回标题），与原版 22,390,720 条逐条一致，不用改；网页版逐字节相同，截图 25 张没有新的差异 |
| 音乐室、按键设置、暂停后重新开始（第 22 篇第十二轮） | 全部一致：按 `AUTOPLAY.md` 的接口需求补了 8 个原生函数的原版行为（含四个 pad 的按键分配、`_input_getstate` 为按着的键数），宿主录的 menus-2、musicroom-1、pause-marisa-2 与原版逐条一致，网页版逐字节相同 |
| 液体求解器 | 完成（第 27 篇）：`tools/probe_liquid.hpp`。原版的不确定性来自工作线程的调度（积压决定步长），录制器 `--liquid-frame-sync` 固定后逐位可复现；宿主按同样的调度实现，粒子状态逐位一致 |
| plang 剧情脚本 VM | 完成（第 23 篇）；气泡和立绘的绘制也已完成（第 28 篇第三轮），reimu-2 的对话帧与原版逐像素相同 |
| vspace 碰撞 | 完成（第 24 篇）；全部录像的查询与原版一致（第十一轮改正了层数循环跑满时的格子单位）。新实体前两次查询的单向 barrier 取决于原版未初始化的堆内存，对照时用录制器的 vspace 内存记录（`--vspace-log` / `--vspace-memory`） |
| 录像 mod（E） | 完成（第 25 篇）：DirectInput 手柄录进 `DINP`，回放时用假设备送回（2026-12-01，默认固定规则改为 `0xBF`），按键设置把 POV 和按钮分配给动作的录像在脚本层与录制逐条一致（2026-12-02，改了回放把一次调用当两次的错误）；`.th175r` 录像、录制与回放、Windows 启动器（`python3 -I tools/build_recorder.py --dist` 打包）；格式 2 记下 vspace 新实体未初始化的边界（`VBND`）并在回放时写回，与另一台设备的实现兼容；human-3 回放与原录像逐条一致。Windows 本机已验证：Windows 上录的 Marisa 在 Linux 上回放 691/691 个同步检查通过。只有原版模式下录的录像对反编译有用。已知限制，不再处理：Steam Input 不录；不能按关卡切分或跳转（原版没法在关卡开头重建完整状态）；格式 1 的录像（2026-11-29 之前录的）没有实体边界，回放依赖进程的堆内容 |
| libm 逐位一致 | 完成：原版的数学函数把 float 转成 double 调用 CRT 再舍入，宿主同样按 double 调用；Linux 宿主与网页版都与原版相同，`--ulps` 默认 0 |
| 网页版对照（D） | 完成：`--trace`/`--replay` 已接进网页构建；Chrome 中 Marisa 全程、reimu-2 全程以及之后的每份录像，trace 都与 Linux 宿主逐字节相同（第 22 篇第八、十、十一、十二轮）。网页版编译带 `-mno-nontrapping-fptoint`（越界的浮点转整数与 x86 相同），内存上限 2 GB |
| 内存 | 完成（第 29 篇）：BGM 只保留最近两首的解码结果、销毁的 vspace 节点按原版在下一帧释放、SDL 音频队列封顶。reimu-2 峰值常驻 1,529 → 775 MiB；网页版 wasm 堆峰值 382 MiB |
| 绘制（A）已对上的部分 | 着色器里的 `sin`/`cos` 按原版所在的 DXVK 换成它自己的近似，液体等三处的运算融合照 DXVK 的 SPIR-V，水里横贯画面的 ±1 消失（第 28 篇第十五轮，十三组截图 464,535 → 393,300 个像素）；`atan2` 按原版 fxc（d3dcompiler_43）的多项式展开，标题球体等的 ±1 消失（第 28 篇第十四轮，十二组截图 495,360 → 457,974 个像素）；字形用与原版相同的 FreeType 2.10.4 从源码编（第 28 篇第十三轮，十二组截图 522,369 → 495,360 个像素）；文字与原版一样逐字画，每个字从自己的格子取样，描边只看这个字（第 28 篇第十二轮，结局台词；十二组截图 758,718 → 522,369 个像素）；点采样按原版的采样器把纹素坐标舍入到 1/256 纹素再取整（第 28 篇第十一轮，十二组截图 2,531,574 → 758,718 个像素）；纹素边界的取舍在 0 号纹理的每次取样里做，游戏着色器（液体画布等）也按原版取舍（第 28 篇第九轮）；着色器里读前没有赋值的局部变量从 0 开始（SPIRV-Cross 一律初始化；结局水墨插画的显现）；固定（STATIC）气泡的文字按 textbox 的宽、高和对齐放在框里（第 28 篇第八轮）；整数着色器常量按整数的位写入（composition 的 `pushconst` 对整数不转 float；`int frame` 的烟雾、蒸汽、波纹着色器因此与原版一致）；从图片文件读进来的纹理带 mip 链，着色器在 1–3 号槽按三线性读，各级按原版的 float32 算法在 CPU 上算（火球、太阳、体力球）；点采样正好落在纹素边界上时按原版取精确的那一格（半像素位置的立绘、门窗）——七组截图的不同像素合计从 7,274 万降到 256 万（第七轮），第八轮再到 187 万、第九轮 168 万；着色器的第 2–4 张纹理用 D3D11 的默认采样器（线性、clamp；composition 只设 0 号槽），水的折射因此与原版一致；波纹（dynamictexture）的随机数按线程保存，预热的 128 次 step 之后从种子 1 重新开始，标题球体因此与原版一致（第 28 篇第六轮）；多帧 GIF 按原版拼成单列竖条（第 k 帧 v = f32((k·高 + y) / 总高)），`_composition_enable_frameset_combine(false)` 时读的（饕餮的立绘）每帧一张纹理，`gradation.fx` 这类按纹理坐标算的着色器因此与原版一致（第 28 篇第十轮）；液体（水块形状）、画线、GIF 资源的 Sprite 几何、文字基线与逐字取整、注音（默认字体、粗细 0）、开场标志（RGB 的 PNG 补 alpha 255）、plang 气泡和立绘、tilemap 的 Frameset 图块（原版只画第 0 帧）、屏幕尺寸取配置的分辨率（`--resolution`）、内置着色器先把顶点颜色钳到 [0,1]（第 28 篇第二到四轮） |
| 13 份回归录像的画面逐帧相同（A） | 完成（第 28 篇第十七至二十轮）：着色器用 DXVK 为原版生成的那一份，线段按 DXVK 的光栅化，composition Sprite 第一次画没有面积（脚本 sprite、字形、GIF 关键帧、地图 chip），画布原点的舍入次序，`\C` 替换文字颜色，液体冻结阈值 0x3ffae147，画布裁剪区；宿主 r23 对每份最后的录制器录的基准从第 11 帧到最后没有一帧不同，共 986,788 帧；13 份基准录了 986,995 帧，没有超时和跳帧 |
| 网页的画面逐帧相同（G） | 完成（第 30 篇"网页的画面"）：浏览器的帧循环写逐帧哈希；DXVK 那份着色器另出 WebGL 2 版本（每个运算一条语句、结果过 `th175_x` 挡住融合，`fma` 换成整数算的 `th175_fma`，与 GPU 的 fma 在 629 万组操作数上逐位相同）；35 份验收样本在 Chromium 里经页面的选录像播放，从第 1 帧到最后共 380,965 帧与桌面宿主相同，原版画的 380,453 帧因此与原版相同。页面可选 `dxvk_shaders.py build` 写的 `th175-shaders.json`（"原版着色器"），加载前按 `.fx` 原文的 SHA-256 核对；不选时页面自己翻译，只有约一半的帧相同 |
| 启动器验收（G） | 通过（第 30 篇"验收结果"）：候选 `fcc49e2` 上 35 份登记的未见原版录像（7 机体 × 每个 5 份，Easy 12 / Normal 13 / Hard 10，故事 22 / 练习 6 / 挑战 7）一次全部通过：原版与宿主都从正常入口直接播放，脚本 454,455,580 条逐条一致，画面 380,453 帧逐帧相同，原版渲染同步没有超时、跳帧。底层 SDL3 + GLES 3.2 / WebGL 2 已登记 |
| 接入启动器（G） | 完成（2026-12-11，第 30 篇"接入启动器"）：eagler-touhou 的分支 `feat/th175` 把本仓库作为 `ports/th175` 子树接入，登记为 `testOnly`、`importOnly` 的作品，玩家导入自己的 `data.cga`、`data.cgb`、`game.exe`。启动器构建 21 个 Runtime 文件，并通过它的 Runtime 检查；开发服务器里安装、启动、标题、转发按键、退出、存档全部跑通。BUILD-01～06 已验证，记录在那边的 `archive/th175-integration-20261211/` |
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
