# 魔理沙教程自动练习

保留 [Marisa 录像](../../share/story-marisa-1/story-marisa-1.rpy) 第 4,225 帧以前的按键和起始存档。基线的教程计数为 0，训练的第一种新操作在第 4,233 帧把计数推进到 1。共 4,530 帧，Chrome/Wasm 无 agent 回放时 3,721,817 条脚本记录逐条一致。

用 `train_web_autoplay.mjs` 复现时指定 `--seed-prefix 4225 --frames 4530 --from 4225 --to 4300 --target tutorial:1 --trials 1 --seed 1976`。

Windows 原版从该按键脚本生成了 3,441 字节的 `.rpy`，回放的 75 个同步检查全部通过。按现有移植对照规则，原版与宿主的 3,676,708 条脚本记录一致。
