# 28 · 画面对照（逐帧截图）

2026-11-28。脚本 trace 只覆盖脚本看得到的行为，绘制要用截图对照：原版和宿主在同一帧截下画面，逐像素比较。

## 工具

- **原版**：录制器 `--capture FRAMES`（`run_recorder.py`、`run_recorder_windows.py`，环境变量 `TH175REC_CAPTURE`，实现在 `tools/recorder/frame_capture.h`）。graphics_dx11.avs 用 `D3D11CreateDeviceAndSwapChain` 建设备和交换链，录制器包装这个导入，把交换链的 Present（虚表第 8 项）换成自己的：录制器帧号在请求的集合里时，Present 之前把后备缓冲复制到 staging 纹理读出，写成运行目录里的 `frame-NNNNNN.cap`（头 "THCAP001"、帧号、宽、高、DXGI 格式、行字节，之后是逐行像素）。多重采样的后备缓冲先 resolve。只读，失败只记日志。
- **宿主**：`run_entry_probe.py --capture-frames FRAMES --capture-dir DIR`，每个渲染帧在 present 之前读回画面，写 `frame-NNNNNN.png`。
- 帧集合的写法两边相同：`a`、`a-b`、`a-b/step`，逗号分隔。
- `tools/capture_image.py png <cap> <png>` 转换，`compare A B [--diff out.png]` 比较（忽略 alpha），输出不同像素数、最大差和差值分布；diff 图把不同的像素标红。

```bash
python3 -I tools/run_recorder.py reimu-2-cap1 --play work/oracle/replays/reimu-2-noliquid.th175r --no-record --no-trace \
  --liquid-frame-sync --capture 4900,5000 --frames 5011
python3 -I tools/run_entry_probe.py --mode sdl --main --frames 5004 --replay work/oracle/inputs/reimu-2.txt --trace /dev/null \
  --saves-from work/oracle/reimu-2/fixture --no-liquid-streams --vspace-memory work/oracle/runs/reimu-2-sync2/vspace-memory.bin \
  --capture-frames 4901,5001 --capture-dir work/port/cap/host
python3 -I tools/capture_image.py compare work/oracle/runs/reimu-2-cap1/frame-005000.cap work/port/cap/host/frame-005001.png --diff diff.png
```

宿主要带 `--trace`（可以写到 `/dev/null`），否则是另一种配置（1280×720，帧号也对不上）。

## 帧的对应

原版的脚本在游戏线程上跑，Present 在主线程上，录制器在 Present 时读到的帧号是那一刻游戏线程的帧号。实测原版帧号 f 的截图对应宿主第 f+1 个渲染帧（宿主第 r 个渲染帧画的是 trace 第 r−1 帧脚本排的绘制）：reimu-2 第 4,900、5,000 帧都是这样，相邻帧的差别大得多。

这个对应只是近似：游戏线程可能比正在 Present 的画面领先好几帧。第 8,795 帧对应宿主第 8,796 帧，第 8,801、8,807 帧却对应宿主第 8,797、8,803 帧（画面是逐帧变大的圆，看得很清楚）。所以对照时宿主连续截一段，用 `capture_image.py match <原版 frame-N.cap> <宿主截图目录> [--window LO HI]` 在 N+LO..N+HI 里找最接近的一帧（默认 −8..+2）。

原版不是每个录制器帧都 Present：固定液体调度的回放比 60 帧慢，引擎会跳过绘制，请求的帧有一部分没有截到（第 4,900–4,910 帧只截到 4,900 和 4,907）。截图要多请求几帧，或者用落在截到的帧上的结果。

后备缓冲是 1920×1080、R8G8B8A8_UNORM，与宿主对照配置的画面大小相同。

## 第一次对照：液体

reimu-2 第 5,000 帧（教程，水刚出现）。没画液体时宿主与原版有 218,592 个像素不同，主要是紫色的水块整片没有。

`_liquid_plot(canvas, image)`（0f4245b0 → 0f422520）：对引擎链表里每个没删除的动态粒子（新的在前），canvas 画一次图像，再 translate(−宽/2 + 绘制 x − margin, −高/2 + 绘制 y − margin) 和 blend(2, 1.0)（canvas 接口 +0x10、+0x30、+0x20，分别就是脚本的 plot、translate、blend：composition 0f387b00 调 +0x30，0f387e60 调 +0x20）。−0.5 的常数在 0f4382b0，先把宽高乘 −0.5 转成 float，再按 float 加绘制位置、减 margin。脚本把 `liquid_particle.png` 画进一个 layer 65535 的 canvas，这个 canvas 的渲染目标是 `rt_640x360.def`，之后由脚本自己的着色器合成，宿主已有的 canvas 管线照常处理。

