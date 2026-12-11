# 06 · 像素着色器实际执行

以下是首次 shader 接入时的阶段记录。最新的混合 UBO、44 个启动 shader、语义桥接与回归结果见 [09 · 启动 shader 与模块补全](09-startup-shaders-and-modules.md)。

2026-11-24，Steam buildid 10625938。两个入口 HLSL 已转换为桌面 GLSL / GLSL ES 300，桌面 OpenGL 已能执行并读回像素；Squirrel pixelshader 对象与常量方法已接入。main 越过 `_composition_create_pixelshader`，现在在 **`data/script/lib/input_guide.nut:5` 缺少 `_composition_create_textbox`**。仍为 46 次脚本加载尝试 / 44 次完成，标题画面尚未实现。

## 原版接口证据

Ghidra 报告保存在 `work/ghidra-reports/pixelshader-api.txt`：

| 地址 | 已确认行为 |
| --- | --- |
| `0f386060` | create_pixelshader 接受路径、entry、profile 三个显式参数；错误 usage 字符串只写一个参数，不能据此猜接口 |
| `0f38a280` | clearconst / clear_const 清空常量流；没有显式参数 |
| `0f38a2f0` | pushconst / push_const 只接受一个 integer/float；integer 也转成 float，向常量流追加四字节 |

宿主创建真正链接的 OpenGL shader program，并提供四个方法别名。非法参数、未准备的 entry/profile、驱动不支持、编译或链接失败均报错，不返回空成功对象。`clearconst` 清空宿主常量序列，`pushconst` 写入 binary32 值，绘制时上传实际 uniform 数据。

## HLSL 转换和缓存

`tools/probe_shaders.py` 的流程是：

1. 按有效资源 manifest / FNV 哈希取原版 HLSL，保留 cgb 覆盖规则；只在派生编译输入中规范 UTF-8/Shift-JIS 编码。
2. glslangValidator 编译 fragment entry `main` 到 SPIR-V，分开 t/s/b binding 空间，并保留 HLSL offset 规则；spirv-val 校验。
3. SPIRV-Cross 输出桌面 GLSL 330 和 ESSL 300；两份均通过 glslang 语法校验。用 flatten-ubo 将浮点常量块转换为 vec4 uniform 数组，保留字段偏移。
4. 检查 fragment 输入是否落在当前顶点桥接支持的 `input.color:vec4` / `input.texcord:vec2`，不支持的接口不加入运行缓存。

