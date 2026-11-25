# 05 · CGS 运动程序、GIF 与离屏纹理

本篇是 shader 接入前的阶段记录。最新 GL 像素验证及 textbox 断点见 [06 · 像素着色器实际执行](06-pixelshader-runtime.md)。

2026-11-24，Steam buildid 10625938。原版启动所需的三个 CGS 程序已能编译和执行；新增 GIF 全帧解码和 RenderTarget 定义支持。main 当前 **46 次加载尝试 / 44 次完成**，在 `data/script/lib/input_guide.nut:3` 缺少 `_composition_create_pixelshader`，退出 1。没有跳过初始化脚本，标题画面与游戏帧循环仍未实现。

## CGS 的实际语义

本轮继续对照 Ghidra 的原生包装、VM 与 SqRefValue：

| 地址 | 观察到的行为 |
| --- | --- |
| `08d67510` | 运行前读入所有 extern，执行后统一写回所有 extern |
| `08d678d0` | 解释执行；浮点运算和变量值使用 binary64，完成后状态为 1000 |
| `08d69340` | Squirrel integer 直接转 double，SQFloat 转 double，其他/不存在的字段读 0 |
| `08d69390` | 写回将已有字段变为 SQFloat，即 binary32；不存在字段不创建 |
| `08d693d0` | 按运行代次重新解析字段引用，获取直接槽引用 |

这意味着不能在每条赋值后立刻把结果写回 Squirrel，也不能先把 integer 转成 SQFloat 再参与计算。内部取消误差和同一轮的后续赋值会受影响。

`tools/probe_cgs.hpp` 实现严格的直线浮点子集：extern float、赋值、括号、浮点字面量、一元正负、加减乘除和 `//` 注释。注释按字节跳过，兼容原版 Shift-JIS 注释。分支、循环、函数、字符串、其他声明类型、整数形式字面量等明确报错；不是完整 CGS 语言实现。

注册 `_cgs_compile` / `_cgs_compile_file` / `_cgs_wakeup_vm` / `_cgs_create_resolver` / `_cgs_destroy_resolver`。支持 Squirrel table 和 class instance 的直接字段，绕过 `_get` / `_set`；原生游戏对象的其他属性桥接仍待相应引擎模块实现。

对脚本暴露 opaque userpointer 句柄，由宿主注册表校验。resolver 固定目标的 Squirrel 引用，显式销毁时释放；句柄 ID 不复用，已销毁或类型不符的句柄报错。VM 关闭前释放全部引用。编译后的程序在宿主关闭时统一释放。这里只支持每次完整执行后从头运行，不支持 CGS 协程挂起/恢复。

## 从原版已编译程序做对照

`tools/cgs_snapshot.py` 从旧标题画面 dump 中寻找 CGS VM 虚表 `08d7f324`，提取到三个原版编译程序：12、16、18 条指令，共 46 条。这个地址只适用于本次记录的模块基址。

`tools/verify_cgs.py` 用独立 Python 解释器执行这些原版指令，并与新宿主编译/执行原版 `.cgs` 文本的结果比较。覆盖 **384 组输入、每组 30 帧，共 11,520 次执行，每一帧、每一 binary32 字段均精确一致**。包含整数大数和浮点取消误差输入，不只检查编译是否返回成功。

这是基于 dump 指令和已分析 VM 语义的独立解释对照，**不是重新执行原版 Windows 引擎**，也不证明完整语言或完整游戏物理的兼容性。

```bash
python3 -I tools/cgs_snapshot.py work/dump-title-67449 --out work/cgs/original-snapshot.json
python3 -I tools/verify_cgs.py work/entry-probe/entry_probe-sdl \
  --extract work/extract --snapshot work/cgs/original-snapshot.json
```

原版指令与反编译输出只保存在 work：`work/cgs/original-snapshot.json`、`verification.json`，以及 `work/ghidra-reports/cgs-{vm,refs,resolve-slot}.txt`。

## GIF 与 RenderTarget

