# 12 · Image／dot／RenderTarget 的 Canvas 绘制

本节为字符偏移前的阶段记录；最新状态见 `14-title-runtime.md`。标题推进中已更正下文的默认 stage 0 与 viewport 推断。

2026-11-24，Steam buildid 10625938。`canvas.plot` 已接到实际 GL 绘制，支持单帧 Image、dot 与 RenderTarget。main 从 57 次尝试 / 55 次完成推进为 **77 次尝试 / 76 次完成、39 canvas / 30 resources**，现停在 `data/script/scene/ending.nut:19` 的 `textbox.set_characteroffset`。最新日志 `work/entry-probe/canvas-plot-main.log`；其中较早的 width 缺失已解决。

## 队列与绑定

`probe_canvas.hpp` 延续上一阶段的命令环，新增 type 1 的共享图片引用、变换、RGB/alpha、混合模式和 shader 引用。`plot` 不立即画；publish 仍排队 canvas 指针。pre_render 回收上一帧持有的图片、清理被较晚 publish 跳过的区间，消费后清空命令的图片引用并持有到下一帧边界。shader program 也有共享引用，常量在绘制时上传。这里是单线程诊断宿主的帧边界模型，尚未重建原版跨线程/GPU fence 回收协议。

已提供 plot、blit、color、blend、center、scale、rotate、translate、clipping、pixelshader；修饰方法返回 receiver。保留原版全局链式选择：`a.plot(image); b.color(...)` 修改 a 的最近 draw，返回 b。clear/publish/filter/target 会清除全局链式选择。最近命令不是 draw 时修饰为 no-op。原版 scale/rotate 是不同的固定槽，消费顺序为 **clipping → center → color → scale-before → rotate → scale-after → translate**；同类修饰覆盖对应槽位，不逐次累计。

Image 是二维资源，原版忽略 rotate 的 x/y 和 clipping 的 z/t。center/scale/translate 包装接受可选第三参数，却因原版分支错误而忽略它；本宿主保留该行为。非法参数、非有限数、资源类型不支持和满队列明确报错，不声称复制所有原版错误处理行为。

blit 的 9 参数是目标 x/y/w/h、资源、源 x/y、mode、alpha；其实现是裁剪后平移，未凭名称增加 resize。Image 的 width/height/tall 只读 getter 按原版返回 integer，Image/dot/RenderTarget 的 tall 为 0。原版 generic getter `0f389a40` 调资源 +0x34，Image 实现 `0f380410`；不把 ripple 的逻辑尺寸 getter 改成物理尺寸。

Dot 改为共享 1×1 白色 Image。原版 create `0f37a500` 同样建立一像素白纹理，转 Image 的 `0f37f530` 创建从 (0,0) 到 (width,-height) 的矩形；纹理大小与顶点构造均已核对，未把 dot 当成预置全屏形状。

## 几何与 GL 执行

新增 `probe_canvas_math.hpp`，用显式 binary32 舍入复现 Image 四个顶点及 UV。原版 Y 向上、源 UV Y 向下，z 旋转单位为弧度；center 先改变局部顶点，scale-before / rotate / scale-after 之后应用 translate。逻辑屏幕尺寸用于 NDC。此阶段曾按目标纹理尺寸设置 viewport；标题推进发现这会重复缩小图层，现按第 14 篇笔记修正为保持像素坐标。

`ProbeGL::draw` 是不清空目标的四边形路径。旧 `render` 仍保留独立 shader 像素测试的清屏/回读语义，没有拿它逐条执行 plot。此阶段曾把 stage 0 当作图片默认 shader，标题推进已证伪并撤销该绑定。图片默认使用普通 texture×color，逐命令 shader 和追加常量在执行边界生效；当前多纹理和文字路径见第 14 篇笔记。

SDL OpenGL 的目标纹理顶行与 static 上传均对应低 GL Y。画入目标时翻转 NDC Y，UV 保持一致；画窗口时保留 NDC Y。已用非对称静态纹理、旋转、SDL 回读和目标再次作为 source 验证，而非仅测试单色矩形。

RGB 混合按 `0f373000` 和 graphics state `09dc2430` 映射；Native DX11 blend descriptor 的构造指令 `09dc1aef / 09dc1af9 / 09dc1b03` 分别固定 SrcBlendAlpha=ONE、DestBlendAlpha=ONE、BlendOpAlpha=ADD，composition 的 mode 切换只改变 RGB。这与常见 source-over alpha 不同：

| mode | RGB 结果（s/d 为 source/destination，a 为 source alpha） | alpha |
| --- | --- | --- |
| 0 / 其他 integer | s | source alpha + destination alpha |
| 1 | s×a + d×(1−a) | 同上 |
| 2 | s×a + d | 同上 |
| 3 | d − s×a | 同上 |
| 4 | s×d | 同上 |
| 5 | s×d + d | 同上 |

