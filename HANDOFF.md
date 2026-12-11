# th175 東方剛欲異聞 移植 · 交接文档

> 当前计划、待办顺序和接手方式见仓库根目录的 [PLAN.md](PLAN.md)。

整理日期：2026-11-24。**当前方向为网页端适配，Linux 保留为对照。** 已增加 wasm32 / SDL3 / WebGL2 运行时，在 Chromium 执行原始 boot/main、loading 与标题，Z 可进入 STORY MODE、NORMAL 和角色选择，左右切换灵梦/魔理沙，X 返回标题；音频为 Wasm Vorbis 解码 + Web Audio，存档使用 IDBFS/IndexedDB。运行 `python3 -I tools/build_web_probe.py --assets none --work work/web-standalone`、`python3 -I tools/serve_web_probe.py --work work/web-standalone --port 8176`，打开 `http://127.0.0.1:8176/`。网页已支持在浏览器内选择三个原版文件并解密导入；shader 已在浏览器内自动转换，无需预转换缓存。最新见第 29 节与 `notes/20-vspace-entity-runtime.md`；前文为阶段记录，战斗与启动器集成继续推进。

---

## 1. 背景与目标

- **eagler-touhou**：把东方各作移植到浏览器（WASM）里运行的启动器和移植集合。
  - 上游：https://github.com/Ritosa2333/eagler-touhou，仓库原名 YomotsuHisami/eagler-touhou，本地 remote 叫 `origin`。
  - 用户的 fork：github.com/IAmNotGrass/eagler-touhou，本地 remote 叫 `lograss`。
  - 本地检出：`~/Projects/eagler-touhou-frontend`。`main` 只放网站。Tauri 应用在 `app` 分支，对应 worktree 是 `~/Projects/eagler-touhou-app`。
  - **只推送到 `lograss`，不要推 `origin`**，推送时不加 Co-Authored-By。要合进上游就从 `origin/main` 拉分支，推到 `lograss`，再向 Ritosa2333 main 开 PR。本机没有 `gh`，内置浏览器也没登录 GitHub，开 PR 需要用户自己在浏览器里操作。
- **任务**：上游 `docs/TOUHOU_PROGRESS.md` 的"小数点作"表里，th175 标着 Unassigned。用户决定接手，并且已经和仓库作者说好，**认领不需要再处理**。
- **用户已有**：Steam 版 th175（appid 1440500，buildid 10625938），路径 `~/.local/share/Steam/steamapps/common/th175`，Proton Experimental 下能正常运行。

## 2. 仓库约定（来自上游 `docs/adaptation/README.md`）

- 每个作品放在 `ports/<game>/`，目录里有三份入口文档：`README.md`、`docs/DEVELOPMENT.md`、`ADAPTATION.md`。
- 新作品先在三处登记：`launcher/config/workspace.json`、`launcher/config/runtime-builds.json`、`common/contracts/product-catalog.mjs`。
- 生成适配表：`node tools/docs/new-adaptation.mjs --game=th175`。
- 适配顺序：BUILD → RUNTIME/PACKAGE → INPUT/TOUCH → DISPLAY/AUDIO → SAVE/REPLAY → LANG/PRACTICE → MP → VERIFY。
- 自动核对：`npm run ports:check -- --game=th175 --variant=both`。
- **仓库不能包含任何原版可执行文件、数据、音乐、存档或 Replay**。运行时由玩家提供本地合法取得的原版资源。
- th175 原版只有单人模式，MP 部分可以先不做。

## 3. 本地工作区 `~/Projects/th175-re`

自 2026-11-25 起，按用户要求上传源码到 `https://github.com/IAmNotGrass/th175.git`。仅提交移植源码、工具和技术记录；原版资源、dump、存档、第三方依赖及生成结果仍留在 ignored `work/`，不得上传。

```
th175-re/
├── README.md
├── HANDOFF.md              ← 本文
├── .gitignore              ← 排除 work/、*.bin、*.dmp
├── tools/
│   ├── launch.sh           ← 用 Proton 直接启动游戏（设好 STEAM_COMPAT_* 和 SteamAppId）
│   ├── dump.py             ← 启动游戏并常驻，收到请求后 dump 内存
│   ├── scan.py             ← 统计 dump：各区域、PE 头、关键字符串计数
│   └── modules.py          ← 把手动映射的 PE 模块拼回完整映像
├── notes/
│   └── 01-engine-layout.md ← 引擎结构笔记（第 5 节的完整版）
└── work/                   ← 被 ignore（623 MB）
    ├── dump-title-67449/   ← 真正游戏进程在标题画面时的 dump（400 个区域，532 MiB）
    ├── dump-title-67454/   ← 看门狗子进程的 dump（33 个区域，38 MiB）
    ├── modules-title/      ← 旧提取器的 21 个 PE；保留历史结果
    ├── modules-complete/   ← 修复区域合并遗漏后的 22 个 PE，ImageBase 已修正
    └── launch.log
```

提交记录：`5c2e94c` 建立工作区，`40422ab` 加入 dump 工具和引擎结构笔记。

### 工具用法

```bash
cd ~/Projects/th175-re
python3 -I tools/dump.py &                # 启动游戏，常驻等待
echo title > work/dump.request            # 触发 dump；文件内容作为标签，结果在 work/dump-<标签>-<pid>/
cat work/dump.done                        # 查看结果
python3 -I tools/scan.py work/dump-title-67449
python3 -I tools/modules.py work/dump-title-67449 work/modules-title
```

`modules.py` 输出的映像已把节表的 raw offset/size 改成内存布局，Ghidra 可以直接按 PE 加载，基址就是文件名前缀。

## 4. 踩过的坑：读不到游戏内存

1. `kernel.yama.ptrace_scope = 1`：只有**祖先进程**能读 `/proc/<pid>/mem`，读 `/proc/<pid>/maps` 不受限制。不能每次用新开的 shell 去读。
2. 就算由自己的进程启动 Proton，也还是 `Permission denied`。原因是 Wine 创建进程时会双重 fork，game.exe 被重新挂到 `systemd --user` 下，祖先关系断了。
3. **解决办法**：`dump.py` 先调用 `prctl(PR_SET_CHILD_SUBREAPER, 1)`，再启动 `launch.sh`。被 Wine 甩出来的孤儿进程会挂到 dump.py 下面，它就始终是祖先。
4. 不需要 sudo，也不需要改 ptrace_scope。

## 5. 技术发现

### 5.1 游戏与文件

- 黄昏边境与上海爱丽丝幻乐团 2021 年的作品，类型是"横画面弾幕水アクション"，单人，1280×720，DX11（SM4.0），XAudio，键盘、XInput 或 DirectInput。
- `lisence.txt` 列出的组件：libogg、libvorbis、**Squirrel3**、GIFLIB、**AVS Game Engine**（Akiyuki Uchida，2018–2023）。
- 安装目录：`game.exe`（6.2 MB）、`data.cga`（305 MB）、`data.cgb`（67 MB）、`steam_api.dll`、`save.dat`、`system.dat`、`game.exe.log`。
- `data.cga`、`data.cgb`、`save.dat` 从第一个字节起就是加密数据，**没有明文文件头**。网上没找到公开的 th175 解包工具；thcrap_tasofro 是否支持 th175 也没查到。
- Phoenixx 出过 Switch/PS4 版，说明引擎能脱离 DX11 运行，游戏逻辑主要在脚本里。

### 5.2 game.exe 是加壳的外壳

- 所有节加起来约 0x89000 字节，后面约 5.7 MB 是加密的 overlay。导入表只有 KERNEL32、USER32、GDI32、ADVAPI32、ole32、WINMM、WINTRUST，没有 d3d11、xaudio、steam。
- 运行时有两个进程：外层 `./game.exe` 是**真正的游戏**；它再启动 `game.exe <数字>`，这个子进程只有约 38 MB，像看门狗。
- 引擎用 WINTRUST 检查系统 DLL 签名。Wine 下全部报 `is untrust`，**只是警告，不拦截**。
- 引擎日志 `game.exe.log` 里有：`font_ft: can't open external font file -> default.fnt`，以及大量 `CGS: Compiler: type missmatch`。

### 5.3 AVS 插件架构（dump 中手动映射的模块）

`game.exe`（基址 0x400000，832K）是内核。其余功能都是外壳在内存中解密、手动映射的 `.avs` 插件，统一导出 `avs_initialize_instance` / `avs_release_instance`，部分还导出 `avs_interactive`、`avs_pre_interactive`、`avs_post_interactive`、`avs_pre_render`、`avs_render`、`avs_post_render`。

| 基址 | 模块 | 大小 | 依赖 / 作用 |
| --- | --- | --- | --- |
| 012f0000 | input.avs | 136K | DINPUT8、XINPUT1_3 |
| 01320000 | vspace.avs | 512K | 场景空间 |
| 013a0000 | dynamictexture.avs | 112K | 动态波纹纹理；第 17 节找回的遗漏模块 |
| 013c0000 | dynamicshape.avs | 112K | 动态形状 |
| 05db0000 | lang_squirrel3.1.avs | 780K | **Squirrel 3.1 stable**；`AVS::ABI::SquirrelAPI` / `SquirrelUtil` |
| 07da0000 | font_ft.avs | 768K | FreeType |
| 08d60000 | lang_cgs.avs | 152K | CGS 语言或编译器 |
| 08d90000 | audio_xa2.avs | 364K | XAudio2 |
| 09dc0000 | graphics_dx11.avs | 44724K | d3d11、d3dx11_43、dxgi，体积大，可能嵌有资源 |
| 0f370000 | composition.avs | 276K | 合成，带 pre_render / render |
| 0f3c0000 | gameobject.avs | 140K | 游戏对象 |
| 0f3f0000 | tilemap.avs | 152K | 地图 |
| 0f420000 | liquid.avs | 1032K | 水体模拟，本作核心玩法 |
| 0f830000 | system.avs | 224K | 系统 |
| 0f870000 | regex.avs | 184K | 正则 |
| 0f8a0000 | keybuffer.avs | 88K | IMM32 文字输入 |
| 0f8c0000 | random.avs | 92K | 随机数 |
| 0f8e0000 | plang.avs | 172K | 另一种语言层，带 post_render |
| 0f910000 | steam_api.avs | 104K | steam_api.dll |
| 0f9e0000 | fileparser_sq.avs | 1124K | 数据文件解析，有一段 RWX 节 |
| 10000000 | transcoder_icu.avs | 904K | ICU 71 |

注意：exe 里有字符串 `squirrel3.0.7`，但实际加载的虚拟机是 3.1 stable。

### 5.4 脚本

- **已修正（解包实证）**：游戏逻辑的 `.nut` 保存的是 Squirrel 3.1 序列化字节码，不是源码；另有 `.pnut` 明文常量脚本。入口链：`lib/script/boot.nut` → `data/script/main.nut`。
- 内存中出现过的路径：`data/script/init/000_const.nut`、`010_lib.nut`、`020_input.nut`、`100_scene.nut`、`200_font.nut`、`200_sound.nut`；`lib/script/component/{asset,gameobject,resource_pool,scene,world,window_manager}.nut`；`data/script/scene/battle_stage.nut`、`data/script/lib/story.nut`、`data/script/init_gameobject.nut`、`init_resource.nut`。还有 bullet_pool、camera、camera_v2、enemy、item、cutin、pause、ending、musicroom、keyconfig、achievement、freebattle 等。
- 加载日志形如 `boot.nut ...OK`；脚本之间用 `::_exec("lib/script/boot.nut")` 互相引入。
- 标题画面时找不到完整源码不等于“源码已释放”：现已证实包里主要存字节码。2,068 份 `.nut` 均可由原版 Squirrel 3.1 的 32 位构建加载；不要求先恢复源码。

## 6. 推荐的移植路线

**复用原版字节码与 `.pnut` 常量脚本，重写引擎层**，不去反编译重写全部游戏逻辑：

- 把 Squirrel **3.1** 编译成 WASM。`SQChar=1`、`SQInteger=4`、`SQFloat=4` 必须与原版序列化头对齐；已经用未经修改的上游 32 位 VM 全量加载通过。
- 重写各 `.avs` 插件暴露给脚本的原生 API：画面、声音、输入、文件、gameobject、liquid 等。
- 原版脚本和资源由玩家本地提供，运行时读取。
- 先照仓库其他作品的 `portable` 目录做 Linux SDL 原型，再上 emscripten。
- DX11 着色器要改写成 WebGL2 的 GLSL ES。
- 难点：`liquid.avs` 水体模拟的确定性还原、`lang_cgs` / `plang` 两种语言层的作用、图形插件里嵌的内容。

## 7. 下一步

- [x] **第 1 步**：运行时 dump，拿到解密后的引擎模块，摸清插件结构。
- [x] **第 2 步**：逆出资源包格式并完成解包。
  - Ghidra 已可用；工程保存在 `work/ghidra/th175.gpr`。
  - `tools/extract.py` 可以处理 `game.exe` 内嵌包、`data.cga`、`data.cgb`，输出在 `work/extract/`；支持本机 C 加速与纯 Python 回退。
  - 7,224 个包内文件，6,212 个唯一哈希；文件按包分别保留，根 manifest 提供 cgb 优先覆盖的查找表。
  - 2,068 份 Squirrel 字节码全部经原版 Squirrel 3.1 32 位 VM 加载通过，未执行脚本。图片/音频结构检查也通过。
  - 并非所有资源都有可恢复的原始文件名；未命名文件按哈希保留。详见 `notes/02-package-format.md`。
- [ ] **第 3 步（已部分完成）**：已抽出 269 个注册位置 / 226 名称，列表见 `notes/native-api.tsv`；1,332 份有效脚本的静态键读取已交叉匹配。仍需补常量/实例属性/动态注册与类作用域，不能称完整 API 清单。
- [ ] **第 4 步（SDL、文本与存档已接入，标题画面待实现）**：支持 Canvas 单帧图片绘制、字符偏移和真实字体纹理；main 106 次加载尝试 / 105 次完成（含目录首项重复）、41 canvas / 41 resources，停在 `200_sound.nut:15` 的 `_audio_create`。游戏音频对象、文字 plot 和帧驱动仍待实现，详见第 21 节。
- [ ] **第 5 步**：进 eagler-touhou：建 `ports/th175/`，完成三处登记，生成适配表，按清单逐项做。

## 8. 交接时的状态

- **历史状态，未在本次核实是否仍存活**：上个会话启动的游戏当时还在运行：dump.py 的 PID 是 67358，真正的游戏进程是 67449，看门狗是 67454。用户关掉游戏后 dump.py 会自己退出。下次需要 dump 时重新执行 `python3 -I tools/dump.py`。
- dump 里的地址只对这次运行有效。插件基址看起来是固定的，但不保证每次都一样，以 `regions.tsv` 为准。

## 9. 附：同一会话里的另一个问题（eagler-touhou 能否导出原版可播的 Replay）

结论：**能，但有条件，而且没人验证过**（按 `origin/main` `cbf99745e` 核对）。