- `tools/probe_gif.hpp` 使用上游 GIFLIB 6.1.3，处理全局/局部调色板、透明色、子帧矩形，以及保留/恢复背景/恢复上一帧；GIFLIB 负责 LZW 与交错扫描解码。保存所有帧和原始帧延时，SDL 为每帧创建纹理。动画调度和循环计数尚未实现。
- 3 组自写 GIF 测试覆盖帧处置、透明、延时、局部调色板、交错和截断错误。**全部 1,828 个原版 GIF 解码成功，总计 5,069 帧，最多 19 帧/文件**。此全量测试检查解码与合成，不是与原版 GPU 渲染逐像素对照。
- `.def` 中的 `RenderTarget`、width/height 创建真实 `SDL_TEXTUREACCESS_TARGET` RGBA 纹理；原版 `data/resource/rt_640x360.def` 已在真实 OpenGL 后端创建成功。其他定义类型或额外属性明确报错。
- PNG 路径保持 SDL 解码；未知格式明确拒绝。canvas 的游戏绘制方法仍未实现。

当前 input_guide 的资源是 RenderTarget 定义，**不是 GIF**。GIF 是这次补齐的另一类资源支持，不应把之前的非 PNG 错误都归因为 GIF。

GIFLIB 源码来自 [官方发布目录](https://sourceforge.net/projects/giflib/files/giflib-6.x/)，下载归档 SHA-256 为 `b65b66b99f0424b93525f987386f22fc5efb9da2bfc92ad4a532249aaffbab0e`。归档、未修改源码及 MIT 许可保留于 `work/vendor/`；构建器仅把解码所需的四个 C 单元编为 32 位对象，没有安装系统包。

```bash
python3 -I tools/prepare_giflib.py
python3 -I tools/run_entry_probe.py --mode sdl --build-only
python3 -I tools/test_entry_probe.py work/entry-probe/entry_probe-sdl --sdl
python3 -I tools/verify_extract.py work/extract --gif-list work/entry-probe/gif-files.txt

g++ -std=c++11 -m32 -O2 -I work/vendor/giflib-6.1.3 \
  tools/test_gif_decode.cpp work/entry-probe/dgif_lib.o \
  work/entry-probe/gifalloc.o work/entry-probe/gif_err.o \
  work/entry-probe/openbsd-reallocarray.o -o work/entry-probe/test_gif_decode
work/entry-probe/test_gif_decode work/entry-probe/gif-files.txt
```

## 已验证的下一步：着色器

入口接着使用 `input_guide_text.fx` 和 `font_border.fx`。按有效资源清单核实，这两个文件都是**明文 HLSL**，分别从 cga 和 cgb 读取；不能因为另有 51 个 DXBC 资源，就把这些入口 shader 当成 DXBC。

`tools/probe_shaders.py` 已用本机 glslangValidator 将这两个 HLSL pixel shader 转为 SPIR-V，并分别通过 spirv-val：3,536 / 3,400 字节。为 t/s/b 三种寄存器空间分配独立 binding 偏移。生成物及命令报告保存在 `work/shader-probe/`，不得提交原版衍生着色器。

```bash
python3 -I tools/probe_shaders.py
```

**这没有实现 `_composition_create_pixelshader`，没有转换到 GLSL ES，也没有执行 shader 绘制。** 下一步应确定原版常量布局和像素着色器对象方法，选择 OpenGL/WebGL 的着色器接入路径，并验证实际像素输出；后面还需要 textbox/字体与 canvas 绘制队列。

## 本轮验证记录

- 无 SDL 版本 30 项、SDL 版本 35 项行为检查通过。新增 CGS 精度、重复执行、class/table、句柄错误、引用固定/释放、Shift-JIS、错误语法、嵌套限制，以及 GIF 纹理和 RenderTarget。
- CGS 原版指令对照 11,520 次执行通过；GIF 合成测试及全部 5,069 帧解码通过。
- 解包 5 项、分析工具 2 项、名称恢复 3 项测试继续通过；7,224 条资源重新校验无错误。
- 真实 X11 / PipeWire / OpenGL 运行日志在 `work/entry-probe/cgs-main.log`；探针、GIF 与 CGS 的结果分别在 cgs-sdl-tests.log、gif-tests.log、work/cgs/verification.json。
- Steam save.dat/system.dat 的 SHA-256 保持不变；没有启动/修改原版可执行文件，没有推送。
