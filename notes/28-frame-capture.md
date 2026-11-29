# 28 · 画面对照（逐帧截图）

2026-11-28。脚本 trace 只覆盖脚本看得到的行为，绘制要用截图对照：原版和宿主在同一帧截下画面，逐像素比较。

## 工具

- **原版**：录制器 `--capture FRAMES`（`run_recorder.py`、`run_recorder_windows.py`，环境变量 `TH175REC_CAPTURE`，实现在 `tools/recorder/frame_capture.h`）。graphics_dx11.avs 用 `D3D11CreateDeviceAndSwapChain` 建设备和交换链，录制器包装这个导入，把交换链的 Present（虚表第 8 项）换成自己的：录制器帧号在请求的集合里时，Present 之前把后备缓冲复制到 staging 纹理读出，写成运行目录里的 `frame-NNNNNN.cap`（头 "THCAP001"、帧号、宽、高、DXGI 格式、行字节，之后是逐行像素）。多重采样的后备缓冲先 resolve。只读，失败只记日志。
- **宿主**：`run_entry_probe.py --capture-frames FRAMES --capture-dir DIR`，每个渲染帧在 present 之前读回画面，写 `frame-NNNNNN.png`。
- 帧集合的写法两边相同：`a`、`a-b`、`a-b/step`，逗号分隔。
- **原版逐条绘制**（第六轮）：录制器 `--capture-draws F`（环境变量 `TH175REC_CAPTURE_DRAWS`）。录制器另外把立即上下文的 DrawIndexed / Draw（虚表第 12、13 项）换掉；帧号到 F 之后的第一次 Present 打开开关，之后的一整趟绘制里，每条绘制之后把当时绑定的渲染目标（`OMGetRenderTargets`）读出写成 `draw-FFFFFF-NNNN.cap`（NNNN 是这一趟里的序号），这一趟自己的 Present 时把后备缓冲写成 `draw-FFFFFF-final.cap`。同时写 `draw-FFFFFF-NNNN.geo`（这条绘制用到的索引和顶点、顶点和像素着色器的 0 号常量缓冲、视口、0 号和 1 号采样器）和像素着色器 0、1 号纹理 `-t0.cap`、`-t1.cap`。recorder.log 每条一行：序号、目标大小和格式、索引数。要用 1 倍速（加速时引擎跳过绘制），`--frames` 要比 F 多几百帧（读回很慢，游戏线程会先跑到头）。原版把同一状态的四边形合批（一批最多 250 个），所以原版的一条绘制可能对应宿主 `--trace-frame` 的好几条命令。
- **宿主逐条绘制**：`--trace-frame N PREFIX` 每条命令后读回目标，写 `PREFIX-i.png`，并打印 `TRACE i …`（变换、裁剪、混合、颜色和画布原点，浮点 9 位有效数字）、`TRACE_QUAD i`（算出的四个顶点 x y u v）和 `TRACE_SHADER i`（用的是命令自己的、默认的还是内置的着色器，源纹理和附加纹理的指针，着色器常量）。N 是渲染帧号，与 `--capture-frames` 的帧号相同。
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

## 第三轮：开场标志、注音、plang 气泡和立绘

### 工具

- 录制器截图改为"请求帧之后的第一次 Present"：原版跳过绘制时请求的帧会截不到，现在顺延到下一次 Present，文件名是实际截到的帧号。reimu-2 每 600 帧一张（`--capture 300-93600/600`），156 张全部截到。
- `tools/capture_match.c`：`capture_image.py match` 的批量 C 版（Python 逐字节解 PNG 一张要几秒）。`cc -O2 -o work/capture_match tools/capture_match.c $(pkg-config --cflags --libs libpng)`，`work/capture_match [--sbs 输出目录] <宿主截图目录> LO HI <原版 .cap>...`，每张原版截图在宿主 N+LO..N+HI 里找最接近的一帧，`--sbs` 写出半尺寸的"原版 | 宿主 | 差异"三联图。宿主一次跑完整局，每个原版帧截 −6..+2 九帧（`--capture-frames` 用九个 `a-b/600` 区间），156 张对照 25 秒。

