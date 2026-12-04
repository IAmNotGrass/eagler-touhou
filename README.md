# th175-re

東方剛欲異聞的本地逆向与网页运行原型工作区。原版资源、dump、第三方依赖和生成结果放在被 ignore 的 `work/`，不提交或推送。

**浏览器已能从玩家选择的原版文件进入标题和故事模式角色选择。** WebAssembly / SDL3 / WebGL2 宿主执行本地原版 boot/main 字节码，经过真实初始化、loading 和标题动画进入 `PUSH START`，按 Z 可进入 STORY MODE、NORMAL 和角色选择，左右切换灵梦/魔理沙，X 返回标题；WAV 音效对象、OGG 标题 BGM、键盘输入与 IndexedDB 存档已接入。Linux 宿主保留为行为对照；战斗与启动器集成继续推进。

网页端为主目标；最新实现见 [空间实体注册与属性同步](notes/20-vspace-entity-runtime.md)，角色选择见 [Sprite 与故事菜单记录](notes/17-sprite-and-story-menu.md)，shader 管线见 [浏览器转换与独立运行记录](notes/16-browser-shader-compiler.md)。本机启动：

```bash
python3 -I tools/build_web_probe.py --assets none --work work/web-standalone
python3 -I tools/serve_web_probe.py --work work/web-standalone --port 8176
```

打开 <http://127.0.0.1:8176/>，选择原版 `game.exe`、`data.cga`、`data.cgb` 后点击“打开标题”。浏览器解密、挂载全部 6,212 项有效资源，并把实际脚本调用的 44 份 HLSL 转换成 WebGL2 shader。独立输出目录不含原版资源或预转换缓存，玩家文件在浏览器内读取。OGG 在 Wasm 内解码、经 SDL3 音频播放，存档写入 IndexedDB；资源包刷新后需重选。当前完成标题至角色选择流程；确认角色后已能创建首个辅助对象，教程地图的 5 个图层与 35 种已用图块已经恢复并接入绘制；第一块真实地形已完成空间实体注册和属性同步；当前首先缺少液体静态区域生成 `_liquid_generate_static`，完整碰撞查询与液体模拟仍待实现，教程仍不可玩。战斗与正式启动器接入继续推进。

浏览器验收覆盖 44 份实时转换程序、11 组 shader / 2,777,088 通道、29 组 Canvas GPU 像素回读，以及标题、角色选择、左右切换、X 返回标题、非零音频和刷新后的存档摘要（`--story`，角色菜单报告 `work/web-story-tests/result.json`，本轮空间实体阶段报告 `work/web-vspace-tests/result.json`（另加 `--tutorial`，验证真实地形参数提交并记录液体生成缺口））。程序源码、固定工具链和验证方法见上面的运行记录。私有预备资源对照可用 `--assets title`，产物留在 ignored work/。

Linux 版本保留为行为与像素对照：

```bash
cd /home/grass1337/Projects/th175-re
python3 -I tools/run_entry_probe.py --title
```

窗口持续运行，关闭窗口退出。启动包括加载和片头，标题约在第 1,800 帧完整可见。需要本机已有的 32 位编译工具链、项目内 SDL3/GIFLIB/Squirrel/FreeType 2.10.4（`tools/prepare_freetype.py`）、OpenGL 3.3，以及 `/usr/bin/ffmpeg` 解码 OGG；当前 `work/` 已备妥。启动器默认选用 OpenGL，不能用 dummy/software 视频驱动运行标题 shader。

保存标题截图并保留窗口：

```bash
python3 -I tools/run_entry_probe.py --title --capture-frame 1800 --canvas-capture work/entry-probe/title.png
```

指定帧数的诊断运行：

```bash
SDL_AUDIO_DRIVER=dummy python3 -I tools/run_entry_probe.py --mode sdl --main --frames 1800 --timeout 180 --canvas-capture work/entry-probe/title-test.png
```

达到帧数后正常退出 0；只执行 main 并停在 suspend、没有请求帧驱动时仍返回诊断状态 3。所有写入限 `work/entry-probe/userdata/`，不使用 Steam 安装目录中的存档。

修复后连续 6,000 帧运行正常退出，标题截图已检查。最新截图 `work/entry-probe/title.png`、实际窗口日志 `work/entry-probe/title-window-final.log`。最新网页证据与边界见 [浏览器标题运行记录](notes/15-browser-title.md)，Linux 阶段见 [标题运行记录](notes/14-title-runtime.md) 和 [交接记录](HANDOFF.md)。旧阶段日志保留，不能把其中已解决的缺 API 当作当前阻塞。

## 原版对照录制器

原版没有录像，用 `tools/recorder/` 在 Proton 下注入录制器作为行为基准：记录脚本与原生函数之间的全部往来，固定加载、跳帧、时钟、帧率、窗口尺寸、随机种子和输入。同一输入跑两次，4,600 帧（含教程关碰撞与液体）的 3,906,105 条脚本记录逐条一致。详见[第 21 篇](notes/21-oracle-recorder.md)。

