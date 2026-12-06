/**
 * Exports the TypeScript engine's 365-day golden summary as JSON — the same
 * fields, in the same shape, that packages/engine/test/determinism.test.ts
 * snapshots — so the Swift port can be checked against it (docs/IOS-PLAN.md D3).
 *
 * From packages/engine/ (tsx is installed there):
 *   npx tsx ../../ios/SilbakEngine/scripts/export-golden.ts \
 *     > ../../ios/SilbakEngine/Tests/SilbakEngineTests/Fixtures/golden-v3.json
 *
 * Only meaningful while the two engines are meant to agree. Once the Swift
 * engine diverges deliberately (D12), retire the fixture and its test rather
 * than regenerating it to match.
 */
import { generate } from "../../../packages/engine/src/index";
import { EPOCH } from "../../../packages/engine/src/version";
import { dateRange } from "../../../packages/engine/test/dates";

const summary = dateRange(EPOCH, 365).map((dateKey) => {
  const p = generate(dateKey);
  return {
    number: p.number,
    dateKey: p.dateKey,
    troop: p.troop.map((a) => `${a.name}:${a.age}:${a.build}:${a.silver}:${a.scar}`),
    clues: p.clues.map((c) => `${c.kind}|${c.text}`),
    space: p.space,
    par: p.par,
    solution: p.solution.order,
  };
});

console.log(JSON.stringify(summary, null, 1));
