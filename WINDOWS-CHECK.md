# Windows 原生验证（临时任务，给接手的 AI）

2026-11-26。这是一次性的验证任务，做完、结果交回后，本文件和 `share/human-3/` 会删掉。先读 `PLAN.md` 的"规则"一节，下面的规则同样适用。背景读第 21 篇（录制器）和第 25 篇（录像 mod）。

## 要回答的问题

录制器和录像 mod 至今只在 Linux 的 Proton 下验证过（第 21、25 篇）。启动器里 Windows 特有的部分（`game.exe` 的 ASLR 基址、没有 Steam 时启动）有代码但没实测过。这次要回答的是：

1. 录像 mod 能否在 Windows 原生环境构建、启动、回放。
2. **在 Windows 上回放真人录像 human-3，原版游戏的脚本行为是否与 Linux 上录到的逐帧相同。** 第 25 篇提到一个具体风险：原版 MSVC CRT 的数学函数可能按 CPU 特性走不同的代码，不同 CPU 上同一份录像可能不同步。
3. Windows 上自己录的录像能否在 Windows 上同步回放。

如果 2 成立，玩家在 Windows 上录的录像就能直接用来做对照：只交回几 KB 的录像，我们在 Linux 上重跑得到完整 trace。这是收集新录像（PLAN 的 B 项）的前提。如果不成立，第一处不同的帧就是 Proton 与 Windows（或两台 CPU）的差异，需要查清。

移植版宿主和网页版目前只能在 Linux 上构建，不在这次范围内。

## 仓库里临时放了什么

`share/human-3/`：

| 文件 | 内容 |
| --- | --- |
| `human-3.th175r` | human-3 录像（第 25 篇的格式，8,781 字节）：9,004 帧的按键，原版在录制时返回的液体查询结果和机器状态（显示器尺寸、窗口模式、文件属性），每 60 帧一个同步哈希，三个游戏文件的哈希，以及起始存档的副本（`save.dat` 1,644 字节、空的 `system.dat`） |
| `digest.txt` | 原版录制时 trace 的逐帧摘要：每帧的脚本记录条数和哈希，不含记录内容（`tools/trace_digest.py` 生成） |

原版录制时的完整 trace（265 MB）不上传。`python -I tools/rectrace.py replay-info share/human-3/human-3.th175r --game-dir <th175 目录>` 可以查看录像内容，并核对本机游戏文件的哈希。

## 需要的环境

- Windows 10 或 11，Steam 版 th175，版本与录像相同（启动器会核对 `game.exe`、`data.cga`、`data.cgb` 的哈希，不同就拒绝回放）。默认位置 `C:\Program Files (x86)\Steam\steamapps\common\th175`，其他位置用 `--game` 或环境变量 `TH175_GAME`。不需要 Steam 客户端在运行。
- Python 3.10 以上。
- LLVM（clang、lld-link、llvm-dlltool 在 PATH 里；LLVM 官方的 Windows 安装包都带）。不需要 Windows SDK 或 MSVC。

## 步骤

PowerShell 里，在仓库根目录执行。每次运行都会弹出全屏游戏窗口，human-3 回放约 2 分 30 秒，期间不要操作键鼠。

1. **核对版本**：

   ```powershell
   python -I tools/rectrace.py replay-info share/human-3/human-3.th175r --game-dir "C:\Program Files (x86)\Steam\steamapps\common\th175"
   ```

   三个 `game` 行都应为 `matches`。不是就停下，告诉用户版本不同。

2. **构建**：

   ```powershell
   python -I tools/build_recorder.py
   ```

   生成 `work/recorder/build/th175rec.exe` 和 `th175rec.dll`。构建可复现：在 Linux 上用 clang 23.1.5 从同一提交生成的 exe 为 29,184 字节、dll 为 107,520 字节；LLVM 版本相同时应逐字节相同，版本不同时大小可能略有出入，这不影响验证。杀毒软件可能拦截（启动器挂起游戏并注入 DLL），被拦就告诉用户，不要自己改安全设置。

3. **带 trace 回放两次**：

   ```powershell
   python -I tools/run_recorder_windows.py win-a --play share/human-3/human-3.th175r
   python -I tools/run_recorder_windows.py win-b --play share/human-3/human-3.th175r
   ```

   游戏在 `work/oracle/game-win/` 里运行：`game.exe`、`steam_api.dll` 是复制的，两个数据包是硬链接（不在同一个盘时改为复制）。回放用录像里的存档，读写都在 `work/oracle/game-win/replays/playback/`。Steam 目录只读，任何时候都不要写它。结果在 `work/oracle/runs/win-a/`：`trace.bin`、回放时重录的 `replay.th175r`、`launcher.log`、`recorder.log`、`status.txt`。