UNORM 目标在写入时限制至 [0,1]。Native filter 1 为 point，2 为 min/mag/mip linear；本机无 mip 的 SDL 纹理对应 nearest / linear。其他滤波模式在 draw 阶段明确拒绝。GL program、FBO、viewport、buffer、sampler、UBO、启用位和颜色写掩码沿用原状态保护，另新增 RGB/alpha 混合因子及方程恢复。

`_system_set_clientrect` 后同步窗口并处理尺寸事件，避免立即绘制或截图使用旧 renderer 尺寸。`--canvas-capture PATH` 在成功入口后 flush 一次并保存窗口 PNG（`.bmp` 后缀保存 BMP）。它与 `--canvas-flush` 都不是游戏 frame pump；main 当前失败时不执行半成品队列。

## 验证与复现

```bash
python3 -I tools/run_canvas_checks.py
python3 -I tools/run_shader_checks.py
python3 -I tools/run_text_checks.py
python3 -I tools/run_entry_probe.py --mode sdl --main
```

- 原版指令差分：保留上一阶段 6 容量、两个 canvas 交错的 **36,000 次队列操作 / 4,506 帧 / 10,092 clear**。新增 **512 组 Image plot → 修饰 → publish → pre_render → 消费**，8,192 个顶点位置/UV 分量和颜色一致，实测最大误差 0。覆盖两个逻辑屏幕尺寸、负裁剪尺寸、中心、负缩放、两侧缩放和覆盖旋转。不是仅用手写参考公式比较另一份手写公式。
- 隔离 native 测试手工建立 Image 初始状态，执行用户本地已知 composition 模块中的真实 plot、变换和消费指令；COM/thread/graphics 输出边界为适配器。不调用原版构造/模块入口或完整游戏，GPU 并非原版 DX11。运行前保持模块 SHA 固定检查，原版/派生内容只留在 ignore 的 work。
- 实际 X11/OpenGL：**14 组 plot / 10,752 像素**与独立像素预期比较，通过两块矩形保留顺序、非对称纹理与旋转、裁剪和中心、目标再次采样、六种 RGB/alpha 混合、提交后 shader 常量、资源延迟释放、线性滤波和当前默认 shader。精确预期用零容差；混合、滤波、浮点 shader 用 1/255 容差。另检查非常规 GL 混合因子/方程完整恢复。
- 上一阶段 **3,946 个清屏目标像素**继续通过，含重复 publish、目标晚绑定、GC 和 SDL 状态恢复。
- **27 项 SQ API**通过；其中一组是真实 SQ → 全局链式接收对象 → 命令环 → GL → 32×24 窗口 BMP 的 **768 个 RGB 像素**检查，包含 GC、返回 receiver 和被忽略的可选第三参数。没有通过额外绑定绕过 Squirrel。
- Shader 回归：44 个启动程序链接，11 组 / 2,431,820 通道，最大误差 1/255，UBO range/base/generic 恢复、19 项 API 通过。字体回归：9 字体、256 native LUT、6 native 布局、58,303 GPU 像素、21 项 API 通过。
- 无 SDL / SDL 宿主分别 33 / 38 项，以及 ripple API 10 项通过。未改 CGS/save/ripple CPU 算法，不重复它们的大规模算法对照。

日志及完整构建命令在 `work/canvas-tests/results.json`、native/gpu/api.log，以及 shader-regression.log / text-regression.log。新的 Ghidra graphics 工程为 `work/ghidra-runtime/graphics.gpr`。原版模块与反编译报告（image/sprite/dot/properties、graphics state/blend）仍仅存 work/ghidra-reports/。

## 当前边界与下一步

本轮只支持单帧图片、dot 和 RenderTarget。文字 plot 需要把真实文本布局和原版 atlas 采样连接起来；ripple 自身的逻辑几何、动画帧选择、多个额外纹理 / sampler、origin、scissor、canvas 默认覆盖属性等仍未实现。它们会明确失败，不能把物理纹理存在当作完整资源绘制已完成。Stage 1/font/balloon 默认 shader 绑定仍只是各自选择状态。

下一处真实初始化阻塞为 `textbox.set_characteroffset`，包装地址 **0f38b4a0**。ending 初始化以单个 UTF-8 字符和两个浮点偏移调用它（首个偏移为 1.0 / 2.5），需要核对原版字符到 glyph 偏移的持久状态及布局作用，不能注册空方法略过。补齐后继续推进场景初始化、文本绘制与真正的游戏帧驱动。标题画面、浏览器 WebGL2 与 WASM 尚未完成。

原版 exe 未启动，Steam save.dat / system.dat SHA-256 仍为 `f020d93c…ff75f` / `e3b0c442…b855`。本轮没有提交或推送。
