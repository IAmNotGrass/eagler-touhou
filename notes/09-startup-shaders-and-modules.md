# 09 · 启动 shader、UBO 与模块补全

以下是 shader 扩展和找回模块时的阶段记录。最新 ripple 实现、原版机器码对照和 canvas 阻塞见 [10 · 动态波纹纹理](10-ripple-runtime.md)。

2026-11-24，Steam buildid 10625938。本轮处理了 wavelet 混合类型常量块、颜色/UV 语义、CRT 编译差异和 shader 绑定。44 个启动 shader 均已转换并在真实 OpenGL 上链接；main 当前推进到 `screen.nut:123` 的 `_dynamictexture_create_ripple(256,256)`，仍未显示标题画面。

## 保留原版常量字节

`pixelshader.pushconst` 的原版实现 `0f38a2f0` 把 integer/float 都转换为 binary32，然后追加四字节。wavelet 的第一个常量声明为 int，所以传入 1 会读到 `0x3f800000`，不是整数 1。实现必须保留这个字节语义。

`tools/probe_gl.hpp` 改为一个 std140 UBO：

- 按链接后的 `GL_UNIFORM_BLOCK_DATA_SIZE` 分配，上传原始 float 序列的字节；不足部分补零，clear 后不会保留上一帧尾部。
- 不再使用 flatten-ubo / vec4 uniform 数组，因此同一块里的 int/uint/bool/float 可以共存。
- 只支持一个常量块，最多 16 KiB；其他独立 uniform 类型明确拒绝，采样器为 sampler2D，实际绘制仍只支持一个纹理。
- 保存和恢复 UBO 的 generic binding，以及 binding 0 的 buffer/start/size；原来的 GL program、FBO、顶点、纹理、sampler、像素 pack、绘制状态恢复继续保留。

转换器先使用 HLSL offset 规则生成 SPIR-V，再输出标准 UBO。它将 GLSL 重新编译到 OpenGL SPIR-V，对照 HLSL 反射的类型、字段偏移、数组维度/步长、矩阵步长和 row-major 属性。布局变化则不加入缓存。float 紧接 float3 这类 HLSL/std140 不兼容布局会明确失败，没有自行重排原版常量流。

## 语义和转换范围

`tools/probe_shaders.py` 使用 `-fhlsl_functionality1` 保留 UserSemantic，通过 spirv-dis 的变量 ID / Location 关联 fragment 输入，然后用 SPIRV-Cross 的 `--rename-interface-variable` 连接宿主顶点输出：

| 原版语义 | 类型 | 桥接名 |
| --- | --- | --- |
| COLOR / COLOR0 | vec4 | input_color |
| TEXCOORD / TEXCOORD0 | vec2 | input_texcord |

这使 `Col`、`TexCd`、`Tex`、任意字段名及输入声明顺序都能正常连接；同名但使用 TEXCOORD7 的输入仍会拒绝，不把 Location 当作语义。

retro_crt 对浮点 `px % 3` 使用 switch，glslang 要求整数条件。该坐标先 round，相关 remainder 取整数值；派生编译输入中增加 int cast 保留分支选择。适配限定为已确认的资源路径和源 SHA-256 `36c97162cf47f930276218c8bdb7a707c90e7f9d952cbdf812532c1a9f5bea39`，不会泛化改写其他 float switch。原版文件未修改。

默认 shader 列表现在从有效 `data/script/lib/screen.nut` 的字节码 literals 收集，加上 input_guide / font_border，共 44 个唯一逻辑路径。仍按 manifest 的 cgb 覆盖规则取实际资源；cga 的旧 shader 与旧脚本不是当前入口。仅支持 main / ps_4_0；两份 GLSL 均语法校验，但 ESSL 300 尚未在浏览器运行。

## 默认、字体和气泡绑定

| 接口 | 原版地址 | 当前行为 |
| --- | --- | --- |
| _composition_set_shader(stage, shader) | 0f386bd0 | 保存 stage 0/1/2 的 program 共享引用；null 不解绑 |
| _composition_set_font_shader(shader) | 0f386b40 | 与默认 stage 2 共用同一引用；null 不解绑 |
| _plang_set_pixelshader(stage, shader) | 0f8ea310 | stage 0 保存气泡 program 并返回 bool true；其他 stage/null 为 false |

气泡原版 usage 字符串误写为 `_plang_set_balloonshader`，注册名才是 `_plang_set_pixelshader`。已核对 Squirrel API +0xb8 指向 `05db7020`，其压入的 tag 是 bool `0x01000008`，不能误作 integer 返回。

这些引用在 SDL GL context 释放前清理。它们提供实际 shader 选择状态；游戏 canvas.plot/publish、逐字字体队列、气泡排版和帧驱动仍待实现。

Ghidra 报告：`work/ghidra-reports/plang-shader.txt`、`text-api.txt`、`pixelshader-api.txt`；新建 `work/ghidra-runtime/plang.gpr`。