4. **对照**：

   ```powershell
   python -I tools/trace_digest.py check work/oracle/runs/win-a/trace.bin share/human-3/digest.txt
   python -I tools/trace_digest.py check work/oracle/runs/win-b/trace.bin share/human-3/digest.txt
   python -I tools/rectrace.py compare work/oracle/runs/win-a/trace.bin work/oracle/runs/win-b/trace.bin
   python -I tools/rectrace.py replay-diff work/oracle/runs/win-a/replay.th175r work/oracle/runs/win-b/replay.th175r
   ```

   前两条和 Linux 上的原版录制逐帧比较，第三条看 Windows 上两次是否彼此一致，第四条看两次重录的录像是否相同。

5. **玩家方式回放**（不经过 Python，和玩家拖放录像相同）：

   ```powershell
   cd work/oracle/game-win
   .\th175rec.exe ..\..\..\share\human-3\human-3.th175r
   cd ..\..\..
   ```

   结束后会弹窗报告结果。把弹窗文字记下来，关掉弹窗。

6. **Windows 上录一段再回放**：录制需要一份起始存档。建 `work/oracle/fixture/`，从 Steam 目录**复制**（只复制）`save.dat` 和 `system.dat` 进去，然后：

   ```powershell
   python -I tools/run_recorder_windows.py win-rec --frames 900
   python -I tools/run_recorder_windows.py win-rec-play --play work/oracle/runs/win-rec/replay.th175r
   ```

   录制的 900 帧（15 秒）里用真实键盘，可以停在标题画面不动，也可以按几下方向键和 Z。

## 预期结果

在 Linux（Proton）上用同一个启动器回放 human-3（第 25 篇的 `human-3-play-a`），第 4 步第一条的输出是：

```
reference: frames 0-9004, 12592145 script records
this run:  frames 0-9004, 12591198 script records
IDENTICAL: 9004 frames, 12591197 script records; frame 9004 holds only its marker (the run stopped there)
```

第 9,004 帧是录制时关窗中断的那一帧，回放在这一帧开始时结束，所以只有标记。Windows 上预期完全相同。同时：

- `launcher.log` 末尾：`replay finished: 9004 frames, 150 sync checks passed`；`status.txt`：`playback 9004 9004`、`sync 150 0 0`。
- 第三条：`identical: … script records`。第四条：每个流都是 `identical`。
- 第 5 步弹窗报告 150 个同步检查通过；第 6 步回放的 15 个同步检查全部通过。

## 交回结果

把下面的内容写进 `share/human-3/windows-result.md`：

- Windows 版本、CPU 型号、GPU 与驱动、Python 和 LLVM 版本；第 1 步的输出；构建出的 exe、dll 大小。
- 第 3 步每次运行的 `status.txt`、`launcher.log` 和 `recorder.log` 的最后 30 行。
- 第 4 步四条命令的完整输出；第 5 步弹窗的文字；第 6 步两次运行的 `status.txt` 和 `launcher.log`。
- 如果有差异：`check` 会打印第一处不同的帧，以及这台机器在该帧调用了哪些原生函数、各多少次，原样贴上。同步哈希报告的第一个不同步区间也贴上。不要贴 `rectrace.py dump` 的记录内容（里面有游戏脚本的文字），我们在 Linux 上用完整 trace 定位。可以考虑把 `win-a/replay.th175r` 交回（几 KB），但先问用户。
- 任何一步失败时，附上错误输出和该次运行的全部日志。

只提交 `windows-result.md`，不要提交 `work/` 下的任何东西（trace、存档、游戏文件都已被忽略，不要用 `git add -f`）。提交和推送要等用户要求，远程只有 `origin`。

## 注意

- 构建或运行失败时，不要为了跑通而修改录制器的行为（固定项、钩子、同步规则），先把错误交回。只修 Windows 上明显的环境问题（路径、引号、缺少的工具），并在结果里写明改了什么。
- 不要在 Steam 目录里放 `th175rec.exe` 或运行它：启动器所在目录就是游戏目录，会在那里建 `replays\`。
