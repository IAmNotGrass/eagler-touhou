# Marisa 液体对照交接

> **状态（2026-11-27）**：已完成。宿主求解器 `tools/probe_liquid.hpp` 在 Linux 宿主上与固定调度基准第 1–41,471 帧粒子状态逐位一致、脚本 74,622,031 条一致，见第 27 篇。浏览器端按下文第 2 步用新构建重跑了 Marisa 全程，trace 与 Linux 宿主逐字节相同。下文是交接时的记录。

本次验收使用 `story-marisa-1`，范围为第 0–41471 帧。目标是用浏览器本地的液体求解实现，在关闭液体结果流的情况下与 Windows 固定调度基准完成脚本 trace 对照。先用现有样本复测，整段通过后再补其他角色或关卡。

## 样本和基准路径

代码、验收脚本、两份小体积 `.rpy` 和摘要报告位于 `windows-replay-validation` 分支。表中的 `%LOCALAPPDATA%` 是当前 Windows 用户的本地应用数据目录，仓库相对路径从 `th175` 起算。浏览器输入和起始存档可从共用录像生成，大型 trace 与粒子快照保留在原验收机器上。

| 文件 | 路径 |
| --- | --- |
| Marisa 原始 `.rpy`，78,060 字节 | `share/story-marisa-1/story-marisa-1.rpy`，本机原件为 `%LOCALAPPDATA%\th175-oracle\upstream-windows-3dfb91a\original-battle-native.rpy` |
| Windows 实验用 `.rpy`，已去掉液体结果流，65,386 字节 | `share/story-marisa-1/marisa-liquid-unforced.rpy`，本机原件为 `%LOCALAPPDATA%\th175-oracle\upstream-windows-3dfb91a\marisa-liquid-unforced.rpy` |
| 浏览器输入，含 15,287 条帧内按键和焦点变化 | `work/oracle/inputs/story-marisa-1.txt` |
| 浏览器起始存档，和 `.rpy` 的两份内嵌存档一致 | `work/oracle/fixture/save.dat`、`work/oracle/fixture/system.dat` |
| **Windows 固定调度基准**，用第一遍做浏览器对照 | `%LOCALAPPDATA%\th175-oracle\upstream-windows-3dfb91a\runs\marisa-liquid-sync-a\trace.bin` |
| 第一遍的动态粒子与队列快照 | `%LOCALAPPDATA%\th175-oracle\upstream-windows-3dfb91a\runs\marisa-liquid-sync-a\liquid-state.bin` |
| Windows 第二遍，用于验证基准可重复 | `%LOCALAPPDATA%\th175-oracle\upstream-windows-3dfb91a\runs\marisa-liquid-sync-b\`，内含 `trace.bin` 和 `liquid-state.bin` |
| 基准验证摘要 | [`windows-particle-comparison.json`](../share/story-marisa-1/windows-particle-comparison.json)、[`windows-script-comparison.txt`](../share/story-marisa-1/windows-script-comparison.txt)、[`windows-liquid-api-coverage.json`](../share/story-marisa-1/windows-liquid-api-coverage.json) |
| 已复现的浏览器首差 | [`browser-first-difference.txt`](../share/story-marisa-1/browser-first-difference.txt) |

两遍 Windows 固定调度回放在第 41472 帧进入时退出。第 1–41471 帧的动态粒子快照逐字节一致，74,623,895 条脚本记录通过 Windows 对 Windows 的严格对比。验收用固定调度的 `marisa-liquid-sync-a/trace.bin`。历史录像的同步哈希来自异步调度，第 7404 帧已与新基准分叉。[基准验证记录](22-port-trace.md#固定-windows-液体线程的消费边界)

## 已定位的首差

浏览器关闭液体结果流后，前 8,163,853 条脚本记录按 `--port` 规则匹配。第 **7348 帧**第一次出现返回值差异。

| 接口 | Windows 固定调度基准 | 浏览器现状 |
| --- | ---: | ---: |
| `_liquid_get_dynamiccount` | 2 | 0 |

第 7345 帧的两次生成调用发生在当帧液体更新之后，第 7346 帧的液体更新消费这两个请求，第 7347 帧开头的快照中有两个动态粒子。浏览器入口在 [`tools/entry_probe.cpp`](../tools/entry_probe.cpp) 的 `register_liquid_replay`，当前的动作及查询仍由占位函数处理。`--no-liquid-streams` 在注入输入前移除 `_liquid_` 的结果行，同时关闭宿主对这类查询的回填。其他结果流照常保留，以隔离液体变量。[浏览器运行器](../tools/run_web_oracle.mjs)

## PowerShell 验收

在两个 PowerShell 窗口中进入 `th175` 仓库根目录，各执行一次下列变量设置。Chrome、Playwright Core 和 Emscripten 7.0.1 已在原验收机器上准备好。浏览器运行时从 `$gameDir` 读取本机原版 `game.exe`、`data.cga` 和 `data.cgb`。

```powershell
$oracle = Join-Path $env:LOCALAPPDATA 'th175-oracle'
$web = Join-Path $oracle 'web-toolchain'
$gameDir = 'D:\Steam\steamapps\common\th175'
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$playwright = Join-Path $web 'node_modules\playwright-core\index.mjs'
$inputFile = Join-Path (Get-Location).Path 'work\oracle\inputs\story-marisa-1.txt'
$saves = Join-Path (Get-Location).Path 'work\oracle\fixture'
$referenceTrace = Join-Path $oracle 'upstream-windows-3dfb91a\runs\marisa-liquid-sync-a\trace.bin'
$knownSite = Join-Path $web 'marisa-site-liquid'
$candidateSite = Join-Path $web 'marisa-liquid-candidate'
```

### 在另一台 Windows 机器准备样本

原验收机器可直接使用表中的路径。另一台机器可从共用 Marisa 录像导出相同的浏览器输入和两份内嵌存档。需要运行浏览器的窗口执行下列命令，后续继续使用生成的 `$inputFile` 和 `$saves`。

```powershell
$prepared = Join-Path (Get-Location).Path 'work\oracle\story-marisa-1-prepared'
$saves = Join-Path $prepared 'fixture'
New-Item -ItemType Directory -Path $saves -Force | Out-Null
$sharedReplay = (Resolve-Path 'share\story-marisa-1\story-marisa-1.rpy').Path
$inputFile = Join-Path $prepared 'input.txt'
py -I -X utf8 tools/rectrace.py replay-input $sharedReplay $inputFile
if ($LASTEXITCODE -ne 0) { throw 'Could not export playback input.' }
@'
import importlib.util
import sys
from pathlib import Path

