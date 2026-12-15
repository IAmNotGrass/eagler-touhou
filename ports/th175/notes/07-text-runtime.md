# Textbox、FreeType 与目标纹理

本节为字体阶段记录；字符偏移与最新进展见 `13-character-offset-and-finder.md`。

2026-11-24，Steam build 10625938。`_composition_create_textbox`、`settext/set_text`、字体注册与普通 UTF-8 字形栅格已接入。原版 input_guide 的 6 个非空按钮文本实际生成 SDL 纹理，canvas 可保存一个真实 RenderTarget 引用。main 现在 **53 次加载尝试 / 51 次完成**，停在 `data/script/lib/savedata.nut:148` 缺少 `_restore`（最终日志为准）。没有游戏绘制队列、帧驱动或标题画面。

## 证据与接口

Ghidra 新增 `work/ghidra-runtime/font.gpr`；原版反编译仅存在 ignore 的 `work/ghidra-reports/text-*.txt`。

| 接口 / 实现 | 原版地址 | 本次处理 |
| --- | --- | --- |
| textbox 创建包装 | `0f386530` | 无参数，返回独立类型的实例 |
| textbox 构造 | `0f373b30` | 字号 16，weight 400，UTF-8 65001，宽/高初值 -1，字距/行距 0 |
| `_get` / `_set` | `0f38a640` / `0f38ace0` | 字体、字号、weight、codepage、quality、wordwrap、对齐、字距/行距；未知项报错 |
| `settext` / `set_text` | `0f38b3f0` → `0f374bf0` | 非空文本真实排版、栅格化和 SDL 上传；失败保留旧纹理 |
| 普通布局 | `0f375b10` | 按字形度量排布；对齐基于 wrap width，默认 -1 也参与运算；自动换行见下面"自动换行" |
| `_composition_addfont(path, alias)` | `0f386850` → `0f37a380` → font_ft `07da1870` | 读取挂载字体、注册别名与 family/style 名；返回原版负 HRESULT |
| font_ft 初始化 / 选字体 | `07da1680` / `07da2380` | 先加载 `data/font/default.fnt` 为 `_default`，未知别名回退此字体 |
| 字形加载 / 度量 / 位图 | `07da2970` / `07da2b90` / `07da2c40` | FreeType 真正生成字形，使用原版加载标志、笔画调整单位和基线计算 |
| gamma / 量化 | `07da2880` | gamma `0.6f`，4 位分段覆盖值映射；快照 256 项精确一致 |
| 像素坐标 floor | `0f39f6c0` | 保留逻辑小数对齐坐标，上传位图时向下取整 |
| canvas 目标包装 | `0f3880c0` | `setrendertarget(resource)` 或 `(0, resource)`，保存共享目标纹理；其他 slot 拒绝 |

原版 `texutre_margin` 保留拼写错误，作为 setter；其 getter 原版没有暴露。本次宽度 setter 是 wrap width，宽度 getter 是最近一次 settext 后的逻辑宽度，`wordwrap_width` 可读取设定宽度。字体/字号 setter 不自动重建已有字形。初始空文本保留宽高 -1；已有非空文本清空后为 0。

原版 FontAPI_FT 即使成功插入字体别名，也返回 `0x80004005`（-2147467259）。这还解释了构造时已加载包内默认字体，却继续尝试根目录 `default.fnt` 并打印失败日志。本次保留成功时的返回码，真正损坏的字体会明确报错。

## 纹理与限制

`tools/probe_text.hpp` 负责字体字节生命周期、FreeType face、严格 UTF-8、普通字形、显式换行、自动换行、行距/字距和对齐。`entry_probe.cpp` 接入 Squirrel，`ProbeSDL::rgba` 创建原生 RGBA32 静态纹理，避免 SDL 包装格式丢失可用 GL 句柄。

原版字形 atlas 为 **R8**，`font_border.fx` 采样红色通道。本次 RGBA 载体采用 R=覆盖值、G=B=0、A=255，不能把覆盖值只放 alpha。灰度先 gamma/量化，再由 shader 生成最终颜色与 alpha。`work/text-tests/japanese-preview.png` 来自实际 GL 字体 shader 输出，合到深色背景便于观察；它是字体测试图，不是游戏截图。

