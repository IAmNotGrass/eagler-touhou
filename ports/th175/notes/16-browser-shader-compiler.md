# 16 · 浏览器内 HLSL 转换

2026-11-24。原版文件选择后的 shader 准备已改为网页内执行，游戏宿主在原始 Squirrel 调用 create_pixelshader 时，读取玩家提供的 HLSL，转换为 ESSL 300，再交给实际 WebGL2 驱动编译/链接。独立运行目录无需 assets.json、预解包 assets/、shader-assets.json 或预转换 shaders/。标题以外的 Sprite/FramePointer、战斗对象、碰撞与液体逻辑继续推进，正式启动器合约仍未接入。

## 构建与运行

```bash
python3 -I tools/build_web_probe.py --assets none --work work/web-standalone
python3 -I tools/serve_web_probe.py --work work/web-standalone --port 8176
```

打开 `http://127.0.0.1:8176/`，选择原版 `game.exe`、`data.cga`、`data.cgb`，点击“打开标题”。三个文件在浏览器内解密、挂载；shader 程序由用户资源实时生成，保留在游戏 MEMFS。资源包和转换结果目前不跨刷新缓存，存档继续使用 IDBFS/IndexedDB。服务仅监听回环，不传送玩家选择的文件。

采用新的输出目录做无资源构建；`--assets none` 不删除已有目录中的私有资源。`--assets title/all` 保留离线预备资源的开发对照路径，Linux 对照也继续读取已有离线 shader 表。独立运行不需要本机 glslangValidator 或 spirv-cross CLI；首次源码构建需要 Emscripten、CMake、Ninja、Python 及官方开源依赖。

`tools/build_web_shaders.py` 下载并核对官方源码压缩包 SHA-256，将 glslang、SPIRV-Tools、SPIRV-Cross 静态链接成 shader-compiler.mjs/wasm。工具链源码、压缩包及构建产物均在 ignored work/。输出的 licenses/ 保留四个源码项目的许可证，shader-tools.json 记录固定提交、压缩包摘要、适配层摘要与 Wasm 大小；没有内嵌原版 shader 源或转换产物。

| 源码 | 固定提交 |
| --- | --- |
| glslang 16.4.0 | `168d452a4f460d24b588fed08477a81c44ee27a1` |
| SPIRV-Tools | `b707790a898e44038547df54580022fc1cf89c3d` |
| SPIRV-Headers | `29981f65241605e08b0ede4cfeb999fe3b723c6a` |
| SPIRV-Cross | `6c09849fe88c48eaed08413aa022aaa136a3a057` |

Tools/Headers 使用该 glslang 版本 known_good.json 指定的提交。构建为 Emscripten Wasm EH，8 MiB 栈、128 MiB 初始内存，可增至 512 MiB。游戏 Wasm 为 2,523,628 字节，独立编译器 Wasm 为 5,325,253 字节。两份程序均不含原版资源。

## 转换与字节布局

- 原生宿主增加仅 Emscripten 可见的同步回调；准备阶段先异步实例化编译器，脚本真正创建 shader 时同步转换，成功后缓存生成路径。游戏仍使用原版 entry=main、profile=ps_4_0 与原始路径哈希。
- HLSL 按 Vulkan/SPIR-V 1.0、HLSL IO/offset 规则编译；texture/sampler/UBO binding 分别从 0/16/32 开始。保留 UserSemantic 装饰，经过 glslang 原有 HLSL 合法化/优化流程，并由 SPIRV-Tools 验证结果。
- 只接受活跃 COLOR/COLOR0 的 float4 与 TEXCOORD/TEXCOORD0 的 float2，分别命名 input_color/input_texcord；最多四个纹理输入。未使用的 PSIZE 等输入由实际优化器消除，使用中的未知语义明确拒绝。
- SPIRV-Cross 生成桌面 GLSL 330，再经 glslang 回编译并验证。比较原始与回编译 SPIR-V 的 UBO 总字节数、成员 offset、基础类型及宽度、向量/矩阵维数、数组长度/stride、矩阵 stride 和 row-major 标记。拒绝多个常量块及布局变化。通过后使用另一份独立 SPIRV-Cross IR 生成 ESSL 300，并校验最终 ESSL 语法，继续保留原始字节常量上传方式。编译会改写 IR，桌面/ES 两次生成不得复用同一实例。
- UTF-8/BOM 与 Shift-JIS 源码解码在 shader-runtime.mjs。retro_crt 的浮点 switch 沿用已核实的整数像素余数适配，并以原文件路径和 SHA-256 双重限定；不改写任意 float switch。

