# 15 · WebAssembly / WebGL2 标题运行

2026-11-24。后续目标以网页端适配为准，Linux 版本保留为行为与像素对照。当前原始 boot/main、loading 与标题脚本已由 **wasm32** 宿主在 Chromium 的 **WebGL2** 中执行，按 Z 可从 PUSH START 进入 STORY MODE 选择项。程序、原版资源和浏览器持久化分别管理。

最新的纯浏览器 shader 准备与无资源构建见 [浏览器 HLSL 转换](16-browser-shader-compiler.md)。本页保留初次 Web 移植与离线 shader 缓存阶段的验证记录；当前原版导入路径已经直接使用浏览器编译器。

## 初次开发页运行

```bash
python3 -I tools/build_web_probe.py
python3 -I tools/serve_web_probe.py
```

打开 `http://127.0.0.1:8175/`，点击“打开标题”。服务只监听回环地址；页面与全部生成内容在 ignore 的 `work/web-probe/`。音频在点击时解锁，点击画面取得键盘焦点。页面绘制尺寸随窗口缩放，游戏坐标与绘制缓冲保持 1280×720。

本机工具链已装在 `work/vendor/emsdk/`，版本 **Emscripten 7.0.1**（compiler ac0578743420bcbe9a4f77d0b6599c25f8d43702；emsdk a7c808831a666cc903fedb906c171a718cd97341）。其他机器可用官方 SDK 安装相同版本，再传 `--sdk /path/to/emsdk`。SDL3 3.4.2、libvorbis 1.3.7、libogg 1.3.5 使用该 SDK 已固定版本与校验值的 ports；FreeType 原来也用 port（2.14.3），2026-12-02 起改为从源码编 2.10.4（`tools/prepare_freetype.py`，与原版相同，第 28 篇第十三轮）；GIFLIB 与 Squirrel 沿用已有本地第三方目录。没有改系统 shell 配置。

构建结果 `th175.mjs` / `th175.wasm` **不嵌入原版游戏文件**。`build.json` 记录编译命令、版本、源码校验值与 Wasm 字节数；本次 Wasm 为 2,521,826 字节，`completeGame=false`。当前开发页所用的约 235 MB 私有资源由构建工具从用户已有解包结果准备，浏览器逐文件校验 SHA-256 后装入 MEMFS。`assets.json` 为 2,727 项（含转换后的 shader 和挂载表）。原版 `.index` 中有未知名字的文本哈希，不能只依赖 manifest 的 name 字段选择资源；title 模式纳入实际 LOAD/RESOURCE/AUDIO/FONT/FIND 记录及文本配置。`--assets all` 可准备全部有效资源。

网页现在提供原版文件选择入口，可同时选择 `game.exe/data.cga/data.cgb`；具体导入实现见下节。启动器的 Package Store 尚未接入。向公共运行时输出程序时使用独立新目录与 `--assets none`；私有资源目录不作为可发布产物。

## 浏览器选择原版文件

选择三个原版文件后点击“打开标题”，`packages.mjs` 按固定 exe → cga → cgb 顺序读取尾部及索引、按哈希覆盖，`package-worker.mjs` 分批解密并转移 ArrayBuffer，主线程写入 MEMFS 后回复 ACK。单批达到 4 MiB 或 128 项即交付，单个较大资源可超过 4 MiB；既不整包读入主线程，也不无限堆积等待处理的消息。挂载表由导入结果生成，所有有效资源均可按路径哈希读取。原版文件只读，不传到服务器；本轮尚不持久化资源包，刷新后需重新选择，存档仍由 IDBFS 保留。

支持当前观察到的 FNV-1a / 24 字节索引 / 32 字节尾部格式。拒绝缺失/重复文件、越界及重复哈希索引、不安全的 64 位数值、缺启动脚本和 `.block_filter`；本原型解密总量上限 512 MiB。不同文件选择顺序不影响覆盖顺序。本机 Steam 文件合并为 6,212 项 / 367,456,503 字节。

