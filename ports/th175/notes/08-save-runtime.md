# 存档编解码与默认 shader 绑定

2026-11-24，Steam build 10625938。已接入 `_restore(path)` 和 `_dump(table, path)`，真正解析非空存档，也遵循文件缺失/失败时返回 null 的路径。main 现在 **57 次尝试 / 55 次完成**，停在 `screen.nut:47` 创建 `data/shader/wavelet.fx`：原来的全 float 常量块展平方式不支持其中混合的 int/float。没有标题画面或游戏绘制队列。

## 原版依据

| 实现 | 地址 |
| --- | --- |
| `_dump` 包装 / `_restore` 包装 | `05dee6a0` / `05dee760` |
| SquirrelUtil 虚表 | `05e123c4`，dump +0x30、restore +0x34 |
| 保存外壳 / 恢复外壳 | `05debe00` / `05dec690` |
| 递归写记录 / 递归读记录 | `05dec2c0` / `05decd30` |
| 默认 shader 绑定 | composition `0f386bd0` |

Ghidra 报告仅保存在 `work/ghidra-reports/save-*.txt`。独立参考工具 `tools/save_codec.py` 和 C++ 实现 `tools/probe_save.hpp` 没有嵌入原版存档、解密文本或反编译代码。

`_restore` 在原版文件打开、读取或校验失败时返回 null；`savedata.nut:148` 调用它，后续检查结果类型并建立默认表。当前原型 userdata 的空文件会走这条正常失败分支。本次也用非空真实存档副本验证，不能把 null 常量当作实现。

## 文件格式

文件前 4 字节是小端 uint32 的 XOR 校验和，其余是 4 字节对齐的加密记录流。先序列化根表成员，追加一个零字节结束标记，再以 0 填充到 4 字节倍数。对明文每个 LE32 求 XOR，得到文件头。

每个词单独生成一个 Park–Miller key，初始状态是 **校验和 XOR 明文字节偏移**，按有符号 int32 解释。原版采用 Schrage 分解：

```
q = trunc(state / 44488)
key = (state - q * 44488) * 48271 - q * 3399
if key <= 0: key += 2147483647
```

密文词 = 明文词 XOR key。这与资源包 XOR 不同：没有连续推进状态，不使用 word index，也没有把四轮 PRNG 拼成一个词。Python 参考实现独立使用有符号状态的 `state * 48271 mod 2147483647`，零余数映射到 2147483647，与 C++ Schrage 形式交叉验证。

每条记录为 **NUL 结尾的 key 字节串 + SQObjectType LE32 + payload**。根表没有自己的类型头。数组元素 key 固定写 `-`，读取时忽略；表的 key 保持字符串。类型标记保留 Squirrel 3.1 的完整 flag：

| 类型 | tag | payload |
| --- | --- | --- |
| integer | `05000002` | int32 原始位 |
| float | `05000004` | binary32 原始位 |
| bool | `01000008` | 4 字节；恢复时非零转 true |
| string | `08000010` | NUL 结尾字节串 |
| table | `0a000020` | 递归记录 + 零结束符 |
| array | `08000040` | 递归记录 + 零结束符 |

原版 C 字符串写法会截断 string/key 中的 NUL，本次保留；恢复后的嵌套容器是值副本，不保留共享对象身份。空 key 会与结束符冲突，拒绝写出。root 只允许 table。

NULL、闭包、实例、类、userdata 等不在本次支持范围；原版对部分类型仅警告或没有正确的恢复分支，不能依照生成损坏流的行为冒充兼容。本次这些输入、非字符串表 key 和循环引用会让 `_dump` 返回 false，保留已有文件。支持的数组/表可以为空，可以重复引用同一子表；只拒绝当前递归路径上的循环。

## 实现与文件访问