- 设计目标写在 README 里：原版格式能表达的输入，要和原版互通；表达不了的输入用扩展数据。验收项是 `docs/adaptation/storage.md` 的 REPLAY-02。
- 只用键盘或手柄打的单人普通版录像，存成原版 `.rpy`。th06/th07 见 `ports/th06/src/ReplayExtension.cpp` 的 `ResolveSavePath` / `AppendRecording`；th11/th13/th14/th15/th17 按 `uses_touch()` 在 `.rpy` 和 `.rpyx` 之间选；th12 只存 `.rpy`；th08 可能在 `.rpy` 后附加 thprac 的 `USER/PRAC` 块，只在高级练习模式下。
- 用了触控（`THMOTION` 等尾部扩展）、th09 开了本地优先（`T9CHARGE/1`），或者多人录像，原版都播不了。th12 的多人录像叫 `th12_mp_NN.rpy`，扩展名是 `.rpy` 但同样不行。
- th01–th05 的原版本身没有录像功能。
- 所有作品 `ADAPTATION.md` 里的 REPLAY-02 都是"待核对"，没人记录过"导出的 `.rpy` 放进原版 exe 播完"的测试。


## 10. 本次继续工作的结果（2026-11-24）

- 完整格式、函数地址、工具用法和验证记录见 `notes/02-package-format.md`。
- 本次没有启动游戏，没有改安装目录，没有推送或提交原版内容。
- 解包工具：`tools/extract.py`、`tools/cga_xor.c`；字节码结构读取：`tools/sqbc.py`；校验：`tools/verify_extract.py`、`tools/check_closures.cpp`；合成测试：`tools/test_extract.py`。
- Ghidra 辅助脚本：`tools/ghidra/Inspect.java`；本次报告放在 `work/ghidra-reports/`，包含原版反编译文本，不得提交。
- 上游 Squirrel v3.1 源码和已编译加载校验器位于 `work/vendor/squirrel-3.1/` 与 `work/check_closures`；源码未修改，构建命令见格式笔记。
- 原始 `game.exe` 内嵌包中的 boot.nut 已解出；`data.cgb` 的 main.nut 是覆盖后的入口。
- 新路线先跑字节码，暂时不需要做源码反编译器。运行时可以按路径 FNV-1a 查资源，文件名未完全恢复不会阻止继续。
- 仍未完成：原生 API 注册清单、执行游戏入口、Linux 标题画面、WASM 与前端仓库接入。


## 11. Linux 入口探针与 API 清单（2026-11-24，SDL 接入前的阶段记录）

- 详见 `notes/03-native-api-and-entry.md`。可执行：`python3 -I tools/run_entry_probe.py --mode metadata`；进入 main 加 `--main`。
- boot 元数据模式退出 0；main 当前以 1 退出，缺少 `_audio_set_mastervolume`。这两个结果均已实际运行验证，不是只加载闭包。
- `tools/entry_probe.cpp` + Python 启动器提供按哈希读取、相对 `_exec`、pnut 编译、环境表、错误调用栈和独立 userdata；metadata 图形对象没有解码、绘制或声音。
- `tools/native_inventory.py` 输出 266 注册位置、225 不同名称；`tools/script_inventory.py` 覆盖 1,332 脚本/13,258 函数/684,762 指令，匹配 161 个注册名称。完整性和作用域仍需人工补齐。
- 已修复 `modules.py` 的 PE ImageBase 问题。老 dump 保留于 `work/modules-title/`，修正副本在 `work/modules-relocated/`；不要再次重定位其中的指针。
- 新 Ghidra 工程：`work/ghidra-runtime/`。API JSON、脚本交叉分析与运行日志都在 work 下。
- 10 项探针行为测试、2 项 PE/注册提取测试通过；原有解包测试仍通过。
- 当前不读取或覆盖原版存档。probe 的 `work/entry-probe/userdata/` 中只有本次创建的空 system.dat/save.dat；序列化兼容尚未实现。
- 下一步：真实音频/显示配置后端、存档恢复、初始化文件枚举与协程帧驱动，再推进标题画面。不要把 metadata 模式的 boot OK 当作标题画面完成。


## 12. SDL 与资源目录索引（2026-11-24，CGS 接入前的阶段记录）

- 详见 `notes/04-sdl-filesystem-and-cgs.md`。`python3 -I tools/run_entry_probe.py --mode sdl --main` 在本机 X11 / PipeWire / OpenGL 上运行，配置与目录枚举已通过，现以 1 退出定位 `_cgs_compile_file`。
- 新增 `tools/probe_sdl.hpp`、`prepare_sdl3.py`：真实设备、PNG 解码/纹理、播放流增益与窗口配置。自测验证了渲染像素与合成 WAV 队列消耗；没有游戏 blit、声音对象、帧循环或标题画面。
- 文件 IO 只读挂载资源、只写独立 userdata 的 save.dat/system.dat；支持数值 readn/writen。目录枚举读取 `目录/.index`，init 9 项、lib 的 nut 35 项。
- `tools/recover_index_names.py` 找到 46 个索引，新增 2,425 个包内条目名称；已有名称 5,242/7,224，有效哈希命名 4,351/6,212。只创建经过校验的别名，保留旧文件与补丁覆盖规则。旧清单及恢复报告在 `work/index-recovery/`。
- SDL 依赖仅解压到 `work/vendor/sdl3-32/`，没有系统安装。包缓存及 SHA-256 在 `work/vendor/sdl3-packages/`；要求本机已有匹配头文件与 32 位 C++ 开发环境。
- 证据在 `work/entry-probe/sdl-main.log`、`sdl-selftest.log/png`；Ghidra 新增 audio/system/cgs 工程与报告。所有原版资源/反编译文本/依赖包继续留在 ignore 的 work 下。
- 18 项无 SDL、20 项 SDL 探针行为检查通过；目录恢复 3 项、解包 5 项、分析工具 2 项测试通过；7,224 条资源重新校验无错误，Steam 原版存档哈希未变。
- 下一步：逆 CGS 编译器及 Squirrel resolver。三个启动期 cgs 是 Shift-JIS 注释的明文运动脚本，接口返回 VM 并在 resolver 上执行；不要用假对象跳过。随后处理 input、字体、资源、声音与游戏对象初始化、协程帧驱动，再推进标题画面。


## 13. CGS、GIF 与离屏纹理（2026-11-24，shader 接入前的阶段记录）

- 详见 `notes/05-cgs-and-image-runtime.md`。启动所需的三个 CGS 已可真实编译/执行；保留 double 内部运算、extern 全量读入/统一写回、SQFloat 写回与 integer 精度语义。其他语法明确拒绝，不是完整 CGS VM。
- 从旧 dump 提取了原版三个已编译 CGS 程序共 46 条指令；独立解释对照 384 组输入、11,520 次执行，结果 binary32 精确一致。原版指令仅存于 work/cgs。
- 新增 GIFLIB 全帧解码与 SDL 纹理：1,828 文件 / 5,069 帧全量通过；3 组合成处置/透明/交错测试通过。源码与许可仅留在 work/vendor，`tools/prepare_giflib.py` 可准备依赖。
- RenderTarget 定义已创建真实 SDL 目标纹理；main 46 次尝试、44 次完成，当前在 input_guide.nut:3 缺少 `_composition_create_pixelshader`，不是 GIF 解码错误。
- 入口用的两个 .fx 是明文 HLSL，分别来自 cga/cgb；`tools/probe_shaders.py` 已转成 SPIR-V 并经 spirv-val 校验。尚未接入 shader API、GLSL ES 或实际着色器绘制。
- 无 SDL 30 项、SDL 35 项行为检查通过；原有测试和 7,224 条资源校验继续通过，原版存档哈希未变。最新真实设备日志 work/entry-probe/cgs-main.log。
- 下一步：pixelshader 对象/常量布局、OpenGL/WebGL 着色器实际执行，再处理 textbox/字体、canvas 绘制队列和帧驱动，推进标题画面。不要把 HLSL 编译通过当成已渲染。


## 14. 像素着色器执行（2026-11-24，字体接入前的阶段记录）

- 详见 `notes/06-pixelshader-runtime.md`。已实现 pixelshader 对象、clearconst/pushconst 及带下划线别名；整数按原版转 float 追加四字节。失败明确报错。
- `tools/probe_shaders.py` 已准备 GLSL 330 / ESSL 300、反射、校验及内容指纹缓存；`prepare_spirv_cross.py` 仅解压项目内固定版本转换器，未安装系统包。启动器 SDL main 自动准备两个入口 shader。
- 新 `tools/probe_gl.hpp` 在 SDL 的桌面 OpenGL context 中执行 shader，使用私有绘制对象并恢复 SDL GL 状态。最低 GL 3.3；当前支持颜色/UV、一个 2D sampler、一个浮点常量块。RenderTarget 改用原生 RGBA32 避免 SDL 包装纹理失去 GL 句柄。
- 两个原版 shader 的四组 GPU 输出与独立 CPU 公式比较：464,896 像素 / 1,859,584 通道，实测最大误差 1/255；之后 SDL 矩形像素检查通过。不是原版 DX11 截图对照，也没有浏览器 WebGL2 实测。
- `python3 -I tools/run_shader_checks.py` 已通过像素检查与 9 项接口检查；shader 缓存/失效/非法接口 3 项测试通过。无 SDL 30 项、SDL 35 项与 CGS 11,520 帧回归继续通过，存档哈希未变。
- 当前 main 在 input_guide.nut:5 缺少 `_composition_create_textbox`，46 次尝试/44 次完成。日志 work/entry-probe/shader-main.log；GPU 结果及 PNG 在 work/shader-tests/。canvas 绘制与游戏帧驱动仍未实现，标题画面未显示。
- 下一步：textbox 创建 0f386530、settext 0f38b3f0、属性与 font_ft 字体资源/字形/布局，再接 canvas 绘制队列。不要以空字体对象冒充非空文本的渲染成功。


## 15. 字体、文本框与画布目标（2026-11-24，存档接入前的阶段记录）

- 详见 `notes/07-text-runtime.md`。新增 `probe_text.hpp`、字体注册和 textbox 实例/属性/settext；9 个包内字体均可真实加载，非空日文与按钮文字已栅格化并上传 SDL。没有使用空对象绕过字体。
- 原版 font_ft 自动载入 `data/font/default.fnt` 为 `_default`，未知别名回退；成功注册别名仍返回负 HRESULT 的原版行为已核对并保留。包内默认字体能解释 200_font 之前的六个非空按钮文本。
- 默认 gamma/量化映射与旧 dump 的 256 项逐项一致；6 组原版按钮宽高/逻辑小数对齐位置精确一致。初始空文本维持 -1 宽高，已生成文本清空后为 0。
- 字形 atlas 覆盖值在红色通道，本次以 R8 兼容 RGBA 纹理表示。四组真实文字经 OpenGL SDL 回读共 58,303 像素完全一致；原版 font_border shader 在实际字形上执行通过，测试预览 `work/text-tests/japanese-preview.png` 已查看。这不是原版截图或标题画面。
- `canvas.setrendertarget(resource)` / `(0, resource)` 保存真实离屏纹理的共享引用；没有立即绘制。游戏 plot/publish 与帧驱动仍未实现。
- `python3 -I tools/run_text_checks.py` 可复现，21 项新接口检查通过；无 SDL 30 项、SDL 35 项、shader 的 9 项接口及像素对照、CGS 11,520 帧精确对照均继续通过。原版存档哈希未变。
- 依赖本机已有 32 位 FreeType 2.14.3 与头文件，没有系统安装。非 UTF-8 codepage、非默认 quality、自动换行、CR/tab、富文本/ruby 均明确拒绝。普通文本合成纹理尚未重建原版逐字资源缓存；重叠字形和样式缓存等仍需绘制路径验证。
- 当前入口在真实 X11/PipeWire/OpenGL 上为 53 次尝试 / 51 次完成，`input_guide.nut` 已完成，现停在 `savedata.nut:148` 缺少 `_restore`；日志 `work/entry-probe/text-main.log`。新 Ghidra 工程 `work/ghidra-runtime/font.gpr`，原版反编译报告留在 `work/ghidra-reports/text-*.txt`。
- 下一步：`lang_squirrel3.1.avs` 的 `_restore` **05dee760** 与配套序列化格式。继续使用独立 userdata，不用空结果伪装成功。之后推进剩余 init、canvas 绘制和帧驱动，再进标题画面。


## 16. 存档编解码与默认 shader（2026-11-24，启动 shader 扩展前的阶段记录）

- 详见 `notes/08-save-runtime.md`。新增 `tools/probe_save.hpp`、`save_codec.py` 与 `test_save_runtime.py`；`_restore` 真实解密、校验并恢复表/数组，`_dump` 按原版格式编码。文件缺失/校验失败返回 null，让原脚本建立默认表。
- 保存格式来自 SquirrelUtil：root table 无 tag，字符串 key + 完整 SQ tag + payload，容器以零字节结束，补齐 LE32；文件头 XOR checksum，密钥按 checksum XOR 字节偏移做一次 Park–Miller。有符号种子语义已与独立模运算形式交叉验证。
- 支持 string/integer/float/bool/table/array；原型拒绝 NULL、闭包/实例等未支持类型、空/非字符串 key、循环与超限。失败不覆盖旧文件。只写独立 userdata 的 save.dat/system.dat，采用同目录临时文件+fsync+rename，拒绝 symlink；不会修改硬链接的外部文件。
- 40 项行为检查、266 组随机/边界/真实副本往返通过。原版副本 1,644 字节 / 3 槽 / 82 表（含根）/10 integer/1 bool，所有字段恢复后与独立 Python 参考一致。原版 exe 未启动，未做原版运行时写回验证，不能称完整存档/Replay 兼容。
- 空 userdata 与真实副本均推进到 57 次尝试 / 55 次完成；日志 `work/entry-probe/save-main.log` 与 `work/save-tests/main-original.log`。后者仅用 `work/save-tests/userdata-main/`。原版与测试原件副本的 save.dat 哈希仍为 f020d93c…ff75f，原版 system.dat 哈希也未变。
- 默认缓存新增 clear.frag.fx；`_composition_set_shader(0/1/2, instance)` 保存真实 GL program 共享引用，null 不解绑；销毁顺序保证在 SDL context 释放前清理。它只保存默认选择状态，没有游戏 plot/publish。
- 额外准备 screen 引用的 44 个 shader，现有转换器成功 30 个 / 失败 14 个，报告 `work/entry-probe/shaders-screen/report.json`；其中混合 int/float UBO、UV 属性名字与 HLSL float switch 需要处理。不会把未转换 shader 当作已实现。
- 宿主 30 项、SDL 35 项、shader 13 项接口与 1,859,584 通道 GPU 对照通过，像素最大误差 1/255。Ghidra 报告仅存 work/ghidra-reports/save-*.txt。没有提交、推送或修改原版资源。
- 下一步：先处理 **wavelet.fx 的混合 int/float 常量块**；核对原版 pushconst 字节布局，采用显式 UBO 或正确位转换，不能把 int 直接替换为 float 数值。之后处理 shader UV 语义、其他编译差异及 canvas 绘制队列，继续推进 init 与帧驱动。


## 17. 启动 shader、UBO 与遗漏模块（2026-11-24，ripple 接入前的阶段记录）