```bash
python3 -I tools/run_recorder.py reimu-2-overview --play work/oracle/replays/reimu-2-noliquid.th175r --no-record --no-trace \
  --liquid-frame-sync --capture 300-93600/600 --frames 93616
R=$(python3 -c "print(','.join(f'{300+k}-{93600+k}/600' for k in range(-6,3)))")
python3 -I tools/run_entry_probe.py --mode sdl --main --frames 93617 --timeout 7200 --replay work/oracle/inputs/reimu-2.txt --trace /dev/null \
  --saves-from work/oracle/reimu-2/fixture --no-liquid-streams --vspace-memory work/oracle/runs/reimu-2-sync2/vspace-memory.bin \
  --capture-frames "$R" --capture-dir work/port/cap/overview2
work/capture_match --sbs work/port/cap/sbs work/port/cap/overview2 -6 2 work/oracle/runs/reimu-2-overview/frame-*.cap
```

- `--trace-frame` 的逐条截图现在也覆盖 plang 等"一次 plot 画多张图"的绘制（每张子图一行 TRACE、一张截图）。

### 发现

| 发现 | 处理 |
| --- | --- |
| 开场的黄昏边境标志 `title/logo_01.png` 是 24 位 RGB PNG（游戏里共 44 张 RGB、24 张调色板、1 张灰度＋透明）。原版按 R8G8B8A8 上传，alpha 为 255；宿主的 SDL 按原格式建了 RGBX 纹理，画布着色器读到的 alpha 是 0，alpha 混合画上去什么也没有 | 所有 PNG 解码后统一转成 RGBA32。第 600 帧不同像素 70,740 → 9（都是 ±1） |
| 注音纵向差 1 像素、字形也不同：注音用 textbox 自己的第二套样式（+0x24 起），字号 8、粗细 0、字体名"ＭＳ ゴシック"，构造时设定，之后没有 setter 会改（fontface 0f374ec0 只写正文样式的名字 +0x50）。没有字体叫这个别名，font_ft 回退到 `_default`（default.fnt），不是正文的字体 | 注音用默认字体。关卡标题第 8,795/8,801/8,807 帧从约 850 个不同像素降到 18/54/36（剩下的在画线圆和读盘图标上） |
| tilemap 的 Frameset 图块：图块的 Sprite 在第一次准备时向子资源要 Image 接口（0f380df0），AnimationSet_GIF 把这个请求转给关键帧 0 的 drawable（0f37e2d0），得到第 0 帧的纹理并缓存，之后不再更新。所以图块不随时间换帧，宿主画第 0 帧是对的 | 不改；156 张对照里图块都一致 |
| plang 的气泡和立绘没有画（`canvas.plot(vm)` 只排了一条空命令） | 按原版实现，见下 |
| `balloon.fx` 的两个纹理叫 `t0`/`t1`，宿主按 SPIRV-Cross 的 `Combinedtex<数字>` 找纹理槽，`t1` 落到了 0 号槽 | 取 "Combined" 之后的第一个数字（游戏里的纹理名是 `g_tex`、`t0`/`t1`、`tex0`–`tex2`，第一个数字都是寄存器号） |

### plang 的绘制

plang.avs 的 PLangVM 本身是 composition 的 drawable：plot 时 prepare（0f8e4c30），渲染时 draw（0f8e4f10）。宿主在 plot 时做 prepare，并把 draw 要画的图按原版顺序生成一组子绘制，作为一条画布命令（`Command::group`，渲染时依次画；不占脚本画布的命令队列）。

**状态**（命令处理 0f8e1530，构造 0f8e3df0 的默认值）：

