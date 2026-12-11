# 17 · Sprite 绘制与故事菜单

2026-11-24。网页适配继续沿用原版 Squirrel、Wasm/SDL3/WebGL2 与浏览器内 HLSL 转换。本轮增加静态 Sprite 的实际绘制，修正故事菜单进入时的可选缺图返回值，并支持输入提示所需的单色 RGB 指令。网页已进入实际角色选择，灵梦/魔理沙左右切换和 X 返回标题均已核对截图。FramePointer 动画、活动 gameobject、碰撞与液体仍需继续实现。

## Sprite 几何

Sprite 保留资源图像、left/top/width/height 和 center_x/center_y。Canvas 的 plot/blit 命令复制不可变区域参数，并持有底层图像引用，避免脚本释放 Sprite/资源后队列失效；不创建裁切后的新纹理，继续采样同一原始图像。当前支持单帧图像，动画资源仍明确拒绝直接绘制。

`probe_canvas_math.hpp` 把共享变换拆为 transform_quad，同时增加 sprite_geometry。普通 Image 的原有结果保持不变；Sprite 以其自身裁切 UV 和默认中心构造初始 quad，再应用命令中心、前置缩放、旋转、后置缩放、平移及屏幕归一化。width/height 的负数使用整个原始纹理尺寸，未从 left/top 扣减。Sprite 旋转方向与普通 Image 相反，已按原版差分核实。

Sprite 的 clipping 也沿用原版特例：先加源区域 left/top，负坐标修正和宽度限制采用原生运算顺序，重置默认中心，然后执行 Canvas.center；原代码对负 top 的修正作用在宽度上，未擅自改成常规裁切算法。所有中间浮点舍入按 binary32 保留。

原版证据保存在 ignored `work/ghidra-reports/sprite-geometry.txt`。相关原生函数：prepare `0f380df0`、clip `0f381100`、center `0f3813a0`、rotate `0f3814e0`、scale `0f3815a0`、translate `0f381640`、draw `0f381690`。反编译器对部分 float 位模式给出过 int 转换表述，已通过实际 SSE 指令与隔离执行核实。

## 缺少可选资源

标题选择 STORY MODE、确定 NORMAL 后，原版 menu_frame.enter 会请求 `data/resource/menu_frame/caption.png`；当前三个 Steam 包均没有该哈希。原生 create_resource 包装 `0f385db0` 在底层加载器返回空时直接返回 0，由 Squirrel 产生 null。宿主此前把这个分支抛为 resource not mounted，导致后续菜单退出。

现在有效路径缺少挂载项时记录 `RESOURCE missing ... native_null=true` 并返回原生 null；无效路径、坏参数与已挂载但无法解码的资源仍报错。没有补造原版不存在的图像。证据为 work/ghidra-reports/resource-missing.txt，Ghidra 只读处理已有项目。

## 输入提示的单色文本

故事菜单下一处调用为 input_guide.UpdateText，实际字符串重复使用 `\C[255,0,0]` 标记键盘提示。现在支持文本开头的单色 RGB 字节指令以及后续重复相同颜色；指令不计入字形、宽度或对齐。颜色独立保存，在 Canvas 的文字绘制边界与命令颜色相乘，原始 R8 字形覆盖不变。一次 settext 成功后才更新纹理/颜色，再次设置普通文字恢复白色。

当前不会默默吞掉混色、ruby 或未知指令：多个可见文本颜色不同仍明确报错，RGB 范围和语法分别校验。此为原本受限文本渲染器的单色子集，尚未实现完整富文本。新增字体回归比较指令前后的字形遮罩及布局，GPU 核对纹理覆盖、命令颜色与文本色相乘、publish 后更新的最终像素。原有字体 377 原版偏移检查、58,303 基础像素及 25,105 偏移像素保持通过，textbox/font API 共 31 项。

## 验证

```bash
python3 -I tools/run_canvas_checks.py
python3 -I tools/test_entry_probe.py work/entry-probe/entry_probe-sdl --sdl
node tools/test_web_canvas.mjs --playwright /path/to/playwright/index.mjs --browser /path/to/chromium
```

- 原版 Sprite 指令隔离差分 **1,024 组 / 16,384 分量，最大误差 0**，涵盖负数尺寸、分数源区域/中心、裁切、前后缩放、旋转及两种屏幕尺寸。适配器只替代纹理引用与图形提交边界，实际 Sprite 算术来自原版函数。原版模块 SHA-256 沿用 run_canvas_checks 的固定检查。
- 原有 Image **512 组 / 8,192 分量，最大误差 0**；队列 **36,000 操作 / 4,506 帧 / 10,092 次清屏** 继续通过。
- Linux 与 WebGL2 Canvas 共 **26 组 / 18,816 plot 像素 + 3,946 clear 像素**。新增四组核对单色文本 tint、atlas 源区域、默认中心叠加命令中心、Sprite 特殊 clipping 的最终像素；已有混合、shader、字体、纹理、origin、窗口缩放与 SDL 状态恢复检查保留。
- SQ 绑定检查共 31 项，验证 Sprite 工厂、负尺寸查询、plot/blit 路径及脚本释放资源后的实际 GPU 输出。宿主增加缺图 null 的回归，目前 52 项行为检查通过。

