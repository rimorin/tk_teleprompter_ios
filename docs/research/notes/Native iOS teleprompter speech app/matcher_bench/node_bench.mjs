import fs from 'node:fs';
const src = fs.readFileSync(new URL('./matcher.js', import.meta.url), 'utf8');
(0, eval)(src);
const TP = globalThis.TP;
for (const copies of [1, 10, 40]) {
  const text = TP.script(copies);
  TP.load(text);
  const evs = JSON.parse(TP.events(text, 7));
  const t = [];
  for (const e of evs) { const a = performance.now(); TP.stepObj(e); t.push(performance.now() - a); }
  t.sort((x, y) => x - y);
  const mean = t.reduce((x, y) => x + y, 0) / t.length;
  console.log(`node ${copies}x: n=${t.length} mean=${mean.toFixed(3)} p50=${t[t.length >> 1].toFixed(3)} p95=${t[Math.floor(t.length * 0.95)].toFixed(3)} max=${t.at(-1).toFixed(3)} ms`);
}
