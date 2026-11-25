# 02 · AVS 资源包格式与解包验证

验证日期：2026-11-24；Steam buildid 10625938。以下是从本地运行时模块分析、原版文件解密及格式校验得到的结论，不代表其它 AVS 游戏也使用同样格式。

## 已完成的结果

- `game.exe` 自身也带资源包，共 55 项，包含 `lib/script/boot.nut` 和引擎辅助脚本。
- `data.cga`：4,976 项；`data.cgb`：2,193 项。
- 总共 7,224 项；按哈希合并后有 6,212 项。加载顺序是 exe → cga → cgb，后加载的包优先，原始文件在输出中分别保留。
- 脚本共 2,068 份（包括各包的重复/更新版本），合并后 1,332 份。
- 所有 2,068 份均通过结构解析，并由上游原版 **Squirrel 3.1 stable 的 32 位构建**成功 `sq_readclosure`，零失败且读到 EOF。这里只加载，不执行游戏逻辑。
- 资源类型：855 PNG、1,828 GIF、158 WAV、26 Ogg、51 DXBC、4 OTF、5 TTF；另有 2,103 个 UTF-8 文本候选、125 个尚未分类的二进制、1 个空文件。
- 所有输出都记录 SHA-256；所有 PNG 的每个 chunk CRC 和 IDAT 的 zlib 解压均通过；GIF 尾标记、WAV RIFF 长度检查全部通过。这些检查不等价于逐帧渲染图片或播放全部音频。

## 关键修正

`.nut` 扩展名不代表这里保存了源代码：本次取到的是**未另行压缩的 Squirrel 序列化字节码**。头部为 `FA FA 52 49 51 53`，接着三个 little-endian uint32 分别为 1、4、4，表示 `SQChar`、`SQInteger`、`SQFloat` 的大小。

因此仍可走“复用游戏字节码，重写原生 API”的路线，不必先把字节码反编译成源代码。Linux 上直接构建默认 64 位 Squirrel 会得到 64 位 `SQInteger`，不能直接读取这批文件；先用 `-m32` 验证，后续 WASM32 也必须保持这些类型宽度。

字节码保留了源路径、函数名、字面量和行号等信息，可以用于恢复文件名、列出依赖、理解调用。`tools/sqbc.py` 只做结构解析，不是源代码反编译器。另有 `.pnut` 文件保存 UTF-8 BOM 的明文常量定义，例如 `data/script/const.pnut`，这部分需要运行时编译。

## 包布局

包没有开头 magic。布局为：文件数据 → 索引 → 32 字节尾部。`game.exe` 的前面还有可执行文件结构；同一套尾部和索引解析可用于它。

尾部解密后是 8 个 little-endian uint32：

| 偏移 | 含义 / 本版本观察值 |
| --- | --- |
| `0x00` | 未知，0 |
| `0x04` | 未知，0 |
| `0x08` | 疑似生成时间（Unix 秒），工具原样保留，未确认语义 |
| `0x0c` | 未知，0 |
| `0x10` | 路径哈希模式；本版本为 0 = FNV-1a，代码还存在另一 CRC 路径 |
| `0x14` | 索引记录长度，24 |
| `0x18` | 记录数量 N |
| `0x1c` | 尾部长度，32 |

索引长度 `24*N`，位置 `文件长度 - 32 - 24*N`。每条记录是 `<QQQ`：路径哈希、绝对文件偏移、文件长度。已验证所有记录的哈希高 32 位为 0、各包内无重复哈希、所有文件都处于索引之前。

原始文件名不在索引里，不能从哈希无损还原。模式 0 使用标准 32 位 FNV-1a，初值 `0x811c9dc5`，逐字节执行 `(hash ^ byte) * 0x01000193` 并保留低 32 位。

例如 `data/script/main.nut` 的哈希是 `0x80757f86`。源路径中的反斜杠要转成斜杠才与索引吻合；哈希函数本身不额外转小写或改写路径。

工具用字节码源路径、字符串字面量及相对路径生成候选，只有候选哈希与索引匹配且候选唯一时才命名。本次共恢复 2,817 个包内文件的路径。其余文件保持 `__unknown/<hash>.<推测类型>`，不会丢弃。需要运行时读取任意原始路径时，可以直接按 FNV 哈希查 manifest，不要求事先恢复所有名称。

其中一份 cgb 脚本（哈希 `c4618da9`）保留的 source 名称不匹配自身哈希，仍按哈希保存；字节码结构与 VM 加载均正常，不强行拿 source 名覆盖它。

## XOR 变换

从内核 `0x404af0` 复现。每个独立数据块都用 `seed = 块的绝对文件偏移低32位 XOR 块的长度低32位`；包尾、索引、每个文件分别计算。

