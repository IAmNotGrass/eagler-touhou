# 魔理沙练到第一关

从 [Marisa 录像](../../share/story-marisa-1/story-marisa-1.rpy) 的起始存档开始，保留第 10,840 帧以前的按键。截断后的基线停在教程，训练补出的路线在第 11,174 帧进入第一关。共 11,450 帧，Chrome/Wasm 带 agent 和纯按键回放的两份 trace 逐字节一致。

用 `train_web_autoplay.mjs` 复现时指定 `--seed-prefix 10840 --frames 11450 --from 10840 --to 11050 --target marisa_stage1 --trials 1 --seed 4559 --edits 2`。
