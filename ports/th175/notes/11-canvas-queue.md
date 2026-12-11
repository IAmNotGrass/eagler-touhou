# 11 · Canvas 延迟清屏队列与原版指令差分

本文记录 plot 接入前的清屏阶段，当前绘制状态见 [第 12 节](12-canvas-plot.md)。

2026-11-24，Steam buildid 10625938。本轮实现 SDL canvas 的 `clear()` / `publish()`、环形队列和显式 composition 执行边界。真实 main 已通过 `screen.nut:268`，57 次尝试 / 55 次完成、19 canvas / 21 resources，下一处缺失为 `plot`，调用栈报 `010_lib.nut:14`。日志 `work/entry-probe/canvas-clear-main.log`。尚未实现 plot、完整绘制队列、游戏帧驱动或标题画面。

## 已实现的行为

`tools/probe_canvas.hpp` 保存 Canvas 的六个游标、固定容量命令环和共享目标纹理。Squirrel 实例销毁后，待提交队列仍持有 canvas 及目标纹理。`clear()` 加入类型 6 的命令；它不会丢弃已有命令，也不立即清除纹理。`publish()` 记录区间并向 composition 队列加入 canvas 的共享引用，不立即绘制。

显式 `Engine::flush(ProbeSDL&)` 先统一执行 pre_render 的区间更新，再按提交顺序执行透明 RGBA (0,0,0,0) 清屏。通过真实 SDL renderer 清除窗口或 slot 0 的目标纹理，恢复调用前的 SDL 目标与浮点绘制颜色，保留资源到恢复状态完成。清屏不需要用 fullscreen shader draw 冒充，也没有改动现有 shader 内核。

`run_entry_probe.py --mode sdl --entry ... --canvas-flush` 在入口成功后执行一次 composition；没有定时器或游戏 frame pump。入口失败时不会顺带执行半成品队列。metadata 模式继续不提供 clear/publish。

诊断宿主明确拒绝容量小于 2、大于 1,048,576 和非法参数（原版创建容量 0 会导致后续取模危险）。满队列与原版相同：原版返回 E_FAIL、不写入命令，Squirrel 包装忽略结果，脚本照常往下走；宿主同样丢掉这条命令，每个 canvas 第一次丢时打印一行 `CANVAS queue full`（2026-12-11 起；之前报错，见第 22 篇第二十二轮）。publish 队列限 4,095 个待执行引用；尚未重建原版跨帧 GPU 延迟回收与多线程行为。

## 已确认的原版队列

模块 `work/modules-complete/0f370000_composition.avs`，SHA-256 `d6ec66d09d0cd77e7971ae8c7876c3b3095937152f4cba6adb5e5327bfd20490`。ImageBase 已修正；不能再次重定位绝对地址。

| 地址 | 行为 |
| --- | --- |
| 0f378110 | clear，向当前 ring slot 写入 command type 6 |
| 0f377f00 | publish，保存范围、调用 composition enqueue；汇编末尾 ret 4，有隐藏栈参数 |
| 0f379200 | composition enqueue，4,096 槽、最大 4,095 个在途引用 |
| 0f378880 | pre_render，先处理所有已提交 canvas 的范围与资源 |
| 0f376ff0 | 消费单个 canvas；type 6 调用 graphics +0x38，六个参数均为 0 |
| 0f377700 | 四个线程槽的最近命令指针选择；当前实现只支持单生产者 |
| 0f376c30 | 构造，capacity 正是请求数，没有额外加一 |

每个命令原版大小 0xbc，Canvas 的关键偏移：

| 偏移 | 含义 |
| --- | --- |
| +0x1c | 命令 ring 地址 |
| +0x40 / +0x44 | 当前写入段 begin / write cursor |
| +0x48 / +0x4c | read guard / render end |
| +0x50 / +0x54 | 最近一次 published begin / end |
| +0x58 | capacity，ring 最多容纳 capacity−1 条未回收命令 |
| +0x64…+0x70 | 四个目标引用，slot 0 即使为空也画到窗口 |

pre_render 将 +0x48 设为 +0x50、+0x4c 设为 +0x54。消费范围是 `[read,end)`，消费后 read 不立即前进到 end；下一次 publish/pre_render 才更新它。不能在 flush 结尾直接把六个游标归零。

原版 publish 排队的是 **canvas 指针，不是独立批次快照**。同一 canvas 在一帧前多次 publish 会覆盖其 published 区间；例如 clear→publish→空 publish，会隐藏之前的 clear。多个排队引用都会看到最后区间。执行时目标引用也是 canvas 的当前值，publish 后重新设置目标会改变本帧的落点。这些行为已保留。

## 验证

```bash
python3 -I tools/run_canvas_checks.py
```