## GPU 与接口验证

`python3 -I tools/run_shader_checks.py` 通过：

- 44 个启动 shader 在本机 Mesa 4.6 Compatibility / X11 OpenGL context 上实际链接。
- 原有 input_guide/font_border 四组对照继续通过。
- 三组混合 int/uint/bool/float UBO 对照，包括输入 1.0f 的整数位解释、16 字节数组 stride、row-major matrix stride、clear 后补零。
- 三组 wavelet 对照，使用明确位模式写入 frame，再由独立 CPU 公式计算采样坐标。
- 一组 CRT 对照，验证 scanline、RGB 分支和偏移；CPU round 使用 nearest-even。
- 共 11 组 / **2,431,820 通道**，最大误差 **1/255**。UBO range/base/generic binding 恢复和后续 SDL 矩形像素通过。
- 19 项 Squirrel shader API 检查，包括错误参数、null、绑定返回值、实例 GC、编译/链接失败及 dummy 驱动拒绝。

`python3 -I tools/test_shader_pipeline.py` 的 8 项检查通过：缓存/失效、语义和输入顺序、TEXCOORD7 拒绝、混合布局和 stride、多个 UBO 拒绝、不兼容 packing 拒绝。

字体回归 `run_text_checks.py`：9 字体、256 原版 LUT、6 原版布局、58,303 GPU 像素、实际 font_border 字形及 21 项接口通过；宿主无 SDL 30 项 / SDL 35 项行为检查通过。本轮没有改 CGS 或存档 codec，未重复无关的大规模测试。

证据：`work/shader-tests/{pixels,api}.log`、`results.json`、`work/text-tests/` 和 `work/entry-probe/shaders-screen/report.json`。不是原版 DX11 截图对照，不代表 WebGL2 / WASM 已实现。

## 找回遗漏的 dynamictexture 模块

新入口停在 ripple 时，旧 `modules-relocated/` 没有 dynamictexture，但旧 dump 里包含其注册字符串。原因是 Linux/Wine 合并了同权限区域：

- 区域 `0139d000–013a1000` 从零页开始，真正的 PE 头位于区域内偏移 `0x3000`，基址 **013a0000**。
- 旧提取器只检查每个区域的第一个字节，因此漏掉整个 PE。
- `tools/modules.py` 现检查区域内每个页对齐位置，验证 DOS/PE32/section/SizeOfImage 后再重建；仍只改 ImageBase 与 section raw 布局，不再次重定位指针。
- `work/modules-complete/` 共 **22 个 PE**（exe + 21 avs）。原来 21 个与旧修正版逐字节一致，仅新增 112 KiB 的 `013a0000_dynamictexture.avs`。
- `test_analysis_tools.py` 现有 4 项测试，覆盖合并区域重建、无效/过大/截断/未对齐头拒绝、ImageBase 不重复重定位、注册提取。
- 原生清单更新为 **269 注册位置 / 226 名称**，只是既有提取模式的证据，不是完整 API。

复现：

```bash
python3 -I tools/test_analysis_tools.py
python3 -I tools/modules.py work/dump-title-67449 work/modules-complete
python3 -I tools/native_inventory.py work/modules-complete --out work/native-api-complete.json
```

旧目录和 Ghidra 工程保留。新 `work/ghidra-runtime/dynamictexture.gpr` 已导入；报告仅存于 `work/ghidra-reports/dynamictexture-{api,core}.txt`。

## 当前入口与下一步

`python3 -I tools/run_entry_probe.py --mode sdl --main` 的最新日志是 `work/entry-probe/startup-shader-main.log`：72 个 shader 实例实际链接、57 次脚本加载尝试 / 55 次完成、2 canvas / 16 resources，停在 `screen.nut:123`。

| ripple 原版入口 | 地址 |
| --- | --- |
| create(width, height) | 013a2930 |
| 实例 _get(width/height 等) | 013a2ac0 |
| 实例 step wrapper | 013a2cf0 |
| 实际 step | 013a1b80 |
| DynamicTextureAPI vtable | 013b4024 |
| Ripple vtable | 013b4050 |

脚本创建 256×256 ripple 后会预热 128 次 step。核心包含两份 256×256 float 状态、隔帧更新、随机扰动、邻域传播与 byte 纹理上传；创建/随机种子/浮点舍入/通道解释还需继续核对，并用旧 dump 状态验证。composition 的旧 `_composition_create_ripple` 指向 `0f37ec40` 空 stub，与新接口不同，不能拿来替代真实对象。

下一步实现并验证这条动态纹理路径，再接剩余初始化、canvas 绘制与帧驱动。原版 exe 本轮未启动；Steam save.dat/system.dat SHA-256 仍为 `f020d93c…ff75f` / `e3b0c442…b855`。没有提交或推送，原版/第三方/派生内容继续留在 ignore 的 work 下。