使用的选项与限制可参照 [SPIRV-Cross 官方 CLI 文档](https://github.com/KhronosGroup/SPIRV-Cross/blob/main/README.md) 和 [CLI 参数实现](https://github.com/KhronosGroup/SPIRV-Cross/blob/main/main.cpp)。

缓存指纹包括实际源文件内容、转换脚本、转换器二进制和 glslang 版本。源变更会重新转换；失败后从 cache.tsv 移除该 shader，不继续使用旧产物。多点文件名保留，不把 test.frag.fx 错合并成 test.fx 的输出路径。缓存命中与失效、非法接口均已用自写 HLSL 验证。

默认准备 input_guide_text.fx / font_border.fx，当前缓存协议支持 `main / ps_4_0`。其他 shader 可显式交给转换工具，但其他 entry/profile、I/O 接口、多个常量块或其他 uniform 类型仍需扩展；这不是完整 Direct3D shader API。

`tools/prepare_spirv_cross.py` 将固定的 Arch x86_64 包解压到 `work/vendor/spirv-cross/`，未安装系统包。SHA-256 与本机官方 extra 数据库记录一致：`ccb3e474e23065ce3b74dfa73392dae60132fb0ab8f19ee9af71a530abfa08f1`。第三方二进制与许可留在 work 下；构建和运行仍需本机 glslangValidator / spirv-val。

## OpenGL 与 SDL 互操作

`tools/probe_gl.hpp` 使用 SDL 当前 OpenGL context，动态加载 GL 函数，编译并链接真实 program。最低要求桌面 OpenGL 3.3；本机实际为 X11、OpenGL 4.6 Compatibility / Mesa 26.2.3。（2026-12-04 起桌面改为与网页相同的 SDL GLES 2 渲染器，上下文为 OpenGL ES 3.2：SDL 的桌面 OpenGL 渲染器只给旧式兼容上下文，eagler-touhou `reconstruction.md` 要求 SDL3 + GLES 3。GLSL 3.30 的 shader 换成 `#version 320 es` 并默认 highp；十三组截图和菜单组与原来的桌面 GL 逐像素相同。）当前绘制支持一个 GL_TEXTURE_2D、颜色和 UV 顶点输入，以及一个浮点常量块。

- 在访问 GL 前 flush SDL 队列；使用私有 VAO/VBO/FBO/sampler。
- 保存并恢复 program、读/写 framebuffer、viewport、VAO/buffer、纹理和 sampler、blend/scissor/depth/cull/sRGB、颜色写掩码和像素 pack 状态。
- 使用自己的 sampler，当前 shader 绘制测试采用 nearest + clamp，不修改 SDL 纹理的采样参数。
- 创建 RenderTarget 时使用 renderer-native RGBA32。RGBA8888 在本机 SDL OpenGL 上会产生内部转换包装，包装对象没有 GL texture 属性，不能直接互操作。此行为也可对照 [SDL texture 创建实现](https://github.com/libsdl-org/SDL/blob/main/src/render/SDL_render.c)；公开句柄属性见 [SDL 文档](https://wiki.libsdl.org/SDL3/SDL_GetTextureProperties)。
- 拒绝源/目标反馈、无法取得原生 GL 句柄、非归一化/非 2D 纹理；不访问 SDL 私有结构。

源码通过 renderer 所有权管理 GL 对象；Squirrel 实例先销毁 shader program，随后释放 GL 后端，最后销毁 SDL renderer/context。

## GPU 像素验证

`tools/test_shader_runtime.cpp` 读取用户本地转换的两个原版 shader，使用自写测试纹理和独立 CPU 参考公式比较真实 GPU 输出：

- input_guide_text：640×360，两个 max_v 值，检查描边、discard、垂直明暗与输入颜色。
- font_border：64×32，非零/零厚度，检查邻域、alpha、常量顺序与清空后的更新。
- 四组共 **464,896 像素 / 1,859,584 通道比较**，容差 2/255，实测最大误差 **1/255**。
- GL 绘制结束后重新用 SDL 画矩形，读回并逐值断言，验证 SDL 状态恢复有效。

这不是与原版 DX11 截图逐像素比较；它验证转换后 shader 在当前驱动上的实际执行与独立公式一致。ESSL 300 仅完成语法校验，**没有 WebGL2 浏览器实测，也没有完成 WASM 接入**。

## 复现命令与证据

```bash
python3 -I tools/prepare_spirv_cross.py
python3 -I tools/probe_shaders.py
python3 -I tools/run_shader_checks.py
python3 -I tools/test_shader_pipeline.py
python3 -I tools/run_entry_probe.py --mode sdl --main
```

`run_shader_checks.py` 自动构建 GPU 测试程序，并运行像素和 Squirrel API 检查。该检查需要真实桌面 OpenGL；软件 dummy 模式只用于验证“驱动不支持时明确失败”，不能用它声称 shader 已执行。

- `work/shader-tests/pixels.log`：四组像素结果、GL 驱动及 SDL 恢复结果。
- `work/shader-tests/api.log`：9 项 shader API 检查，包括方法别名、非法常量/参数、缓存缺失、编译失败、实际类型不兼容的链接失败及 dummy 驱动拒绝。
- `work/shader-tests/pixels/*.png`：自写纹理经原版 shader 处理后的图像及 SDL 恢复测试图；它们不是游戏标题画面。
- `work/shader-tests/results.json`：实际构建与测试命令。
- `work/entry-probe/shader-main.log`：真实 X11 / PipeWire / OpenGL 的入口执行记录。
- `work/entry-probe/shaders/`：启动器自动准备的 shader 缓存；独立工具的默认缓存仍在 work/shader-probe。

## 当前边界与下一步

原版 main 已真实创建 input_guide 的 shader program。字体描边 shader 则由 GPU 测试单独编译和执行；main 尚未越过前面的 textbox 创建。当前 canvas 仍没有实现游戏绘制队列，shader 绘制内核尚未接到原版 canvas.plot/publish，因此不能声称游戏 UI 已渲染。

下一步是 composition 的 textbox（创建 `0f386530`，settext `0f38b3f0`）、属性读写、font_ft 字体资源和实际字形/布局输出，再连接 canvas 与帧驱动。非空文本不能用无字形的成功结果跳过。

回归：无 SDL 30 项、SDL 35 项行为检查继续通过，CGS 11,520 帧逐字段精确一致；Steam 原版 save.dat/system.dat 的哈希未变。所有派生 shader、图像、原版反编译报告和第三方包继续位于 ignore 的 work/，没有推送。