2026-12-02 起 FreeType 用 **2.10.4**，与原版 font_ft 静态链接的版本相同（第 28 篇第十三轮）：`tools/prepare_freetype.py` 按固定校验和取官方源码放在 `work/vendor/freetype-2.10.4`，按发布包默认的模块表和选项编进 Linux 宿主（32 位）和网页版（不再用 Emscripten 的 FreeType port）。之前用的是系统的 32 位 FreeType 2.14.3。无 SDL 构建不依赖 FreeType。

普通文本会合成一张覆盖纹理；2026-12-02 起另外生成逐字格子和图集，画的时候与原版一样每个字一个四边形（第 28 篇第十二轮），原版逐字缓存在图集里的摆放位置仍不模仿；负字距导致的字形重叠仍需逐字绘制路径验证。字形缓存（0f37b7a0，settext 建块 0f375460 时经字形接口 +0x3c 取字）按「字体名:字号:粗细:边距:字符」一键一个字形，第一次排到这个键时栅格化，之后不清空，位图和宽高都保持第一次的结果；字体名是 textbox 设的别名，栅格化时别名还没注册就用 `_default`。宿主 2026-12-12 起同样缓存（第 22 篇第二十三轮）：`ending.nut` 开机时给 skip 标签 settext，早于 `200_font.nut` 注册 genn_no_mincho-bold，所以结局倒计时「SKIP...」的字母和点一直是 default.fnt 的等宽字，只有之后才排到的数字是源汉宋体。非默认 quality、自动换行、非 UTF-8 codepage 明确拒绝。富文本命令按建块函数 0f375460 处理（见下）。`draw_area`、字体 shader 全局绑定等尚未接入。字号 1–256、weight 100–900、margin 0–128，其他尺寸和字符数量也有原型上限；这不是完整字体引擎兼容实现。原版图集逐纹素对照过一次（第 28 篇第十二、十三轮：genn_no_mincho-bold 19 号 36 个字、30,392 个纹素，FreeType 2.14.3 有 8 个差覆盖值查找表的一档，换成 2.10.4 后完全相同）。

富文本命令（建块 0f375460，2026-11-29 补全）：`\n`、`\t`、`\r` 先转成控制字符（所以 `\n[` 是换行加 `[`）；之后 `\X[参数,…]`（参数以 `,` 或 `|` 分隔）是命令，X 是单字节字符：

- `C` 颜色（atoi/255，少给的分量为 −1；宿主仍要求三项 0–255）。这个颜色**取代** textbox 自己的颜色（canvas 的 color、plang 的 `TextColor` 经 textbox +0x18 写到 +0x474..+0x47c），不是相乘：画的时候（0f374440）每段文字三项都不小于 0 就把这段的颜色给字形，否则用 textbox 的；alpha 总是 textbox 的（+0x484）。村纱对话气泡 `\S[14]\C[40,40,40]…` 的 `TextColor` 是 0,0,0，原版画成 40/255 的灰，宿主原来相乘画成黑（2026-12-09，`probe_canvas.hpp` 的 `run_color`）；`S` 字号、`W` 粗细（第一个参数的 atoi，`\S[]` 为 0）；`R` 注音。改的是这段文字自己的样式副本，到文字末尾有效。
- 其他字母的命令整段吞掉，没有效果。`X[` 之后没有 `]` 时只丢掉反斜杠，其余按普通文字。
- 每个字形按当时的字号和粗细栅格化；行高仍从 textbox 自己的字号起算（布局 0f375b10 读的是样式 +8，不是字块）。

Murasa 的对话（村纱的台词 `\S[14]\C[40,40,40]…`）用到 `\S`，宿主原来报"未实现"（第 22 篇第十一轮）。

canvas setter 只保存目标，符合原版延迟绘制语义，不会立即更换 SDL 全局目标。持有共享纹理避免脚本资源实例回收后悬空；游戏 `plot/publish` 仍未实现。

