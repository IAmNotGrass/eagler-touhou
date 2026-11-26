# Windows 原生验证（临时任务，给接手的 AI）

2026-11-26。这是一次性的验证任务，做完、结果交回后，本文件和 `share/human-3/` 会删掉。先读 `PLAN.md` 的"规则"一节，下面的规则同样适用。

## 要回答的问题

录制器（`tools/recorder`，第 21 篇）至今只在 Linux 的 Proton 下验证过：同一份输入重放两次，脚本可见行为逐条相同。现在要知道的是：**在 Windows 原生环境下重放同一份真人录像 human-3，原版游戏的脚本行为是否与 Linux 上录到的逐帧相同。**

- 相同：Windows 上录的录像可以直接用于对照（玩家在 Windows 上录，只交回输入文件，我们在 Linux 上重跑得到完整 trace）。这是录像 mod（PLAN 的 E 项）和收集新录像（B 项）的前提。
- 不同：第一处不同的帧就是 Proton 与 Windows 的行为差异，需要查清，可能要在录制器里再固定一些东西。

移植版宿主和网页版目前只能在 Linux 上构建，不在这次验证范围内。

## 仓库里临时放了什么

`share/human-3/`：

| 文件 | 内容 |
| --- | --- |
| `input.txt` | human-3 的回放脚本（`rectrace.py input` 生成，130 KB）：每帧的按键，加上原版在录制时返回的液体查询结果（`S` 行，5,043 条，回放时按调用顺序送回；液体内部状态在运行之间不能逐位复现，见第 21 篇） |
| `digest.txt` | 原版录像 trace 的逐帧摘要：每帧的脚本记录条数和哈希，不含记录内容（`tools/trace_digest.py` 生成） |

原版录像本身（`trace.bin`，265 MB）不上传。

**存档不在仓库里**（`.gitignore` 排除 `*.dat`）。回放必须从录制时的同一份存档开始，否则菜单状态、按键配置都可能不同：

| 文件 | 大小 | SHA-256 |
| --- | --- | --- |
| `save.dat` | 1,644 字节 | `f020d93ceab8b13852d19c111638d5421585b05d018c5f25f6eeab4e987ff75f` |
| `system.dat` | 0 字节（空文件） | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |

## 游戏版本

和录制时的 Steam 版本一致才有意义：

| 文件 | SHA-256 |
| --- | --- |
| `game.exe` | `d3073938279f991bd22185d8f341f460d411be5966a75b66871a9e49accd957a` |
| `data.cga` | `15f05d7b06182458972fbe9f53303c6a4d149550da934cfabb3d379730033676` |
| `data.cgb` | `b420c09c363948b457efb9cc3058a8c05e52c3b97cbfe9ad09692c62016cd17f` |
| `steam_api.dll` | `19ad8f436cc80081f77272974b0b4de361f6c8ef46f09a9263fd764145dc9dfc` |

## 需要的环境

- Windows 10 或 11，Steam 版 th175（默认位置 `C:\Program Files (x86)\Steam\steamapps\common\th175`，其他位置用 `--game` 或环境变量 `TH175_GAME`）。不需要 Steam 客户端在运行：录制器默认把 steam_api.avs 换成空实现。
- Python 3.10 以上。
- LLVM（clang、lld-link、llvm-dlltool 在 PATH 里；LLVM 官方的 Windows 安装包都带）。录制器不需要 Windows SDK 或 MSVC。

## 步骤

PowerShell 里，在仓库根目录执行。

1. **核对版本**：对 Steam 目录里的四个文件算哈希（`Get-FileHash <文件> -Algorithm SHA256`），和上表比较。不一致就停下，告诉用户版本不同。

2. **构建录制器**：

   ```powershell
   python -I tools/build_recorder.py
   ```

   生成 `work/recorder/build/th175rec.exe` 和 `th175rec.dll`。杀毒软件可能拦截（启动器以调试方式挂起游戏并注入 DLL），被拦就告诉用户，不要自己去改安全设置。

3. **准备存档**：建 `work/oracle/fixture/`，放入 `save.dat` 和空的 `system.dat`，核对上表的哈希。`save.dat` 向用户要（它在 Linux 机器的 `work/oracle/fixture/save.dat`）。如果这台机器 Steam 目录里的 `save.dat` 哈希正好相同，可以复制一份过来，但只复制、不改动 Steam 目录里的任何文件。

4. **重放两次**（每次会弹出全屏游戏窗口，约三分钟，期间不要操作键鼠）：

   ```powershell
   python -I tools/run_recorder_windows.py win-a --input share/human-3/input.txt --frames 9005
   python -I tools/run_recorder_windows.py win-b --input share/human-3/input.txt --frames 9005
   ```

   录像的帧号是 0–9,004。`--frames 9005` 表示第 9,005 帧开始时停止，所以 0–9,004 帧都完整运行。游戏在 `work/oracle/game-win/` 里运行：`game.exe`、`steam_api.dll` 是复制的，两个数据包是硬链接（不在同一个盘时改为复制），存档来自 fixture。Steam 目录只读。

5. **对照**：

   ```powershell
   python -I tools/trace_digest.py check work/oracle/runs/win-a/trace.bin share/human-3/digest.txt
   python -I tools/trace_digest.py check work/oracle/runs/win-b/trace.bin share/human-3/digest.txt
   python -I tools/rectrace.py compare work/oracle/runs/win-a/trace.bin work/oracle/runs/win-b/trace.bin
   ```

   前两条和 Linux 录像比，第三条检查 Windows 上两次是否彼此一致。

## 预期结果

在 Linux（Proton）上用同一个录制器重放 human-3，`check` 的结果是（`--frames 9004`，所以最后一帧只有标记）：

```
reference: frames 0-9004, 12592145 script records
this run:  frames 0-9004, 12591198 script records
IDENTICAL: 9004 frames, 12591197 script records; frame 9004 holds only its marker (the run stopped there)
```

Windows 上用 `--frames 9005`，预期是 `IDENTICAL: 9005 frames, 12592145 script records`（多出的第 9,005 帧只有标记，不计入）。第三条命令预期 `identical: … script records`。

## 交回结果

把下面的内容写进 `share/human-3/windows-result.md`：

- Windows 版本、GPU 与驱动、Python 和 LLVM 版本；四个游戏文件和 `save.dat` 的哈希是否与上表一致。
- 第 5 步三条命令的完整输出。
- 每次运行的 `recorder.log` 最后 30 行（在 `work/oracle/runs/<名称>/`）；运行失败时再附上 `launcher.log` 和 `launcher-stdout.log`。
- 如果有差异：`check` 会打印第一处不同的帧，以及这台机器在该帧调用了哪些原生函数、各多少次，原样贴上。不要贴 `rectrace.py dump` 的记录内容（里面有游戏脚本的文字），我们在 Linux 上用完整 trace 定位。

只提交 `windows-result.md`，不要提交 `work/` 下的任何东西（trace、存档、游戏文件都已被忽略，不要用 `git add -f`）。提交和推送要等用户要求，远程只有 `origin`。

## 注意

- 这次验证用的是"环境变量"版的启动器（第 21 篇）。另一个会话正在做录像 mod（PLAN 的 E 项，第 25 篇），会把启动器改为命令行参数、增加 `.th175r` 录像格式。如果你拉到的 `tools/recorder/launcher.c` 已经不读 `TH175REC_DIR`，`run_recorder_windows.py` 需要相应改动，先告诉用户。
- 如果构建或运行失败，不要为了跑通而修改录制器的行为（固定项、钩子），先把错误交回。
