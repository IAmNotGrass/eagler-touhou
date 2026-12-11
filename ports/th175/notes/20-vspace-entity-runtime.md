# 空间实体注册与属性同步（2026-11-24）

目标仍为网页适配。本轮实现 `probe_vspace.hpp`，在 wasm32 与 Linux 对照宿主中注册 `_vspace_regist`、`_vspace_unregist`、`_vspace_commit`、`_vspace_restore`。该阶段完成实体的脚本所有权和原始形状参数同步，**尚未实现空间索引、窄相碰撞、接触列表、位置反馈或动画派生形状**。没有用返回空接触列表的函数代替碰撞查询。

## 原版行为与实现

原版 vspace.avs 的脚本包装：regist 01327180、commit 013274e0、restore 01327f30、unregist 01327330。空间虚表 013400a0，创建实体 01324650。模块 SHA-256 为 `70f25423a9f5a425c29dc6c35d483b0390ae6a6152d4963cfffb1fc1c48c5975`。Ghidra 证据仅在 ignored `work/ghidra-reports/vspace-{init,vtables,entity,entry,queries,update,geometry}.txt`。

注册持有脚本对象的强引用，并返回整数句柄；不能沿用 gameobject 的 userpointer 接口。原版实际返回地址，本实现使用不复用的正整数，避免失效地址或旧句柄误指向新实体。可选第三参数 space_id 在 01324650 中没有读取，实际 ret 0x0c；当前遵循该版本行为，不自行引入分区语义。

实体初始位置、矩形和形状均为 0，scale=1，maskbits=0xffffffff，barrier=15。注册不会自动 commit。commit 按 flags 读取脚本属性：

| flag | 字段 |
| --- | --- |
| 0x1 | x / y，整数位置与移动差值 |
| 0x2 | left / top / width / height，整数局部矩形 |
| 0x8 | shape |
| 0x10 | angle，浮点 |
| 0x40 | frameset，当前明确报未实现 |
| 0x80 | maskbits |
| 0x100 | scale_x / scale_y，浮点 |
| 0x200 | barrier |

原版先取得全部字段，再调用实际实体 setter。本实现同样先读入临时状态；缺少后面的字段时，不把先读取的位置部分提交。位置差值按 32 位模运算计算，避免宿主有符号整数溢出。矩形、shape、angle、mask、barrier 与 scale 保存为实际实体状态，供后续空间运算使用；原版的派生边界也是在查询时惰性更新，不能把保存参数本身表述为碰撞已可用。

restore 只回写 x/y、矩形、shape 和 angle，**不回写 maskbits、barrier、scale**。脚本对象注销后释放；关闭 VM 前先释放活动对象与空间引用。宿主原有 metadata 与 SDL 模式都可使用这些独立于绘图的 API，线程共享同一空间管理器。

提交过程保留脚本对象的局部强引用；getter 在读取期间注销当前实体时，不访问已移除的节点，也不重新创建旧句柄。

本实现每次提交通过固定 VM 的公开属性读取接口取得当前值，没有移植原版 SquirrelUtil 的字段地址缓存。错误类型与无效句柄处理使用明确的诊断边界：拒绝错误参数或非数值字段，未知旧句柄不解引用地址；不宣称复制原版对坏地址的崩溃行为。实例属性恢复、动画派生碰撞和完整查询生命周期仍需后续对照。

## 验证

```bash
python3 -I tools/run_vspace_checks.py
python3 -I tools/test_entry_probe.py work/entry-probe/entry_probe-sdl --sdl
python3 -I tools/build_web_probe.py --assets none --work work/web-standalone
```

`work/vspace-tests/results.json` success=true：

- **512 组配置、2,048 次 commit、2,048 次 restore、53,248 项字段检查**一致。测试实际执行原版脚本包装及位置/矩形/形状/角度/缩放/掩码/barrier 的原版写入、读取指令。restore 前分别扰动脚本字段，确认两端的回写范围和值。只适配字段缓存查询和四叉树 unlink：缓存适配器每次返回新版本，空间树未建立，所以此结果不覆盖缓存失效和四叉树行为。
- **22 项脚本检查**覆盖整数句柄、未提交默认值、flags 字段选择、restore 子集、缺字段/错误参数、提交原子性、字段重建、强引用与 GC、null、旧句柄、忽略 space_id、跨线程共享、明确拒绝 frameset，以及 1,024 个实体的注册提交与注销，及属性 getter 中注销当前实体的重入情况。
- 原有宿主 **52 项**、gameobject **28 项**、tilemap **26 项**脚本回归通过。对应日志位于 work/vspace-tests/。

