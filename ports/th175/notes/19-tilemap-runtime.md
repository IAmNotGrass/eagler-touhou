# 教程地图恢复与图层绘制（2026-11-24）

目标仍为网页适配。`probe_tilemap.hpp` 重写 ATD1/ATM1 和可见格选择，`probe_tilemap_bindings.hpp` 接入 Squirrel 地图对象；同一实现经 wasm32 / SDL3 / WebGL2 运行。没有运行原版 exe，也不把原版模块打包进网页。

## 容器与资源

`stage.tiledef` 为 ATD1，233,025 字节；`tutorial_reimu.tilemap` 为 ATM1，24,032 字节。ATM1 的 32 字节头后按 layer-major、row-major 存放 u16 chip ID，0xffff 为空。教程为 200 列 × 12 行、grid=32、5 个图层，总计 732 个非空格。

ATD1 的 20 字节头包含记录数和 108 字节属性长度；每条记录为 u16 ID、27 个 int32 属性、一个自带长度和 GUID 的序列化资源。共有 399 条定义；教程实际引用 35 条，均为 Sprite 包裹 Image，合计 2 张共享贴图。其余定义包含 253 条 Frameset 子资源；遵循原版默认的“仅反序列化用到的 ID”，不因未引用的动画资源阻塞教程。显式 load_unused=true 时仍按支持范围处理，碰到未实现的动画资源报错。

Sprite 持有裁切矩形与中心六个 float，内部 Image 保存版本、嵌入标志和 NUL 结尾路径。当前支持外部文件、单帧 Image；不宣称 Frameset/FramePointer 已完成。头大小、层跨度、总长度、重复 ID、未定义 ID、嵌套资源长度、路径和有限浮点数均有边界检查；不接受截断或尾随数据。格式损坏报告明确诊断错误；没有文件时遵循原版包装器的 null 返回。

证据：ignored `work/ghidra-reports/tilemap-{api,core,loader,format,definitions,render}.txt`、`resource-serialization.txt`。主要入口为 TileMapAPI RestoreFile 0f3f3490 / 脚本包装 0f3f77a0，Layer.Draw 0f3f4430，Sprite 反序列化 0f381a90，Image 反序列化 0f380540。

## 对象和绘制

已注册 `_tilemap_restorefile`、`_tilemap_destroy`、`_tilemap_set_activearea`。地图公开 cols/rows/gridsize/numlayer 与 layer/chip 视图。Layer 提供 len、索引、get/put/clear/plot；chip 提供 source_file、shape、left/top/width/height、maskbits、barrier、flag0..9、value0..9。越界格读为 0xffff、写入忽略；属性变化和格变化对随后绘制可见。

视图及已发布的绘制命令持有状态和贴图，避免脚本 GC 后失效；显式 destroy 让状态失效，已排队图层绘制跳过。Squirrel `_get` 对未匹配属性使用 null-error clean failure，让 VM 继续查询实例默认 delegate；地图、图层和 chip 的 weakref/tostring/getclass 都可用。最初网页诊断曾在 world.nut:23 被 weakref 阻断，已修正并加入回归。

`canvas.plot(map.layer[z])` 保持延迟绘制，执行时读取最新格和属性；`layer.plot(canvas)` 按全局 active area 立即展开 Sprite 命令。两条路径不同。Layer.Draw 的粗选区使用 clip+translation，精判在缩放之前完成，最后的位置是 world×scale+translation−clip；不会把粗选区误改成通常的 camera−translation。遵循原版忽略 center/rotate 和调用方 blend/alpha 的行为，转发 RGB、强制 Sprite blend=1/alpha=1。clip 是整格可见性判断，不额外裁剪单个图块的四边形。

`_tilemap_create`、definechip/clearchip/storefile 等编辑器接口尚未实现；物理碰撞与液体生成属于后续模块。

## 对照验证

```bash
python3 -I tools/run_tilemap_checks.py
python3 -I tools/test_entry_probe.py work/entry-probe/entry_probe-sdl --sdl
python3 -I tools/build_web_probe.py --assets none --work work/web-standalone
```

`work/tilemap-tests/results.json` success=true，26 项脚本检查通过，包括真实地图恢复、默认 delegate/弱引用、所有权、属性与网格、坏数据、文件缺失和两条绘制路径的逐像素结果。