- 详见 `notes/09-startup-shaders-and-modules.md`。启动器从有效 screen 字节码读取 .fx 引用，自动准备 44 个 shader；全部完成 SPIR-V 校验、GLSL 330 / ESSL 300 转换和实际 OpenGL 链接。
- 取消 flatten-ubo，采用 std140 UBO 原样上传 binary32 字节。回编译 GLSL 并比较 HLSL 反射的成员类型、偏移、数组/矩阵步长，布局不一致则拒绝缓存；整数不会错误地做数值转换。
- 通过 SPIR-V UserSemantic 连接 COLOR0 / TEXCOORD0，支持任意字段名和输入顺序；未知语义拒绝。retro_crt 的 integral pixel remainder switch 只对已验证 SHA-256 的派生编译输入增加显式 int cast，不改原版文件。
- 11 组实际 GPU 对照共 2,431,820 通道，最大误差 1/255；包含混合 int/uint/bool/float、数组/行主序矩阵、清空补零、wavelet 和 CRT。UBO indexed range/base/generic binding 恢复、之后 SDL 绘制均通过；19 项 shader API、8 项转换管线检查通过。
- `_plang_set_pixelshader(0, shader)` 保留真实 program 共享引用并返回 bool；非零 stage/null 返回 false。`_composition_set_font_shader` 与默认 stage 2 共用引用，null 不解绑。对应原版地址 `0f8ea310` / `0f386b40`；这只是选择状态，气泡排版/绘制仍未实现。
- 最新真实 SDL main 日志 `work/entry-probe/startup-shader-main.log`：链接 72 个 shader 实例，57 次脚本加载尝试 / 55 次完成，2 canvas / 16 resources，停在 `screen.nut:123` 的 `_dynamictexture_create_ripple(256,256)`。随后脚本会预热 128 次 step，不能用空纹理/空方法跳过。
- 发现旧模块扫描器只检查内存区域起点，漏掉合并区域中的 `013a0000_dynamictexture.avs`。修复后 `work/modules-complete/` 共 22 个 PE，原来 21 个与 `modules-relocated/` 逐字节一致；4 项 PE/注册提取检查通过。旧目录保留，后续模块分析优先用 complete。
- 注册清单更新为 269 位置 / 226 名称，新增 `_dynamictexture_create_ripple`、实例 `_get` / `step`；Ghidra 新工程 `work/ghidra-runtime/dynamictexture.gpr`。入口地址 create `013a2930`、属性 `013a2ac0`、step wrapper `013a2cf0`、实际 step `013a1b80`；报告 `work/ghidra-reports/dynamictexture-{api,core}.txt`。composition 的旧 `_composition_create_ripple` 只是空 stub，不能拿来替代新接口。
- 字体回归：9 字体、256 native LUT、6 native 布局、58,303 GPU 像素与 21 项接口通过；宿主 30 项、SDL 35 项行为通过。Steam save.dat/system.dat 哈希未变，没有启动原版 exe、提交或推送。
- 下一步：按新找回模块实现真实 ripple 数据、step 和纹理上传，与旧 dump 中的原版状态/算法核对；再推进剩余 init、canvas 绘制队列与帧驱动。标题画面、WebGL2 浏览器与 WASM 均未完成。


## 18. 动态波纹纹理与 Canvas 配置（2026-11-24，清屏队列前的阶段记录）

- 详见 `notes/10-ripple-runtime.md`。新增 `probe_ripple.hpp`、快照提取与 native/GPU/API 检查；create/step/width/height/tall 已接入真实 CPU 状态和 SDL 纹理。原版 API 忽略尺寸参数，固定 256×256；逻辑尺寸 getter 初始为 integer 0，物理尺寸独立。
- 两份 binary32 状态、隔帧八邻域传播、binary64 中间舍入、0.97 阻尼、[-120,120] clamp、+128 byte 编码均已复现。LCG 与 x/y 按模块共享，保留多实例交错语义。R8_UNORM 在 SDL 中以 RGBA (R,0,0,255) 表示。
- 隔离测试只调用本地原版 step/rand 指令，以测试适配器替代 Windows TLS 和纹理 lock；未启动原版 exe 或模块入口。608 次 / 79,691,776 个浮点值 / 39,845,888 个 byte 完全一致，包含旧 dump 状态继续执行、四种受控随机种子、饱和边界、计数 wrap 与多实例共享流。
- 5 组真实 GPU sampler 回读共 327,680 像素完全一致，第 128 次还与原版指令输出的 byte 纹理比较。之后 SDL 绘制检查通过；10 项 ripple API 通过。测试预览 work/ripple-tests/ripple-warm128.png 已查看，不是游戏画面。
- 原版构造 `013a1790` / RNG `013a6010`，CRT 种子初值 1 见 `013a73ee`。graphics 创建 `09dc7d10` 把内部 0x3e 映射为 DXGI R8_UNORM 0x3d。报告 `work/ghidra-reports/dynamictexture-create.txt`。不要把历史快照的会话随机种子当作已恢复；差分使用受控随机上下文。
- 已核对 `canvas.set_clear_method` 原版 vtable +0x78 -> `0f374bb0` 本身就是空操作，故按实际行为提供；不是假清屏。`rendertarget` 与 `setrendertarget` 的同原生函数别名已补齐。宿主无 SDL 33 项 / SDL 38 项、字体/目标纹理 21 项接口回归通过。
- 最新真实初始化日志 `work/entry-probe/ripple-canvas-main.log`：波纹 128 次预热通过，57 次加载尝试 / 55 次完成、18 canvas / 21 resources，停在 `screen.nut:268` 的 canvas.clear。中间日志 ripple-main.log 停在 :181，已非当前阻塞。
- 新增工具 `python3 -I tools/run_ripple_checks.py`；结果与数据在 work/ripple-tests/。原版 module SHA-256 固定检查后才执行隔离测试；Linux 32 位映射仅适用于本构建。第三方/原版/派生内容仍留在 work，原版存档哈希未变，未提交或推送。
- 下一步：实现 Canvas 实际 clear / plot / publish 队列，连接资源、变换、混合与已有 GL shader，再接游戏帧驱动。包装 clear `0f3881b0` / publish `0f387f30`，vtable `0f3aa878` 对应 core `0f378110` / `0f377f00`；证据 work/ghidra-reports/canvas-queue-api.txt。标题画面、WebGL2 浏览器与 WASM 尚未完成。


## 19. Canvas 延迟清屏与原版队列验证（2026-11-24，plot 前的阶段记录）

- 详见 `notes/11-canvas-queue.md`。新增 `probe_canvas.hpp`，SDL canvas 的 clear/publish 已实现真实命令环和透明清屏。enqueue/publish 不立即绘制；目标纹理与 canvas 由待执行队列保留。metadata 模式不提供这两个方法。
- `--canvas-flush` 仅在入口成功后执行一次 composition；不是游戏帧驱动。保留原版 capacity−1 容量、六游标、pre_render 先统一更新、重复 publish 覆盖同 canvas 区间、目标纹理在执行时读取等行为。非法/危险容量和队列满在诊断宿主中明确报错。
- `python3 -I tools/run_canvas_checks.py`：原版 clear/publish/enqueue/pre_render/消费指令的隔离差分 36,000 次操作、4,506 帧、10,092 clear，游标和消费次数一致；6 种容量含回绕/满队列/两个 canvas 交错。graphics 为适配器，原版 exe 和模块入口未启动；不是原版 DX11 GPU 对照。已知 composition SHA 固定验证。
- 实际 X11/OpenGL SDL 目标像素 3,946 个符合预期，覆盖透明 RGBA、延迟清屏、目标变更、重复提交、GC 所有权和 SDL 状态恢复；12 项新 API 检查通过。结果在 work/canvas-tests/。
- 无 SDL 33 项 / SDL 38 项宿主、字体目标 21 项、ripple API 10 项回归通过。未改 shader/CGS/save codec，不重复无关大规模回归。原版存档哈希未变，没有提交或推送。
- 最新初始化日志 work/entry-probe/canvas-clear-main.log：57 次尝试 / 55 次完成、19 canvas / 21 resources，越过 screen.nut:268，现缺少 plot（栈报 010_lib.nut:14）。尚未消费失败初始化的半成品队列。
- 本轮核对出 scale/rotate 的正确槽位：Canvas +0x28 是 rotate（command +0x34），+0x2c 是 scale（按 rotate 前后分别存）；Image +0x24 是 rotate，+0x28 是 scale。消费顺序 scale-before → rotate → scale-after。不要沿用早期反向猜测。详见新笔记和 work/ghidra-reports/image-{geometry,blend}.txt。
- 下一步：实现 plot 资源引用/修饰命令，以原版顶点调用差分后接非破坏式 GL 绘制；现有 ProbeGL::render 每次自动清空目标，不能直接逐命令调用。还需核对混合 alpha、逻辑屏幕尺寸、RenderTarget UV 与文本 atlas，再推进帧驱动。完整绘制队列、标题画面、浏览器 WebGL2、WASM 均未完成。


## 20. Canvas 图片绘制与场景初始化推进（2026-11-24，字符偏移前的阶段记录）

- 详见 `notes/12-canvas-plot.md`。plot/blit 与颜色、混合、裁剪、中心、缩放、旋转、平移、pixelshader 已接命令环和非破坏式 GL 绘制。支持单帧 Image/dot/RenderTarget、point/linear 和一个 sampler；共享图片活到消费后下一帧边界。保留原版全局链式 receiver、scale-before/rotate/scale-after、修饰覆盖和可选第三参数忽略行为。
- 新 `probe_canvas_math.hpp`；512 组真实原版 plot/修饰/消费调用，8,192 个顶点/UV 分量及颜色完全一致。保留 36,000 次原版队列操作检查。native 测试使用手工 Image 状态与 COM/graphics 适配器，不运行原版构造/入口或原版 GPU。
- Native DX11 alpha 不是 source-over：构造的 SrcBlendAlpha / DestBlendAlpha 为 ONE / ONE，BlendOpAlpha 为 ADD，composition mode 只变 RGB。已按原版实现六种混合、恢复 GL RGB/alpha 因子与方程。SDL target 写入翻转 NDC Y，source UV 不翻，真实纹理再次采样验证通过。
- Canvas 检查：14 组 / 10,752 plot 像素、3,946 clear 像素、27 项 API；另含 SQ 全局链式调用到 32×24 窗口的 768 RGB 像素。覆盖旋转、裁剪、目标采样、blend、线性滤波、默认/自定义 shader、提交后常量与 GC。
- 新增成功入口后的 `--canvas-capture PATH`，保存窗口 PNG/BMP，隐含单次 flush。clientrect 后同步窗口尺寸事件。没有游戏帧驱动，失败的 main 不会 flush 半成品队列；未显示标题画面。
- 原版 Image width/height/tall 已按 integer 只读属性提供。初始化已通过 screen.nut 及其他 lib，并推进到 `ending.nut:19`，77 次尝试 / 76 次完成、39 canvas / 30 resources。当前缺 textbox.set_characteroffset；最新日志 work/entry-probe/canvas-plot-main.log，旧 width 错误已解决。
- Shader 回归 44 链接 / 11 组 / 2,431,820 通道最大误差 1/255、19 API；字体 9 个 / LUT 256 / 布局 6 / GPU 58,303 像素 / 21 API；宿主 33/38、ripple API 10 项均通过。结果在 work/canvas-tests/。存档哈希未变，未提交或推送。
- 文字 plot、ripple 几何、动画帧、额外纹理/多个 sampler、origin/scissor/default 覆盖等仍明确不支持。下一步核对 `0f38b4a0` 的 set_characteroffset，ending 用字符和两个浮点偏移调用；实现其字体布局效果后继续场景、文字绘制和帧驱动。标题、WebGL2 浏览器与 WASM 均未完成。


## 21. 字符偏移与目录游标推进（2026-11-24，标题运行前的阶段记录）

- 详见 `notes/13-character-offset-and-finder.md`。`set_characteroffset` 按首个 UTF-8 字符保存实例独立偏移；新 settext 复制偏移到 run，绘制前相加并 floor，不改变逻辑宽高和后续字位置。已连接真实字形位图，未添加空方法跳过。
- 字符 native 377 项（144 次 map 设置 / 257 组 floor）、12 组 / 25,105 个偏移 GPU 像素通过；既有 9 字体、LUT 256、布局 6、58,303 GPU 像素、字体 shader 与 27 项 API 继续通过。
- 补 `_system_get_filename / _system_find_next / _system_find_close`。原版 .index 首项会在首次 next 重复，foreach 与显式调用共享游标，耗尽保留最后文件名；184 项原版指令检查通过。宿主关闭后安全失效，不复刻原版悬空指针；过滤仍为 glob 子集。
- 无 SDL / SDL 宿主 39 / 44 项通过。可复现：`python3 -I tools/run_text_checks.py`、`python3 -I tools/run_finder_checks.py`。隔离 native 测试有已知模块 SHA 检查，OS/字体/分配边界为适配器；不是原版 DX11 像素对照。
- 初始化已通过 ending/title 等场景及 200_font、200_resource。最终日志 `work/entry-probe/offset-finder-main.log`：106 attempts / 105 completed、41 canvases / 41 resources，当前缺 `_audio_create`，位置 `200_sound.nut:15`。105 次成功执行对应 93 个不同路径，包含重复执行，不能称 105 个唯一脚本。
- 下一步实现真实音频对象。首调用 `_audio_create(1,"data/se/anchor_hit.wav")`，目录共 158 WAV；包装地址 08d97200，初步报告 audio-create-api.txt 已保存，底层构造/解码/混音尚未分析。需处理 WAV/OGG 和实例属性/播放生命周期，不能无声略过。
- 最新 code 未改 Canvas/GL/shader/ripple/存档算法；这轮不重复其既有大规模算法回归。失败 main 不 flush，文字 plot、游戏帧驱动、标题、WebGL2/WASM 和前端接入仍未完成。原版存档哈希未变，未启动原版 exe、提交或推送。


## 22. 标题画面已显示（2026-11-24，网页移植前的阶段记录）

- 详见 `notes/14-title-runtime.md`。用户要求的标题可见已完成：原版字节码未经修改，由自写 Linux SDL3/OpenGL 宿主执行；真实 loading 完成后可见标题、日文副标题、PUSH START、版权和 Ver:1.15。最终截图 `work/entry-probe/title.png` 已人工检查，实际窗口日志 `work/entry-probe/title-window-final.log` 确认 X11 / PipeWire / OpenGL，`op` BGM 已解码播放入队。
- 新快捷启动 `python3 -I tools/run_entry_probe.py --title` 持续运行到关闭窗口；`--capture-frame 1800 --canvas-capture work/entry-probe/title.png` 可保存截图后继续运行。有限 `--frames N` 正常完成返回 0；不驱动帧、main 停在 suspend 时仍为诊断退出 3。1,800 帧记录为 543 次执行尝试 / 543 完成、49 Canvas / 356 resources，不是唯一脚本数。
- 接入真实 WAV 对象、F32 stereo 48 kHz 混音、音量/停止/循环和 OGG 标题 BGM。OGG 通过本机 `/usr/bin/ffmpeg` 无 shell 解码，仍是 Linux 桥接；不是 WASM 后端或原版 XA2 逐采样复刻。158 WAV 加载通过，配置读逻辑路径加 `.ini`，repeat 位置换算源采样率。
- 类工厂保留 callback/environment 引用；newthread 改用 shared foreign pointer 取得宿主。资源同步加载状态、基本键盘和 `_vpad1.down` 等接入。世界只支持没有活跃对象的标题状态；spawn/战斗/碰撞/液体模拟没有实现。gamepad/hold 时序尚非完整原版行为。
- Canvas 新增 origin、2–4 纹理、live TextResource 及真实文字 plot；默认内嵌字体 shader 已按 DXBC 覆盖公式接入。小目标保持像素坐标，解决多次缩小至左上角的问题；完整原版 DX11 viewport/scissor/自定义投影未做 GPU 对照。
- **更正第 20 节及旧笔记的默认 shader 推断：stage 0 的 clear shader 不是普通图片默认 shader。** 已撤销错误绑定；stage 0/1 仅保留原版选择引用，stage 2 与 font shader 共用。Sprite 仅建立加载期引用/尺寸，实际 Sprite 绘制仍拒绝。
- 回归通过：原版 Canvas 36,000 操作、512 组 / 8,192 几何分量；实际 GPU 21 组 / 15,552 plot 像素 + 3,946 clear 像素、29 Canvas API；44 shader / 2,431,820 通道 / 19 API；字体 377 native、58,303 + 25,105 GPU 像素、27 API；目录 184 native；宿主无 SDL 40 / SDL 51 项。新增协程、新线程共享、音频生命周期、工厂引用和小目标/字体覆盖检查。具体日志见第 14 篇笔记。
- 原版 exe 未启动，Steam save.dat/system.dat SHA-256 仍为 f020d93c…ff75f / e3b0c442…b855；标题脚本只写独立 work/entry-probe/userdata。未提交、推送或把原版内容加入版本管理。
- 长停留检查曾在第 5,116 帧发现未 publish 的地形层 origin 队列满；已按原版 core 返回 E_FAIL、SQ wrapper 忽略的行为修正，仅丢弃满队列的新 origin。新增 10,000 次 origin 回归；修复后连续 6,000 帧正常退出 0、标题截图已检查，日志 title-long.log。旧失败日志 title-window.log 保留，最终窗口另存 title-window-final.log。
- 本轮停在用户指定的标题可见里程碑。完整游戏、WebGL2/WASM 与前端接入尚未完成；不要把标题成功解释为能开始战斗。


