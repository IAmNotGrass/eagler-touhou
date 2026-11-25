# 10 · 动态波纹纹理与原版逐位验证

2026-11-24，Steam buildid 10625938。`_dynamictexture_create_ripple`、实例 step / 属性、CPU 传播和 SDL 纹理上传已接入。main 完成原脚本的 128 次预热，越过 canvas 配置，当前在 `screen.nut:268` 缺少 `canvas.clear`，57 次脚本加载尝试 / 55 次完成，18 canvas / 21 resources。标题画面尚未实现。

## 原版构造与接口

模块是上轮找回的 `work/modules-complete/013a0000_dynamictexture.avs`，ImageBase 已修正，SHA-256 为 `211d9684f07f02bd8cf8b1ccc8266bc3439e940a387d07d13fbfe126ab454169`。

| 地址 | 已确认行为 |
| --- | --- |
| 013a2930 | Squirrel create(width, height)，返回真实 Ripple 实例 |
| 013a1660 / 013a1790 | API 分配与构造；忽略传入大小，始终分配 256×256 |
| 013a2ac0 / 013a2790 | _get 支持 width、height、tall；读取逻辑尺寸，初始均为 integer 0 |
| 013a2cf0 / 013a1b80 | step 的 Squirrel 包装与实际状态更新 |
| 013a6010 | 原版 CRT rand，32 位 LCG，输出 15 位整数 |
| 013a73ee | CRT 上下文构造，随机种子初值 1 |
| 09dc7d10 | graphics 纹理创建，内部格式 0x3e 映射为 DXGI_FORMAT_R8_UNORM (0x3d) |

逻辑尺寸 0 与物理纹理 256×256 是不同字段，不能把 getter 改成猜测的 256。构造后原版 GPU 内容尚未定义；宿主建立中性红通道 128 的初始纹理，从第一次 step 起进行逐位比较。非数值尺寸、错误参数数量、未知属性和给 step 传参在宿主中明确拒绝，不声称兼容所有原版错误参数行为。

原版报告在 `work/ghidra-reports/dynamictexture-{api,core,create}.txt`；Ghidra 工程 `work/ghidra-runtime/dynamictexture.gpr`。

## CPU 状态与上传

新 `tools/probe_ripple.hpp` 提供不依赖 SDL 的可移植算法：

- 两份 256×256 binary32 状态，初始为零。step 计数从零开始；偶数次更新，奇数次仍上传上次输出。计数按 uint32 wrap，保留原版低位奇偶行为。
- 每三次传播更新选择新的扰动点，坐标为 rand()%253+1；同一点持续写入两份状态，振幅 120。
- 遍历 254×254 内部区域，八邻域顺序为右下、右、右上、左下、左、左上、下、上。binary64 顺序相加，乘 0.25、减去旧目标、乘 0.97，再限制到 [-120,120]，最后写回 binary32。边界不更新。
- 显式 volatile double 临时量在 32 位 x87 编译器上强制 binary64 中间舍入；没有使用 fast-math 或改变全局 FPU 模式。
- 输出先做 binary32 的 +128，再截断为整数、保留低字节。原版是 R8_UNORM；宿主通过 RGBA32 的 (R,0,0,255) 保留纹理采样得到的 (R,0,0,1)。
- 随机状态、最近的 x/y 是模块共享状态；每份 ripple 自己保存缓冲、步数和扰动倒计时。宿主的同一 Host 中多个实例共享随机流和坐标，不能把它们各自重置。

`entry_probe.cpp` 使用原有 RenderMetadata 类型保存真实 ripple 状态和共享 Image；每次 step 后用 SDL_UpdateTexture 更新同一个纹理。VM 实例清理与 SDL 生命周期遵循既有所有权。`run_entry_probe.py` 的构建指纹已包含新头文件。

## 与原版机器码直接比较

`test_ripple_native.cpp` 不启动 game.exe，也不调用 AVS 模块初始化或完整构造函数。它在独立测试进程中映射用户本地的已知模块，只调用原版 step 和 rand：