- 对象（`Object`/`NewObject`/`DefineObject 名,x,y,翻转`）：位置、MoveImage 偏移、图像、图像偏移和气泡锚点（`DefineImage 名,路径,x,y,锚x,锚y`，或 SetImage 的四个数）、是否用了"_r"文件、可见、翻转、透明度（初值 1）、焦点偏移（初值为非焦点偏移）、亮度（初值 1）、是否受焦点样式影响（初值是）、气泡列表。
- `SetImage`/`ImageFile`/`LoadImage`（0f8e6bd0）：先查 DefineImage 的名字，否则当路径。翻转的对象先试 `<名>_r.<扩展名>`（预先画好的镜像图，不再镜像），没有再用原文件；不翻转的反过来。
- `SetFocus` 和台词行的 `@名`（0f8e72d0）：找到对象才设焦点，并把它移到列表末尾（最后画、在最上面）。`@名,气泡,图像` 的第二格是该对象的气泡（同 `SelectBalloon`），第三格换图（同 `SetImage`）。
- `Balloon,名,类型,图像,规格…`（0f8e7430/0f8e7760）：`tail=`（image/align/x/y）、`textbox=`（left/top/width/height/align/valign/wordwrap/background-image/font-size/font-family）、`anchor=`（x/y）、`style=`（border）。每格逐字符扫描 `键:` 或 `键=`。DYNAMIC 的尾巴默认 −1（没有），STATIC 默认 0。
- 台词片段（0f8e6640）：焦点对象没有气泡时新建：定义取本行的气泡格，否则对象的 SelectBalloon，否则 DefaultBalloon（初值 "white"，init.pl 设成 LF2）；textbox 的字体、字号、粗细、字距、行距取 VM 当前的设置（之后再改不影响已有的气泡）。已有气泡时追加到最新那个气泡的 textbox。`ClearBalloon`、换页和结束清空所有对象的气泡。
- `SetFocusOffset 焦点x,焦点y,非焦点x,非焦点y`、`SetFocusBrightness 焦点%,非焦点%`（÷100），`BalloonColor`（钳到 0–255）、`TextColor`、`FontSpacing 字距,行距`。

**prepare**：每个对象若受焦点样式影响，焦点偏移向目标（是焦点对象用焦点值，否则用非焦点值）靠近：差的绝对值 ≥ 0.9 时取 `目标×0.25 + 当前×0.75`（double 计算），否则直接等于目标；亮度取 `(目标 + 当前) × 0.5`。不受影响的直接用焦点值。然后复制所有对象给 draw，再把原对象每个气泡的计数加 1（复制里是加之前的值）。

**draw**（W、H 是当前目标的尺寸，没有目标时是屏幕；只画可见的对象）：

1. 立绘：`x = ((图像偏移x + 焦点x) + MoveImage x) × (用了_r 文件 ? −1 : 1) + 对象x`，`y = (float)(图像偏移y + MoveImage y + 对象y) + 焦点y`。翻转与"用了_r 文件"相同时直接画在 (x, y)，否则画在 (W − x, y) 并 scale(−1, 1)。blend(1, 透明度)，颜色 = 亮度。
2. 每个气泡：计数为 0（第一次画）时坐标都是 −65535。有 textbox 背景图时，气泡的图块用 `_plang_set_pixelshader` 设的着色器（游戏设为 `balloon.fx`：纹理 × 背景(屏幕坐标/目标尺寸) × 颜色，常量是 W、H），背景图在 1 号槽；文字由 textbox 自己设字体着色器，不受影响。
   - STATIC：气泡图画在锚点处（翻转时镜像），文字在 `left/top − 锚点`。
   - DYNAMIC：图像宽的三分之一取整为格 t（dynamic_16.png 是 48×96，t = 16），上三行是 9 宫格，第 3、4、5 行是三种尾巴。文字框左上角从对象锚点按尾巴的对齐方式算出（没有尾巴时居中在锚点上方），翻转时水平镜像并交换左右。先画轮廓：在半径 √border 以内的每个整数偏移（不含 0,0）画 8 块边（不含中心）和尾巴，颜色黑；再画 9 块和尾巴，颜色为 BalloonColor。边块按文字尺寸拉伸。
   - 文字最后画，颜色 TextColor。

