export function evaluate(lines, {target, maxKnockdowns}) {
  let best = null, result = null;
  let previousCount = 0, tutorialHits = 0, falls = 0, continues = 0, hits = 0, damage = 0;
  let lastEvent = '', lastEnemy = null, phase = 0;
  for (const line of lines) {
    const metric = /^AUTOPLAY_(KNOCKDOWN|CONTINUES|HIT) \d+(?: (\d+))?$/.exec(line);
    if (metric) {
      const [, kind, amount] = metric;
      if (kind === 'KNOCKDOWN') ++falls;
      else if (kind === 'CONTINUES') {
        continues = Math.max(continues, Number(amount));
        phase = 0;
        lastEnemy = null;
      } else {
        ++hits;
        damage += Number(amount);
      }
      continue;
    }
    const match = /^AUTOPLAY_OBSERVATION (\d+) (\S+) (-?\d+) (\d+) (-?\d+) (-?\d+)(?: (-?\d+))?$/.exec(line);
    if (!match) continue;
    const [, n, event, stage, count, enemy, player, maxEnemy] = match;
    const frame = Number(n), tutorial = event.startsWith('tutorial_');
    if (tutorial) tutorialHits += Math.max(0, Number(count) - previousCount);
    previousCount = Number(count);
    const ending = event.startsWith('ending/');
    const boss = /_stage(\d+)/.exec(event);
    const rank = ending ? 10000 : boss ? 100 + Number(boss[1]) * 4 +
        (event.includes('_win') ? 3 : Number(/_stage\d+[bc]/.test(event)))
      : tutorial && event.endsWith('_end') ? 90 : tutorial ? 10 : 1;
    const stageReached = target.startsWith('tutorial:') ? tutorialHits >= Number(target.slice(9))
      : event === target || (target === 'ending/flandre' && /^ending\/flandre[ABC]$/.test(event));
    const knockdowns = Math.max(falls, continues);
    const reached = stageReached && knockdowns <= maxKnockdowns;
    const activeEnemy = Number(enemy) >= 0 && (maxEnemy === undefined || Number(maxEnemy) > 1);
    if (event !== lastEvent) {
      lastEvent = event;
      lastEnemy = null;
      phase = 0;
    }
    if (activeEnemy && lastEnemy !== null && lastEnemy <= 0 && Number(enemy) > 0) ++phase;
    if (Number(maxEnemy) > 1 && Number(enemy) >= -100) lastEnemy = Number(enemy);
    const detail = tutorial ? tutorialHits : activeEnemy
      ? 100 - Number(enemy) * 100 / Math.max(Number(maxEnemy ?? 1), 1) : -1000000;
    const survival = [-knockdowns, -continues, -hits, -damage];
    // A fight must end before comparing how cleanly it was won. For trials that
    // stalled, reward reaching a later stage and making progress in the fight.
    const score = stageReached
      ? [Number(reached), 1, ...survival, rank, phase, detail, -frame]
      : [0, 0, rank, phase, detail, ...survival, -frame];
    if (!best || better(score, best)) {
      best = score;
      result = {frame, event, stage: Number(stage), tutorialHits, enemyLife: Number(enemy), playerLife: Number(player),
        phase, knockdowns, continues, hits, damage, stageReached};
    }
  }
  return {score: best ?? [0, 0], result, reached: best?.[0] === 1};
}
export function better(a, b) {
  for (let i = 0; i < Math.min(a.length, b.length); ++i) {
    if (a[i] !== b[i]) return a[i] > b[i];
  }
  return a.length > b.length;
}