## 自动换行（2026-12-15）

布局 0f375b10 读文字框样式里的三项：wordwrap（+0x454）、换行宽度（+0x464，脚本的 `width` / `wordwrap_width`）和框高（+0x468，脚本建的文字框一直是 −1，plang 的固定气泡设成框高）。

- wordwrap 为 0 时不折行，为 1 是 trim，其他值都按 break。换行宽度小于 0 时都不折行。
- 逐个字块排。这一行已有字块的前进宽度之和（不算字距）加上当前字块的前进宽度，大于换行宽度时，就在当前字块前换行。任意字符处都能断，没有按词断行，也没有避头尾。
- 折行结束的那一行保留最后一个字的字距，因为整段文字只有最后一个字块不加字距。下一行从 0 开始，不像 `\n` 那样把换行符的字距算进下一行。
- trim 在每个字块排进去之前还要检查：这一行到目前为止的行高加上这一行的 y，如果超过框高，就停止排版。这一行和之后的字块都不放、不画，之前的行照常。字块和字形在排版前已经建好并缓存，所以停下不影响字形缓存。
- trim 还有一个分支，在"换行宽度减当前前进宽度小于行宽"时记下起始字块。这个条件只是折行条件的移项，折行没触发时它也不会成立。
- 如果一个字块单独就比换行宽度宽，原版会不停折出空行、不再返回；宿主遇到这种情况会报错。

plang 0f8e6640 只给固定（STATIC）气泡依次设框宽、框高、wordwrap（文字框 +0x80）、对齐（+0x98）和竖直对齐（+0xa0），动态（DYNAMIC）气泡这几项都不设。游戏的固定气泡都是 `wordwrap:break`，台词都手动换好了行，现有录像里从没折过行。和原版的对照见第 28 篇第二十一轮。

## 可复现验证

```bash
python3 -I tools/run_text_checks.py
python3 -I tools/run_shader_checks.py
python3 -I tools/run_entry_probe.py --mode sdl --main
```

`run_text_checks.py` 从旧标题 dump 用 `text_snapshot.py` 提取 LUT 与按钮布局，所有原版派生内容存 `work/text-tests/snapshot/`，不写入工具代码。六个按钮在 200_font 前生成，快照仍保留默认字体生成的 glyph run，所以以 `_default` 对照其尺寸和逻辑坐标。

本次验证：

- 9 个包内字体均经 FreeType 实际加载；API 检查用每个字体生成非空日文纹理。
- 原版快照的 **256 个覆盖值 / 6 组按钮布局** 全部精确一致。
- 4 组日文/英文多行文字、左右/居中对齐及 spacing 组合，**58,303 像素**的纹理经实际 OpenGL SDL 逐通道回读完全一致。
- 包内 `font_border.fx` 经原有转换器和真实 GL 执行在实际字形上，14,280 个输出像素中 7,295 个可见，透明边距仍在。图像已查看；该项检查绘制连通性与输出范围，shader 公式精度由独立 shader 回归覆盖。
- **21 项**字体/文本框/目标绑定 API 检查通过，包含默认回退、初始空文本与清空差别、属性延迟重建、失败原子性、非法 UTF-8、坏字体和目标类型。
- 无 SDL **30 项**、SDL **35 项**、shader **9 项接口 + 1,859,584 通道像素对照**继续通过；CGS **11,520 帧**精确对照通过。
- 原版 save.dat / system.dat 哈希未变，没有启动原版 exe、修改原始资源、提交或推送。

## 下一步

当前日志 `work/entry-probe/text-main.log`：`input_guide.nut` 已完成，继续完成 input_util/item/key/math/movable/player，随后在 savedata 的 `_restore` 处停下。下一步逆 `lang_squirrel3.1.avs` 的 **`_restore` 05dee760** 及配套序列化注册，确认保存格式和返回语义后实现；只操作独立 userdata，空存档不能用无条件成功绕过。随后推进 init/input/font/sound/gameobject、canvas 绘制与帧驱动。