结果：第 10,500、74,700 帧与原版逐像素相同，第 76,500 帧剩 9 个像素；第 73,500 帧（两张立绘）1,154,808 → 6,498，第 67,500 帧 959,985 → 18,810，第 26,100 帧 837,882 → 53,784，剩下的都不在气泡和立绘上。

回归：reimu-2 135,319,540 条、human-3 12,591,449 条、Marisa 74,622,032 条、reimu-1 177,497,563 条脚本记录仍与原版全部一致（plang 的绘制状态不进入脚本 trace）；plang 规则检查（`tools/test_plang.cpp`，新增气泡规格、焦点排序、气泡追加、"_r" 图像、缓动）、文字 32 项、着色器 19 项、canvas 31 项检查通过，网页版编译通过。

## 第四轮：芙兰朵露和村纱（2026-11-29）

两份 Windows 原版通关录像（第 22 篇第十一轮），每 600 帧截一张：原版 `run_recorder.py <名字>-cap --play <录像> --no-record --no-trace --liquid-frame-sync --capture 300-<末帧>/600`，宿主一次跑完整局、每张截 −6..+2，`work/capture_match` 找最接近的一帧。

### 发现

| 发现 | 处理 |
| --- | --- |
| 芙兰的存档不调 `_system_set_clientrect`，宿主窗口停在默认的 1280×720。宿主原来把 composition 的屏幕尺寸跟着客户区走，1920×1080 的画面只画出了左上角，截图也只有 1280×720。原版 composition 初始化（0f372500）从 IWin32GameApp 读一次分辨率（配置 `win32.gameapp.resolution_x/y`，+0x20/+0x24）作为屏幕（`_SCREEN_*`、几何的 NDC、后备缓冲 1920×1080），客户区只是窗口（`_CLIENT_*` 每帧取 GetClientRect），交换链把后备缓冲缩放进窗口 | composition 的屏幕取分辨率：对照配置 1920×1080，普通运行 1280×720，新选项 `--resolution WxH`。`_system_set_clientrect` 只改窗口；对照配置下窗口保持分辨率大小，与原版后备缓冲一一对应（脚本看到的 `_CLIENT_*` 是固定值，不受影响）。canvas/tilemap 的 API 检查原来用 set_clientrect(32,24) 得到小屏幕，改为 `--resolution 32x24` |
| 村纱第 12,900 帧：符卡立绘（640×360 的两张）以 `blend(1, 11.7)` 画，原版保留图片自己向左渐隐的 alpha，宿主整块不透明、左边一条硬边；同一组还有颜色 (1, −4.6, −4.6)、alpha −1.5 的绘制。原版顶点颜色是 R32G32B32A32_FLOAT，顶点着色器只 mov，但 graphics_dx11 的内置像素着色器是 `mov_sat r0, v1; sample; mul`，颜色先钳到 [0,1]；composition 画线的内置着色器也是 `mov_sat`，字体着色器同样钳 | 宿主的内置图片着色器和画线着色器先 `clamp(color, 0, 1)`。该帧不同像素 221,931 → 11,610（剩下的是体力的球） |

### 结果

| 录像 | 张数 | 完全相同 | 少于 5,000 像素 | 不同像素合计 |
| --- | ---: | ---: | ---: | ---: |
| 芙兰 | 84 | 8 | 16 | 3,069,090 |
| 村纱 | 115 | 19 | 27 | 4,509,648（改正前 47,031,138，其中大部分是第 53,401 帧之后 vspace 分开造成的） |