当前独立游戏 Wasm 为 2,583,755 字节，编译器仍为 5,325,253 字节；44 个源码摘要已核对一致。原版 exe 未启动；不把模块、提取数据或预转换 shader 放进独立网页产物。

## 后续空间工作

已分析的原版几何入口为 01321880（派生边界）、01322e80（形状对测试）、01324a80（候选/接触收集）。shape 1 为点、2 为圆、3 为轴向矩形，4/5 使用不同多边形顶点；仅这些名称不足以实现等价碰撞。原版包含整数截断、翻转尺度、barrier 的单向过滤、上一帧位置、子形状、候选顺序与接触列表缓存。后续实现时需对真实几何和接触结果做单独差分，不能把本轮参数同步测试当成这部分覆盖。

## 真实教程进度

浏览器初次定位 work/web-vspace-initial-tests已实际运行原始教程 world.initialize，恢复地图并提交第一块地形：flags=651 / 0x28b，pos=800,160，rect=0,0,128,32，shape=4，mask=16，barrier=15。随后第一处异常是 world.nut 中的 `_liquid_generate_static`。该路径尚未完成全部静态地形注册，更未进入角色可操作状态；tutorial.completeGame=false。

当前 `_regex_match` 仍是 story_event 异常处理的次生缺口，text_a 也是部分构造对象清理产生的异常，不能替换第一处 liquid 错误。下一步先实现真实液体静态区域生成及相关计数/清理，再根据实际执行路径补齐后续物理、动画与玩家对象。

液体包装入口 0f424790 接收两个浮点坐标，调用 Liquid API 虚表 +0x18；staticcount 包装 0f424fe0 读取全局计数，setworldmetrics 包装 0f424f10 接收三个浮点后截断为整数。证据 work/ghidra-reports/liquid-static-entry.txt，已建立 work/ghidra-runtime/liquid。不能只把 generate_static 加为 no-op。

## 网页最终验证

`work/web-vspace-tests/result.json` 本阶段 success=true：标题1,809帧、角色选择2,253、魔理沙2,509、灵梦2,769、X返回标题3,029均正常 running。重进教程恢复地图并提交真实地形参数，3,480帧第一处异常为 _liquid_generate_static，completeGame=false。44份实际HLSL转换/布局/ESSL约898ms，44 WebGL2链接/11组/2,777,088通道最大误差1；Canvas29组/21,120 plot+3,946 clear像素通过。

音频RMS0.0797795；1,480字节存档刷新前后SHA-256同为b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。三原版文件在浏览器本地导入6,212项/367,456,503字节，继续阻断旧assets/shaders/挂载表请求。

完整流程回归之外，最终的裸模式注册分支另通过 `tools/test_web_vspace.mjs` 检查；`work/web-vspace-binding-tests/result.json` success=true，对应最终2,583,755字节Wasm/44项源码摘要，实际执行注册、提交、恢复、GC、getter内注销和--bare接口隔离。最终源码摘要全部一致。原版save.dat仍为f020d93ceab8b13852d19c111638d5421585b05d018c5f25f6eeab4e987ff75f，system.dat仍为空。未启动原版exe，未改原版资源/存档，未提交或推送。

复现（另有服务器work/web-standalone，端口8176）：

```bash
node tools/test_web_probe.mjs --playwright /path/to/playwright/index.mjs --browser /path/to/chromium --url http://127.0.0.1:8176/ --import-dir /path/to/th175 --story --tutorial --work work/web-vspace-tests
node tools/test_web_vspace.mjs --playwright /path/to/playwright/index.mjs --browser /path/to/chromium --url http://127.0.0.1:8176/ --work work/web-vspace-binding-tests
```

液体核心补充证据 work/ghidra-reports/liquid-static-core.txt：Engine虚表0f438218，+0x18为0f422780，生成type=2粒子并链接静态链；+0x1c清理0f422880使用命令队列。反编译将0f422780推断成无参数，但汇编实际读取两个栈float，并在调用0f423900构造时使用XMM寄存器传坐标；后续差分测试必须按实际ABI适配。生成/清理涉及锁、计数和延迟命令，不能只追加坐标列表就宣称液体模拟完成。
