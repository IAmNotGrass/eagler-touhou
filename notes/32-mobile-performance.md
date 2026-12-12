# 32 · 手机性能模拟与优化基线

2026-12-12，游戏代码为 `autoplay` 的 `bfab442`。独立优化分支 `codex/mobile-performance` 先固定可复现的测试条件。主机同时采样 24 个 Windows 游戏时 CPU 占用达到 100%，以下数据都在该批训练完成并暂停后采集。

## 测试条件

- Windows，Core i9-14900HX，Chrome 158.0.8127.109，Playwright 驱动无头 Chromium。移动视口 844 × 390 CSS 像素，DPR 2.75，启用多点触控和 WebGL 2。校准页面的动画回调约 158 Hz，游戏逻辑目标 60 Hz。
- 参照 [Chrome DevTools 校准说明](https://developer.chrome.com/docs/devtools/settings/throttling/)与[官方校准代码](https://github.com/ChromeDevTools/devtools-frontend/blob/dda1a1535588f71e42e51e9ed3f41fa3ad08b22c/front_end/panels/mobile_throttling/CalibrationController.ts)，用字符串分配和数组拷贝两项工作负载，在本机搜索接近各档目标分数的 CPU 降速倍率。原速得分约 4,018。中端目标 1,000，使用 3.64 倍降速，复测 981。低端目标 264，使用 11.66 倍，复测 283。
- 测的是桌面 Chrome 主线程在受限 CPU 时间下的表现。GPU 仍为 RTX 4070 Laptop，ANGLE D3D11。[设备模拟的局限](https://developer.chrome.com/docs/devtools/device-mode/#limitations)包括手机处理器架构差异。这里也没有模拟移动 GPU 带宽、手机内存压力、系统合成、浏览器机型差异或持续发热。单机单次短测无法估算手机市场达标比例。
- 计时基于 `tools/entry_probe.cpp` 的 `_th175_perf`。逻辑帧率是每秒推进的游戏帧数，画面提交率是每秒至少跑过一个逻辑帧的主循环次数（`calls - perCall[0]` 除以窗口秒数）。同一次回调最多补跑四帧，最后提交一次。这里没有直接测量屏幕扫描输出。最长间隔和超时次数都按两次提交之间的墙钟时间统计。
- 两种测试均从独立页面导入本机原版文件、即时翻译着色器，使用新的浏览器上下文，跳过冷启动和资源导入阶段。不生成大 trace。脚本耗时包含脚本调用的宿主工作，绘制耗时是 CPU 向 WebGL 发出工作以及等待的时间。

## 触屏操作

新存档，WebGL 初始绘制缓冲为 640 × 360。通过浏览器触摸事件按 A，从标题进入角色选择和故事。标题稳定段约 720 个逻辑帧，选人稳定段约 600 个逻辑帧，转场单独计时。

| 场景 | 中端提交帧/秒 | 低端提交帧/秒 | 中端最长间隔 | 低端最长间隔 |
| --- | ---: | ---: | ---: | ---: |
| 标题 | 60.0 | 58.0 | 22.1 ms | 44.9 ms |
| 标题到选人 | 57.4 | 40.2 | 296.7 ms | 1,302.7 ms |
| 选人 | 60.0 | 14.0 | 25.3 ms | 124.5 ms |
| 选人进入故事 | 52.1 | 6.5 | 619.9 ms | 2,437.2 ms |

中端档进入故事的最慢逻辑帧，脚本部分占 581.1 ms，绘制占 3.8 ms。低端档相应的脚本部分占 2,346.1 ms。低端选人的脚本、绘制、音频和提交平均合计约 17 ms，已超出单帧预算。该段逻辑仍有 54.3 帧/秒，但补帧让用户看到的更新频率大幅降低。触屏测试中 Wasm 堆从标题的 319 MiB 增长到故事开始的 382 MiB。

## 灵梦 Hard 第一关回放

录像 `reimu-stage1.rpy`，SHA-256 为 `6615adc3cae72be3ece7f897651695ea7c07fcc941e3d12f5f1ee917d67b2a06`。按录像的内嵌存档启动，初始绘制缓冲为 1920 × 1080。实战由录像驱动，实时触控层关闭。下表的“逻辑”和“提交”单位均为帧/秒。最后两列是每个逻辑帧的平均耗时。

| 目标帧段 | 档位 | 逻辑 | 提交 | 提交间隔 > 34 ms | 最长间隔 | 脚本 | 绘制 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A · 4400～5300 | 原速 | 60.0 | 60.0 | 0 | 19.7 ms | 0.87 ms | 0.63 ms |
| A · 4400～5300 | 中端 | 60.0 | 59.9 | 2 | 50.8 ms | 3.39 ms | 2.66 ms |
| B · 5500～6400 | 中端 | 60.0 | 59.9 | 1 | 38.8 ms | 3.57 ms | 3.05 ms |
| B · 5500～6400 | 低端 | 31.4 | 7.9 | 223 | 220.6 ms | 13.31 ms | 15.80 ms |
| C · 6600～7500 | 原速 | 60.0 | 60.0 | 0 | 22.7 ms | 0.84 ms | 0.62 ms |
| C · 6600～7500 | 低端 | 29.8 | 7.5 | 223 | 526.0 ms | 14.74 ms | 16.03 ms |

同一份录像的第 1100～4100 帧还包含换场。中端档最长提交间隔 839.4 ms，原速 176.8 ms。两次最慢的逻辑帧都是第 1945 帧，脚本部分分别占 821.0 和 171.2 ms。低端 B 段 224 次回调全部补跑四次逻辑再提交。896 个逻辑帧耗时 28.5 秒，累计丢弃约 13.6 秒的追赶时间。低端 C 段第 7268～7290 帧附近出现多次特别慢的绘制。回放的 Wasm 堆达到 459 MiB，另有浏览器和显存开销。

## 优化顺序

1. **先拆分转场耗时**。在第 1757、1945 帧和触屏进入故事时分别量脚本调度、资源读取、PNG 解码、纹理上传及着色器准备。当前计时只能把长停顿定位到脚本调用期间。优先验证分批准备资源能否缩短最长停顿，同时保留资源首次使用的帧序。
2. **再压低实战成本**。低端 B 段脚本、绘制和混音合计约 30 ms，单帧预算只有 16.7 ms。先分析绘制批次中重复的 GL 状态设置与缓冲上传，再查脚本热点。补跑每帧仍会执行画布绘制，直接跳过可能损坏后续帧读取的贴图。
3. **用相同录像回归**。同时对比逻辑帧率、提交率和长帧。真实 Android 和 iOS 设备另测触控延迟、实际屏幕呈现与持续发热后的表现，特别关注高分辨率和较小内存机型。

## 复测

先按[开发与构建](../docs/DEVELOPMENT.md)构建独立版并在本机 8176 端口提供 `build/web` 或 `work/web-standalone`。需要 Playwright 和 Chromium。若未安装默认 Playwright，可给两支脚本传 `--playwright /path/to/playwright-core/index.mjs --browser /path/to/chrome`。本次 Windows 测试加了 `--use-angle d3d11`，其他平台用默认后端。核对报告中的 renderer 字段，软件渲染的结果单独记录。

```bash
node tools/calibrate_mobile.mjs --work work/mobile/calibration
# 以下为本次测试值，换电脑时按 rates.json 调整。复测分数误差超 10% 建议在空闲状态重新校准。
node tools/profile_mobile.mjs --game /path/to/th175 --rates 3.64 --work work/mobile/live-mid
node tools/profile_mobile.mjs --game /path/to/th175 --rates 11.66 --work work/mobile/live-low
node tools/profile_mobile.mjs --game /path/to/th175 --replay /path/to/reimu-stage1.rpy --rates 3.64,11.66,1 --work work/mobile/replay-a
node tools/profile_mobile.mjs --game /path/to/th175 --replay /path/to/reimu-stage1.rpy --rates 1,3.64,11.66 --work work/mobile/replay-b
```

回放模式传一个倍率时所有窗口采用相同档位。三个倍率依次对应 A、B、C 三段，前置菜单与 A 同档。每次测试写入独立的 `report.json` 和本地截图，检查 `completed` 为真。窗口边界允许因补帧或读取延迟偏移几帧，实际起止见 `from`、`to`。录像仅在本机，换用其他录像须核对场景和帧段。性能测试只回放至测量窗口结束，不能用作整局同步验收。