每个 4 字节字的起始状态为 `int32(seed + 相对读取位置/4 + 字序号)`。注意：**每个字重置状态**，不是整块沿用一个连续随机序列。

每次取一个字节前执行：

```
q = trunc_toward_zero(state / 44488)
next = (state - q*44488)*48271 - q*3399
if next <= 0: next += 2147483647
state = next
byte = state & 255
```

连取四个字节依次拼为 key 的高位到低位，再与 little-endian uint32 数据做 XOR。最后不足 4 字节时也要使用相同字的对应 key 字节解密；原引擎 PackageReader 会把缓冲区长度补齐到 4，随后只返回真实文件长度。

`tools/cga_xor.c` 是可选加速实现，`extract.py` 在临时目录用本机 `cc` 构建共享库；没有编译器时退回纯 Python，不修改系统。合成测试包含固定密钥流向量、截断字、带符号种子、路径与损坏索引检查。

## 本地使用

在 th175-re 目录下：

```bash
python3 -I tools/test_extract.py
python3 -I tools/extract.py \
  ~/.local/share/Steam/steamapps/common/th175/game.exe \
  ~/.local/share/Steam/steamapps/common/th175/data.cga \
  ~/.local/share/Steam/steamapps/common/th175/data.cgb \
  --out work/extract

python3 -I tools/verify_extract.py work/extract --closure-list work/closure-files.txt
python3 -I tools/sqbc.py work/extract/game.exe/lib/script/boot.nut
```

解包器要求每个包的输出目录不存在，以免把旧文件当作本次成功结果；需要重跑时使用另一个 `--out`。`--names 路径列表.txt` 可以额外提供候选路径，每行一个。

输出中每个包有单独的 `manifest.json`，根 manifest 的 `effective` 给出按输入顺序覆盖后的哈希查找表；保留每条记录的原始包、偏移、大小、SHA-256、已恢复路径及字节码校验状态。这里未实现其它游戏版本的 CRC 哈希模式、`.block_filter` 删除规则或完整运行时文件系统；本次三个包未发现 `.block_filter` 项。

上游 Squirrel 源码已下载到 `work/vendor/squirrel-3.1/`，只放在 ignore 的工作目录。构建加载校验器：

```bash
g++ -std=c++11 -m32 -O2 -fno-strict-aliasing \
  -I work/vendor/squirrel-3.1/include tools/check_closures.cpp \
  work/vendor/squirrel-3.1/squirrel/*.cpp -o work/check_closures
work/check_closures < work/closure-files.txt
```

需要机器已有 32 位 C++ 开发环境。本机具备。较新的 GCC 默认语言标准会与老代码里的 `type` 宏冲突，显式 `-std=c++11` 可通过，无需改上游源码。若运行于禁止 32 位系统调用的沙箱，校验器可能被 SIGSYS 终止；本次在允许 32 位进程的执行环境中验证成功。

## 逆向定位与下一步

地址适用于 `work/modules-title/00400000_game.exe` 的这份 dump：

| 地址 | 作用 |
| --- | --- |
| `0x4028d0` | 初始化，依次挂载 exe、cga、cgb、可选 cgc |
| `0x404af0` | 包 XOR 回调；需手动建立函数，自动分析未识别 |
| `0x419de0` | `AVS::FileIO` 构造 |
| `0x41a1c0` | 文件读取，逆序搜索已挂载的包 |
| `0x41b0f0` | 挂载包，传入 XOR 回调 |
| `0x41f4f0` | `AVS::Package` 构造，读取尾部和索引 |
| `0x41fbc0` | 按路径哈希查索引，构造 PackageReader |
| `0x424c80` | PackageReader 读取、补齐、调用 XOR |

Ghidra 工程已保存于 `work/ghidra/th175.gpr`；报告在 `work/ghidra-reports/`。可复用 `tools/ghidra/Inspect.java` 输出指定地址的反编译文本与符号；报告含原版反编译内容，保持在 work 下。

下一步是列出 boot/main 与初始化脚本实际依赖的原生 API，再对照 `lang_squirrel3.1.avs` 和各插件的注册函数核实。先实现“加载字节码并运行到第一处缺失 API”的 Linux 原型，再逐项补齐；当前没有运行游戏逻辑，也还没有显示标题画面。

参考：[上游 Squirrel v3.1](https://github.com/albertodemichelis/squirrel/tree/v3.1)、[序列化实现 sqobject.cpp](https://github.com/albertodemichelis/squirrel/blob/v3.1/squirrel/sqobject.cpp)、[类型配置 sqconfig.h](https://github.com/albertodemichelis/squirrel/blob/v3.1/include/sqconfig.h)。
