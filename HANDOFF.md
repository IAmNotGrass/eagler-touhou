# th175 東方剛欲異聞 移植 · 交接文档

整理日期：2026-11-24。本文汇总上一个会话的全部结论、工具、踩过的坑和下一步，接手的 agent 读完这一份就能继续。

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

这是本地 git 仓库，**没有设远程，也不要推送**，因为工作过程中会产生原版受版权保护的内容。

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
    ├── modules-title/      ← 拼回的 21 个 PE：game.exe 加 20 个 .avs 插件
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

- 游戏逻辑在 **`.nut` 源文件**里。入口链：`lib/script/boot.nut` → `data/script/main.nut`。
- 内存中出现过的路径：`data/script/init/000_const.nut`、`010_lib.nut`、`020_input.nut`、`100_scene.nut`、`200_font.nut`、`200_sound.nut`；`lib/script/component/{asset,gameobject,resource_pool,scene,world,window_manager}.nut`；`data/script/scene/battle_stage.nut`、`data/script/lib/story.nut`、`data/script/init_gameobject.nut`、`init_resource.nut`。还有 bullet_pool、camera、camera_v2、enemy、item、cutin、pause、ending、musicroom、keyconfig、achievement、freebattle 等。
- 加载日志形如 `boot.nut ...OK`；脚本之间用 `::_exec("lib/script/boot.nut")` 互相引入。
- 标题画面时内存里**找不到源码文本**，编译后已释放，要拿源码只能解开 cga/cgb。

## 6. 推荐的移植路线

**跑原版脚本，重写引擎层**，不去反编译重写全部游戏逻辑：

- 把 Squirrel **3.1** 编译成 WASM。它是开源的，版本必须对上。
- 重写各 `.avs` 插件暴露给脚本的原生 API：画面、声音、输入、文件、gameobject、liquid 等。
- 原版脚本和资源由玩家本地提供，运行时读取。
- 先照仓库其他作品的 `portable` 目录做 Linux SDL 原型，再上 emscripten。
- DX11 着色器要改写成 WebGL2 的 GLSL ES。
- 难点：`liquid.avs` 水体模拟的确定性还原、`lang_cgs` / `plang` 两种语言层的作用、图形插件里嵌的内容。

## 7. 下一步

- [x] **第 1 步**：运行时 dump，拿到解密后的引擎模块，摸清插件结构。
- [ ] **第 2 步**：逆出 cga/cgb 格式。
  - 装 Ghidra。本机目前只有 objdump，安装要 sudo，由用户执行 `sudo pacman -S ghidra`；上个会话结束时用户还没装。
  - 用 `analyzeHeadless` 分析 `work/modules-title/00400000_game.exe`。线索：rdata 里引用 `data.cga` / `data.cgb` 的位置，附近有 `file I/O factory not found`；内核导出了 `AVS::ThreadFactory` 这类工厂类。也要看 `fileparser_sq.avs`。
  - 备用方案：在运行中的进程里找已解密的文件缓冲区，或者对比读文件前后的内存，辅助确认算法。
  - 产出：`tools/` 下的解包器，解到 `work/extract/`；确认脚本是明文还是另有一层编码，以及图片、动画、音频的格式。
- [ ] **第 3 步**：在 `lang_squirrel3.1.avs` 和各插件里找原生函数注册（`sq_newclosure` 加 `sq_newslot` / `sq_pushstring` 的调用模式，以及 `AVS::ABI::SquirrelAPI` 的虚表），列出完整的 API 清单。
- [ ] **第 4 步**：Linux SDL 原型，做到"加载原版脚本 → 显示标题画面"。
- [ ] **第 5 步**：进 eagler-touhou：建 `ports/th175/`，完成三处登记，生成适配表，按清单逐项做。

## 8. 交接时的状态

- 上个会话启动的游戏**还在运行**：dump.py 的 PID 是 67358，真正的游戏进程是 67449，看门狗是 67454。用户关掉游戏后 dump.py 会自己退出。下次需要 dump 时重新执行 `python3 -I tools/dump.py`。
- dump 里的地址只对这次运行有效。插件基址看起来是固定的，但不保证每次都一样，以 `regions.tsv` 为准。

## 9. 附：同一会话里的另一个问题（eagler-touhou 能否导出原版可播的 Replay）

结论：**能，但有条件，而且没人验证过**（按 `origin/main` `cbf99745e` 核对）。

- 设计目标写在 README 里：原版格式能表达的输入，要和原版互通；表达不了的输入用扩展数据。验收项是 `docs/adaptation/storage.md` 的 REPLAY-02。
- 只用键盘或手柄打的单人普通版录像，存成原版 `.rpy`。th06/th07 见 `ports/th06/src/ReplayExtension.cpp` 的 `ResolveSavePath` / `AppendRecording`；th11/th13/th14/th15/th17 按 `uses_touch()` 在 `.rpy` 和 `.rpyx` 之间选；th12 只存 `.rpy`；th08 可能在 `.rpy` 后附加 thprac 的 `USER/PRAC` 块，只在高级练习模式下。
- 用了触控（`THMOTION` 等尾部扩展）、th09 开了本地优先（`T9CHARGE/1`），或者多人录像，原版都播不了。th12 的多人录像叫 `th12_mp_NN.rpy`，扩展名是 `.rpy` 但同样不行。
- th01–th05 的原版本身没有录像功能。
- 所有作品 `ADAPTATION.md` 里的 REPLAY-02 都是"待核对"，没人记录过"导出的 `.rpy` 放进原版 exe 播完"的测试。
