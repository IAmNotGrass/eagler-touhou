# 14 · 原始主循环与标题画面

本文是 Linux 标题阶段记录；当前网页端进展见 `15-browser-title.md`。

2026-11-24，Steam build 10625938。用户本轮目标为“做到可以看到标题画面为止”，已达到：Linux SDL3/OpenGL 原型执行原版 boot/main、loading 与标题动画，第 1,800 帧可见标题、日文副标题、PUSH START、版权及 Ver:1.15。截图 `work/entry-probe/title.png` 已人工查看；实际窗口日志 `work/entry-probe/title-window-final.log` 确认 X11 / PipeWire / OpenGL，标题 BGM `op` 已解码并入音频队列。未启动原版 exe。

## 运行与边界

```bash
python3 -I tools/run_entry_probe.py --title
python3 -I tools/run_entry_probe.py --title --capture-frame 1800 --canvas-capture work/entry-probe/title.png
```

`--title` 等于 SDL + main + 可见窗口 + 持续帧驱动，不设默认超时；关闭窗口退出。`--frames N` 可限制帧数，正常完成返回 0，`--capture-frame N` 在某帧保存截图后继续运行。旧的 boot/main 单次探针仍可用；没有帧驱动时 main 停在 suspend 返回 3。`--trace-frame N PREFIX` 可逐绘制命令截图，只用于诊断。

主循环每帧消费全部已 publish 的 Canvas、混合 800 个 48 kHz 音频采样帧、present、轮询 SDL 键盘，然后恢复 Squirrel coroutine。可见窗口按约 60 Hz 节拍运行；hidden 诊断不主动等待。帧数是宿主消费次数，包含 loading，不能当成标题内部 frame。已完成的有限运行记录 `title-scaled.log` 为 1,800 帧、543 次执行尝试 / 543 完成、49 Canvas / 356 resources；这是执行次数，包含重复路径。

## 越过初始化的接口

- `probe_audio.hpp` 提供 WAV 解码/采样格式转换、播放实例、音量、停止、重叠混音、循环与播放位置。158 个音效 WAV 在原始 init 中实际加载。OGG 在首次播放时 fork/exec `/usr/bin/ffmpeg`，不用 shell，读取 F32 stereo 48 kHz；有解码结果与内存限制，失败会报错。该桥接依赖本机 ffmpeg，不能视为 WASM 音频后端。
- 音频 `.ini` 以资源原路径追加 `.ini` 查找。音量、interval、polyphony、repeatstart/end 从本地原版配置读取；循环采样位置按源采样率转到 48 kHz。原版配置函数 `08d919b0` 的 maxpolyphony 从错误的字符串偏移 +3 调 atoi，常规配置结果为 0；宿主保留此结果。音频不是 XA2 逐采样差分复现，interval/尾段/切歌等仍是标题所需子集。
- 类工厂注册保留 callback/environment 的真实 SQ 引用，覆盖和 VM 关闭时释放。当前没有活跃战斗对象；clear/interactive/plot/get_root 只支持该空世界。碰撞、液体模拟、spawn 未实现，不能把标题通过解释为玩法可用。
- 世界/液体参数保存到宿主状态；标题关闭液体绘制。同步资源加载状态按本轮成功资源数报告 total=finished、active=0。frameset combine 开关保留，但 SDL 资源没有做原版合图优化。
- Squirrel 新线程必须经 `sq_getsharedforeignptr` 取得宿主，原来的 thread-local foreign pointer 在 loading 的 newthread 中为空。已同时设置 shared foreign pointer，真实 loading coroutine 因此完成。
- 基本键盘配置/状态与 `_vpad1` 接通；up/down/bottom/left/right、button1..7 依原 action 映射更新。支持字母、方向、回车、退格、Esc、空格；控制器码保存但尚未接实际 gamepad。hold 重复是原型行为，未做完整原版时序差分。本轮合成测试验证配置、零状态及帧更新，尚未验证人工键盘导航。

## 绘制修正