剩下的较大差异仍是下面"剩下的差异"里的两类：`int frame` 着色器（地下的紫色烟雾、温泉街的蒸汽 `steam_fluctuation.fx`）和球体/火球内部的纹路（标题球体、地狱关卡的火球、体力的球）。新看到的两类，未处理：

- 水滴和红魔馆门窗：见第五轮。

## 第五轮：水的点状差异和门窗轮廓（2026-11-29）

**水**：第四轮说"空中水滴的画面位置有差"是看错了半尺寸三联图（那里只要 2×2 里有一个像素不同就整块标红）。按差值大于 4 的像素重看：第 6,300 帧只有 666 个，都是水滴和水面上零散的点，没有一个水滴的位置不同；第 5,700 帧 14,121 个，在水体内部排成规则的点阵，水体左右边缘是波纹状。水先把每个粒子的贴图以 blend 2 叠加到一张画布上，再用 `liquid0.fx` 按叠加出来的红色通道分段取色：小于 0.80 透明，0.80–0.83 外缘色，0.83–0.9 边界色，以上为内部色（再乘蓝色通道）。叠加值只要差一级（1/255），像素就落到另一段，变成 200 以上的差。粒子状态与原版逐位一致，所以差的一级来自粒子贴图的光栅化和采样（见下）。

**门窗**：芙兰第 8,700 帧，背景里的门、窗是一张 360×360 的图以 0.35、0.5、0.75 倍画进 640×360 的画布（`--trace-frame 8701` 第 35–46 条），点采样。这几个倍数下像素中心正好落在纹素边界上：0.5 倍时每个像素都在边界上（(k + 0.5) / 0.5 = 2k + 1），0.75 倍每三个、0.35 倍每十个一次。落在边界上时取左边还是右边的纹素，取决于硬件插值出来的纹理坐标差的那 1 ulp：原版经 DXVK 在 Vulkan 上画（画布原点左上），宿主在 OpenGL 上画、画进画布时上下翻转，三角形的设置不同，舍入的方向也就不同；原版在别的显卡上同样会不同。门环在宿主上宽一个像素就是这样。

这两类都归为 GPU 路径的差别，不改。试过两种宿主端的改法，都没有用（芙兰第 5,700、8,700 帧）：画布按 D3D 的方向画（`glClipControl(GL_UPPER_LEFT, …)`，不再翻转顶点 Y），两帧的差别一个像素都不变；四边形改成 TR–BL 对角线分成两个三角形，第 8,700 帧反而多了 9 个像素。所以差别不在光栅化方向或对角线，可能在两条驱动路径的插值精度上；要再往下查，需要录制器读出原版某一条绘制之后的画布来比。

## 第六轮：逐条绘制对照（2026-11-30）

录制器加了逐条绘制的截图（见"工具"），在芙兰的两帧上逐条对照原版和宿主。原版的一趟绘制先用 `capture_match` 在宿主的整帧截图里找对应的渲染帧：两处都是录制器帧号 +2（第 8,700 帧 → 宿主第 8,702 个渲染帧，第 5,700 帧 → 第 5,702 个），再在这一帧上跑宿主的 `--trace-frame`。第五轮用的 `--trace-frame 8701` 差了一帧，门的漂移（见下）在那一帧上多出一扇门错开一个像素。

**门窗（第 8,702 帧）**：原版 49 条绘制，背景（第 8 条，6 个四边形）、柱子（第 9 条）逐像素相同，第一条不同的是第 10 条，12 扇门窗合成一批画。原版这一条的 48 个顶点（NDC 坐标和纹理坐标）与宿主 `TRACE_QUAD` 算出的逐位相同，颜色、点采样和 clamp 也相同，6,047 个不同的像素全部落在纹素边界上（像素中心对应的纹理坐标正好是整数）。原版在边界上取的是精确计算的那一格，宿主取低一格。宿主改用三角形列表（与原版的索引顺序相同）或屏幕空间插值（`noperspective`），一个像素都不变。输入完全相同，差别在两条驱动路径（Mesa 的 GL 与 Vulkan）对正好落在边界上的值的舍入，归为 GPU 差别，不改。门窗位置由 `stage_scarlet.nut` 的 `plot` 算：`(x + add_x + camera.total_move_x * (1 - scale)).tointeger()`，`add_x` 每帧加减 0.05，所以门每二十来帧移一个像素；对照时帧必须对准。

