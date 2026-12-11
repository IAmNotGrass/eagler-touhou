# 18 · 脚本活动对象与教程入口

2026-11-24。网页仍是主目标：原版 Squirrel 字节码运行于 Wasm/SDL3/WebGL2。前一阶段到角色选择；本轮实现实际脚本对象工厂、对象树和生命周期，继续验证教程。未把动画、碰撞、液体或战斗当作已经完成。

## 对象创建与引用

原版包装 `_gameobject_spawn` 0f3c4970、工厂适配 0f3c39b0、注册 0f3c4810。调用顺序为：按类名找到工厂 → callback.call(注册的环境, 类名, spawn 环境) → 保存返回的实例 table → 缓存 construct/destruct/interactive/determination/plot/message/kill → 追加根对象链 → 为实例赋 native_handle → 调用 construct。缺工厂或工厂返回 null 得到 null。没有实现假的空对象来绕开教程。

`tools/probe_gameobject.hpp` 管理实例、工厂及缓存回调的 Squirrel 强引用，使用不重复的 32 位 opaque userpointer 句柄。移除后释放引用，旧句柄不能指向新对象；脚本线程共用同一对象管理器。无效类型、对象树循环及回调异常明确报错。回调出错时与原版相同：gameobject.avs 调对象的 construct / destruct / interactive / determination / plot / message / kill 都不看结果，错误由 VM 的错误处理打印，对象留在树里，遍历继续（第 22 篇第十六轮；原来这里按严格失败处理，构造失败会移除新实例）。

对象逻辑不依赖 SDL，filesystem 和 SDL 宿主共用。close_vm 先释放所有对象/工厂引用，再关闭 VM，不在 VM 失效后运行 sq_release。Linux 与 Wasm 构建均追踪新增头文件和工具源码。

## 调度和对象树

原版对象管理器虚表 0f3db0a4，脚本对象虚表 0f3db10c。关键函数：AddChild 0f3c1fc0、Detach 0f3c1be0、Remove 0f3c1d10、Clear 0f3c1dd0、Interactive 0f3c2140、Plot 0f3c2230、nextrecursive 0f3c20d0；脚本构造/销毁为 0f3c3400/0f3c3480，kill 为 0f3c38e0。证据在 ignored work/ghidra-reports/gameobject-{spawn,core,manager,lifecycle}.txt。

- 根对象和各层子对象按追加顺序，深度优先遍历。重设 parent 时先从旧链脱离；支持 null parent 回到根链。detached 对象保留其实例，但不再从根参与更新。
- interactive 首先减少有期限的 group limit；到期恢复 0xefffffff。随后处理 stop 倒计时：剩余正数时本次更新直接返回。组掩码只过滤第一阶段 interactive。
- 全部 interactive 之后独立遍历 determination，最后由 `_gameobject_plot` 单独遍历绘制。每次回调之前缓存下一个节点，避免当前对象移除后访问失效指针；determination 使用更新后的对象树。
- interactive/determination/plot 在创建时缓存，overload 的 bit 1/4/2 可替换对应方法。destruct 在移除时重新查找，所以后续脚本替换 destruct 会生效。
- clear 预先保存遍历顺序，再调用脚本 kill；原始 gameobject.kill 负责执行 remove 和自身清理。不把 clear 等同于直接丢弃所有实例。没有实现 physics 或 gameobject 动画扩展。

尚未注册的 capture_interface 仍明确缺失；message 的脚本调用与直接方法调用继续由 Squirrel 完成，本轮没有宣称已实现通用 COM 接口捕获。

## 工厂需要的表复制

原始 class_instance_factory 在生成空实例后调用 `_copy_table(source, destination)`。原版包装 05deea50 → SquirrelUtil 05ded1c0 使用 SQTable::Next(true) 遍历源自身字段，目标 NewSlot 覆盖已有同名字段；嵌套表/数组/闭包是浅拷贝，弱引用仍为弱引用，不复制 delegate。

公开 sq_next 会解析弱引用，不能直接用于等价复制。`probe_squtil.cpp` 使用固定 Squirrel 3.1 源码的内部表迭代器；第三方 VM 源文件未修改。新增用例核对覆盖、共享嵌套值、弱引用释放、delegate 和错误参数。证据 copy-table{,-body,-insert}.txt。

## 验证

```bash
python3 -I tools/run_gameobject_checks.py
python3 -I tools/test_entry_probe.py work/entry-probe/entry_probe-sdl --sdl
python3 -I tools/build_web_probe.py --assets none --work work/web-standalone
```

`work/gameobject-tests/results.json` success=true：

