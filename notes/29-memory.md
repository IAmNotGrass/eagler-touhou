# 29 · 宿主内存

2026-11-28。reimu-2（93,616 帧）跑完时 Linux 宿主峰值常驻 1,529 MiB，网页版在 1 GB 的 wasm 堆上限处分配失败（第 22 篇第十轮第 55 项）。原版是 32 位程序，不可能用这么多；宿主多占的部分来自下面几处，都已改掉。

## 测量

`TH175_MEMSTAT=N` 让宿主每 N 个渲染帧输出一行 `MEMSTAT`：常驻内存、glibc 堆在用量（mallinfo2）、Squirrel 持有的字节（`sq_vm_malloc` 计数）、活着的纹理及其大小、已解码的声音和 PCM 大小、各类脚本渲染对象的个数，以及 `MEMSTAT2`：vspace 节点（总数和活着的）、gameobject、trace 的对象表、SDL 音频队列里待播的量。`TH175_NODRAW=1` 只排空画布队列不画（与网页版的 script-only 相同），用来区分绘制和脚本两侧。网页版的进度行和结果带 `wasmHeapMiB`（wasm 内存只增不减，即峰值）。

```bash
TH175_MEMSTAT=10000 python3 -I tools/run_entry_probe.py --mode sdl --main --frames 93617 --replay work/oracle/inputs/reimu-2.txt \
  --trace /dev/null --saves-from work/oracle/reimu-2/fixture --no-liquid-streams \
  --vspace-memory work/oracle/runs/reimu-2-sync2/vspace-memory.bin
```

## 找到的问题

| 来源 | 现象 | 处理 |
| --- | --- | --- |
| BGM 整首解码后一直留着 | 脚本在开头创建全部 184 个声音对象，整局都持有；宿主第一次播放时把整首 OGG 解码成 48 kHz 立体声 float，之后不释放。第 50,000 帧已有 588 MiB。原版（audio_xa2）是流式播放 | 只保留最近播放的两首 BGM 的解码结果，更早的在不播放时释放，下次播放再解码。网页版上传给 Web Audio 之后 wasm 里的副本立即释放（浏览器有自己的一份），旧的 BGM 同样按这个规则释放 Web Audio 缓冲。音效（WAV）不大，保持解码 |
| vspace 节点永不释放 | 销毁的实体只标记为死亡，仍留在节点表里：第 60,000 帧 28,299 个节点里活着的只有 13 个 | 与原版相同，销毁的实体在下一帧 `avs_interactive`（`Space::frame()`）释放：其他实体接触列表里指向它们的位置置空（接触列表本来就把已删除的读成 0），候选缓存因为销毁时版本已变，本来就失效 |
| 网页版的声音副本 | 音效在创建时解码，第一次播放时才上传给 Web Audio，没播过的一直占着 wasm 堆；BGM 解码时整首解码、整首转换、再复制，同时有三份 | 音效创建时就上传并释放 wasm 里的副本（音频上下文还没建立时退回到播放时上传）；OGG 边解码边用一个 SDL 音频流转换成 48 kHz，按总长度一次预留，只留结果一份 |
| SDL 音频队列无限增长 | 宿主每帧放 800 个立体声采样（6.4 KB）进 SDL 音频流；对照回放比实时快约一倍，设备只消耗一半，其余堆在队列里，每帧约 3.8 KB，第 30,000 帧 112 MiB。实际游玩时显示器高于 60 Hz 也会这样，声音越来越晚 | 队列里待播超过约 0.2 秒时丢弃本帧的采样 |

## 结果

reimu-2 全程（Linux，对照配置）：

| | 改之前 | 改之后 |
| --- | --- | --- |
| 峰值常驻 | 1,529 MiB | 775 MiB |
| 第 90,000 帧常驻 | 1,517 MiB | 552 MiB |
| 解码的声音 | 一直增长到 588 MiB 以上 | 150–215 MiB（音效加最多两首 BGM） |
| vspace 节点 | 28,299（第 60,000 帧） | 几十个 |

网页版（Chrome，reimu-2 全程，trace 与 Linux 逐字节相同）：wasm 堆峰值从超过 1,024 MiB（分配失败）降到 **382 MiB**（启动后 266，之后 319、382）。纹理在 WebGL 里、声音在 Web Audio 里，都不在 wasm 堆中；剩下的主要是字体文件（9 个，约 130 MB，FreeType 需要整份数据）、脚本、资源文件的原始字节。上限仍设 2 GB。

Linux 上剩下的主要是纹理，约 250–290 MiB，随着加载过的资源增加而增加。原版开着资源缓存（脚本调用 `_composition_enable_resourcecache(true)`，从不清空），加载过的资源同样一直留着，所以这部分与原版的行为一致。若以后要再省，可以把音效改成按原采样率和声道存 16 位整数（现在约 100 MiB）。

2026-12-04：网页版的音频改走 SDL（第 15 篇），声音的 PCM 不再交给 Web Audio，而是留在 wasm 堆里：依神姐妹 Normal 全程（83,182 帧，trace 与 Linux 逐字节相同）峰值 **661 MiB**（启动后 319，之后 382、459、551）。仍在 2 GiB 上限之内；要再省，可以按上面说的把音效改成原采样率的 16 位整数。
