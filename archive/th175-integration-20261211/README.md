# th175 启动器接入验证

本记录覆盖 2026-12-11 以子树接入的 th175 普通版（[来源登记](../../docs/migration/th175-eagler-20261211.json)），以及用共享构建入口编出的 Runtime。源码身份是 [status.json](../../docs/adaptation/status.json) 中 th175/normal 的 `c710f7b7…3bb5`。

| 字段 | 内容 |
| --- | --- |
| 源码 | `ports/th175`，连接提交 `d575d332194d` 之上的分支 `feat/th175` |
| 构建 | `normal`；`th175.wasm` 3,174,672 字节，SHA-256 `261531b8…f9d151` |
| 公共库 | 本仓库 `common/`；th175 只用到构建配方要求的 `browser/directory-keyboard.mjs` 标记 |
| 环境 | Arch Linux x64，Node 24.22.3，Python 3，Emscripten 7.0.1，Bun 1.4.4；Chromium（Playwright 1243）无头，1440×900 |
| 检查编号 | BUILD-02、BUILD-03、BUILD-04、BUILD-05、BUILD-06 |

## 构建（BUILD-02～04）

```sh
TH175_VENDOR=/path/to/vendor node launcher/scripts/build-runtime.mjs --game=th175 --variant=normal --emsdk=/path/to/emsdk
```

构建计划列出实际的 SDK、`common` 和 `ports/th175` 路径。`build-eagler.mjs` 编出宿主，组装 `ports/th175/build-eagler/` 的 21 个文件，并在仓库内运行启动器的 Runtime 检查：文件名、功能声明、`original-files` 数据外壳、协议源码。[构建记录](production-build.json)列出每个文件的字节数和哈希，构建产物不含原版文件。

## 前端搭配单个游戏（BUILD-05）

稀疏检出 `launcher common tools docs ports/th175`。当前前端构建还会引用 `ports/th09`、`ports/th128` 中的模块，因此也要检出这两个目录。之后运行 `bun run build` 和 `EAGLER_DEVELOPMENT_GAMES=th175 npm start`。[联调脚本](launcher-run.mjs)在书库中操作真实页面，[运行记录](launcher-run.json)保存每一步的结果：

1. 安装窗口选择玩家自己的 `data.cga`、`data.cgb`、`game.exe`。5 秒后游戏数据和音乐都显示“已准备”，BGM 在 `data.cga` 里。
2. 点“开始游戏”。启动器依次发出三次 `resources`、`configure`、`launch`；Runtime 依次报告 `ready`、`transfer`、`runtime-info`、`first-frame`、`frame-health`、`audio-health`。约 23 秒出首帧，第 1,800 帧到标题。
3. 画布为 1430×804，在 16:9 框内绘制。按启动器转发的 Z 键，游戏从标题进入角色选择。
4. 从设置菜单“退出游戏”：启动器发出 `sync` 后返回详情页，“存档和配置文件管理”列出 `save.dat`、`system.dat`。

控制台只有开发服务器的账号接口 404、Emscripten 关于 `FS.analyzePath` 和主循环计时的提示。

## 来源（BUILD-06）

`ports/th175/LICENSE` 为 MIT 许可，Copyright (c) 2026 IAmNotGrass。上游提交和子树连接见[迁移记录](../../docs/migration/th175-subtree-20261211.md)。依赖源码的许可证随 Runtime 放在 `licenses/`，取得方式见 [开发说明](../../ports/th175/docs/DEVELOPMENT.md)。原版文件由玩家导入，不进仓库。