## 23. 网页端 Wasm / WebGL2 标题（2026-11-24，当前状态）

- 用户确认后续以网页适配为目标。本轮新增 `build_web_probe.py`、`serve_web_probe.py`、`web/` 与浏览器验收。原始字节码在 Chromium 的 wasm32 / SDL3 / WebGL2 中跑通标题，Z 可进入 STORY MODE 选择项；Linux 保留为行为与像素对照，未转为桌面产品目标。
- 工具链项目内 Emscripten 7.0.1，SDL3 3.4.2 / FreeType 2.14.3 / Vorbis 1.3.7 / Ogg 1.3.5；Wasm 不嵌原版资源。本机开发资源清单约 235 MB、2,727 项，逐文件 SHA-256 校验后进 MEMFS；网页不能据此视为已接通玩家直接导入原版安装文件。全部生成物在 ignore 的 work/web-probe。
- Web 后端：GLES3 / ESSL300、sampler 状态查询差异、requestFullscreen 显式导出、SDL 主入口就绪与上下文标记已处理；主循环交还 RAF，固定步长并限制恢复后的追赶。已有桌面代码继续共用。
- 浏览器音频用 Wasm libvorbis 解码，再由 Web Audio 自己的时钟播放 AudioBufferSourceNode，含音量、停止、循环和位置；避免渲染负载影响逐帧 SDL PCM 供给。存档写 `/userdata` 并同步 IDBFS，刷新后新实例恢复；Steam 原件不参与。
- 浏览器复用原生 Canvas GPU 测试：22 组 / 15,744 plot + 3,946 clear 像素通过；实际标题 543/543 执行完成、49 Canvas / 356 resources，1,800 帧后截图，Z 进入菜单、真实非零音频 RMS、IndexedDB 重载 SHA 比较由 `test_web_probe.mjs` 执行。最终验收为 1,804 帧标题、1,932 帧输入后继续运行，BGM RMS 0.1019916，1,480 字节存档重载 SHA 相同；`work/web-tests/result.json` 的 success=true。网页截图 title-page.png 与菜单 after-input.png 同目录。Linux 队列/几何/GPU/29 API 与宿主 51 项回归继续通过。
- 运行：`python3 -I tools/build_web_probe.py`，`python3 -I tools/serve_web_probe.py`，浏览器打开 `http://127.0.0.1:8175/` 并点击打开标题。服务只监听回环；开发产物包含用户本地资源，不作为公开发布目录。
- 下一步接 eagler-touhou 的资源提供、存档与 ready/configure/launch/first-frame 合约，继续 Sprite/FramePointer、战斗对象/碰撞/液体，随后触屏/gamepad/移动浏览器验收。尚未注册为完整游戏或修改前端生产目录；未提交、推送或发布原版资源。


## 24. 网页原版文件导入（2026-11-24，离线 shader 缓存阶段）