spec = importlib.util.spec_from_file_location('rectrace', 'tools/rectrace.py')
rectrace = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rectrace)
replay = rectrace.read_replay(Path(sys.argv[1]))
embedded = {entry['name']: entry['data'] for entry in replay['saves']}
for name in ('save.dat', 'system.dat'):
    (Path(sys.argv[2]) / name).write_bytes(embedded[name])
'@ | py -I - $sharedReplay $saves
if ($LASTEXITCODE -ne 0) { throw 'Could not extract the starting saves.' }
```

如果本机没有 Windows 大型基准，保持 Steam 运行并退出游戏，在 `PATH` 上准备 `clang`、`llvm-dlltool` 和 `lld-link` 或 `ld.lld`，然后重建基准。用相同游戏文件从帧 0 回放，否则录制器会拒绝游戏版本不匹配的 `.rpy`。

```powershell
$nativeWork = Join-Path $oracle 'upstream-windows-3dfb91a'
$recorderBuild = Join-Path $oracle 'liquid-diagnostics\build-frame-sync'
$unforced = (Resolve-Path 'share\story-marisa-1\marisa-liquid-unforced.rpy').Path
py -I tools/build_recorder.py --out $recorderBuild
if ($LASTEXITCODE -ne 0) { throw 'Windows recorder build failed.' }
$trial = 'marisa-liquid-sync-' + [Guid]::NewGuid().ToString('N')
$nativeArgs = @('--game', $gameDir, '--work-dir', $nativeWork, '--build-dir', $recorderBuild,
    '--play', $unforced, '--frames', '41472', '--trace', '--no-record', '--steam',
    '--timeout', '1800', '--liquid-frame-sync', '--liquid-diagnostic-from', '1')