原版 tilemap 模块 SHA-256 固定为 `14a28392f45123939cfcf66274c2d4ed80f24d7f6521becc88af344fe0fe903d`。隔离执行原版网格操作、chip getter、Layer.Draw 指令，得到 **2,463 次网格检查、6,912 次属性检查、512 组绘制场景 / 5,213 次图块绘制**，顺序与 float 坐标完全一致。只有互斥量和图形接口使用适配器，不执行原版初始化器；Windows SEH 使用 Linux 线程描述符适配。Sprite.Translate 实际调用推入三个 float，不能直接按反编译的两个参数构造测试接口。

既有 Canvas 原版差分和 native GPU/脚本检查通过；Canvas GPU 增至 29 组 / 21,120 plot + 3,946 clear 像素，新增图层裁切、发布后修改、缩放/忽略项以及发布后销毁。活动对象原版差分和 28 项 API、旧宿主 52 项检查继续通过。

`work/tilemap-tests/tutorial-map-preview.png` 为真实贴图和图层的隔离渲染预览，背景尺寸由诊断脚本指定；不代表 story_event 已完整进入游戏或可操纵角色。

## 网页教程的实际边界

独立 Chromium 诊断 `work/web-tilemap-story-fixed/console.log` 在确认角色后运行原始 stage_tutorial_reimu.construct，成功恢复地图，读取 map_back_000.gif 与 text_reimu.png；world.initialize 已读取图层、chip 属性并合并碰撞格。第一处异常现为 `world.nut:112` 的 `_vspace_regist`，局部变量显示 tile 为 TABLE、chip_id=4、length=4、area_w=6400、area_h=384。这是新的真实未实现接口，不能用空函数略过碰撞。

构造失败时的 text_a 析构错误为次生异常；向 spawn 传播的仍是原始 _vspace_regist。story_event 的 catch 最后仍可能因未实现的 _regex_match 使 UI 显示 regex 错误。教程还没有完整初始化，也没有进入可玩地图；completeGame=false。

下一步是 vspace.avs：注册包装 01327180，commit 包装 013274e0，unregist 包装 01327330。已建立 ignored Ghidra 项目 work/ghidra-runtime/vspace，证据 work/ghidra-reports/vspace-entry.txt。regist 接收脚本对象、flags 和可选 space_id，返回管理句柄；commit 按 flags 读取 x/y、scale_x/scale_y、矩形、shape 等属性并更新实际空间对象，涉及脚本引用与属性缓存，不能只实现句柄计数。后续还有碰撞查询、接触列表、位置反馈和液体静态区域生成。

## 最终独立网页回归

`work/web-tilemap-tests/result.json` 的本阶段 success=true；这包含已知教程边界的验证，tutorial.completeGame=false，不是完整游戏通关验收。

- 标题 1,809 帧，角色选择 2,269，魔理沙 2,525，灵梦 2,785，X 返回标题 3,045；均 running。重进教程后记录真实 TILEMAP restored，3,500 帧的第一处异常为 _vspace_regist。
- 独立选择三个原版文件，解密导入 6,212 项 / 367,456,503 字节；禁止请求旧 assets/shaders/挂载表。44 HLSL 转换、布局和 ESSL 语法检查通过，约 893 ms；44 WebGL2 链接、11 组 / 2,777,088 通道最大字节误差 1。Canvas 29 组 / 21,120 plot + 3,946 clear 像素通过。
- 标题音频 RMS 0.0799459；存档 1,480 字节，重载前后 SHA-256 同为 b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。
- 独立游戏 Wasm 2,576,615 字节、编译器 5,325,253 字节，43 项源码摘要一致；不含原版包、assets/shaders 或预转换缓存。原版 save.dat 仍为 f020d93ceab8b13852d19c111638d5421585b05d018c5f25f6eeab4e987ff75f，system.dat 仍为空。未提交、推送或修改启动器生产注册。

复现（服务器仍为 8176，输出 work/web-standalone）：

```bash
node tools/test_web_probe.mjs --playwright /path/to/playwright/index.mjs --browser /path/to/chromium --url http://127.0.0.1:8176/ --import-dir /path/to/th175 --story --tutorial --work work/web-tilemap-tests
```

该测试要求实际创建 draw_effect、实际恢复教程的 200×12×5 地图和 35/2 图块/贴图，并以 _vspace_regist 作为第一处已知未实现接口；任意地图解析/绑定错误都会失败，不能把新的无关异常当作本阶段通过。
