# 04 · SDL 后端、资源目录与 CGS 断点

本篇是 CGS 接入前的阶段记录。最新实现与 pixelshader 断点见 [05 · CGS、GIF 与离屏纹理](05-cgs-and-image-runtime.md)。

2026-11-24，Steam buildid 10625938。本轮已实现真实 SDL3 设备与 PNG 纹理、有限的逻辑文件 IO、包内 `.index` 枚举。原版 main 越过 config.nut，进入初始化脚本；目前在 `data/script/lib/cgs.nut:2` 缺少 `_cgs_compile_file`，尚未显示标题画面。

## 实测结果与边界

- 正式项目路径运行，设备报告 `video=x11 audio=pipewire renderer=opengl`，无需 Proton。窗口默认隐藏，`--show-window` 可显示测试窗口。
- `_audio_set_mastervolume` 作用于真实播放流，设置 0.5 后读回 0.5；支持窗口尺寸、全屏设置/查询和屏幕宽高查询。只实现 systemmetrics 的 0/1。
- 原版 `lib/resource/default_cursor.png` 已经 SDL 解码并创建纹理；dot 也创建真实纹理。canvas 仍只保留容量/filter，没有实现游戏 blit、绘制队列或合成。
- 后端独立自测创建矩形、读回两个位置的 RGBA 并逐值断言，输出 PNG；合成 WAV 转换为 F32/双声道/48kHz，向真实播放流送入 384,000 字节，250ms 后队列从 384,000 减到 285,696，流增益读回 0.25。此证据验证设备渲染与音频消费，未验证扬声器的主观听感。
- 尚未实现游戏声音对象、混音/循环/解码缓存、输入、协程帧驱动、gameobject/liquid、WASM。不能把后端自测图当成游戏画面。

`tools/probe_sdl.hpp` 是可选后端；未启用 SDL 编译时，基线探针依然可独立构建。`metadata` 模式保持无解码/绘制/音频的诊断语义，不因安装 SDL 就自动变成渲染模式。

## 文件接口与目录枚举

- 只注册自写 `file(path,"rb"/"wb")`，没有开放 OS 标准库。读取可访问挂载资源；写入只允许独立 userdata 下的 save.dat/system.dat。提供 close/len/readn/writen，数值格式对照 Squirrel 3.1 stream 实现，宽度保持 32 位。
- `_system_get_fileattributesraw` 当前只返回普通文件存在标志 0x80 或不存在 -1；不是完整 Windows 属性实现。
- fresh userdata 的 system.dat 为空，原版配置恢复捕获短读后使用默认值；这是实际执行结果，不能声称已实现完整存档兼容。`_restore` / `_dump` 等仍待实现。
- system.avs 的目录查找实现 `0f831e50` 先读取 `目录/.index`，再尝试物理目录。索引是 CSV：文件名、十进制 Windows 属性，常见 32=archive、16=directory。
- 探针 `_system_find_file` 返回支持 `_nexti`/`_get` 的实例，保留索引中的枚举顺序。当前只实现挂载索引和 POSIX fnmatch 通配，不实现物理目录回退或 Windows 大小写/通配边界的完全一致性；没有索引时返回空迭代器并记录 missing-index。
- `data/script/init/.index` 给出 9 个初始化脚本；`data/script/lib/.index` 的 `*.nut` 枚举返回 35 个条目。

## 通过索引恢复资源名称

`tools/recover_index_names.py` 从已有名称的父目录出发，按 FNV-1a 定位 `.index`，读取 CSV 并递归属性为目录的条目。每个名称只在与资源哈希吻合且无候选碰撞时采用。

本次发现 46 个有效索引，补回 2,425 个包内条目的名称（2,322 个哈希），未发现名称碰撞：

| 计数 | 之前 | 之后 |
| --- | ---: | ---: |
| 有名称的包内条目 / 7,224 | 2,817 | 5,242 |
| 有名称的有效哈希 / 6,212 | 2,029 | 4,351 |

只创建硬链接别名并更新 manifest，原哈希路径仍保留，资源内容未改变；cgb 覆盖顺序不变。旧清单备份在 `work/index-recovery/before/`，本次恢复报告在 `work/index-recovery/applied.json`。仍有 1,861 个有效哈希未命名，不能称完整名称表。

```bash
# 默认只预览，不改资源清单
python3 -I tools/recover_index_names.py work/extract --report work/index-recovery/preview.json
# 在独立解包结果上应用；保留旧文件
python3 -I tools/recover_index_names.py work/extract --apply --report work/index-recovery/applied.json
python3 -I tools/verify_extract.py work/extract
```

重复运行是幂等的。报告若需要保存首次恢复记录，应使用新的文件名，不要覆盖 applied.json。