1. Canvas origin 命令在消费阶段更新偏移，并影响后续 draw。原版 origin `0f378160`；512 组顶点差分中一半加入非零 origin，仍全部精确一致。
2. 图片最多携带 3 张额外纹理，GL 使用 0..3 单元，按转换器的 `CombinedtexN` 名称绑定 sampler。保存与恢复四个单元的纹理/sampler 和之前的 active unit。标题球面/折射所需多纹理路径实际运行。
3. 文字 plot 持有可更新 TextResource，而非 enqueue 时拷贝旧位图；settext 在 publish 后更新仍能反映到绘制，资源活到消费后下一帧。文字使用真实字体覆盖图和排版偏移。自定义 font shader 每次取得当前纹理尺寸的 texel step；仍非完整原版逐字 atlas、富文本或 scissor。
4. 原版内嵌默认字体 DXBC（composition `0f3a7fc8`, 0x32c）采样 R，计算 `min((R-0.5)*3.5+0.5,1)` 作为 alpha，再乘 saturated vertex color。宿主按该指令序列建立 GLSL；修正此前直接显示 R8 载体导致版本字样呈红色的问题。
5. **更正旧阶段误判：`_composition_set_shader(0, clear.frag.fx)` 不会替换普通 Image 的默认 shader。** 原版 setter `0f386bd0` 把 stage 0/1 保存到对应全局槽，Image 正常绘制仍走图像 shader；stage 2 才与字体选择共享。宿主现在保存 stage 0/1 引用，但不将纯色 clear shader 用作图片默认 shader。此前白屏截图已失效。
6. 原型 GL 使用与全局几何归一化一致的屏幕 viewport，让 640×360 等小目标保留像素坐标，修正原先按目标尺寸 viewport 造成的反复缩小。新增 16×12 目标/32×24 屏幕的像素检查。原版 `0x10000` 状态实际涉及 scissor，不应误记为 viewport；完整 DX11 viewport/自定义投影尚未做 GPU 差分。当前修正有实际标题和独立坐标像素证据，不声称整帧与原版逐像素一致。
7. Sprite 创建、尺寸和资源引用仅用于加载战斗类的全局预置，Sprite 绘制仍显式拒绝。标题使用 Image/dot/RenderTarget/Text，不依赖这些战斗 Sprite 绘制。动画帧、FramePointer 和一般 ripple 几何仍未完成。

## 长时间停留修正

首次可见窗口的 `title-window.log` 在第 5,116 帧因未 publish 的 `layer_t0` 累积 camera.origin 命令而满队列，暴露了诊断宿主与原版包装的区别。原版 core `0f378160` 队列满返回 E_FAIL，不写入命令；SQ wrapper `0f388220` 忽略返回值。宿主当时仅在 origin 的 SQ 绑定保留该行为，满时不追加、不崩溃，未放大容量或修改原脚本，底层队列对其他调用仍报错；2026-12-11 起所有排入命令的调用都与原版一样丢掉（第 22 篇第二十二轮）。新增 2 槽队列 / 10,000 次 origin 调用及 publish/flush 回归；证据 `work/ghidra-reports/canvas-origin-full.txt`。修复后有限运行 **6,000 帧正常退出 0**，仍在标题，49 Canvas / 356 resources、543/543 执行完成；日志与截图为 `work/entry-probe/title-long.log` / `title-long.png`，截图已查看。最终窗口日志另存 `title-window-final.log`，保留首次失败记录。

## 本轮验证

- Canvas：原版队列 36,000 操作 / 4,506 帧 / 10,092 clear；原版几何 512 组 / 8,192 分量最大误差 0。原版测试使用 graphics/COM 适配器，并非原版 DX11 GPU。
- 实际 GPU：21 组 / 15,552 plot 像素、3,946 clear 像素；新增 origin、2/4 texture 的反序 uniform、live text、小目标比例及默认字体覆盖/着色。29 Canvas API 通过。结果 `work/canvas-tests/title-final-regression.log`。
- Shader：44 实际链接、11 组 / 2,431,820 通道最大误差 1/255、19 API。`work/shader-tests/title-regression.log`。
- 字体：377 项原版偏移、9 字体、256 LUT、6 原版布局、58,303 基础和 25,105 偏移 GPU 像素、27 API。`work/text-tests/title-regression.log`。
- 宿主：无 SDL 40 项 / SDL 51 项，新增新线程宿主共享、工厂引用覆盖回收、三帧 suspend/resume 边界、输入初态、WAV 生命周期/音量/停止、同步加载状态及空世界。目录原版推进 184 项继续通过。`work/finder-tests/title-regression.log`。
- Steam save.dat SHA-256 仍为 `f020d93ceab8b13852d19c111638d5421585b05d018c5f25f6eeab4e987ff75f`，system.dat 仍为空文件。标题脚本正常写入的是独立 `work/entry-probe/userdata/save.dat`，未修改 Steam 原件。

本轮达到标题可见后收尾。后续完整移植要继续处理菜单输入实测、Sprite/FramePointer、活动 gameobject/碰撞/液体、一般 Canvas 状态，再研究浏览器 WebGL2/WASM 和前端集成；这些不包含在本次完成声明中。