初始化时同步转换会占用主线程；后续可考虑缓存转换产物或提前在 Worker 准备。当前不承诺任意设备的加载时间或运行帧率。

## 验证方法

```bash
node tools/test_web_shaders.mjs
node tools/test_web_probe.mjs \
  --playwright /path/to/playwright/index.mjs \
  --browser /path/to/chromium \
  --url http://127.0.0.1:8176/ \
  --import-dir /path/to/th175 \
  --work work/web-standalone-tests
```

第一项使用同一份 Wasm 编译器对照本机全部 44 份启动 shader，检查每份转换及布局；另外验证混合 int/uint/bool/float、数组、row-major 矩阵，并拒绝语法错误、活跃 TEXCOORD7 和两个常量块。生成的私有 ESSL 与结果在 work/web-shader-tests/；日志 work/web-shader-tests.log。

浏览器验收主动阻断旧 assets/、shaders/、assets.json、shader-assets.json 与挂载表下载，选择原版文件后由实际脚本触发 44 次转换。随后验收标题、Z 键、非零 BGM、刷新后的存档摘要，再将浏览器生成的 44 份 ESSL 交给 shader-checks.mjs：在真实 WebGL2 上链接全部程序，并运行原有独立 CPU 参照的 11 组 shader 像素/UBO/SDL 状态检查。Canvas 22 组 GPU 回读也保留。

当前最终验收 `work/web-standalone-tests/result.json` 的 success=true。原版文件导入 6,212 项 / 367,456,503 字节；脚本触发 44 次实时转换，44 次布局/ESSL 语法验证，转换总计约 959 ms（此机器此次运行）。第 1,809 帧取得标题，第 1,945 帧确认 Z 进入 STORY MODE；543/543 次执行完成，49 Canvas / 356 resources。真实 BGM RMS 为 0.0857099，save.dat 1,480 字节，重载前后 SHA-256 同为 `b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a`。

生成的 44 份 ESSL 在 WebGL2 全部链接通过；11 组 shader 对照共 2,777,088 个颜色通道，最大字节误差 1，UBO range/base/generic 与 SDL 状态恢复通过。日志为 `work/web-standalone-tests/shader-gpu.log`，单独快速测试为 `work/web-shader-gpu-test.log`。Canvas 22 组 / 15,744 plot + 3,946 clear 像素继续通过。截图 title-page.png、after-input.png 位于 web-standalone-tests。原有 191×107 网格在 CRT 像素舍入半值上会受不同栅格器的插值误差影响；改用 256×128，令两个坐标的 round 输入离开半整数阈值，Linux/浏览器使用同一网格与误差阈值。

Linux shader 对照同样通过 44 链接 / 2,777,088 通道，最大误差 1，以及 19 API（work/shader-tests/browser-compiler-reference.log）。Linux 对照宿主本轮重建后，51 项行为检查通过（work/entry-probe/web-shader-host-regression.log）。原版 exe 没有启动；原版文件与存档没有写入；未提交、推送或发布。

参考：[glslang 官方源码](https://github.com/KhronosGroup/glslang/tree/168d452a4f460d24b588fed08477a81c44ee27a1)、[SPIRV-Cross 官方源码](https://github.com/KhronosGroup/SPIRV-Cross/tree/6c09849fe88c48eaed08413aa022aaa136a3a057)。