**水（第 5,702 帧）**：原版 52 条绘制。粒子叠加到液体画布（第 2、3 条，367 个 48×48 粒子，blend 2）与宿主逐像素相同，背景、tilemap 也相同。第一条不同的是第 20 条，`liquid0.fx` 分段取色并折射背景：8,601 个像素不同。这一条的顶点、常量（阈值、颜色、`frame` = 285.1）、两张输入纹理（液体画布、背景画布）都与宿主相同；不同的是 1 号纹理的采样器：composition 只给 0 号槽设采样器（画布的过滤方式），1 号槽一直没有绑定，D3D11 用默认采样器状态（线性过滤、clamp），宿主却给所有槽用 0 号的点采样。在 CPU 上按着色器算一遍：1 号纹理线性采样时与原版 34,213 个水面像素全部相差不超过 1，点采样时与宿主全部相差不超过 1。宿主改为 1–3 号槽用线性、clamp 的默认采样器（`probe_gl.hpp` 的 `default_sampler_`）之后，这一条只剩 6 个像素差 1，整帧从 81,108 个不同像素降到 3,807 个（多数差 1–3）。这影响所有读第二张纹理的着色器。

**GIF 动画的纹理**：第 18 条是旋转的 GIF 小精灵（64×64，7 帧）。原版的输入纹理是 64×448：多帧图竖着拼成一张，第 k 帧的纹理坐标 v = f32((k·高 + y) / 总高)，这一帧的 6 条动画绘制 132 个顶点都符合（宿主按这个算出的顶点与原版逐位相同）。宿主试过改成同样的竖条，这一条剩下的 20 个像素都在纹素边界的 1/500 以内（GPU 把纹理坐标量化到子纹素格子，相当于正好在边界上），归为 GPU 差别。但竖条让整体变差：reimu-2 第 8,101 帧一个 128×128 的精灵上边缘落在半像素上（y = 177.5），第一行正好采在帧的边界上，GL 取下一格就取到了上一帧的最后一行，原版取上一格不会；每帧一张纹理时 clamp 把这种情况挡住了。三组截图里竖条版有 20 张变差、3 张变好，所以宿主保留每帧一张纹理，等纹素边界的取舍对上之后再改。

**标题的球体（芙兰第 1,502 帧）**：原版 37 条绘制，第 4 条起不同：`refraction.fx` 用波纹（R8 的 256×256 高度图）的梯度折射壁纸画布。壁纸画布与宿主相同；按原版的两张输入纹理在 CPU 上算这个着色器（系数 100、线性采样），3,000 个抽样像素全部与原版相同，宿主只有 902 个相同，差在波纹本身。原版两次运行的波纹逐字节相同，step 次数也与宿主相同（trace 里到这一帧 1,632 次，第 0 帧 130 次）；用宿主的算法离线模拟，在第 128–132 次 step 之后把随机种子重置为 1，第 1,634 次时与原版逐字节相同，不重置则没有一次相同。原因是 dynamictexture 自带的 CRT rand 也按线程保存：`screen.nut` 建好波纹后连续 step 128 次预热，在内核主线程上；之后每帧的 step 在游戏线程上，随机数从种子 1 重新开始。宿主原来整局共用一个随机状态，改为与脚本的 rand 在同一处重置（`entry_probe.cpp`，启动和第一次唤醒之后）。另外原版这一趟画的是第 1,502 帧的命令，波纹却已经是第 1,634 次 step 之后的：游戏线程 step 时直接更新纹理，渲染线程画的是几帧之前的命令，所以截图里波纹领先几帧；这个领先量取决于线程的快慢，宿主不模仿。