实现后：不同的像素降到 37,935，其中差值大于 4 的 30,213 个。水块的形状逐像素一致，块内是零散的 ±1 差别和少数边缘上的点，是原版（Direct3D 11 经 DXVK）和宿主（OpenGL）着色器取整的差别。第 4,900 帧同样。

## 第二轮：画线和文字

| 发现 | 处理 |
| --- | --- |
| 第 5,000 帧左下角的两个 "X" 是 `bullet_splash_mini.gif` 的蓝色水花，原版是 "/"，宿主是 "\\"：脚本 `blit` 之后 `center`/`scale`/`rotate`。GIF 资源（AnimationSet_GIF，虚表 0f3aaa5c）的 clipping、center、rotate、scale、translate、draw 全部转给关键帧 0 的 drawable，也就是那一帧的 Sprite（0f37e430..0f37e750），而 Sprite 的旋转方向与 Image 相反（第 17 篇）。宿主原来把 GIF 资源当 Image 画 | plot/blit GIF 资源时按 Sprite（整帧、中心 0）画，取关键帧 0 的帧。HUD 上的 GIF 位置不变，说明默认中心是 0 |
| `SCORE:` 和按键标记 "C" 在宿主里偏上：字形纵向位置 = min(vertAdvance, 基线) − bitmap_top，基线原版是 y_ppem ×（face +0x48 descender + face +0x4a height）/ units_per_EM（font_ft 07da2c40），宿主写成了 ascender + descender。Source Han Serif Heavy 16 号差 3 像素（640×360 目标里，屏幕上 9 像素）。以前的文字检查没有比较纵向偏移 | 按原版公式（无符号乘、有符号除） |
| 注音（`\R[湿地|シメジ]`）的样式粗细是 0，font_ft 对轮廓做 FT_Outline_Embolden((0−400)/100 = −4)，变细一点；宿主原来按 400 画 | 粗细 0 |
| `canvas.line`（0f376ff0 第 2 类命令）：端点按 `2(x − 原点)/屏宽 − 1`、`1 − 2(y − 原点)/屏高` 换成 NDC（原点和屏幕尺寸是整数，转 float 后单精度运算），用初始化时建的内置像素着色器（字节码只有 `mov o0, v1`，即顶点颜色），画两个顶点的 line list；不设混合，沿用设备上最后一次画图像时的混合 | 宿主实现：GL_LINES、只输出顶点颜色的着色器、记录最后一次图像的混合模式 |

| 对齐之后 `SCORE:` 仍整体偏右 1 个目标像素。脚本把它画在 x = 280.75。原版逐个字形 run 画，位置是 floor(文字框位置 + run 的 x + 偏移) 再加 bearing（0f374440、0f39f6c0），取整作用在和上；宿主在 settext 时把全部字形合成一张纹理（只对 run 内的位置取整），再画在 280.75，最近邻采样后第一列落在 281 | 文字纹理按绘制位置的小数部分重新合成（floor(T + x) = floor(T) + floor(frac(T) + x)，这个范围里浮点和没有舍入），画在 floor(T)；每个小数一份缓存（`TextResource::variant`） |

一度怀疑字形细节来自 FreeType 版本：原版 font_ft.avs 静态链接 **2.10.4**（FT_New_Library 写入的版本号），宿主是 2.14.3。下载 2.10.4 源码（`work/vendor/freetype-2.10.4`，校验和与官方发布一致）编了 32 位静态库对比：游戏的 9 个字体里试过的字号和粗细，两个版本的字形位图、bitmap_left、bitmap_top、advance 完全相同，所以没有改用。对齐之后宿主的 `SCORE:` 字形与原版逐像素相同，差别只是位置。

结果：第 5,000 帧不同像素 37,935 → 20,403 → 10,143（基本都是水块内部的 ±1）；第 4,900 帧 25,398 → 16,821 → 6,561（差值都不超过 7 的占绝大多数）；第 4,900 帧 25,398 → 16,821；reimu-2 第 8,795–8,807 帧（关卡标题，73 条线组成逐帧变大的圆）线条逐像素一致，整帧只剩约 850 个像素，都在注音字和右下角的读盘图标上。

## 剩下的差异

- **注音**：关卡标题的注音字宽度和横向位置与原版相同，纵向高 1 个目标像素（注音 run 的 y 计算还差一点）。
- **开场的黄昏边境标志**（第 600 帧）：原版字是灰色的，宿主是黑的。这一帧里画标志的 640×360 目标没有被重画（`set_clear_method(0)` 的画布保留前几帧的内容），宿主里它是黑的；还没查。
- 水块内部的 ±1、右下角读盘图标的旋转相位。
- 剧情的气泡和立绘（PLAN A2）。