本轮日志：work/canvas-tests/sprite-regression.log、sprite-api.log、work/text-tests/story-color-regression.log、work/web-sprite-gpu.log、work/web-sprite-tests/result.json、work/entry-probe/sprite-host-regression.log。实际网页路径为标题 → STORY MODE → NORMAL → 角色选择。work/web-story-color/03-z.png 显示灵梦，04-ArrowRight.png 显示魔理沙，06-ArrowLeft.png 切回灵梦；日志记录对应 neutral.png 的实际加载。X 返回原始 title（日志 next scene -> title），随后重进角色选择成功。

`tools/probe_web_story.mjs` 可进行浏览器菜单诊断，--keys z,z,z 自动通过标题确认、STORY MODE 与 NORMAL；交互时需保持 TTY，可用 key z、key ArrowLeft、key ArrowRight、status、quit。每步存截图和状态、完整日志；无 TTY 时 stdin 会关闭并退出。宿主在 th175Status.scene 中只读报告原始 scene.current_label，辅助辨认实际场景；该读操作恢复 VM 栈，不改写脚本状态。current_label 在菜单线程期间可能为空，不能用它等于 story_select 作为进入角色选择的判据；自动验收结合原始 story_select 线程日志、资源加载及截图核验。

原版 exe 未启动，原版资源及存档未写入；全部私有证据、截图及生成程序继续保留在 ignored work。未提交或推送。

## 下一处实际边界

确认灵梦后原始脚本开始 tutorial_reimu。最先异常为 `data/event/script/tutorial_reimu.nut:7` 缺少 `_gameobject_spawn`；story_event.begin_event:649 的错误处理又调用尚未注册的 `_regex_match`，因此网页最终提示是后者。不能只修复 regex 就声称教程能运行。完整调用栈及原始错误见 work/web-story-color/console.log，最终状态见 15-status.png/state.json。下一步优先恢复活动 gameobject 的工厂、实例与生命周期，并核实事件脚本所需接口；FramePointer、动画、碰撞和水体仍未完成。

本轮独立构建仍位于 work/web-standalone，游戏 Wasm 2,527,495 字节，shader 编译器 5,325,253 字节。构建继续标记 completeGame=false；没有原版资源或预转换 shader 缓存。`test_web_probe.mjs --story` 增加角色选择、左右切换与返回标题回归，同时保留导入、shader、音频和存档检查。

## 最终独立网页验收

`work/web-story-tests/result.json` 为 success=true。选择本机三个原始文件后导入 6,212 项 / 367,456,503 字节；全部旧 assets/shaders/挂载表请求被拦截，仍正常启动。实际 44 次 HLSL 转换、UBO 布局和 ESSL 语法核对通过，编译约 926 ms。

- 1,805 帧标题，543/543 脚本执行，49 Canvas / 356 resources；1,949 帧标题主菜单；2,249 帧角色选择，54 Canvas / 410 resources。
- 右切魔理沙 2,509 帧，左切灵梦 2,765 帧，X 返回标题 3,025 帧；均 running，返回时 544/544 执行、61 Canvas / 434 resources。对应截图 character-select.png、marisa.png、reimu.png、return-title.png 已人工检查。
- 实际音频 RMS 0.0668673，存档 1,480 字节；IndexedDB 刷新前后 SHA-256 同为 b2ac0f6a5b8985b639187020a6d49f4868388a78bc90ac41b5b4374d9cebce3a。
- 同一独立网页的 WebGL2 Canvas 26 组 / 18,816 + 3,946 像素通过；真实转换后的 44 份 shader 全部链接，11 组 / 2,777,088 通道最大字节误差 1，UBO 和 SDL 状态恢复通过。日志 gpu.log / shader-gpu.log。
- build.json 的 39 个源码摘要与当前文件全部相符；独立目录无原版包/资源和预转换 shader；原版 save.dat 摘要仍为 f020d93ceab8b13852d19c111638d5421585b05d018c5f25f6eeab4e987ff75f，system.dat 仍为空。

复现：

```bash
node tools/test_web_probe.mjs --playwright /path/to/playwright/index.mjs --browser /path/to/chromium --url http://127.0.0.1:8176/ --import-dir /path/to/th175 --story --work work/web-story-tests
```