- 原版指令隔离差分：**256 组树 / 1,024 帧 / 7,680 关系查询 / 12,871 回调事件**，顺序、分组、stop 与 limit 倒计时全部相同。测试树含 reparent、detach、多层子节点。实际执行原版 AddChild/Detach/关系查询和更新绘制循环；对象脚本接口与计数器为适配边界，不执行模块入口。原版 gameobject 模块 SHA-256 固定为 8cf614e41c9b32881e9dfc1bf1cfc7e3bdb8bf60e260d5ea1690eed16d409b94。
- **28 项脚本行为检查**：工厂参数与绑定、null/异常、构造、缓存/动态析构、生命周期顺序、GC 所有权、树关系、循环拒绝、分组暂停、overload、自移除、更新期间 spawn、clear/kill/destruct、旧句柄、脚本线程共享及表复制；构造和析构同时报错时保留第一处构造异常。
- 既有宿主 **52 项**检查通过，日志 work/gameobject-tests/host-regression.log；原版模块指令测试的 ABI 根据实际 ret 0x4 核实为 stdcall，测试适配器不依赖 Ghidra 推断的 cdecl。

当前独立游戏 Wasm **2,546,291 字节**，shader 编译器仍 5,325,253 字节。build.json 包含 41 个源码摘要，已核对一致。completeGame=false，无原版包或预转换 shader 缓存。首次网页实测已成功创建 draw_effect，下一对象 stage_tutorial_reimu 构造时缺少地图加载接口，详见下节。

原版 exe 未启动，资源和存档未写入；所有原版模块、提取资源、截图和生成文件仅在 ignored work。未提交或推送，未改启动器生产注册。

## 网页教程实际进度

`work/web-gameobject-story/console.log`：标题 → STORY MODE → NORMAL → 角色选择后再按 Z，原始 tutorial_reimu.nut 执行 stage.setup，成功运行原始 class_instance_factory、读取 texture_map.csv、执行 draw_effect.construct，并记录 `GAMEOBJECT spawn class=draw_effect handle=1 active=1`。随后进入 tutorial_reimu.nut:9 的 stage_tutorial_reimu 工厂；当前首先缺失的是 stage_tutorial_reimu.nut:7 的 `_tilemap_restorefile("data/map/stage.tiledef", "data/map/tutorial_reimu.tilemap")`。

首次诊断时，构造清理触发部分初始化对象的 destruct，其 text_a 还不存在。现已修复清理路径，尽力释放失败实例，析构的次生异常不会替换构造的第一处异常；28 项 API 中包含对应回归。story_event.nut:649 的异常处理仍缺 `_regex_match`，网页最后提示可能仍为 regex；应根据最早调用栈判断真实阻塞。不能认为 regex 是新的主阻塞，也不能把已创建辅助对象当作教程场景已可玩。

下一步先分析 tilemap.avs 的恢复、chip 定义/网格数据结构和绘制边界；其注册 wrapper 为 0f3f77a0。后续 stage 构造还会读取 map_back_000.gif、text_reimu.png，并调用 preset.initialize。FramePointer、动画、物理/液体接口及后续玩家对象仍待推进。

`test_web_probe.mjs --story --tutorial` 的教程检查只验证这个已定义的阶段：必须实际创建 draw_effect，而且第一处异常必须为 _tilemap_restorefile；结果中 tutorial.completeGame=false，明确记录 expectedBlocker 与停止状态。标题/左右切换/返回、shader GPU、音频、IDBFS 继续作为成功路径回归，不能把教程的预期停止解释为完整游戏验收。

## 最终独立网页回归

work/web-gameobject-tests/result.json 的阶段验收 success=true；教程仍按已知边界停止，tutorial.completeGame=false，未得到可玩地图。独立文件选择导入 6,212 项 / 367,456,503 字节，旧 assets/shaders/挂载表请求继续被阻断。

- 标题 1,809 帧，角色选择 2,241，魔理沙 2,497，灵梦 2,757，X 返回标题 3,013；均 running。重新进入教程后成功构造 draw_effect，3,468 帧按预期止于地图恢复缺口。第一处异常为 _tilemap_restorefile；清理的 text_a 异常之后，spawn 向脚本传播的仍是原始 _tilemap_restorefile，构造错误已保留。最终 UI 仍显示错误处理路径的 _regex_match。
- 44 份实际 HLSL 转换/UBO/ESSL 验证通过，约 951 ms；44 WebGL2 链接、11 组 / 2,777,088 通道最大字节误差 1。Canvas 26 组 / 18,816 plot + 3,946 clear 像素通过，相关 gpu.log / shader-gpu.log。
- 音频 RMS 0.0762853，1,480 字节存档刷新前后 SHA-256 同为 b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。
- 41 项构建源码摘要一致；无原版包、assets/shaders 目录或预转换缓存。原版 save.dat 的 f020d93ceab8b13852d19c111638d5421585b05d018c5f25f6eeab4e987ff75f 保持不变，system.dat 仍为空。

复现：

```bash
node tools/test_web_probe.mjs --playwright /path/to/playwright/index.mjs --browser /path/to/chromium --url http://127.0.0.1:8176/ --import-dir /path/to/th175 --story --tutorial --work work/web-gameobject-tests
```

下一阶段文件已经存在：stage.tiledef 为 ATD1 二进制容器（233,025 字节），tutorial_reimu.tilemap 为 ATM1（24,032 字节），背景 GIF 也在包中；不是缺少玩家资源。其解析和原版 tilemap API 仍待实现。
