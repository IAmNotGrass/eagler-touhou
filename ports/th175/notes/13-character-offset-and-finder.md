# 13 · 字符偏移与目录游标

本文是标题运行前的阶段记录；当前已显示标题，见 `14-title-runtime.md`。

2026-11-24，Steam build 10625938。`textbox.set_characteroffset` 与目录显式遍历已实现。结局、标题等场景的初始化、200_font 和 200_resource 已完成执行；**这不代表标题已绘制**。最终 main 日志为 **106 次尝试 / 105 次完成、41 canvas / 41 resources**，在 `data/script/init/200_sound.nut:15` 的 `_audio_create` 停下。105 是成功执行次数（93 个不同路径），包含原版目录游标带来的首项重复；不是 105 个唯一脚本。

## 字符偏移

- 包装 `0f38b4a0`，textbox 虚表 `0f3aa758 + 0xe0` → `0f375230`。参数为字符串、x、y，返回 null。原版忽略失败的字符串/数字转换，分别使用空字符串/0；宿主保留该默认值规则。
- 底层以首字符的 1–4 字节作为 map 键，写入 textbox 自身状态 `+0x4ac` 的树。后续同字符覆盖；多字符参数只取首字符，不解析 `\n` 等文本转义。宿主以严格 UTF-8 codepoint 作等价键；空字符串保存到键 0。
- `0f375460` 建立 glyph run 时将 map 的 x/y 复制至 run `+0x6c/+0x70`；设置新偏移不会改动已有 run，下次 settext 才使用新值。
- `0f375b10` 的逻辑布局不读偏移。`0f374440` 绘制时把偏移加到字的位置，再调用 `0f39f6c0` 向下取整；不改变 advance、行高、宽高和后续字的排布。`probe_text.hpp` 将这一步接入真实覆盖位图的位置计算，并保留 binary32 加法舍入。
- 原型限制：UTF-8 codepage 65001、有限且绝对值不超过 32768 的偏移；非法 UTF-8、其他 codepage 和超大位图明确报错。富文本/ruby、文字 Canvas plot、完整 atlas 仍未实现。

## 目录游标

新增 `_system_get_filename`、`_system_find_next`、`_system_find_close`，分别对应 `0f83a740 / 0f83a640 / 0f83a6d0`。使用挂载目录的 `.index`；不访问任意宿主目录。

原版 system API 虚表为 `0f860924`，创建 `0f831e50`、推进 `0f832c80`、释放 `0f832f40`。`.index` 分支创建时先复制 names[0]，next cursor 却仍为 0，因此第一次 find_next 会再次返回首文件。耗尽后 false，文件名缓冲保留最后一项。foreach 的 `_nexti`（`0f83aeb0`）在 null 索引时只返回 key 0，之后调用同一个推进方法；`_get`（`0f83af80`）忽略给定索引，只读当前缓冲。宿主已据此修正原先“按索引独立读取”的实现。

空结果仍返回 finder 实例，内部无有效项；get_filename 为 null、find_next 为 false、foreach 为空。关闭后宿主标记句柄失效并安全回收列表，重复关闭无操作；原版包装释放后未清空指针，后续使用可能悬空，本宿主不复刻该内存错误。现有 fnmatch 过滤仍是普通 glob 子集，未声称覆盖原版正则转换的全部边界，也未重建 Win32 实体目录回退。

## 验证

```bash
python3 -I tools/run_text_checks.py
python3 -I tools/run_finder_checks.py
SDL_RENDER_DRIVER=opengl SDL_AUDIO_DRIVER=dummy python3 -I tools/run_entry_probe.py --mode sdl --main
```

- 字符偏移 **377 项原版指令检查**：144 次 map 设置，UTF-8 四种长度、首字符匹配、覆盖、已有 run 拷贝、实例隔离、布局不变和 257 组原版 floor 对照。执行本地 composition 模块的真实 setter/parser/layout/floor，内存分配、字符步进和字体服务为适配器；布局使用合成字形度量。未运行原版构造、模块入口或 DX11。
- 12 组偏移、左/中/右及上下对齐组合：逐像素验证字形覆盖是基准字形的精确平移，其他字符不受影响；实际 SDL/OpenGL 上传回读 **25,105 像素**完全一致。
- 既有 9 字体、256 LUT、6 原版按钮布局、4 组 / **58,303 GPU 像素**和字体 shader 7,295 可见像素检查继续通过；字体/文本/target API **27 项**通过。
- 目录 **184 项原版推进指令检查**：0、1、2、7、158 项合成列表，SSO/长文件名存储、重复首项、耗尽缓冲及 null。测试只运行 `.index` 推进分支，构造初态来自反编译证据；不运行 Win32 查找 API。
- 无 SDL / SDL 宿主分别 **39 / 44 项**通过，含显式循环、foreach 共享游标、重复首项、耗尽、关闭和空句柄。

两个 native runner 在执行前验证已知模块 SHA-256。原版/派生报告仍只存在 ignore 的 work：`text-character-offset.txt`、`text-offset-vtable.txt`、`text-offset-core.txt`、`system-get-filename.txt`、`system-finder.txt`、`system-finder-core.txt`。结果在 `work/text-tests/results.json`、`work/finder-tests/results.json`。

最终启动日志：`work/entry-probe/offset-finder-main.log`。早一份 `text-offset-main.log` 的 get_filename 缺失已解决。失败 main 不 flush 初始化绘制队列，没有游戏帧驱动，也没有标题截图。

## 下一步

真正缺失的是 `_audio_create(1, "data/se/anchor_hit.wav")`；`data/se/.index` 找到 158 项。需实现实际音频对象及生命周期，再推进 WAV 音效和 OGG BGM 加载、播放/停止/音量/循环/位置等语义，不能用无声空对象略过。现有 SDL 后端只有设备、主音量和测试 WAV 队列，并没有游戏音频对象。

已保存初步报告 `work/ghidra-reports/audio-create-api.txt`：创建包装 `08d97200`，调用 audio factory 虚表 +0x0c；音频实例 getter/setter `08d97c20 / 08d97d90` 提供 polyphony_type、polyphony_max、interval、volume，is_playing 包装 `08d97f70`。尚未逆出底层构造/解码与混音，不能据这些包装宣称已还原音频。

本轮未启动原版 exe、未改原版资源或存档，未提交或推送。save.dat / system.dat 哈希仍为 `f020d93c…ff75f` / `e3b0c442…b855`。标题、浏览器 WebGL2、WASM 和前端接入仍未完成。