**导入初版使用本机私有缓存（现已由浏览器编译取代）**：`shader-assets.json` 记录 44 份源 shader 的 SHA-256、对应 ESSL 文件大小及摘要。导入路径只下载这些转换产物，核对每个导入源 shader 后才进入运行；版本不符报错。转换产物仍由既有 glslang/SPIRV-Cross 离线链生成，留在 ignored `work/`。该阶段依赖本机 shader 准备流程；新版本已移除此依赖，见 notes/16-browser-shader-compiler.md。启动器的 DATA provider 继续推进。

独立对照命令：

```bash
node tools/test_web_packages.mjs /path/to/th175
node tools/test_web_probe.mjs --playwright /path/to/playwright/index.mjs --browser /path/to/chromium --import-dir /path/to/th175 --work work/web-import-tests
```

不传安装目录时第一条只运行合成向量与损坏输入检查；传目录时将全部有效解密结果与 Python/native 提取 manifest 逐项比较大小和 SHA-256。本机 6,212 项全数相同；日志 `work/web-package-test.log`。浏览器导入验收主动阻断 `assets.json`、`assets/*`、旧 `mount.tsv/shaders.tsv` 请求，验证标题确实读取新导入的数据，同时复用 GPU、音频、Z 键和 IDBFS 验收。最终 `work/web-import-tests/result.json` 的 success=true：第 1,809 帧取得标题，输入后第 1,941 帧正常，543/543 脚本执行、49 Canvas / 356 resources；44 份 shader 源匹配，BGM RMS 0.0801239，1,480 字节存档重载前后摘要一致。截图 `title-page.png` 与 `after-input.png` 同目录。Wasm 仍为 2,521,826 字节，未改原生运行时算法；本轮复用了 22 组 / 15,744 plot 与 3,946 clear 的实际 WebGL2 检查。

## 运行时

- **逻辑与帧循环**：继续执行同一份原版 Squirrel 3.1 字节码；VM integer/float/char 仍为 4/4/1 字节。浏览器宿主使用 requestAnimationFrame，以 60 Hz 固定步长推进，限制恢复后的追赶次数。Host/VM 归 BrowserSession 所有，主入口返回浏览器事件循环，不使用桌面的阻塞 while 或 sleep。
- **图形**：SDL3 GLES renderer 创建 WebGL2；使用已有转换器生成的 ESSL 300 与原样 std140 常量。内建图像/字体 shader 共用公式，切换 ES 版本与 precision 声明。纹理句柄改读 SDL 的 OPENGLES2 properties。WebGL2 不支持用 getIndexedParameter 查询 SAMPLER_BINDING，改用当前纹理单元的 getParameter；UBO 的 indexed 查询继续保留。Web 分支不切换 FRAMEBUFFER_SRGB。离屏目标保持游戏像素坐标；最终窗口 viewport 使用真实 framebuffer 尺寸，避免 CSS/浏览器尺寸变化时裁掉右侧内容。
- **SDL 入口**：本宿主管理 main，显式 SDL_SetMainReady，并在创建窗口时保留 OPENGL/GLES 3.0 标记，防止 renderer 把上下文重建为 GLES2。显式导出 requestFullscreen，允许 SDL 重绑该函数，避开 Emscripten ASSERTIONS 对未导出 runtime 属性的只读 getter。Squirrel 的 type 宏与 libc++ 数学头冲突，通过在 vendor 宏之前 include cmath/limits 解决；未修改第三方源码。
- **音频**：WAV 经 SDL、OGG 经 Wasm 内 libvorbis 解码和重采样，不调用 ffmpeg 或子进程。2026-12-04 起浏览器与 Linux 用同一个 PCM mixer，每个逻辑帧混 800 帧交给 SDL 音频流（`SDL_PutAudioStreamData`，最多排 0.2 秒），由 SDL3 的 Emscripten 后端（ScriptProcessorNode）输出，满足 eagler-touhou `reconstruction.md`"SDL3 负责音频设备"；原来的 `probe_audio_web.hpp`（AudioBufferSourceNode 按 Web Audio 自己的时钟播放）已删掉。代价：声音的 PCM 留在 wasm 堆里（依神姐妹 Normal 全程峰值 661 MiB，原来 reimu-2 为 382 MiB，见第 29 篇），渲染长时间卡住时音频可能断一下。音乐室的频谱现在网页版也有。浏览器前后台切换暂停/恢复 AudioContext；恢复后逻辑只有限追赶。
- **存档**：同一 codec 写 MEMFS `/userdata`，页面在 dirty 标记后同步 IDBFS。新 Wasm 实例可以从 IndexedDB 恢复相同 save.dat；没有读取或覆盖 Steam 存档。跨设备同步和启动器存档协议尚待接入。
- **输入**：真实浏览器键盘事件经 SDL 到既有虚拟键；Z 已验证进入菜单。网页缩放不改变游戏坐标。触屏、gamepad 与启动器键盘转发属于后续适配。