- 将 Windows CRT 的 TLS accessor 换为返回测试上下文的适配器，保留 rand 的所有原版 LCG 指令。
- 用适配器接收纹理 lock/unlock，记录原版实际写出的 65,536 字节；其余传播、clamp、float 转换指令保持原样。
- 页保护使代码只读可执行，映射使用 MAP_FIXED_NOREPLACE，不覆盖现有地址；测试结束即解除映射。运行器先校验模块 SHA-256，拒绝其他构建。
- 不把原版指令字节、模块或 dump 嵌入源码。所有原版/派生数据仅存于 ignore 的 work 下。

`ripple_snapshot.py` 从旧标题 dump 找到唯一 Ripple，原对象地址 `102cf0e4`，状态 `11740024`，计数 913，phase 0，最近坐标 (51,80)。它提取两份实际状态与控制字段用于继续执行；没有猜测或恢复该历史会话的 CRT 随机种子。

8 组测试包含：零状态预热 128 次、原版 dump 状态配合四个受控随机种子继续执行、人工非零边界/饱和输入、uint32 计数 wrap、两个资源交错执行共享随机流。

**608 次 step：79,691,776 个浮点值逐位一致，39,845,888 个纹理字节完全一致**；phase、counter、countdown、RNG 和共享坐标也一致。这里验证的是原版机器码的状态传播与 byte 输出，并非原版游戏完整运行或原版 DX11 GPU 截图对照。

## 真实 GPU 与脚本接口

`test_ripple_runtime.cpp` 真实上传状态并经过 OpenGL sampler 读回：第 1 / 2 / 7 / 128 / 256 次，共 **327,680 像素**，RGBA 各通道完全一致。第 128 次还直接对照原版机器码输出的 `native-warm128.r8`。之后 SDL 矩形绘制检查通过。

`work/ripple-tests/ripple-warm128.png` 已查看，波纹形态可见；这是 R8 兼容纹理测试图，不是游戏画面。`test_ripple_api.py` 的 10 项检查覆盖属性、忽略请求尺寸、多实例/GC、错误参数和未知属性。

复现：

```bash
python3 -I tools/run_ripple_checks.py
python3 -I tools/run_entry_probe.py --mode sdl --main
```

`run_ripple_checks.py` 需要本机已有的 Linux 32 位编译/运行环境和真实桌面 OpenGL。它先构建宿主、提取旧快照，随后顺序运行 native / GPU / API 检查；日志和构建命令在 `work/ripple-tests/{native,gpu,api}.log` / `results.json`。没有添加依赖安装。

## Canvas 配置与下一步

新入口在波纹后遇到 set_clear_method。已核对包装 `0f388620`，Canvas vtable `0f3aa878` 的 +0x78 指向 `0f374bb0`；该实现就是返回 0，没有状态或绘制效果。因此宿主按实际原版提供此方法，并明确记录 native_stub，而非用占位方法伪装已实现绘制。

`rendertarget` 与 `setrendertarget` 在原版均指向 `0f3880c0`；已补齐别名，共用既有真实目标纹理引用。宿主无 SDL 33 项 / SDL 38 项行为检查、字体/目标纹理 21 项接口检查均通过；新 ripple 的 10 项接口在最终宿主上再次通过。

最新日志 `work/entry-probe/ripple-canvas-main.log`：18 个 canvas / 21 resources，停在 `screen.nut:268` 的 `clear()`。此前仅加入 ripple 的日志是 `work/entry-probe/ripple-main.log`，停在 :181 的 clear_method，属于中间结果。

| 下阶段入口 | 地址 |
| --- | --- |
| canvas.clear 包装 / vtable +0x54 | 0f3881b0 / 0f378110 |
| canvas.publish 包装 / vtable +0x40 | 0f387f30 / 0f377f00 |
| Canvas vtable | 0f3aa878 |

对应证据 `work/ghidra-reports/canvas-{clear-method,symbols,queue-api}.txt`。下一步实现真实 clear / plot / publish 队列、资源引用、变换和混合，并接到已有 shader 内核；不能把目标纹理已分配当作 canvas 已绘制。游戏帧驱动、标题画面、浏览器 WebGL2 和 WASM 仍未完成。

本轮没有改 CGS、shader 转换或存档 codec，没有重复这些未变化部分的大规模回归。原版 exe 未启动；Steam save.dat / system.dat SHA-256 仍为 `f020d93c…ff75f` / `e3b0c442…b855`。没有提交或推送。