## 构建与运行

本机已有 SDL3 3.4.16 开发头文件和 g++ 32 位开发环境。缺少 32 位运行库时，工具从 Arch 官方归档下载固定版本，核对 SHA-256，再仅解压到项目 work/vendor，不运行系统包安装器、不修改系统库。哈希核对来源是本机已配置的官方 multilib 数据库；没有额外做包签名验证。

```bash
python3 -I tools/prepare_sdl3.py
python3 -I tools/run_entry_probe.py --mode sdl
python3 -I tools/run_entry_probe.py --mode sdl --main
# 主循环尚未实现；上一条预期退出 1，定位 _cgs_compile_file
python3 -I tools/run_entry_probe.py --mode sdl --headless --main
# 使用已有合成测试 WAV，仅测设备，不执行游戏脚本
python3 -I tools/run_entry_probe.py --mode sdl \
  --backend-test work/entry-probe/sdl-selftest.png work/entry-probe/test-tone.wav
```

SDL 库在 `work/vendor/sdl3-32/`，包与校验记录在 `work/vendor/sdl3-packages/`。动态驱动也使用项目内库搜索路径；仍依赖本机已有的其他 32 位图形/音频组件，这不是跨发行版通用 SDK。

最新证据：`work/entry-probe/sdl-main.log`、`sdl-selftest.log`、`sdl-selftest.png`。构建器记录指纹与完整 g++ 命令，SDL 与无 SDL 二进制分别为 entry_probe-sdl / entry_probe。

## 下一个真实断点：CGS

原版 main 的执行链现在是 boot → config → 枚举 init → 000_const / 000_message 完成 → 010_lib → cgs.nut。日志为 33 次加载尝试、31 次完成；失败的两个执行层是 cgs.nut 与包含它的 010_lib.nut。

`cgs.nut` 立即编译三个资源：commit_velocity.cgs、commit_v_velocity.cgs、commit_g_velocity.cgs。它们是带 Shift-JIS 日文注释的明文，声明 extern float 变量，实现速度与重力对坐标的更新；不是 Squirrel 字节码或 DXBC。当前文件类型探测把这种非 UTF-8 文本归为 bin，不影响按哈希读取。

Ghidra 观察：

| 地址 | 接口 | 已确认的包装行为 |
| --- | --- | --- |
| `08d69700` | `_cgs_compile_file` | 一个文件路径参数，调用 CGS 服务虚表 +0x14；失败抛 CGS compile error，成功返回 VM 指针 |
| `08d69660` | `_cgs_compile` | 一个字符串参数，服务 +0x10 |
| `08d697a0` | `_cgs_wakeup_vm` | VM 与可选 resolver；执行前挂接、执行后解绑 resolver |
| `08d69870` | `_cgs_create_resolver` | 保存 Squirrel 对象与 VM 的 SqResolver |
| `08d69950` | `_cgs_destroy_resolver` | 释放 resolver |

运行时 dump 的 `08d82480` 保存服务对象 `05f40e7c`，虚表为 `08d7f278`；这是本次 dump 的地址，不能用于另一进程。对应服务函数已进一步定位：字符串编译 `08d61640`，文件读取并转交字符串编译 `08d618d0`，VM 唤醒 `08d61bd0`。编译流程入口是 `08d622f0`；唤醒检查 VM 状态，1000 时调用重置槽再运行。`SqResolver` 虚表为 `08d7f394`，`+0x0c` 的 `08d69550` 按名称创建 SqRefValue，保存 Squirrel 对象与 VM 引用；具体读写转换仍待追踪。新证据在 `work/ghidra-reports/cgs-service.txt` 与 `cgs-resolver.txt`。

后续先追 CGS 编译器和 SqResolver 字段读写，确定数值类型、运行/挂起及对象生命周期，再实现可测试的子集。不要用返回空对象或跳过 cgs.nut 的方式越过断点。

工程已保存在 `work/ghidra-runtime/{audio,system,cgs}.gpr`，原版反编译输出在 `work/ghidra-reports/{audio-api,system-finder,cgs-api}.txt`，均位于 ignore 的 work 下。

## 验证

- 无 SDL 探针 18 项、SDL 版本 20 项行为检查通过，包括目录 foreach、引号文件名、短读、挂载资源读取、隔离写入和符号链接拒绝。
- 目录恢复 3 项合成测试通过，覆盖递归、补丁覆盖、幂等、危险路径和别名冲突。
- 解包 5 项、PE/注册分析 2 项测试继续通过。
- 所有 7,224 条资源重新校验大小、SHA-256 与结构，无错误；原版 Steam save.dat/system.dat 的 SHA-256 未变。