- `probe_save.hpp` 先验证、解密和解析完整值树，再通过 Squirrel raw API 建表/数组；不执行脚本、delegate 或反序列化回调。长度、字符串、记录边界、尾部 padding、深度和数量均检查，损坏文件返回 null。原型上限 16 MiB、100,000 个节点、64 层。
- `_restore` 读取独立 userdata 的 `save.dat` / `system.dat`，或只读挂载的其他逻辑资源；不自动打开 Steam 安装目录。恢复失败为 null，参数/路径错误仍明确报错。
- `_dump` 只写独立 userdata 的这两个文件。先完整编码，再创建同目录临时文件、写入/fsync、原子 rename；失败清理临时文件。拒绝符号链接及非普通文件目标，替换硬链接也不会修改其外部 inode。
- 主初始化使用 `work/entry-probe/userdata/`；真实存档测试单独复制到 `work/save-tests/`。没有让探针使用原版安装目录作为 userdata。

## 验证

```bash
mkdir -p work/save-tests
cp "$HOME/.local/share/Steam/steamapps/common/th175/save.dat" work/save-tests/original-save.dat
python3 -I tools/run_entry_probe.py --build-only
python3 -I tools/test_save_runtime.py work/entry-probe/entry_probe \
  --original-copy work/save-tests/original-save.dat --report work/save-tests/results.json
python3 -I tools/run_shader_checks.py
python3 -I tools/run_entry_probe.py --mode sdl --main
```

- **40 项行为检查**通过；包括读写 API、独立算法产生的文件逐字节比较、NUL 截断、delegate、共享子表、循环、坏类型、空文件、损坏 checksum、截断、非法 tag、深度限制、symlink 与 hardlink、失败保留旧文件和清理临时文件。
- **266 组往返**与独立 Python 表示逐类型/值比较一致：256 组随机嵌套数据、浮点位边界（含负零、subnormal、无穷与 quiet NaN）、非规范 bool、重复 key，以及原版存档副本。集合比较不依赖表遍历顺序。
- 原版副本 1,644 字节、3 个槽位，82 张表（含根）、10 个 integer、1 个 bool。校验和通过，所有字段在恢复→重新保存后与参考解析一致。副本与原版哈希均仍为 `f020d93ceab8b13852d19c111638d5421585b05d018c5f25f6eeab4e987ff75f`。
- 空 userdata 和非空副本两条实际初始化路径均越过 savedata，到同一 wavelet shader 阻塞；日志 `work/entry-probe/save-main.log` / `work/save-tests/main-original.log`。后者使用 `work/save-tests/userdata-main/`。
- 原有宿主 **30 项**、SDL **35 项**继续通过；shader **13 项接口**和 1,859,584 通道 GPU 对照通过，最大误差仍 1/255。

这些验证没有启动原版 exe 写回测试，也没有证明全部存档/replay 类型兼容。原版 save.dat/system.dat 未修改，没有提交或推送。

## Screen shader 边界与下一步

默认转换清单增加 `clear.frag.fx`，输入颜色 shader 已真实编译。`_composition_set_shader(stage, instance)` 在 stage 0/1/2 保存实际 GL program 共享引用；null 保持原绑定，未知 stage 按原版忽略。VM 实例回收不会提前销毁全局绑定的程序，Host 中这些引用在 SDL context 释放前销毁。这仍只是默认选择状态，没有 plot/publish 绘制。

额外扫描 screen 根闭包的 44 个 shader 路径（含 input guide 两个），现有流水线成功转换 30 个；报告 `work/entry-probe/shaders-screen/report.json`，路径清单 `names.json`，不把部分转换成功当成整条 screen 完成。14 个失败包括：混合类型 UBO 无法 flatten、不同的 UV 成员名字（TexCd/Tex）、以及 retro_crt 中 HLSL float switch 不被 glslang 接受。

首个实际阻塞为 **wavelet.fx 的混合 int/float 常量块**。下一步需要核对原版 pushconst 字节布局，在 GL 保留 UBO/std140 显式布局或以正确的位转换替代单一 vec4 展平；不能把 int 成员直接当 float 数值替换。之后处理 UV 语义映射、其他 shader 的编译差异与 canvas 绘制队列，继续推进 init 和帧驱动。