录制器同时是给玩家用的录像 mod：把 `th175rec.exe` 和 `th175rec.dll` 放到游戏目录，直接运行就录制，把 `.th175r` 录像拖到 exe 上就回放，不需要 Python 和 Steam 客户端。录像带游戏版本、起始存档和同步哈希，2 分 30 秒约 9 KB。回放时按 P 暂停、按住 Tab 加速，`--speed N` 整段加速。`python3 -I tools/build_recorder.py --dist` 生成玩家下载的 zip。详见[第 25 篇](notes/25-replay-mod.md)。

```bash
python3 -I tools/build_recorder.py
python3 -I tools/run_recorder.py mash-a --frames 4600 --input work/oracle/inputs/story-mash.txt
python3 -I tools/rectrace.py compare work/oracle/runs/mash-a/trace.bin work/oracle/runs/mash-b/trace.bin
```

移植版宿主直接播放录像 mod 录的 `.th175r`：`python3 -I tools/run_entry_probe.py --play 录像.th175r`（[第 30 篇](notes/30-launcher-gate.md)）。移植版宿主可以用同一份录像回放并输出同格式 trace（`tools/probe_trace.hpp`），用 `python3 -I tools/run_port_oracle.py human-3` 和原版逐条对照。human-3（开场、故事模式、第一段剧情、第一关战斗到结算画面，9,005 帧）的 12,591,449 条脚本记录已全部一致，浮点逐位相同。液体由宿主自己求解（`tools/probe_liquid.hpp`，[第 27 篇](notes/27-liquid.md)），Windows 上录的魔理沙故事模式全程（41,472 帧）粒子状态和 74,622,031 条脚本记录都与原版逐位一致，网页版（Chrome）也一样。详见[第 22 篇](notes/22-port-trace.md)。

## 验证

```bash
python3 -I tools/run_canvas_checks.py
python3 -I tools/run_gameobject_checks.py
python3 -I tools/run_shader_checks.py
python3 -I tools/run_text_checks.py
python3 -I tools/run_finder_checks.py
```

最新通过：512 组原版 Image 顶点差分、1,024 组 Sprite 差分（均最大误差 0）、36,000 次原版队列操作、26 组 Canvas GPU 绘制/18,816 像素、3,946 清屏像素、31 Canvas API；44 shader 链接/2,777,088 通道/19 API；字体 377 项原版偏移检查、58,303 基础及 25,105 偏移 GPU 像素、31 API；目录 184 项原版指令检查，宿主无 SDL 40 项 / SDL 52 项。新增活动对象差分 256 组树 / 1,024 帧 / 7,680 关系 / 12,871 回调一致，28 项对象/表复制 API 通过。原版指令只在隔离测试中执行，原版 exe 未启动。

## 分析笔记

- [资源包格式与解包](notes/02-package-format.md)、[原生 API 与入口](notes/03-native-api-and-entry.md)
- [SDL、目录与 CGS](notes/04-sdl-filesystem-and-cgs.md)、[CGS/GIF/图像](notes/05-cgs-and-image-runtime.md)
- [Shader](notes/06-pixelshader-runtime.md)、[字体](notes/07-text-runtime.md)、[存档](notes/08-save-runtime.md)
- [启动 shader 与遗漏模块](notes/09-startup-shaders-and-modules.md)、[动态波纹](notes/10-ripple-runtime.md)
- [Canvas 队列](notes/11-canvas-queue.md)、[图片绘制](notes/12-canvas-plot.md)、[字符偏移与目录游标](notes/13-character-offset-and-finder.md)
- [Linux 标题运行](notes/14-title-runtime.md)、[网页标题](notes/15-browser-title.md)
- [浏览器 shader 转换](notes/16-browser-shader-compiler.md)、[Sprite 与故事角色选择](notes/17-sprite-and-story-menu.md)
- [活动对象运行时与教程入口](notes/18-gameobject-runtime.md)
- [教程地图恢复与图层绘制](notes/19-tilemap-runtime.md)
- [空间实体注册与属性同步](notes/20-vspace-entity-runtime.md)
- [原版录制器与确定性对照](notes/21-oracle-recorder.md)
- [移植版 trace 与原版逐条对照](notes/22-port-trace.md)
- [plang 剧情脚本 VM](notes/23-plang-vm.md)
- [vspace 碰撞空间](notes/24-vspace.md)
- [录像 mod](notes/25-replay-mod.md)
- [启动器验收](notes/30-launcher-gate.md)
- [移植计划与待办（接手先读）](PLAN.md)

浏览器验收工具为 `tools/test_web_probe.mjs`；构建使用项目内 Emscripten 7.0.1，详情见第 15 篇笔记。