## 初次网页移植验证（导入前）

```bash
node tools/test_web_probe.mjs \
  --playwright /path/to/playwright/index.mjs \
  --browser /path/to/chromium
python3 -I tools/run_canvas_checks.py
python3 -I tools/test_entry_probe.py work/entry-probe/entry_probe-sdl --sdl
```

- 浏览器先运行由同一个 `test_canvas_runtime.cpp` 编译的 `canvas-checks.mjs`：22 组 / 15,744 plot 像素与 3,946 clear 像素通过，含六种混合、目标再次采样、origin、多纹理、文字、默认覆盖、窗口缩放与 SDL/GL 状态恢复。这是实际 WebGL2 回读，不以桌面通过代替浏览器验证。
- 随后运行完整原始标题流程：543/543 次执行完成，49 Canvas / 356 resources，VM suspend/resume 正常；在 1,800 帧之后保存标题与网页截图，真实 Z 按键进入 STORY MODE 选择项，继续推进。
- 音频验收检查 AudioContext running，并通过 analyser 读取真实 BGM 的非零 RMS；存档验收同步实际 save.dat，再刷新页面、创建新 Wasm 实例、挂载 IDBFS，比较前后 SHA-256。最终验收在第 1,804 帧取得标题，输入后继续到第 1,932 帧；BGM RMS 为 0.1019916，save.dat 为 1,480 字节，重载前后 SHA-256 同为 `b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a`。结果与截图在 `work/web-tests/`（`title-page.png`、`title.png`、`after-input.png`、`result.json`），终端汇总在 `work/web-browser-test.log`。
- 桌面对照继续通过 36,000 次原版队列操作、512 组 / 8,192 几何分量、22 组 / 15,744 GPU plot 像素、3,946 clear 像素、29 Canvas API；宿主 51 项行为检查。日志为 `work/canvas-tests/web-port-regression.log`、`work/entry-probe/web-port-host-regression.log`。

初次跨平台编译/运行的诊断日志保留在 work/web-debug*，以最终 `web-tests/result.json` 为当前验收。原版 exe 未启动，原版/第三方/派生内容均留在 work；未提交或推送。

## 后续网页适配

1. 将资源提供与持久化接入 eagler-touhou 的 ready/configure/launch/first-frame 与 Package Store；运行时程序与玩家资源保持分离。
2. 完善 Sprite/FramePointer、活动 gameobject、碰撞与液体，使菜单后的实际游戏能运行；保留 Linux/native 差分与浏览器像素检查。
3. 补充前后台/退出重进、触屏与手柄、浏览器性能和移动端验收。固定逻辑步长不等同于承诺任意设备的实际 60 fps。

参考：[SDL 官方 Emscripten 说明](https://wiki.libsdl.org/SDL3/README-emscripten)、[Emscripten 构建说明](https://emscripten.org/docs/compiling/Building-Projects.html)、[浏览器运行环境](https://emscripten.org/docs/porting/emscripten-runtime-environment.html)。具体平台行为以上述本机源码与实测为准。