- `test_canvas_native.cpp`：在独立 32 位进程映射已知本地模块，只执行原版 clear / publish / enqueue / pre_render / 单 canvas 消费指令。替换 Windows thread ID，COM 与 graphics 用测试边界适配器；不调用模块入口，不启动原版 exe。代码页设为只读可执行，使用 MAP_FIXED_NOREPLACE，运行器先校验模块 SHA。
- 6 种容量（2、3、5、16、64、4095）、两个 canvas 交错、随机清屏/提交/帧边界、队列满与回绕、同帧多次 publish：**36,000 次操作 / 4,506 帧 / 10,092 次 clear**，六个游标和实际消费次数与原版一致。native clear 的六个实参逐个验证为零。测试将全局 publication 环逐帧清理，未验证原版全局 GPU 延迟回收协议。
- `test_canvas_runtime.cpp`：真实 X11/OpenGL SDL renderer，**3,946 个目标纹理像素**符合预期；涵盖 enqueue/publish 均不立即清屏、透明 alpha、两个目标、提交前后改目标、空重复 publish、待执行所有权与 GC、空 flush、之后的 SDL 绘制。浮点颜色恢复保留到 SDL API 往返精度，未降为 byte。
- `test_canvas_api.py`：12 项接口检查，含显式 flush、容量验证、满队列、非法参数和 metadata 边界。
- 宿主无 SDL 33 项 / SDL 38 项、字体/目标 21 项、ripple 10 项回归通过。未修改 shader、CGS、存档 codec，未重复这些部分的大规模像素/编解码测试。

结果和完整构建命令在 `work/canvas-tests/results.json` 与 native/gpu/api.log。native 的 graphics 是适配器，真实 GPU 检查是独立清屏预期，不是原版 DX11 截图对照。

## plot 的分析证据与后续实现

本轮分析报告仅在 ignore 的 `work/ghidra-reports/`：`canvas-{core,plot,execution,render,consume,draw-core}.txt`、`composition-vtables.txt`、`image-{geometry,blend}.txt`。尚未将以下绘制能力注册到运行时：

- plot 包装 `0f3875c0`，核心 `0f3777b0`，保留资源 COM 引用；支持首资源和额外纹理。返回 receiver；全局 `DAT_0f3b0cc4` 记录链式 canvas，其他 receiver 上调用修饰方法也会修改它。clear/publish/filter/target/origin 等包装会清除此指针，不能用每个对象自己维护的链替代。
- 修饰方法只有最近命令为 type 1 时才生效；否则原版 core 失败但包装仍返回 receiver。属性需保存到命令，资源和 shader 常量在绘制时读取。已消费资源与额外纹理通过 composition 延迟释放，而非每个 draw 后立刻销毁。
- **修正初期分析的 scale/rotate 误认**：Canvas +0x28 `0f377ce0` 是 rotate，写 command +0x34 / +0xb；Canvas +0x2c `0f377d40` 是 scale，按 rotate 是否已出现写 +0x1c/+9 或 +0x28/+0xa。Image 的 +0x24 `0f37ffb0` 才是旋转，+0x28 `0f380060` 是缩放。消费顺序为 clipping → center → color → scale-before → rotate → scale-after → translate。重复同类修饰覆盖槽位，不逐次累计。
- center/scale/translate 的包装接受 2 或 3 参数，但读取第三参数的分支写反，正常提供第三参数时实际忽略；rotate 的单 z / 三参数路径独立。需继续用原版指令差分验证几何，避免只依赖反编译的参数名。
- Image vtable `0f3aaad8`，Sprite `0f3aab3c`；Image clipping `0f37fcc0`，center `0f37fe60`，rotate `0f37ffb0`，scale `0f380060`，translate `0f380100`，draw `0f380150`。原生几何 Y 朝上，UV Y 朝下。屏幕逻辑尺寸和目标纹理尺寸分开，不能直接假定两者相等。
- blend `0f373000` 映射（op/src/dst）：1=(1,5,6)，2=(1,5,2)，3=(3,5,2)，4=(1,1,3)，5=(1,9,2)，默认=(1,2,1)。这些是原版 graphics state 0xab / 0x13 / 0x14 的常量，alpha 通道的 DX11 实现仍需核对，不能仅凭 D3D9 名字猜测完整混合。
- blit `0f387440` / `0f377940` 的 9 参数为目标 x/y/w/h、resource、源 x/y、blendMode、alpha；核心是源裁剪和目标平移，没有单独 resize。

下一步实现 plot 的共享资源和命令属性，先以原版顶点调用做隔离差分，再把非破坏式 draw 接到已有 ProbeGL。现有 `ProbeGL::render` 每次清空整个目标，不能直接当作队列中每个 plot 的实现。文字 atlas、源 RenderTarget 的 GL UV 朝向、滤波、混合、默认/自定义 shader 均需在执行路径验证。之后再推进初始化和游戏帧驱动；标题、WebGL2 浏览器与 WASM 尚未完成。

原版 save.dat / system.dat SHA-256 仍为 `f020d93c…ff75f` / `e3b0c442…b855`，本轮没有启动原版 exe、提交或推送。