**结果**：三组每 600 帧一张的截图用改正后的宿主重跑（采样器和波纹两处，宿主保留每帧一张的 GIF 纹理），没有一张变差：

| 录像 | 张数 | 完全相同 | 少于 5,000 像素 | 不同像素合计 |
| --- | ---: | ---: | ---: | ---: |
| 芙兰 | 84 | 8 → 12 | 24 → 41 | 3,069,090 → 1,964,367 |
| 村纱 | 115 | 19 → 20 | 46 → 80 | 4,509,648 → 3,016,314 |
| reimu-2 | 156 | 16 → 19 | 45 → 99 | 8,098,911 → 4,957,110 |

（"之前"是第四、五轮的结果，reimu-2 的那份还早于第十一轮的几处修正。）标题球体：reimu-2 第 2,100 帧 1,164,204 → 4,518 个像素（全部只差 1），第 1,500 帧完全相同，芙兰第 1,500 帧 561,483 → 2,862。波纹也用在关卡里，reimu-2 第 39,900、41,100、47,700 帧各少了 8 万多个像素。

工具的用法（芙兰第 5,700 帧为例）：

```bash
python3 -I tools/run_recorder.py fl-draws5700 --play work/autoplay-in/flandre-easy-windows-live.rpy --no-record --no-trace \
  --liquid-frame-sync --capture-draws 5700 --frames 6400
# 先找对应的渲染帧：宿主连续截一段，与原版这一趟的最后画面比
python3 -I tools/run_entry_probe.py --mode sdl --main --frames 5712 --replay work/oracle/inputs/flandre-easy.txt --trace /dev/null \
  --saves-from work/autoplay-in/flandre-saves --no-liquid-streams --vspace-memory work/oracle/runs/flandre-easy/vspace-memory.bin \
  --capture-frames 5694-5711 --capture-dir work/port/fl5700win
work/capture_match work/port/fl5700win -6 11 work/oracle/runs/fl-draws5700/draw-005700-final.cap   # → 5702
# 宿主逐条（--vspace-memory 要带 --trace）
python3 -I tools/run_entry_probe.py … --trace /tmp/t.bin --trace-frame 5702 work/port/tf5702/c
```

## 剩下的差异

第六轮之后（`work/port/cap/{flandre,murasa,reimu2}-s3-match.txt`）：

- **`int frame` 着色器**（剧情背景的紫色烟雾 `ground_wave.fx`，温泉街的蒸汽 `steam_fluctuation.fx`，`wavelet.fx`、`wavelet2.fx`）：常量 `int frame` 由脚本 `pushconst(644)` 传整数，原版（composition 0f38a2f0）和宿主都先转成 float 再按 4 字节写入，着色器把 644.0f 的位当 int 读，得到 1,142,947,840，sin 的参数约 1.1×10⁸，结果完全取决于 GPU 的范围缩减。原版在别的显卡上也会不同，不作为宿主的错误处理。
- **点采样落在纹素边界上**（门窗、旋转精灵的边缘，第六轮）：输入逐位相同，GPU 差别。
- **波纹领先**：原版截图里的波纹比画面领先几帧（第六轮），取决于线程快慢。
- **还没有逐条对照的大差异帧**（每张 10 万像素以上）：芙兰第 32,700、30,300、15,300、23,700 帧，村纱第 35,700、33,900、21,300 帧，reimu-2 第 63,900、51,900、68,100、31,500 帧。火球、体力球内部的纹路原来归为超越函数的精度，标题球体查明不是；这些也要逐条看一次。
- 水块内部的 ±1、右下角读盘图标的旋转相位、关卡标题画线圆上的少数像素。
