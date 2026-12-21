import { parseScript } from '../../../packages/shared/src/tokenizer';
import { createMatchContext } from '../../../packages/shared/src/matcher/context';
import { initialTrackingState, startTracking, update } from '../../../packages/shared/src/matcher/tracker';
import { simulateReading } from '../../../packages/shared/src/sim/simulator';
import { TALK_SCRIPT } from '../../../packages/shared/src/fixtures/scripts';

let ctx: any;
let state: any;
const g = globalThis as any;
g.TP = {
  load(text: string) {
    ctx = createMatchContext(parseScript(text));
    state = startTracking(initialTrackingState());
    return ctx.keys.length;
  },
  events(text: string, seed: number) {
    const sim = simulateReading(parseScript(text), { seed, substitutionRate: 0.08, fillerRate: 0.05 });
    return JSON.stringify(sim.map((s) => s.event));
  },
  stepJSON(json: string) {
    state = update(ctx, state, JSON.parse(json));
    return JSON.stringify({ c: state.confirmedTokenId, t: state.tentativeTokenId, s: state.status, j: state.jumpSuggestion });
  },
  stepObj(ev: any) {
    state = update(ctx, state, ev);
    return { c: state.confirmedTokenId, t: state.tentativeTokenId, s: state.status, j: state.jumpSuggestion };
  },
  noop(x: string) { return x; },
  script(n: number) { return Array(n).fill(TALK_SCRIPT).join('\n\n'); },
};
