# 03 · 原生 API 与 Linux 入口探针

本篇记录 SDL 接入前的阶段状态。最新实现、运行结果及 CGS 断点见 [04 · SDL 后端、资源目录与 CGS](04-sdl-filesystem-and-cgs.md)。

2026-11-24，Steam buildid 10625938。当前里程碑是：**Linux 32 位 Squirrel 主机可以执行原版 boot 字节码；显式元数据模式下 boot 完整返回，随后可以进入游戏 main 的配置阶段。尚未显示标题画面。**

## 已实测的执行路径

| 模式 | 结果 |
| --- | --- |
| bare | boot 第 4 行缺少 `_composition_enable_resourcecache`，退出 1 |
| filesystem | 完成 16 次脚本执行；window_manager 第 20 行缺少 `_composition_create_canvas`，退出 1 |
| metadata | 24 次执行全部完成，输出 `boot.nut ...OK`，退出 0 |
| metadata + main | boot 完成；进入 `data/script/config.nut`，在第 138 行缺少 `_audio_set_mastervolume`，退出 1；25 次尝试、24 次完成 |

这里的“次数”包括重复载入 `.pnut`，不等于不同脚本数量。`main.nut` 顶层负责定义 `::main`，所以 boot 返回不等于游戏主循环已经运行。探针只有加 `--main` 才调用这个函数。

## 原型提供什么

`tools/entry_probe.cpp` 使用未经修改的 Squirrel v3.1 源码构建 Linux 32 位主机，类型宽度继续保持 char=1 / integer=4 / float=4。

- 从解包结果的根 manifest 构建哈希挂载表；cgb 优先覆盖 cga；未知文件名也能按逻辑路径的 FNV-1a 哈希命中。
- `_exec(path [, environment])` 支持字节码、UTF-8 BOM 源文件、调用者源码路径的反斜杠、相对路径和目标环境表。`.pnut` 经真实编译器编译后执行。
- 注册上游 math/string 标准库，不注册操作系统命令和主机文件 IO 标准库。
- 对未实现 API 输出 Squirrel 错误、调用栈、源路径和行号。错误向上传播，失败运行返回非零；这是探针的严格诊断策略，不声称完整复刻原引擎失败处理。
- `_composition_enable_resourcecache(bool)` 记录配置，当前没有接入渲染缓存后端。
- `_system_touch(path)` 只支持 `system.dat` 和 `save.dat`，在独立 userdata 目录内独占创建空文件，已有文件不覆盖，不读取 Steam 原版存档。尚未实现 `_restore` / `_dump` 的序列化或存档兼容。
- 达到协程挂起时退出 3，并报告 suspended；没有帧循环，不会把一次挂起当成游戏运行完成。Python 启动器默认有 20 秒超时。

**metadata 模式的边界**：画布只保留队列容量和 filter 状态；dot 是类型描述；resource 只持有原始资源字节。它们是显式的诊断实例，没有图像解码器、GPU/SDL 纹理、绘制或音频输出。未实现的方法，例如 `canvas.blit`，仍然报错，不返回伪造的成功结果。当前不能据此声称标题画面或玩法已实现。

已对照 composition 的实际包装函数核对 create_canvas、filter 和缓存开关。这个版本的 filter 接受 1 或 3 个参数，但包装函数只把第一个模式传给三个 filter 槽；探针保留这一观察到的行为。

## 运行

在 th175-re 项目目录中：

```bash
# 首次自动用本机 g++ 构建，要求已有 32 位 C++ 开发环境
python3 -I tools/run_entry_probe.py --mode metadata

# 进入 main，当前应以 1 退出并定位到 _audio_set_mastervolume
python3 -I tools/run_entry_probe.py --mode metadata --main

# 严格文件系统阶段：当前应在 create_canvas 缺失处停止
python3 -I tools/run_entry_probe.py

# 合成行为测试，不需要原版资源
python3 -I tools/run_entry_probe.py --build-only
python3 -I tools/test_entry_probe.py work/entry-probe/entry_probe
```

启动器将二进制、构建指纹、挂载表和独立 userdata 保存在 `work/entry-probe/`，不安装系统组件。构建命令、代码或上游头文件改变后会自动重建。

某些沙箱不允许 32 位系统调用，会以 SIGSYS 终止；本机已在允许 32 位程序的执行环境中实测。探针不依赖 Proton 或原版可执行文件，只读取已解包的资源。

## 原生注册证据