py -I tools/run_recorder_windows.py $trial @nativeArgs
if ($LASTEXITCODE -ne 0) { throw 'Windows reference replay failed.' }
$referenceTrace = Join-Path $nativeWork "runs\$trial\trace.bin"
```

重建日志应显示 `stop at frame 41472`、`0 missed exact key or focus changes, 0 pending` 和 `41471 frame barriers`。旧录像的哈希告警对应异步调度下的历史轨迹。若要复核新基准，用新标签再跑一次，按[基准验证记录](22-port-trace.md#固定-windows-液体线程的消费边界)比较两次输出。

### 1. 用现有构建复现首差

在第一个窗口启动服务器，并保持窗口打开。端口若被占用，服务器和比较窗口中的 URL 须使用相同的可用端口。

另一台机器若没有现成的 `$knownSite`，可先用第 2 步的 Wasm 构建命令，把 `--work` 的值改成 `$knownSite`。

```powershell
py -I -m http.server 8188 --bind 127.0.0.1 --directory $knownSite
```

在第二个窗口运行短测。回放运行器要求 trace 输出路径是新文件，因此每次新建一个运行目录。

```powershell
$browserArgs = @(
    '--url', 'http://127.0.0.1:8188/', '--game', $gameDir,
    '--input', $inputFile, '--saves', $saves, '--browser', $chrome,
    '--playwright', $playwright, '--script-only', '--no-liquid-streams',
    '--timeout', '1800'
)
$smoke = Join-Path $web ('marisa-liquid-smoke-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $smoke | Out-Null
node tools/run_web_oracle.mjs @browserArgs --out (Join-Path $smoke 'trace.bin') --frames 7800 2>&1 |
    Tee-Object -FilePath (Join-Path $smoke 'browser.log')
if ($LASTEXITCODE -ne 0) { throw 'Browser smoke run failed.' }
py -I tools/rectrace.py compare $referenceTrace (Join-Path $smoke 'trace.bin') --port --until 7799 --ulps 0 |
    Tee-Object -FilePath (Join-Path $smoke 'comparison.txt')
```

现有构建的浏览器运行器应成功退出，结束 JSON 应包含 `phase: stopped`、`frames: 7800`、`liquidStreams: false` 和 `removedLiquidResults: 22353`。此时比较器应返回 1，并报告 `first divergence at script record 8163853 (frame 7348 vs 7348)`。A 是 Windows 的 `2`，B 是浏览器的 `0`。

### 2. 构建候选实现并验收第 41471 帧

把可移植的液体实现接入宿主后，在第一个窗口按 Ctrl+C 关闭旧服务器，然后执行以下命令。此处使用本机 Visual Studio Build Tools 自带的 CMake 和 Ninja。

```powershell
$buildTools = 'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake'
$env:Path = "$(Join-Path $buildTools 'CMake\bin');$(Join-Path $buildTools 'Ninja');$env:Path"
py -I tools/build_web_probe.py --sdk (Join-Path $web 'emsdk') --assets none --work $candidateSite
if ($LASTEXITCODE -ne 0) { throw 'Wasm build failed.' }
py -I -m http.server 8188 --bind 127.0.0.1 --directory $candidateSite
```

在第二个窗口保留上一步的 `$browserArgs`，先用候选构建重跑短测，确认首差消失并检查有无新的首差。随后跑全程。浏览器的 `--frames 41472` 请求执行第 0–41471 帧，比较器的 `--until 41471` 包含这一帧。

```powershell
$full = Join-Path $web ('marisa-liquid-full-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $full | Out-Null
node tools/run_web_oracle.mjs @browserArgs --out (Join-Path $full 'trace.bin') --frames 41472 2>&1 |
    Tee-Object -FilePath (Join-Path $full 'browser.log')
if ($LASTEXITCODE -ne 0) { throw 'Browser replay did not reach the target.' }
py -I tools/rectrace.py compare $referenceTrace (Join-Path $full 'trace.bin') --port --until 41471 --ulps 0 |
    Tee-Object -FilePath (Join-Path $full 'comparison.txt')
if ($LASTEXITCODE -ne 0) { throw 'Script trace diverged. See comparison.txt.' }
```

通过条件是运行器退出码为 0，最终 JSON 显示 `phase: stopped`、`frames: 41472`、`liquidStreams: false` 和 `removedLiquidResults: 22353`，按键日志显示 `remaining=0`，比较器也以 0 退出并输出 `identical`。验收保留 `--port` 的跨宿主比较规则和零浮点容忍。`--script-only` 覆盖脚本行为，画面对照需单独验收。若失败，保留 `browser.log` 和 `comparison.txt`，记录第一处差异的帧号、调用、Windows 值及浏览器值。
