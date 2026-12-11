# 01 · 引擎结构（运行时 dump）

Steam 版 buildid 10625938，Proton Experimental。

## 进程

- `game.exe` 启动后再以 `game.exe <数字>` 拉起自己的子进程。
- 真正的游戏在**外层** `./game.exe` 进程里，约 530 MiB 可读内存。
- 子进程只有约 38 MiB，没有加载引擎模块，像看门狗。
- 引擎用 WINTRUST 检查系统 DLL 签名。Wine 下全部报 `is untrust`，只是警告，不拦截。
- `game.exe.log` 是引擎自己写的日志。

## 读取内存

- `kernel.yama.ptrace_scope = 1`：只有祖先进程能读 `/proc/<pid>/mem`。
- Wine 创建进程会双重 fork，game.exe 会被重新挂到 `systemd --user` 下。
- `tools/dump.py` 先设 `PR_SET_CHILD_SUBREAPER`，再通过 `tools/launch.sh` 启动游戏。运行中 `touch work/dump.request` 触发一次 dump。
- `tools/modules.py` 把手动映射的 PE 拼回完整映像，节表改成内存布局，Ghidra 可以直接加载。现扫描区域内所有页对齐 PE 头；同权限映射可能合并，不能只看区域起点。`work/modules-complete/` 找回 22 个 PE（含 exe），旧 21 个结果保持逐字节相同。

## AVS 插件

`game.exe`（0x400000，832K）是内核。其余功能都是外壳在内存中解密、手动映射的 `.avs` 插件，统一导出 `avs_initialize_instance` / `avs_release_instance`，部分还导出 `avs_interactive`、`avs_pre_interactive`、`avs_post_interactive`、`avs_pre_render`、`avs_render`、`avs_post_render`。

| 模块 | 大小 | 依赖 / 作用 |
| --- | --- | --- |
| lang_squirrel3.1.avs | 780K | Squirrel 3.1 stable；`AVS::ABI::SquirrelAPI` / `SquirrelUtil` |
| fileparser_sq.avs | 1124K | 数据文件解析，有一段 RWX 节 |
| lang_cgs.avs | 152K | CGS 语言或编译器，日志 `CGS: Compiler: type missmatch` |
| plang.avs | 172K | 另一种语言层，有 post_render |
| graphics_dx11.avs | 44724K | d3d11、d3dx11_43、dxgi |
| audio_xa2.avs | 364K | XAudio2 |
| input.avs | 136K | DINPUT8、XINPUT1_3 |
| keybuffer.avs | 88K | IMM32 文字输入 |
| gameobject.avs | 140K | 游戏对象 |
| vspace.avs | 512K | 场景空间 |
| composition.avs | 276K | 合成，带 pre_render / render |
| tilemap.avs | 152K | 地图 |
| dynamictexture.avs | 112K | 动态波纹纹理；基址 013a0000，旧提取器漏掉，见 notes/09 |
| dynamicshape.avs | 112K | 动态形状 |
| liquid.avs | 1032K | 水体模拟 |
| random.avs | 92K | 随机数 |
| regex.avs | 184K | 正则 |
| system.avs | 224K | 系统 |
| font_ft.avs | 768K | FreeType |
| transcoder_icu.avs | 904K | ICU 71 |
| steam_api.avs | 104K | steam_api.dll |

## 脚本

- 解包后已确认 `.nut` 是 Squirrel 3.1 序列化字节码，另有 `.pnut` 明文常量定义。路径包括：`lib/script/boot.nut` → `data/script/main.nut`，`init/000_const.nut`、`010_lib.nut`、`100_scene.nut`，`lib/script/component/*.nut`（gameobject、world、asset、resource_pool、window_manager……），`data/script/scene/battle_stage.nut` 等。
- 加载时日志形如 `boot.nut ...OK`，脚本内用 `::_exec(path)` 引入其他文件。
- 已完成 game.exe/cga/cgb 解包，所有 2,068 份字节码经上游 32 位 VM 加载通过；不需要先恢复源码。详见 `02-package-format.md`。

## 下一步

1. 已完成：资源包尾部、索引、FNV-1a 路径哈希和 XOR 解密，工具为 `tools/extract.py`。
2. 已完成：区分 `.nut` 字节码、`.pnut` 明文和常见图片/音频/着色器格式。
3. 下一步：结合已提取脚本和 lang_squirrel3.1.avs 列出原生函数注册，作为要重写的 API 清单。