`tools/native_inventory.py` 扫描插件可执行节中的 pushstring → newclosure → newslot 序列。当前得到 **266 个注册位置、263 个不同的“模块/名称/回调”组合、225 个不同名称**。其中既有全局函数，也有原生实例方法；同名方法的类作用域不能仅靠名字合并。

| 模块 | 注册位置 |
| --- | ---: |
| input | 15 |
| vspace | 16 |
| dynamicshape | 3 |
| lang_squirrel3.1 | 7 |
| lang_cgs | 5 |
| audio_xa2 | 17 |
| composition | 75 |
| gameobject | 27 |
| tilemap | 25 |
| liquid | 14 |
| system | 19 |
| regex | 2 |
| keybuffer | 4 |
| random | 4 |
| plang | 19 |
| fileparser_sq | 14 |

完整列表见 `notes/native-api.tsv`；每行包含模块、脚本名称、回调地址、注册位置及证据类型。生成命令：

```bash
python3 -I tools/native_inventory.py work/modules-title --out work/native-api.json
python3 -I tools/script_inventory.py work/extract \
  --native work/native-api.json --out work/script-api.json
```

这不是“完整 API 清单已经完成”的声明：扫描器只识别本版本已经核实的固定注册模式，动态注册、自由变量非零的闭包、常量、原生实例属性等需要另行追踪。graphics/font 等插件没有被此模式命中，不代表它们没有接口。

脚本交叉分析覆盖合并后的 **1,332 份字节码、13,258 个函数原型、684,762 条指令**。检查 GETK/PREPCALLK 常量键读取后，有 161 个名称能匹配上述原生注册；这包括对象方法，不代表 161 个都是根表函数，也不能把所有读取都当成实际运行过的调用。

13 个未匹配的下划线键包括 `_SCREEN_WIDTH`、`_SCREEN_HEIGHT`、`_vpad1`、`_int3` 等。前两者是 composition 注入的常量，vpad 是输入对象；`_int3` 的现场代码在尝试读取已有槽，不能误算成一次 native 注册。另一些可能是脚本字段或未启用路径，不能直接当成缺失 API。

`tools/sqbc.py --instructions 文件` 可查看函数的字面量、行表与数值指令。指令元组顺序为 `(arg1, opcode, arg0, arg2, arg3)`；这不是源码反编译器。包含原版字节码细节的输出保持在 `work/`。

## Ghidra 基址修正

之前的 modules.py 只改了节 raw offset/size，插件头里的 ImageBase 仍为 `0x10000000`，但内容中的绝对指针早已按实际基址重定位。直接按旧 ImageBase 导入会错位。

- 已修复 `tools/modules.py`：以后重建时同时把 ImageBase 设置为 dump 加载地址。
- 对已存在的老模块使用 `tools/fix_module_bases.py work/modules-title work/modules-relocated`；只改 PE32 ImageBase，不再次重定位任何代码/指针，也不覆盖原始模块。
- 用 `work/modules-relocated/` 下的插件进行后续反汇编分析。`native_inventory.py` 自己按文件名前缀解析实际地址，也可读取老 dump。
- 新 Ghidra 工程保存在 `work/ghidra-runtime/`，包含 Squirrel 与 composition 两个工程；报告放在 `work/ghidra-reports/`。

关键定位：

| 地址 | 作用 |
| --- | --- |
| `05dee590` | `_exec` 包装，2/3 个栈参数 |
| `05deadd0` | SquirrelUtil 执行脚本，相对路径、字节码/源码和环境处理 |
| `0f3867d0` | resourcecache 开关 |
| `0f385cd0` | create_canvas，默认 queue_size=0x6400 |
| `0f387f70` | canvas.filter |
| `0f83ae00` | `_system_touch` 包装 |
| `0f833700` | touch 实现，检查文件属性，不存在时 fopen/close |

## 验证与后续

- 10 项自写合成脚本测试通过：目标环境表、相对路径、BOM、子脚本错误传播、缺失资源、未实现画布方法、touch 创建与不覆盖、越界路径拒绝、main 错误、协程挂起状态。
- 2 项合成 PE 测试通过：只修正头部不二次改写绝对指针；先查槽再注册的代码不会把查询位置重复统计为注册位置。
- 解包工具原有测试继续通过；本次未改变任何原版资源字节，也未写入 Steam 原版 system.dat/save.dat。

下一步先实现真实的音频配置与显示/窗口后端，使 config.nut 继续执行，然后处理 `_restore`、初始化目录枚举及主线程/协程帧驱动。SDL 标题画面仍然是待完成的验收点；元数据对象最终应接到真正的绘制实现。