- `web/packages.mjs` 复现 AVS XOR、尾部、64 位索引与固定 exe → cga → cgb 覆盖顺序。`package-worker.mjs` 分批读取用户选择的 File、解密、transfer ArrayBuffer，经 ACK 限制待写消息；网页生成 mount.tsv，挂载所有有效资源。文件只在浏览器内读取，不上传、不修改 Steam 文件；资源包尚不持久化，刷新需重选，IDBFS 存档保留。
- UI 选择 `game.exe`、`data.cga`、`data.cgb` 后点击“打开标题”；不选文件仍可用现有私有预备资源。拒绝缺失/重复包、损坏/越界/重复哈希索引、不安全数值、缺 boot/main、`.block_filter`；解密总量上限 512 MiB。
- `build_web_probe.py` 新增 ignored 的 `shader-assets.json`：44 份 ESSL 缓存及原始 shader SHA-256。导入时核对源版本及缓存内容。**离线 shader 转换与正式 Package Store/DATA provider 接入仍待推进**；不要当作已具备公开发布、自包含导入包。
- `node tools/test_web_packages.mjs /path/to/th175` 合成向量、带符号种子/partial word、损坏输入与 stale shader 拒绝通过；对照 Python/native 提取 manifest 的全部 6,212 项 / 367,456,503 字节 SHA-256 均相同，包含包覆盖与乱序文件选择。日志 `work/web-package-test.log`。
- Chromium 验收命令在 `notes/15-browser-title.md`。本轮 `--import-dir` 主动阻断旧 assets.json/assets/*/mount.tsv/shaders.tsv 请求，实际 Worker 导入全部资源后跑原版 boot/main：第 1,809 帧标题、第 1,941 帧 Z 进入 STORY MODE，543/543 执行、49 Canvas / 356 resources、44 shader 源匹配。WebGL2 像素检查 22 组 / 15,744 plot + 3,946 clear 通过；BGM RMS 0.0801239，save 1,480 字节，重载前后 SHA-256 同为 b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。`work/web-import-tests/result.json` success=true，截图 title-page.png/after-input.png；终端 work/web-import-browser-test.log。
- Wasm 2,521,826 字节，原生 C++ 算法未变。程序及新 JS reader 不含原版数据，派生 shader 和测试资源继续在 work。没有启动原版 exe、改前端生产目录、提交、推送或发布。
- 开发服务器已恢复在 127.0.0.1:8175，仅回环监听；本轮 CLI Chromium 能访问并验收，内置预览连接曾被拒绝，不能据 CLI 验收声称该预览也已打开。后续排查预览连接，再推进 shader 浏览器准备/启动器合约及 Sprite/FramePointer/战斗逻辑。


## 25. 浏览器实时 shader 转换（2026-11-24，阶段记录）

- `tools/web_shader_compiler.cpp` + `tools/web-shader/CMakeLists.txt` 把官方 glslang 16.4.0、它 known_good 指定的 SPIRV-Tools/Headers 与 SPIRV-Cross 编译到一个 Wasm。`tools/build_web_shaders.py` 固定四个提交/压缩包 SHA-256，输出许可证和 shader-tools.json；第三方及产物在 work，无原版 shader 内嵌。
- `web/shader-runtime.mjs` 在包导入后准备编译器。Emscripten 宿主 create_pixelshader 的同步回调按原始路径读取 MEMFS HLSL、转换并生成 /shaders/hash.frag。已去除选择原版文件时下载 shader-assets.json/预转换 shaders 的依赖。Linux 保留原离线 shader 表路径。
- HLSL → SPIR-V 1.0 经完整合法化/优化和 validator；按活跃语义映射 COLOR/COLOR0 float4、TEXCOORD/TEXCOORD0 float2，最多四纹理。桌面 GLSL 330 回编译后逐字段比较 UBO 类型/offset/array/matrix stride/row-major，再用独立的 SPIRV-Cross IR 生成 ESSL 300 并做最终语法检查。不能复用编译过的 IR，循环初始化器会重复。retro CRT 仍用路径+源 SHA 限定的整数余数适配。
- 新构建：`python3 -I tools/build_web_probe.py --assets none --work work/web-standalone`；新服务：`python3 -I tools/serve_web_probe.py --work work/web-standalone --port 8176`。当前该服务仅回环监听。新目录实查没有原版包、assets/、shaders/、assets.json、shader-assets.json、旧挂载表。不要发布旧私有开发目录，--assets none 不删除已有私有文件。
- 游戏 Wasm 2,523,628 字节，shader 编译器 5,325,253 字节，均无原版资源。Node Wasm 转换全部 44 份、混合 int/uint/bool/float/数组/row-major 矩阵及三种坏输入拒绝通过；见 work/web-shader-tests.log/result.json。
- `test_web_probe.mjs` 已扩展并提取共用 web_shader_gpu.mjs，可单跑 test_web_shader_gpu.mjs。最终 work/web-standalone-tests/result.json success=true：阻断全部旧资源/shader 请求，选择三个原版文件，导入 6,212 项 / 367,456,503 字节，原版脚本实时触发 44 次转换/布局/ESSL 语法验证，约 959 ms；1,809 帧标题、Z 后 1,945 帧 STORY MODE，543/543 执行、49 Canvas/356 resources。BGM RMS 0.0857099；1,480 字节存档重载摘要保持 b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。
- WebGL2 实际链接全部 44 份；11 组 / 2,777,088 颜色通道，最大误差 1，混合 UBO、wavelet、CRT 和 UBO/SDL 状态恢复通过。Canvas 22 组 / 15,744 plot + 3,946 clear 继续通过。Linux shader 同网格同误差通过 44 链接/2,777,088 通道/19 API，宿主 51 行为检查通过。CRT 对照网格改 256×128，避开原 191×107 的插值舍入半值阈值；不是放宽误差阈值。
- 最新截图 work/web-standalone-tests/title-page.png、after-input.png。细节/复现见 notes/16-browser-shader-compiler.md。标题与 shader 网页闭环已通，后续优先 Sprite/FramePointer、活动对象与战斗逻辑，正式 Package Store/启动器合约、触屏/gamepad/移动性能继续推进。未启动原版 exe、提交、推送、公开发布，未改前端生产注册。

## 26. Sprite 与故事角色选择（2026-11-24，阶段记录）

- 网页方向不变，原始 Squirrel 脚本 + wasm32 / SDL3 / WebGL2。静态 Sprite 已真实实现 Canvas.plot/blit 的区域采样、默认中心、变换和原版特殊 clipping，持有源图引用；无裁切纹理替身。单帧资源可绘制，FramePointer/动画仍未实现。
- Sprite 几何隔离执行原版函数差分 1,024 组 / 16,384 分量，最大误差 0；Image 原有 512 组 / 8,192 分量也为 0。36,000 队列操作、4,506 帧、10,092 清屏保持通过。Linux/WebGL2 Canvas 26 组 / 18,816 plot + 3,946 clear 像素，SQ Canvas 31 API。
- 原包缺少 menu_frame/caption.png 是可选加载：原版 0f385db0 返回 null。现在仅有效路径未挂载时返回 null；错误参数、坏文件/格式继续报错。宿主 SDL 行为检查 52 项通过。没有造图或吞掉后续错误。
- 角色菜单 input_guide 使用重复的单色 `\C[255,0,0]`。新增严格 RGB 字节指令子集，指令不进入字形布局，tint 在文字最终绘制处与命令色相乘；支持重复同色，混色/ruby/未知指令继续明确报错。31 textbox/font API，原有 377 偏移、58,303/25,105 字体像素继续通过。
- 真实浏览器 work/web-story-color：标题 → STORY MODE → NORMAL → 灵梦角色选择成功；03-z.png 灵梦，04-ArrowRight.png 魔理沙，06-ArrowLeft.png 灵梦。X 返回标题，日志 next scene -> title，重进角色菜单也成功。th175Status.scene 只读 current_label，但菜单线程时可能为空；不能依赖其等于 story_select 判定成功。
- 确认角色后开始 tutorial_reimu，首先在 tutorial_reimu.nut:7 缺少 `_gameobject_spawn`；story_event.nut:649 错误处理还缺 `_regex_match`，网页最后显示后者。下一步应处理活动 gameobject 实例/工厂/生命周期，并逐一核实事件脚本依赖；FramePointer、碰撞、水体、战斗和正式启动器合约仍未完成。原始调用栈 work/web-story-color/console.log。
- 最新独立输出 work/web-standalone，回环服务器8176，运行命令沿第25节。游戏 Wasm 2,527,495 字节，shader 编译器 5,325,253 字节；completeGame=false，无原版资源或预转换缓存。新增 tools/probe_web_story.mjs 可交互诊断，test_web_probe.mjs --story 包含角色切换和返回标题。完整细节见 notes/17-sprite-and-story-menu.md。
- 原版 exe 未启动，原版资源/存档未写入；生成文件、日志、截图只在 ignored work，未提交、推送或改动前端生产注册。

最终独立浏览器回归 work/web-story-tests/result.json success=true：标题 1,805 帧 → 主菜单 1,949 → 角色选择 2,249 → 魔理沙 2,509 → 灵梦 2,765 → X 返回标题 3,025。44 shader 转换/布局/语法通过约 926 ms；44 链接、11 组 / 2,777,088 通道最大误差 1；Canvas 26 组 / 18,816 + 3,946 像素通过。音频 RMS 0.0668673；1,480 字节 IDBFS 存档刷新摘要保持 b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。截图 character-select.png、marisa.png、reimu.png、return-title.png 已核对；39 个构建源码摘要全部相符，原版存档摘要不变。

## 27. 活动对象与教程入口（2026-11-24，阶段记录）

- `probe_gameobject.hpp` 实现原版工厂调用、实例强引用与唯一 userpointer 句柄、对象树/父子重排/关系查询、construct/destruct、interactive → determination 两阶段、plot、kill/clear、组掩码、stop/limit 倒计时及 overload。SDL 与非 SDL 共用；不包含碰撞、动画或液体。回调错误明确传播，构造失败清理保留第一处异常。
- `probe_squtil.cpp` 补齐原始工厂必需的 `_copy_table`。按原版 SquirrelUtil 05ded1c0，用固定 Squirrel 3.1 的 SQTable::Next(true)/NewSlot 实现浅拷贝、同名覆盖、弱引用保留，不复制 delegate；VM 第三方源码未修改。Linux/Wasm 构建已纳入新源码、头文件追踪。
- `python3 -I tools/run_gameobject_checks.py` success=true：隔离执行固定 SHA 的原版管理器指令，256 组树、1,024 帧、7,680 关系查询、12,871 回调事件全部一致；28 项脚本行为检查通过；原有 52 宿主检查继续通过。原版模块 SHA 为 8cf614e41c9b32881e9dfc1bf1cfc7e3bdb8bf60e260d5ea1690eed16d409b94。原版调用约定以 ret 0x4 核实，未运行模块入口。
- 浏览器首次实测 work/web-gameobject-story：实际原始 factory 创建 draw_effect、执行 construct 并读取 texture_map.csv，日志 GAMEOBJECT spawn class=draw_effect handle=1 active=1。下一对象 stage_tutorial_reimu.nut:7 首先缺 `_tilemap_restorefile`，参数 data/map/stage.tiledef + data/map/tutorial_reimu.tilemap；wrapper 0f3f77a0。错误处理仍会再缺 _regex_match。下一步是 tilemap 文件恢复、chip/网格结构与绘制，再继续 preset.initialize、GIF/FramePointer 和玩家对象；不能认为教程已可玩。
- 最新独立游戏 Wasm 2,546,291 字节、shader 编译器仍 5,325,253 字节；构建摘要 41 项，completeGame=false。服务器仍为8176，构建/服务命令同第25节。网页验收新增 --story --tutorial：教程只验证 draw_effect 实际构造和已知地图接口边界，并明确记录 completeGame=false；其余标题/角色切换/返回、音频、IDBFS 与 WebGL2 shader 为正常回归。完整证据、限制与复现见 notes/18-gameobject-runtime.md。
- 原版 exe 未启动，原版存档/资源未写入，证据和输出仅在 ignored work；未提交、推送或修改前端生产注册。

最终独立网页阶段回归 work/web-gameobject-tests/result.json success=true：标题 1,809 → 角色选择 2,241 → 魔理沙 2,497 → 灵梦 2,757 → 返回标题 3,013；重进教程创建 draw_effect，3,468 帧按预期缺少 _tilemap_restorefile（tutorial.completeGame=false，教程仍不可玩）。构造清理不再让 text_a 析构错误替换原始异常。44 HLSL 转换/布局/ESSL 约951ms，44 WebGL2 链接、11组/2,777,088通道最大误差1，Canvas26组/18,816+3,946像素通过；RMS0.0762853，1,480字节存档重载摘要仍b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。41构建源码摘要一致，原版存档未变。地图文件均已挂载：stage.tiledef 为ATD1/233,025字节，tutorial_reimu.tilemap为ATM1/24,032字节；下一步解析格式与重写tilemap API。


## 28. 教程地图恢复与图层绘制（2026-11-24，阶段记录）

网页方向不变。已实现 ATD1/ATM1 恢复、地图/图层/chip 的 Squirrel 视图、网格和属性操作，以及 Canvas 延迟图层绘制与 layer.plot 即时绘制。教程地图为 200×12、grid32、5层、732非空格、35种已用图块、2张共享贴图；399条定义中未引用的动画资源保持跳过，已用 Frameset/FramePointer 仍不支持。已注册 restorefile/destroy/set_activearea，编辑器 create/define/store 等接口待做。

`work/tilemap-tests/results.json` success=true：原版指令 2,463 次网格、6,912 次属性、512 组/5,213 次绘制顺序与坐标完全一致；26 项脚本检查包括真实资源、弱引用/默认 delegate、生命周期、active area 与两条绘制路径逐像素回读。Canvas native/GPU/API、活动对象差分/28 API、旧宿主52项通过；Canvas GPU增至29组/21,120 plot+3,946 clear像素。首次网页暴露的 weakref 被 _get 阻挡问题已修复，文件缺失遵循原版返回 null。

浏览器实测 work/web-tilemap-story-fixed：真实恢复地图后，继续读入 map_back_000.gif 和 text_reimu.png；world.initialize 已读取并合并碰撞格。第一处错误推进为 **world.nut:112 的 _vspace_regist**，不再是地图接口。text_a 清理与 _regex_match 错误处理仍为次生异常，不能据最终 UI 文案误判。教程构造尚未完成，仍不可玩，completeGame=false。

最新独立游戏 Wasm 2,576,615 字节，shader 编译器仍5,325,253字节，43项源码摘要一致；无原版资源或预转换缓存。完整说明与复现见 notes/19-tilemap-runtime.md。work/tilemap-tests/tutorial-map-preview.png 是隔离渲染预览，诊断脚本自行指定背景尺寸，不是完整教程运行截图。

下一步分析并重写 vspace 的对象注册/commit 和碰撞行为；已导入 work/ghidra-runtime/vspace，初步证据 work/ghidra-reports/vspace-entry.txt。regist 包装01327180、commit013274e0、unregist01327330。regist 持有脚本对象与flags/space_id，commit按flags读取位置、矩形、shape等字段并更新空间，不能用 no-op 越过。后续还有液体静态区域和玩家对象。

最终独立网页回归 work/web-tilemap-tests/result.json success=true（教程按已知边界停止，completeGame=false）：标题1809→角色2269→魔理沙2525→灵梦2785→返回标题3045，重进教程恢复地图后3500帧首次缺少_vspace_regist。44份shader转换/布局/ESSL约893ms，44链接/11组2777088通道最大误差1，29组Canvas像素通过；RMS0.0799459，1480字节存档重载SHA仍b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。43项源码摘要一致，原版存档摘要不变。标题与角色选择截图已检查，原版exe未启动。


## 29. 空间实体注册与属性同步（2026-11-24，当前）

网页方向不变。新增 probe_vspace.hpp，接入 _vspace_regist/unregist/commit/restore：保留脚本强引用，返回整数句柄，按 flags 原子同步位置、矩形、shape、angle、maskbits、barrier、scale，恢复时只回写原版规定的子集。space_id 在这个原版实现中未读取；旧句柄不复用。属性 getter 可在读取期间注销自身，已用局部强引用和重新查找实体防止失效引用/旧句柄复活。**尚未实现四叉树、窄相碰撞、接触列表、反馈位置和 frameset 派生形状**，不把参数同步称为碰撞已可用。

work/vspace-tests/results.json success=true：实际执行原版 commit/restore 包装和实体字段读写指令，512组、2048次commit、2048次restore、53248字段一致。字段缓存查询和四叉树unlink是适配器，未覆盖缓存失效和树行为。22项API回归覆盖GC、flags、恢复子集、原子性、重入注销、旧句柄、跨线程与1024实体。既有宿主52、活动对象28、地图26项检查通过。最新Wasm 2,583,755字节，编译器仍5,325,253字节，44项构建源码摘要；完整说明见notes/20-vspace-entity-runtime.md。

初次浏览器实测 work/web-vspace-initial-tests 已恢复地图并提交第一块地形：flags651，pos800,160，rect0,0,128,32，shape4，mask16，barrier15。第一处缺口推进为 **_liquid_generate_static**，尚未完成所有地形注册，更没有可操作角色。text_a清理错误和_regex_match仍为次生异常。最终生命周期修正后的网页回归单独保存到work/web-vspace-tests。

液体模块已建Ghidra项目work/ghidra-runtime/liquid，证据work/ghidra-reports/liquid-static-entry.txt：generate_static包装0f424790接收两float坐标，调用LiquidAPI+0x18；staticcount包装0f424fe0读取全局计数，metrics包装0f424f10将float截断为int。下一步先确认真实静态粒子布局/生成与清理，再依据实际脚本路径推进物理、动画及玩家对象；不能用no-op越过。

最终验证work/web-vspace-tests/result.json success=true：标题1809→角色2253→魔理沙2509→灵梦2769→返回3029，重进教程3480帧首错_liquid_generate_static；教程仍不可玩。44份shader转换/布局/ESSL约898ms，44链接/11组2777088通道最大误差1，Canvas29组通过；音频RMS0.0797795，1480字节存档重载摘要不变。最终bare分支另由work/web-vspace-binding-tests/result.json通过，对应2,583,755字节Wasm和44项源码摘要，验证GC/重入/模式隔离；native API共22项通过。原版存档未变，原版exe未启动。

液体核心进一步定位：Engine虚表0f438218，静态生成0f422780(type2粒子+静态链)，清理0f422880走命令队列；证据liquid-static-core.txt。Ghidra误判生成无参数，汇编实际读取两栈float、向0f423900用XMM传坐标，后续原版对照必须核实ABI。

## 30. 原版录制器与确定性对照（2026-11-25，当前）

方向调整：行为还原缺少基准。原版没有录像，现用外部录制器做 oracle，后续行为反编译与静态重编译都以它验收。`tools/recorder/` 生成 `th175rec.exe`（入口点停驻后注入）和 `th175rec.dll`。DLL 只改数据：game.exe IAT、装载器 `0x414020` 解析插件导入时交出的包装函数、插件导出表，以及 `lang_squirrel+0x77df8` 指向的 SquirrelAPI 对象（槽位等于 squirrel.h 顺序加一）。265 个插件原生函数、引擎对 VM 的写入、原生调用脚本闭包和协程唤醒全部记入 `work/oracle/runs/<名称>/trace.bin`。

固定的不确定来源：异步加载（等待资源管理对象 active 为 0，finished=total）、`is_skipframe`、`_CLIENT_*`/`_SCREEN_*`、`_system_get_time`（按帧号）、两个 fps 计数、random.avs 的 QPC 种子，以及合成输入。steam_api.avs 默认换成空实现，Steam 未运行也能跑。模块基址每次启动都不同；看门狗子进程以调试器身份附着在主进程上。

结果：空闲 1,800 帧两次一致（1,082,354 条）；标题到教程关并移动 4,600 帧两次一致（3,906,105 条，含 7,488 次 `_liquid_generate_static`、151,530 次碰撞查询）；由录到的输入转换成脚本后重放，与原录制一致。还没有真人录制样本；音乐室的音频位置未固定。必须在 Steam Linux Runtime 容器里启动（运行脚本已默认这样做）：容器外渲染线程从不 Present，窗口全黑，但脚本流不受影响，有画面时重录的 `mash-c` 与无画面的 `mash-a` 一致。下一步是让 Wasm/Linux 宿主输出同格式 trace，用 `tools/rectrace.py compare` 找移植版与原版的第一处差异。详见 `notes/21-oracle-recorder.md`。

2026-11-26 续：composition 的资源加载改为在线程池 Submit 处就地同步执行，加载状态按脚本的资源请求次数回报；音乐室的音频时钟和液体查询结果在回放时按调用顺序送回。真人录像 human-2（20,419 帧）在新规则下两次回放 26,883,164 条全部一致。液体引擎内部状态在运行之间有微小差异，原因未查明（单线程、无随机数、无计时、不用线程池）。当前版本录制的真人录像 human-3（9,004 帧）转换后重放，与录像 12,591,197 条全部一致。

## 31. 移植版 trace 与原版逐条对照（2026-11-26，当前）

`tools/probe_trace.hpp` 让 Linux/网页宿主输出与录制器同格式的 trace：宏重定向宿主代码里的 Squirrel 写入、调用和唤醒，原生函数用模板跳板包装，Squirrel 以 `SQ_EXCLUDE_DEFAULT_MEMFUNCTIONS` 编译以便按生命周期编号。`run_entry_probe.py --trace/--replay/--saves-from` 加 `tools/run_port_oracle.py <录像>` 完成回放和对照，`rectrace.py compare --port` 处理两边的结构差异。

第一次对照修正了 9 处行为差异，详见第 22 篇：真正的入口是 game.exe 内嵌的启动配置（ac407cde）里的 SqFunction；启动后先唤醒一次；每帧的 `is_skipframe`/窗口尺寸/4×32 vpad 写入；`_system_enable_vsync`；存档文件属性 0x20；vspace 两个设置函数返回 0；加载状态写入顺序与计数；`_restore` 用 newslot；MSVC CRT rand，包括加载 battle_stage.nut 时多调用一次、启动与 tick 分属两个线程的随机状态。human-3 回放前 10 帧 12,323 条与原版一致；第一处差异是第 10 帧 `bullet1.gif` 的动画资源（宿主未实现）。不带 trace 的标题回归和网页构建均通过。

第二轮（同日）：GIF 资源挂 `animation` 对象、跳板按函数去重（此前到第 975 帧耗尽导致漏记）、多色文本框按颜色分层渲染、浮点 1 ULP 容忍（sin/cos 的 libm 差异，原因与后续方案见第 22 篇）。human-3 对齐到第 1,221 帧（873,028 条，覆盖标题到故事关卡列表），第一处差异是地下关卡地图的 Frameset 动画图块（宿主 tilemap 只支持单帧 Sprite）。文字/canvas 检查和网页构建通过。

第三轮（同日）：tilemap 改为表加委托（`_get`/`_set` 报错文字与原版一致）；GIF 动画子系统 `tools/probe_animation.hpp`：AnimationSet_GIF 时间轴（延迟换算、零延迟帧合并、`<gif>.timeline`/`.ini` 关键帧参数）、`_composition_create_framepointer`、FramePointer 的 `_get`/`seek`/`step`、plot/blit 按记下的计数取帧并按 offset 居中；GIF 解码改成原版的逐帧独立规则；`_regex_match`/`_regex_search`；液体仅回放替身。human-3 对齐到 898,496 条（进入第一关加载），第一处差异是 `_plang_createvm`。回归全部通过，4 处过时测试预期已按原版改正，见第 22 篇。

第四轮（同日）：plang 剧情脚本 VM（`tools/probe_plang.hpp`，规则见第 23 篇）；`canvas.plot(vm)`、`canvas.line`、`_input_wait_release`、`_system_get_renderfps`、`_gameobject_overload(…, null)`；vspace 两个查询在回放时用录像结果。human-3 对齐到 2,462,824 条（第 2,684 帧，第一段剧情对话），第一处差异是 vspace 的动画碰撞形状。回归全部通过。

第五轮（同日）：vspace 碰撞查询全部实现（`tools/probe_vspace.hpp`，规则见第 24 篇），30 多万次查询与原版一致后去掉了回放流；输入"保持"按 input.avs 原版逻辑重写；trace 增加影子对照。human-3 对齐到 3,288,201 条（第 3,139 帧，第一关战斗中），第一处差异是浮点 3 ULP（libm 累积）。回归全部通过。

第六轮（同日）：原版脚本数学函数是 float 转 double 调 CRT 再舍入成 float，宿主的 sqstdmath 用了 float 版本，改为同样按 double 调用后浮点逐位一致（`--ulps` 默认 0）；文本框行宽把 `\n` 的 `char_spacing` 记在下一行行首；`\r`/`\t` 按原版丢弃；`run_port_oracle.py` 默认帧数改为最后帧号加 1。**human-3 全部 12,591,449 条脚本记录与原版一致**（9,005 帧，到第一关结算画面）。回归全部通过。下一步是录覆盖更多内容的新录像，以及网页版对照。

第七轮（2026-11-27，Windows 上的会话）：录了魔理沙故事模式 `story-marisa-1`（41,472 帧）；查明原版液体的不确定性来自专用工作线程的调度，录制器加 `--liquid-frame-sync` 固定后两次运行粒子状态逐字节一致；网页版接入 trace 对照（`tools/run_web_oracle.mjs`）。见第 22 篇第七轮、第 26 篇。

第八轮（同日）：液体求解器 `tools/probe_liquid.hpp`（第 27 篇），按固定调度每帧执行一批。关闭液体结果流对固定调度基准：Marisa 第 1–41,471 帧粒子状态逐位一致、脚本 74,622,031 条一致；human-3 第 1–9,003 帧粒子状态逐位一致、脚本 13,274,970 条一致。`_system_sleep` 总是注册；Linux 构建关闭 FMA 合并；`run_recorder.py` 加 `--liquid-frame-sync`/`--liquid-diagnostic-from`，新增 `tools/replay_without_liquid.py`。回归全部通过。网页版在 Chrome 里跑 Marisa 全程，trace 与 Linux 宿主逐字节相同。

第九轮（同日）：用户录了灵梦故事模式。录制时没开固定调度的 reimu-1 在有水之后回放会与实际操作分开，于是让录制器在录制时也能固定液体调度，重录的 reimu-2 去掉液体结果流回放 1,560/1,560 同步通过。宿主补了注音文字、超过 2 GB 的 trace、未绑定的着色器槽位、`_input_get_asyncstate`、`_input_invalid_period`、`_random_create_generator`，reimu-2 到第 47,770 帧与原版一致（71,449,273 条）；下一处是 `_fileparser_opencsv`。见第 22 篇第九轮。

第十轮（2026-11-27/28）：reimu-2 后半。补了 CSV 解析（`_fileparser_opencsv`）、GIF 资源的竖排高度、tilemap 格子的绘制对象、canvas 的状态方法、`_gameobject_capture_interface`，vspace 句柄改从 0x40000000 起（避免对照把普通整数当句柄）。两处 vspace 的原版行为：新实体的边界不初始化，前两次查询的单向 barrier 读的是堆里的旧内容，每次运行都可能不同，录制器 `--vspace-log` 记下、宿主 `--vspace-memory` 按序使用；摘出四叉树的节点仍然收集候选（64 位下标回绕到低层格子）。另补了候选缓存。宿主跑完整份 reimu-2 与原版全部一致（135,319,540 条，粒子状态逐位一致），网页版的 trace 与 Linux 宿主逐字节相同（网页版内存上限改为 2 GB，浮点转整数改成 x86 的越界结果）。工具：`run_entry_probe.py` 可以并行跑（每次运行自己的存档目录、构建加锁），非 SDL 版宿主和文字检查重新能编译。见第 22 篇第十轮、第 24 篇。

画面对照（2026-11-28）：录制器加了逐帧截图（包装 `D3D11CreateDeviceAndSwapChain`，在 Present 前读后备缓冲），宿主加了同样的截图，`tools/capture_image.py` 比较。原版帧号 f 对应宿主第 f+1 个渲染帧。实现了 `_liquid_plot`：reimu-2 第 5,000 帧不同像素从 218,592 降到 37,935，水块逐像素同形，剩下的是文字、画线和着色器的 ±1。第二轮补了 `canvas.line`、GIF 资源按 Sprite 画（旋转方向）、文字基线（descender + height）、注音粗细 0；关卡标题的画线圆逐像素一致。之后发现文字差的 1 像素来自取整：原版逐个字形按 floor(位置 + x) 画，宿主把整段文字画在小数位置上；按小数部分重新合成后 `SCORE:` 逐像素一致。原版 FreeType 是静态链接的 2.10.4，下载编译对比过，游戏字体的字形与宿主的 2.14.3 相同，不需要换。见第 28 篇。

画面对照第三轮（2026-11-28）：录制器截图改为请求帧之后的第一次 Present，reimu-2 每 600 帧截一张（156 张），宿主一次跑完整局、每帧截 −6..+2，`tools/capture_match.c` 批量找最接近的一帧并写出三联图。开场标志是 24 位 RGB PNG，宿主建的纹理 alpha 读成 0，改为所有 PNG 转 RGBA。注音用 textbox 的第二套样式，字体名"ＭＳ ゴシック"不存在，font_ft 回退到 default.fnt，宿主原来用了正文的字体。plang 的气泡和立绘按 PLangVM 的 prepare（焦点偏移、亮度缓动）和 draw（立绘、9 宫格气泡、黑色轮廓、尾巴、`balloon.fx` 叠纸纹）实现，命令处理里的 DefineImage/SetImage（"_r" 镜像文件）、Balloon 规格、SetFocus（移到最后画）都按原版；对话帧与原版逐像素相同。宿主找纹理槽改为 "Combined" 后的第一个数字（`balloon.fx` 的纹理叫 t0/t1）。tilemap 的 Frameset 图块原版也只画第 0 帧，不用改。剩下的差异见第 28 篇：紫色烟雾等着色器把 float 的位当 int 读，sin 的参数约 10⁸，结果取决于 GPU；标题球体和火球的纹路疑为着色器超越函数的 GPU 精度差，未排除 ripple。

宿主录像（2026-11-28）：`run_entry_probe.py --title --record` 在宿主上玩时记下按键（`input.txt`，录制器 `--input` 的按键脚本格式）和起始存档（`saves/`），并按对照配置运行；原版 `run_recorder.py --input … --saves …` 回放同一份按键得到基准。宿主记下再回放逐条相同，原版回放宿主记下的按键与宿主 trace 一致。按键脚本回放时的前台状态改为由脚本决定（与录制器相同），human-3 仍一致。见第 22 篇。

第十一轮（2026-11-29）：另一台设备在 `autoplay` 分支交回芙兰、村纱两份 Windows 原版 Easy 通关录像和六份宿主录像（含神奈子），全部对照到一致（第 22 篇第十一轮）。改了四处：textbox 富文本命令按建块函数实现（`\S`、`\W`、其他字母吞掉，村纱的台词用 `\S[14]`）；vspace 建树层数循环跑满时的格子单位（原版 116，宿主原来 58）；composition 的屏幕是配置的分辨率而不是客户区（`--resolution`）；内置图片/画线着色器先把顶点颜色钳到 [0,1]（原版 `mov_sat`）。录制器的 `--vspace-queries` 多记候选缓存和接触列表。村纱录像是新的格式 2（`VBND` 块），我们的录制器不读，去掉后在 Proton 下同步检查仍全部通过。截图对照见第 28 篇第四轮。

第十二轮（同日）：录制器的问题——vspace 新实体的边界不初始化，原版回放依赖进程的堆内容，格式 1 的录像在别的机器上可能不同步。录像改为格式 2，`VBND` 块记下这些边界、回放时写回，编码与另一台设备的实现相同（第 25 篇"实体边界"）；它录的村纱回放到第 20,000 帧，6,431 个边界全部写回、同步全部通过。按 `AUTOPLAY.md` 的接口需求补了音乐室、按键设置、暂停后重新开始用到的原生函数（第 22 篇第十二轮），宿主录的三段与原版、网页版都一致。合并了 `autoplay` 分支（agent、宿主录像、芙兰和村纱的 `.rpy`）。

第十三轮（同日）：PLAN 的 C 项。对照里"同一原生函数的一串调用只差顺序"的放宽（长录像里上万串）原因是 lang_squirrel3.1.avs 的新表从 32 个节点开始（0x5dddc40），Squirrel 源码是 4，表在宿主上 rehash 后 `foreach` 的顺序不同。构建时把本地 Squirrel 改为从 32 开始（`run_entry_probe.squirrel_as_original`），16 份录像全部一致且没有换序，`compare --port` 改为默认不放过换序（`--allow-reorder`）。另外截图对照里的水面点状差异和红魔馆门窗轮廓查明是点采样落在纹素边界、液体着色器分段放大了 1/255 的差（第 28 篇第五轮）；PLAN 改为没完成的在前、完成的放到后面。

第十四轮（同日）：PLAN 的绘制、录像 mod 和清理。画布按 D3D 方向画（`glClipControl`）、换四边形对角线都试过，水面点和门窗轮廓的差别不变或更多，记入第 28 篇第五轮。录像 mod：game.exe 的逻辑线程按 `timeGetTime` 定步，回放和 `--input` 运行里只让它读快 N 倍的虚拟时钟（另一个线程会在时间跳变时终止进程，所以不动它），`--speed N` 和回放时按住 Tab 加速、P 暂停，trace 与 1 倍逐条相同；启动器缓存游戏文件的哈希（`th175rec-hashes.txt`，2.5 秒 → 2 毫秒）。删掉了 `WINDOWS-CHECK.md`。见第 25 篇。

第十五轮（2026-11-30）：PLAN 的绘制。录制器加了逐条绘制截图 `--capture-draws F`（每条绘制之后的渲染目标，以及这条绘制的顶点、常量、采样器和输入纹理），宿主 `--trace-frame` 加了算出的四边形和着色器常量。在芙兰的两帧上逐条对照：水面的差别是宿主的错误——composition 只给 0 号采样器槽设过滤方式，着色器的第 2–4 张纹理在原版用 D3D11 的默认采样器（线性、clamp），宿主用了点采样，`liquid0.fx` 折射背景时取的像素不同；改正后这一条从 8,601 个不同像素降到 6 个（差 1）。标题球体是波纹的随机数：dynamictexture 的 CRT rand 按线程保存，`screen.nut` 预热的 128 次 step 在主线程，之后从种子 1 重新开始，宿主改为与脚本的 rand 在同一处重置；reimu-2 第 2,100 帧从 1,164,204 个不同像素降到 4,518（全部差 1）。门窗和旋转小精灵剩下的差别输入逐位相同、不同的像素全部在纹素边界上，归为 GPU 差别。原版把 GIF 的帧竖着拼成一张纹理，宿主试过同样的拼法，但 GL 在纹素边界上取下一格会取到上一帧，截图变差，没有采用。三组截图（芙兰、村纱、reimu-2）没有一张变差，不同像素合计分别少了 36%、33%、39%，完全相同 / 少于 5,000 像素的张数 8/24 → 12/41、19/46 → 20/80、16/45 → 19/99。见第 28 篇第六轮。

第十六轮（2026-11-30）：`autoplay` 分支交来的四份 Windows 原版录像（依神姐妹、神奈子的 Easy 通关，饕餮推进最远的一局和第 8 关练习通关）。原版基准用 `--speed 8` 跑，同步检查全部通过。饕餮两份一开始就与原版一致；依神姐妹第 43,877 帧宿主因对象的 interactive 报错停下——原版的 gameobject.avs 不看回调的结果，报错只打印、对象留下、遍历继续，宿主改为相同；神奈子第 60,031 帧接触顺序不同——录制器加了 setter 和实体层级的诊断记录后查到原版四叉树的格子遍历快照（超过 48 个实体的格子记下遍历结果，移到根格不清除），宿主照此实现。四份录像都与原版逐条一致，粒子状态逐位一致；全部旧录像回归仍一致。网页版逐字节相同。见第 22 篇第十六轮、第 24 篇。

第十七轮（2026-11-30）：PLAN 的绘制，逐条对照差别最大的帧（第 28 篇第七轮）。录制器：`--capture-draws` 可以给多帧，配 `--speed 8` 时在截图前后自动降到 1 倍速（芙兰 33,400 帧截四趟约 100 秒）；输入纹理改取第 0 级 mip（原来带 mip 的纹理读出来全是 0）并写出其余各级；`CreatePixelShader` 被包装，游戏建的像素着色器写成 `ps-NNN.dxbc` / `.asm`，每条绘制记下用的是哪个。宿主 `--trace-frame` 可以给多帧、打印着色器文件名；新工具 `work/draw_match`（`tools/draw_match.c`）把两边逐条配对。找到三处宿主的错误：composition 的 `pushconst` 对整数写整数的位（原来以为都转 float，`int frame` 的烟雾和蒸汽因此一直不对）；从图片文件读进来的纹理在原版带完整的 mip 链，着色器在 1–3 号槽经默认采样器三线性地读（阿空的火球、太阳），宿主按原版的 float32 算法在 CPU 上建 mip 链（Mesa 的 `glGenerateMipmap` 遇到 .5 总是舍去）；点采样正好落在纹素边界上时原版取精确的那一格，宿主内置纹理着色器的坐标往上推 1/1024 纹素（半像素位置的立绘、门窗，第六轮原归为 GPU 差别）。七组截图的不同像素合计 72,739,593 → 2,560,338，每一步都没有一张变差；脚本 trace 的回归全部一致，网页版逐字节相同。GIF 竖条又试了一次，没有好处，未采用。剩下最大的是结局水墨插画的显现（宿主的边缘靠前）和神奈子第 18,900 帧的对话气泡。

第十八轮（2026-11-30）：PLAN 的绘制，剩下的大差异帧（第 28 篇第八轮）。结局水墨插画（`ending_pic.fx`）宿主显现得靠前：着色器把 17×17 个采样累加进没有初始化的 `ave`，原版从 0 开始，SPIRV-Cross 译出的 GLSL 是未定义的值；本地缓存（`probe_shaders.py`）和网页版的着色器编译器都改为一律初始化局部变量为 0，芙兰第 45,900 帧整帧与原版相同。饕餮第 102,300 帧固定（STATIC）气泡里的字：原版按 textbox 的宽、高、对齐放在框里，宿主原来放在框的左上角；`probe_text` 加框高 `box_height`，plang 的 STATIC 气泡设宽、高、对齐，35,370 → 99。神奈子第 18,900 帧逐条截图与宿主相同，那张总览截图是原版渲染线程画到一半的状态；reimu-2 第 92,700 帧是波纹领先。七组截图合计 2,560,338 → 1,873,674，没有一张变差；回归全部一致，网页版逐字节相同。顺带：几个宿主同时重建着色器缓存会读到半写的文件，`run_entry_probe.py` 现在加文件锁。

第十九轮（2026-12-01）：PLAN 的录像 mod（E）：DirectInput 手柄。Linux 上用 `/dev/uinput` 建虚拟手柄（`tools/vpad.c`；`joystick` 模式只出现在 DirectInput 里，普通手柄 Wine 会同时当 XInput），录制器 `--dinput-log` 记下 input.avs 的全部 DirectInput 调用：`IDirectInput8A`，启动时枚举一次游戏控制器并逐台设好格式、协作级别和轴范围，之后每帧 `Acquire`、`Poll`、`GetDeviceState`。新的 `dinput_replay.h`：录制时存每台控制器的 `DIDEVICEINSTANCEA` 和每个方法按调用序号变化的结果（`DINP` 块），回放时枚举录下的控制器并给出按序号回答的假设备，真实控制器不出现。默认固定规则改为 `0xBF`（不再藏 DirectInput），输入脚本运行没给 `--pins` 时仍加 nodinput。验证：回放送出的状态与录制时逐帧逐字节相同，去掉 `DINP` 时没有控制器，脚本 trace 一致；旧录像和输入脚本基准不变。input.avs 只在按键设置分配了 DirectInput 按钮后才交给脚本，脚本层的验证还要一份做过分配的录像。`rectrace.py replay-info` 显示 `DINP`。

第二十轮（2026-12-01）：PLAN 的绘制剩下的部分（第 28 篇第九轮）。神奈子水面气泡（每张 2–3 万像素）是 `liquid1.fx` 把液体画布画在半个像素处，纹素边界的取舍发生在游戏着色器里；第七轮只推了内置着色器的顶点坐标。按缩放比例放宽到游戏着色器会让拿坐标做运算的全屏着色器整行差 1，所以改为在着色器的 0 号纹理取样处推（`probe_gl.hpp` 的 `tie_lookups` 改写 `texture`/`textureLod`，`th175_tie` 只在点采样时非零），内置和游戏着色器一样处理。七组截图 1,873,674 → 1,678,059，237 张变好、2 张各差几十到一百多个像素。原版的 GIF 确实是单列竖条（160×1280 等），第七轮宿主竖条变差的原因另有，未查。饕餮第 8 关第 5,700 帧是旋转精灵离边界极近的采样经 bloom 扩散，归为 GPU 差别。网页版开着绘制 2,000 帧 trace 与原版一致。

第二十一轮（2026-12-01）：`autoplay` 分支 `share/normal-native-20261201/` 的灵梦、魔理沙 Normal 通关录像（第 22 篇第十七轮）。原版基准同步检查全部通过；灵梦直接全部一致（99,928,243 条），魔理沙第 45,714 帧脚本对画布对象 `translate(NaN, NaN)`，原版照样接受，宿主原来要求有限数而报错，改为画布参数只检查是数（vspace 世界尺寸仍要求有限数）后 106,042,943 条全部一致，粒子状态逐位一致。截图两份共 237 张，没有新的大差异。原版截图用 `--speed 8` 配合截图前后自动降速，每份约 6 分钟。

第二十二轮（2026-12-02）：PLAN 的录像 mod（E）：DirectInput 在脚本层验证（第 25 篇"脚本层的验证"）。按键设置存在 `system.dat`（`pad`、`key` 各 8 个键码，`设备 << 8 | 码`）；DirectInput 设备的码与 XInput 同排（0–3 POV、4–15 轴、0x10 + i 按钮 i），第一台是设备 5。存档副本把 pad 分配改到设备 5，`vpad joystick` 在标题画面按 POV 四个方向和按钮 0–3，八个分配都进了 `_vpad1`；回放 2,745,740 条与录制一致、75/75 同步通过，去掉 `DINP` 后在第一次按键的那一帧分开。修了回放的错误：`DI_HR` 宏把参数用了两次，每次 `Acquire`、`Poll`……取走两个调用序号，录制末尾手柄被移除后回放提前走到 `Acquire` 失败，按键全部丢失；第十九轮的录像仍一致。录制器结束时记下每台控制器的调用次数。

同一轮，PLAN 的绘制（A）：GIF 竖条（第 28 篇第十轮）。宿主重做了竖条（第 k 帧 v = f32((k·高 + y) / 总高)），芙兰第 9,300 帧逐条与每帧一张纹理相同，第七轮的变差没有再出现；九组截图里只有灵梦、魔理沙 Normal 的饕餮帧大变（0 → 1–2.6 万像素）。原因是 `_composition_enable_frameset_combine`：读资源时把这个开关交给加载，关着时多帧 GIF 每帧一张纹理；`toutetu.nut` 关着它读饕餮的精灵，饕餮用 `gradation.fx`（按纹理坐标 y 涂黑、渐变），原版的 v 是 0–1。宿主改为开着合并时拼竖条、关着时每帧一张，脚本读到的 GIF 高也按开关。九组截图 1,985,535 → 1,981,476（4 张变好、6 张因边界附近的采样略差），完全相同的张数不变；回归全部一致，网页版开着绘制 3,000 帧与原版一致。

第二十三轮（2026-12-02）：PLAN 的录像覆盖（B）：剛欲な挑戦（第 22 篇第十八轮）。解锁条件是 `savedata.current.ending_count` 里有饕餮；灵梦 Normal 通关录像放到底取存档，副本里补 `toutetu = 1`（`work/oracle/challenge-saves`），宿主用 `story_route.nut` 的 challenge 配置录 15,000 帧（`work/recordings/challenge-1`），原版基准 22,390,720 条一开始就全部一致，网页版逐字节相同，截图 25 张没有新差异，已加入回归。agent 赢不了第一场，之后的流程还没覆盖；agent 回标题后的场景判断改为标题优先。

第二十四轮（2026-12-02）：`autoplay` 分支又交来神奈子、村纱的 Normal 通关录像（81,819 帧、88,257 帧，Windows 原版录，第 22 篇第十九轮）。原版同步检查全部通过；宿主一开始就全部一致（145,243,555 条、129,332,859 条，粒子状态逐位一致），不用改；网页版逐字节相同；截图 136 + 147 张没有新的差异类别。两份已加入回归。

第二十五轮（2026-12-02）：PLAN 的 E，端口宿主的手柄（第 22 篇第二十轮）。按原版 input.avs 还原 XInput 设备（012f3720：码、扳机和摇杆相对静止位置的阈值）和 DirectInput 设备（012f21f0：构造时的调用次序、死区放宽、X 与 Rx 取较大值），`_input_get_activedevice` 不再固定为 0；内核在第 0 帧、脚本之前就跑一次输入更新，宿主补上（键盘精确回放的 carried 从 1 变为 0）。回放读 `PAD`/`PAD1`–`PAD3` 行和 `DIDEV`/`DI` 行（`rectrace.py input --dinput`、`replay-input`），实时运行读 SDL 手柄。新录 xpad-menus、xpad-assign（输入脚本里的 XInput 状态，`tools/pad_script.py`）、dinp-axes（虚拟摇杆实录），连同第 25 篇的 DirectInput 按键设置录像，四份都与原版逐条一致，网页版逐字节相同。回归：全部 26 份录像和 human-3 仍与原版一致。

第二十六轮（2026-12-02）：PLAN 的 A，点采样的舍入（第 28 篇第十一轮）。神奈子 Normal 第 14,100 帧逐条对照，最先不同的是一张旋转的魔法阵，顶点与原版逐位相同；用乘法混合的那条逐像素反推原版取的纹素，原版偏离精确取整的全是往后取一格，拟合出原版的采样器（DXVK、这块 Intel 显卡）把纹素坐标舍入到 1/256 纹素再取整（2,536 个靠近边界的采样里只有 22 个对不上，第九轮的 1/1024 推移对不上 77 个）。宿主 0 号纹理的点采样改为同样舍入后取纹素中心。三角形列表加 first provoking、顶点吸附到 1/256 像素都试过，没有作用。十二组截图 2,531,574 → 758,718 个像素，完全相同 288 → 471 张，965 张变好、4 张略差（原来写成 1,065，数错了）。网页版带绘制跑 4,800 帧正常。

第二十七轮（2026-12-02）：PLAN 的 A，文字逐字绘制（第 28 篇第十二轮）。第十一轮归为截图时机的结局画面其实是确定的差别：依神姐妹第 92,100 帧是静止画面，相邻每个宿主帧都差同样的 2,925 个像素，全在台词描边的外缘。逐条对照：原版把每个字单独画成一个四边形，从 512×512 的字形图集取样，`font_border.fx` 描边只看这一格，重叠处各字依次混合；宿主对拼成一张的整段文字算一次描边，相邻字的描边重叠处就不同。格子的规则是（advance + 2 × 边距）×（cell height + 2 × 边距），字形贴在（边距，边距），放在墨迹位置减边距处，边距是 `texutre_margin`；36 个字全部对上。宿主改为排字时生成逐字格子和图集，按原版次序每个字画一个四边形（`probe_text.hpp` 的 `build_cells`，`probe_canvas.hpp`）。十二组截图 758,718 → 522,369 个像素，完全相同 471 → 476 张，89 张变好、没有变差；结局台词每张降到 1,900 像素以下。剩下的主要是 FreeType 原始灰度差 1（原版图集 30,392 个纹素里 8 个差一档；原版 FreeType 版本未知）。网页版带绘制跑 4,800 帧正常。

第二十八轮（2026-12-02）：PLAN 的 A，FreeType 2.10.4 和两张时机截图（第 28 篇第十三轮）。第二轮就从版本号查到原版静态链接 FreeType 2.10.4，当时试过的字号与系统的 2.14.3 相同，没有换；第十二轮剩下的字形纹素差一档正是这个。下载 2.7.1–2.13.2 八个版本的源码对原版图集（源汉宋体 Bold 19 号 36 个字），只有 2.10.4 逐纹素相同（2.10.0 差 318 个，2.11.1 起差 8 个）。新增 `tools/prepare_freetype.py`（固定校验和取官方源码），Linux 宿主和网页版都从源码编 2.10.4（默认模块和选项；网页版不再用 Emscripten 的 port，FreeType 的目标文件要加 `-fwasm-exceptions`）。十二组截图 522,369 → 495,360 个像素，完全相同 476 → 613 张，196 张变好、没有变差，结局台词逐像素相同。芙兰第 33,300 帧和挑战第 8,100 帧用原版逐条截图查了：原版自己那一趟与宿主只差 9 个像素，整帧截图里的差别是截图时机（混了两帧的状态）。回归：全部 27 份录像和 human-3 仍与原版一致。网页版带绘制 4,800 帧与宿主逐字节相同；menus-2 与原版逐条一致（`work/port/ap-menus-2/trace.bin` 是表初始大小修正之前的旧文件，不能拿来比）。

第二十九轮（2026-12-02）：PLAN 的 A，`atan2` 按 fxc 展开，三张截图查明（第 28 篇第十四轮）。标题球体那一帧在六组截图里都正好差 2,862 个像素（全部只差 1），来自 `sphere.fx`：原版的 `.fx` 由 graphics_dx11 经 d3dx11_43 交给微软原生的 d3dcompiler_43 编译，`atan2` 被展开成固定的多项式，宿主的 `atan` 是驱动实现，最后一位不同，线性取样就成了零散的 ±1。照原版反汇编手写换进去 2,862 → 27，只换 `atan` → 18。宿主编译片段着色器前把两个参数的 `atan` 换成按 fxc 指令顺序写的 `th175_atan2`（`probe_gl.hpp` 的 `fxc_intrinsics`）。十二组截图 495,360 → 457,974 个像素，完全相同 613 → 618 张，28 张变好、没有变差。饕餮最远一局第 107,100 帧的横线是液体那一条的 ±1（换运算次序、用 fma 都不变），神奈子 Normal 第 72,300 帧是截图时机（原版自己那一趟与宿主只差 81 个像素）。新增 `tools/draw_best.c`：对原版每一条在宿主所有同尺寸的命令图里找最接近的，`draw_match` 只往前找、在画布多的帧上会配错。网页版带绘制 4,800 帧正常。

录像 mod（同日，单独会话）：录制器做成给玩家用的录像 mod（第 25 篇）。`.th175r` 录像带游戏版本哈希、起始存档（内嵌副本）和固定规则，内容是按键、XInput 四个槽位、窗口焦点、结果流（新增显示器尺寸、窗口模式等机器状态）和每 60 帧一个同步哈希，human-3 只有 8,781 字节。`th175rec.exe` 可以直接在 Windows 上用：不带参数是录制，拖入录像是回放，回放用录像里的存档副本，不碰玩家存档；不带参数且设置了 `TH175REC_DIR` 时保持第 21 篇的环境变量接口。human-3 转换后回放两次，12,591,197 条与原录像一致，150/150 同步检查通过；不写 trace 录的录像，带 trace 回放两次也一致。尚未在 Windows 本机运行。


第三十轮（2026-12-03）：`autoplay` 分支交来依神姐妹 Normal 通关录像（83,182 帧，Windows 原版录，第 22 篇第二十一轮）。原版同步检查 1,386 次全部通过；宿主一开始就全部一致（133,504,169 条，粒子状态逐位一致），不用改；网页版逐字节相同；截图 139 张（完全相同 62 张，合计 6,561 个像素）没有新的差异类别。已加入回归和截图组（`regress_all.sh`、`cap_all12.sh`）。

第三十一轮（2026-12-03）：PLAN 的 A，DXVK 的 sincos 和三处运算融合（第 28 篇第十五轮）。新增菜单截图组（`work/autoplay-in/cap_ui.sh`，宿主录的十份录像每 150 帧一张），没有新的差异类别：大的几张是标题背景的波纹领先和原版一次偶然截到的旧画面。水里横贯画面的 ±1 查明是原版所在的 DXVK 把 DXBC 的 `sincos` 换成自己的近似（`dxvk.lowerSinCos`，录制器传 `DXVK_SHADER_DUMP_PATH` 导出 SPIR-V 看到的），宿主编译片段着色器前把 `sin`/`cos` 换成同样的运算（`probe_gl.hpp` 的 `th175_sincos`，桌面 GL 用 `precise` 和 `fma`）；液体折射坐标、steam_fluctuation、三个波纹着色器的运算融合按 DXVK 的 SPIR-V 逐字改写（fxc 选哪个乘积做 mad 没法从文本推出，只改核对过的）。饕餮第 107,100 帧逐条对照 3,114 → 9 个像素。十三组截图 464,535 → 393,300，完全相同 680 → 937 张，571 张变好、1 张变差（村纱 Normal 第 23,700 帧，点采样门槛被 bloom 扩散）；菜单组 1,327,887 → 1,313,478。依神姐妹 Normal 第 14,700、23,700 帧原来按形态归为液体 ±1，现在分别是 sincos 和运算融合，改后 18 和 0（第 22 篇第二十一轮已更正）。网页版带绘制 4,800 帧与宿主逐字节相同；只改了着色器，没有重跑回归。

同日之后（2026-12-04）：音乐室右下角的频谱块在宿主上几乎不动。原版的分析在流式解码回调 08d92e60 里，每块是一次 `ov_read` 的输出（一个 Vorbis 包，常见 1,024 帧，按文件采样率），宿主原来固定用 8,192 帧，值小得多。宿主改为按原版的块重算（`probe_audio.hpp` 的 `freq_amount`，第 22 篇表 62 条），原版不固定 audio 的一次运行（`run_recorder.py --pins 7f`）截图对照，块的高低和起落已相近；块的确切位置取决于原版音频线程的时机，对不上。对照运行仍固定为 −100，musicroom-1 与原版逐条一致；宿主检查 58 项通过（加了一项有 BGM 时表非零）。
录下来玩的时候（`--record`）音乐室仍不画频谱：对照配置把它固定为 −100。现在录制时宿主用自己算的值，并写成按键脚本的 `S` 行交给原版回放（第 22 篇"在宿主上录"），音乐室录 3,600 帧与原版逐条一致。用全解锁的存档副本（`work/play-saves`，三个槽位补齐结局，饕餮和挑战解锁）真人录了一局 36,246 帧（`work/recordings/play-1`），原版回放与宿主 57,436,770 条全部一致，粒子状态逐位一致。

第三十二轮（2026-12-04）：对照 eagler-touhou 的 `docs/adaptation/reconstruction.md`（启动器验收标准）补底层两处。一是桌面原来用 SDL 的桌面 OpenGL 渲染器，拿到的是旧式兼容上下文，不符合"SDL3 + GLES 3"，现在桌面和网页一样走 SDL 的 GLES 渲染器（`SDL_HINT_RENDER_DRIVER` 为 `opengles2`），桌面请求 OpenGL ES 3.2 上下文（Mesa iris），着色器改为 `#version 320 es`，sincos 和运算融合照旧用 `precise` 和 `fma`（ESSL 3.20 自带）；`probe_gl.hpp` 用 `TH175_GLES` 标出两端共用的部分，`__EMSCRIPTEN__` 只留给 WebGL 2 缺的东西。二是网页版的声音原来绕过 SDL 走单独的 Web Audio 桥（`probe_audio_web.hpp`），现在删掉，和桌面一样由 SDL3 的音频设备播放宿主自己的混音。十三组截图 393,300 → 393,300（完全相同 937 张，逐张不变），菜单组不变；全部 28 份录像回归逐条一致，human-3 12,591,449 条一致；网页版 musicroom 只跑脚本和带绘制都与宿主逐字节相同，依神姐妹 Normal 逐字节相同，浏览器检查音频在播（RMS 0.0843），内存峰值 661 MiB。交付记录要的版本：桌面 SDL 3.4.16（32 位，`work/vendor/sdl3-32`；本轮原写成 3.4.20，第三十三轮更正）+ OpenGL ES 3.2，网页 Emscripten 的 SDL3 3.4.2 + WebGL 2。验收门槛里还没做到的（验收项清单、每项 5 份未见原版录像、正常入口直接播录像、逐帧画面对照）记在 PLAN 的 G。

第三十三轮（2026-12-04）：PLAN 的 G，启动器验收的三项落地（第 30 篇）。一是**直接播放**：宿主 `run_entry_probe.py --play 录像.th175r` 直接读录像 mod 的文件（`tools/probe_replay.hpp`），核对游戏版本、起始存档写到 `<user-data>/playback/`、按键/手柄/DirectInput/结果流/`VBND` 按 th175rec.exe 的回放规则送回，不再先转换成按键脚本和 vspace 记录；11 份 Windows 原版录像直接播放，与原版基准逐条一致（条数与转换后回放相同），坏文件、版本不同、存档被改、只有存档哈希的录像都在启动前拒绝。二是**逐帧画面**：原版的画面本来就不逐帧确定（game.exe `AVS::GameLoop` 的逻辑线程拿着互斥锁按定时器跑帧，落后时连跑几帧，渲染线程画最近发布的内容），录制器新增 `--render-sync`：逻辑帧结束后停住逻辑线程的 `timeGetTime`，直到画这一帧的那一趟 Present 返回，于是每个逻辑帧恰好画一次（停住的时间不计入；帧内最多走 17 ms、帧间每次读最多走 12 ms，防止定时器一次到点两帧；放开要等 Present 返回，否则偶尔漏掉唤醒）；`--frame-hashes` 记下每帧的哈希（读回用流式读取，5 ms），宿主 `--frame-hashes` 同算法，`tools/frame_hashes.py compare` 逐帧比较。原版开渲染同步后多次运行（1 倍、8 倍、带截图）逐帧相同，同步检查全部通过（饕餮第 8 关 382/382）。饕餮第 8 关全程：原版画 22,932 帧（启动的第 1–10、12–16 帧原版本来不画），宿主 11,289 帧相同、11,643 帧不同，第一处是第 11 帧。三是**验收项**：机体 7、难度 4（标题的 difficulty 图第四格是"??????"）、模式 3（故事、关卡练习、「強欲な挑戦」）；PLAN 原来写的"选人界面的液体类型选择"是绘制用的 `select_liquid_type`，不是玩家选项。另：上一轮把桌面 SDL 写成 3.4.20，实际是 3.4.16（已更正）；上一轮改成 GLES 渲染器后桌面总是请求 OpenGL 窗口，宿主检查在 dummy 视频驱动下失败（`test_entry_probe.py` 未重跑），现在只在渲染器是 `opengles2` 时请求，58 项通过。网页版编译通过；Playwright 不在本机，浏览器检查没有重跑。

第三十四轮（2026-12-04）：PLAN 的 A，用逐帧哈希修绘制（第 28 篇第十六轮）。饕餮第 8 关原来 11,643 帧不同，抽 48 帧截图，多数只差 640×360 画布上一两个像素，落在旋转的点采样魔法阵里；逐条对照发现是宿主在纹素边界前多取了一格。把顶点吸附到 1/256 像素后再算精确坐标，门槛附近的采样分得很清楚：原版的采样器先把归一化坐标截断到 22 位小数，再乘纹理尺寸、舍入到 1/256 纹素、取整（两帧 564 个门槛附近的采样一个不错；第十一轮的"舍入到 1/256"错 4 个）。宿主 `th175_point1` 照此用整数算（float 乘积在门槛附近不够精确）。饕餮第 8 关相同 11,289 → 21,935 帧（共 22,932），没有一帧变差；剩下 997 帧抽查全是 ±1（着色器最后一位），另有关卡标题线段圆的光栅化、第 14,614 帧光柱（原版第一次画一个早就载入、从没画过的精灵时这一帧不画，原因未查明）两类。期间排除了插值上的几种猜测（w 由 uniform 给出、三角形列表、provoking vertex、放大视口），宿主结果逐位不变。录制器：渲染同步下 `--capture` 按这一趟画的帧命名（启动时逻辑帧会超前），`--capture-draws F` 截第 F 帧本身；截图帧数上限 32 → 256。PLAN 原来"判断为不改"的波纹领先在渲染同步下不存在了。灵梦 Normal、神奈子 Normal 全程也跑了一遍：宿主 71,903 / 73,329、80,044 / 81,798 帧相同（98.1%、97.9%）。宿主 `--frame-hashes` 的读回改成异步（两个 pixel pack buffer 轮换），约 35 → 170 帧/秒，哈希与同步读回逐帧相同。

第三十五轮（2026-12-06）：PLAN 的 G，录验收样本（第 30 篇"样本"）。难度只有三档：`title.nut` 的 `update_menu1` 让 `difficulty` 在 −1、0、1 之间循环、没有解锁条件，`difficulty.png` 第四格的"??????"在 1.00 版选不到（原来列成四档，已更正）。录法沿用 autoplay 分支交 Windows 原版录像的那条路：宿主上跑 agent 得到按键脚本，再让原版按脚本跑一遍、由录制器写出原版录像。新增 `tools/autoplay/gate_route.nut`（标题 → STORY MODE → 指定难度 → 角色 → 故事开头/练习某关/挑战，打法沿用 `story_route.nut`，按种子改节奏）和 `tools/gate_record.py`（35 份计划：每个机体 3 份故事 E/N/H、1 份练习、1 份挑战，芙兰没有开放的练习关换成第 4 份故事；登记表 `work/gate/registry.json`）。录制器在液体固定调度下不再录液体结果，并在录像 INFO 设 `RF_LIQUID_SYNC`（0x10），回放带这个标志的录像时自动打开固定调度，于是原版的正常入口就是 `th175rec.exe 录像.th175r`；一份不登记的试录验证了原版不加参数回放 100/100 同步、宿主 `--play` 与它 5,624,165 条一致。新增 `tools/gate_run.py`：冻结候选（提交 SHA，脏树拒绝；宿主二进制、录制器哈希），按登记顺序逐份跑原版（渲染同步、逐帧哈希、完整 trace）和宿主（`--play`），trace 逐条、画面逐帧比较，每份写报告和 summary.json。35 份都录完（每份约 90 秒），都到了计划中的难度、角色和关卡；覆盖每个机体 5 份，Easy 12、Normal 13、Hard 10，故事 22、练习 6、挑战 7；SHA-256 列在第 30 篇。`gate_run.py` 在一份不登记的试录上试跑：逻辑 5,624,165 条一致，画面 5,532 / 5,983 帧相同（第一处第 11 帧），不通过。这批样本封存不跑：画面还有 ±1 的帧，一轮不通过整批就作废。

第三十六轮（2026-12-08—10）：PLAN 的 A，13 份回归录像的画面逐帧和原版相同（第 28 篇第十七至二十轮，第 30 篇"渲染同步"）。着色器改为直接用 DXVK 为原版生成的那一份（录制器设 `DXVK_SHADER_DUMP_PATH`，`tools/dxvk_shaders.py` 把 SPIR-V 转成宿主的 GLSL，`precise` 照 DXVK 的语义加上；文件由用户自己的游戏生成，只放在 `work/`，只用于桌面）。线段按 DXVK 的主轴平行四边形在 CPU 上选像素，端点精确值截断成 float、按 1/256 舍入取偶。composition Sprite 的 prepare 先复制上一次的几何再算新的，所以每个 Sprite 第一次画没有面积：脚本 sprite、字形（按字形缓存的键）、GIF 关键帧（FramePointer 已 prepare 或被画布裁剪的除外）、地图 chip（`layer.plot`、`canvas.plot(chip)`、Layer.Draw 三条路径共用一个标记）。画布原点按原版的次序在 draw 里减。`\C` 是替换文字颜色，不是相乘。液体密度的冻结阈值是常量池里的 0x3ffae147（比 1.96f 小一个 ulp）。`set_clippingarea` 是画布的裁剪矩形（第 9 类命令，消费时交给 graphics，宿主开 GL 裁剪）。录制器的渲染同步：一帧的逻辑里时钟最多走 4 ms、两帧之间只有定时器自己的读走时钟、时钟最多到下一帧到点后 4 ms（从定时器对象算），原来偶尔漏一帧或一帧画两次；帧号跳过或被抢跑时把线程事件写进 recorder.log。结果：13 份基准按最后的录制器全部重录（`work/oracle/rerecord2.sh`、`rerecord3.sh`，共 986,995 帧，没有超时、跳帧和抢跑），宿主重跑（`host_hashes.sh r23`）与它们从第 11 帧到最后没有一帧不同（共 986,788 帧，原版只缺启动的第 12–17 帧）。检查脚本：着色器的检查改用 `opengles2` 渲染器，画布 API 的 sprite 用例、图块 API 的三个绘制用例画两次（第一次本来就不画），字形 `\C` 的用例按替换算；八组检查（canvas、tilemap、gameobject、shader、text、finder、vspace、ripple）全部通过。网页版检查这一轮没有跑（第三十八轮补上）。

第三十七轮（2026-12-11）：PLAN 的 G，启动器验收通过（第 30 篇"验收结果"）。冻结候选 `fcc49e2`（工作区干净，宿主和录制器的 SHA-256 记在 `work/gate/run-fcc49e2/candidate.json`），`tools/gate_run.py work/gate/registry.json work/gate/run-fcc49e2` 按登记顺序跑 35 份封存的原版录像，原版和宿主都从正常入口直接播放：35 份全部通过，脚本 454,455,580 条逐条一致，画面 380,453 帧逐帧相同，原版同步检查 6,350 个全过、渲染同步没有超时和跳帧，每个机体、难度、模式都够 5 份。用时 4 小时 40 分。（之前重录基准时电脑休眠过两次，进程只是被冻结，醒后接着跑，跨过休眠的那份基准照样完整；录制器的时钟由它自己控制。）这批样本已用过，之后只当回归样本。剩下：网页版页面选录像文件、移进启动器时登记构建。

第三十八轮（2026-12-11）：PLAN 的 G，网页的页面能选录像文件播放（第 30 篇"直接播放"）。`web/index.html` 加"播放录像（可选）"；`web/shell.mjs` 读录像的 `INFO`、`GAME`，播放前像 th175rec.exe 那样核对三个游戏文件的大小和 SHA-256（选了原版文件的在 worker 里分块算，`web/packages.mjs` 的 `Sha256`；本机准备资源的构建由 `build_web_probe.py --game-dir` 记在 `runtime-config.json`），不一致就在加载前拒绝、可以重选；通过后以 `--play /replay.th175r` 启动，显示播放进度，宿主的 `REPLAY_ERROR` 显示在状态栏。`run_web_oracle.mjs --play` 经页面的选择框播放并录 trace；新增 `tools/test_web_replay.mjs`（版本不对、文件损坏、正常播放）。35 份验收样本在无头 Chromium 里的 trace 与桌面宿主逐字节相同（381,000 帧）。画面没有在网页上比（浏览器帧循环不写逐帧哈希，着色器仍是自己的翻译）。另：第十八轮的线段代码用了 `std::llabs` 没包含 `<cstdlib>`，网页的 canvas 检查从那以后编不过（主程序有 `-include cmath` 不受影响），已补；`test_web_probe.mjs` 的标题 BGM 检查从第三十二轮改走 SDL 音频后一直读到 0：AnalyserNode 挂在 SDL 的 ScriptProcessorNode 上、没有通到输出端，Chrome 不拉它，改为在节点的回调里读输出缓冲（RMS 0.083），整套网页检查通过（WebGL 像素、导入 6,212 项、44 个着色器、标题、BGM、按键、故事选人、存档重载）。第三十三轮和第三十六轮写的"本机没有 Playwright"不对：`work/vendor/web-toolchain` 里有 playwright-core（2026-11-27 起），浏览器用 `~/.cache/ms-playwright/chromium-1243`。

第三十九轮（2026-12-11）：PLAN 的 G，网页的画面逐帧和原版比（第 30 篇"网页的画面"）。浏览器帧循环 `browser_frame` 在每个 tick 画完、提交之前写 `--frame-hashes`（编号同桌面），也支持 `--capture-frames`/`--capture-dir`；`run_web_oracle.mjs` 加 `--frame-hashes`、`--capture-*`、`--shaders`。页面自己翻译的着色器只有约一半的帧相同（`marisa-practice` 4,622 / 8,983）。`dxvk_shaders.py build` 另写 DXVK 那份着色器的 WebGL 2 版本（`*.webgl.frag`、`cache.webgl.tsv`）：SPIRV-Cross `--force-temporary` 让每个运算一条语句，float 临时值过 `th175_x`（与从不设置的 uniform 异或，挡住融合和改写），`fma` 换成 `th175_fma`（新 `tools/probe_gl_exact.hpp`：整数算的单次舍入 fma，冲零，直线代码）；桌面的 `.dxvk.frag` 一字不变。新 `tools/test_gl_exact.cpp`（64 位，系统 EGL/GLES，无表面上下文）：本机 GPU 的 fma 就是冲零的 `fmaf`，`th175_fma` 与它在 629 万组操作数上逐位相同；本机 Mesa 不融合不带 precise 的 `a*b+c`。第一版 `th175_fma` 带分支，bloom 着色器编译 9.9 秒、网页开头停一分多钟，改直线代码后 1.9 秒、开头约多 6 秒。网页上页面自己翻译的 `th175_sincos` 也改用 `th175_x`/`th175_fma`（4,628 帧相同）。结果：35 份验收样本在无头 Chromium 里经页面播放、用 WebGL 2 版本的 DXVK 着色器，从第 1 帧到最后共 380,965 帧与验收时桌面宿主（原版画的帧上与原版相同）逐帧相同（`work/web-pic/run_all.sh`，1 小时 57 分）；直线版 fma 重跑 `marisa-practice` 仍全部相同。`test_web_probe.mjs --story` 和 `test_web_replay.mjs` 通过；`test_web_probe.mjs --tutorial` 的里程碑还期望停在 `_liquid_generate_static`（早已实现），是过时的检查，这一轮没改。页面还没有导入 DXVK 着色器的入口（PLAN 的 G）。

第四十轮（2026-12-11）：PLAN 的 G，网页页面导入原版着色器（第 30 篇"网页的画面"）。`dxvk_shaders.py build` 写 `work/dxvk-shaders/th175-shaders.json`（`th175/dxvk-shaders-webgl/1`：44 个着色器的键、`.fx` 路径、生成时 `.fx` 原文的 SHA-256、WebGL 2 源码，175 KB），不再写 `cache.webgl.tsv`。`web/index.html` 加"原版着色器（可选）"；`web/shell.mjs` 读包、核对格式，开始前让 worker 只解出包里的几个 `.fx` 核对 SHA-256（`web/packages.mjs` 的 `shaderSourceProblem`，worker 的 `check-shaders`），对不上就在加载前拒绝、可以重选；通过后写到 `/original-shaders/`，加 `--shader-map /original-shaders.tsv`，状态栏注明"（原版着色器 44 个）"。`run_web_oracle.mjs --shaders` 改为在这个选择框里选包。新增 `tools/test_web_original_shaders.mjs`（原文哈希不同被拒绝、不是这种包被拒绝、正常的包被采用：映射 44 行、页面自己翻译 0 个）。经选择框跑故事、练习、挑战各一份，29,997 帧与桌面宿主逐帧相同；`test_web_replay.mjs`、`test_web_probe.mjs --story` 通过。

第四十一轮（2026-12-11）：PLAN 的 G，接进 eagler-touhou 启动器（第 30 篇"接入启动器"）。本仓库加 MIT 许可（`LICENSE`），README 按现状重写，新增 `docs/DEVELOPMENT.md`。`web/th175.html`、`web/eagler-shell.mjs` 按启动器的 `eagler-touhou/1` 协议运行：玩家的三个原版文件作为资源交进来，启动时在 worker 里解包；宿主加 `th175_pause`、`th175_mute_bgm`（音乐选"无"时只从输出里去掉 BGM，脚本照常播放）。`tools/build-eagler.mjs` 是启动器的构建入口，`tools/test_web_eagler.mjs` 用同源父页面按协议驱动它。启动器那边在 lograss fork 的分支 `feat/th175` 上：子树、作品登记、导入分支、开发服务器条目、封面、迁移记录、适配表、验收记录。在真实前端里跑通后又修了四处：触摸命令不再当错误；画布框固定为 16:9；解包时发 `transfer`；`TH175_VENDOR` 在仓库外时，网页构建给依赖源码的命名改为相对于 vendor 目录。BUILD-01～06 已验证；没过的 5 项共享检查和封面编码列在 PLAN 的 G。PLAN 的 E 剩下的三条归为已知限制。
