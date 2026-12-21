// Runs the real listScreenshots on a temporary folder and compares every page with the proven model's.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtemp, rm, utimes, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { listScreenshots } from "../extensions/screenshots/core.mjs";

const paging = fileURLToPath(new URL(".lake/build/bin/paging", import.meta.url));
const dir = await mkdtemp(join(tmpdir(), "pi-screenshots-replay-"));
async function add(name, seconds) {
  await writeFile(join(dir, name), "image");
  await utimes(join(dir, name), seconds, seconds);
}
for (let i = 0; i < 23; i++) {
  await add(`image-${String(i).padStart(2, "0")}.png`, 1000 + Math.floor(i / 3)); // Ties every three files.
}

try {
  const expected = (await listScreenshots({ limit: 50 }, dir)).screenshots.map((x) => x.filename);
  assert.equal(expected.length, 23);

  // 1. Every page and next offset of a live listing, against the model.
  const cases = [];
  for (const limit of [1, 2, 3, 7, 22, 23, 24, 50]) {
    for (const offset of [0, 1, 2, 5, 21, 22, 23, 24, 2 ** 31, Number.MAX_SAFE_INTEGER - 1, Number.MAX_SAFE_INTEGER]) {
      cases.push([offset, limit]);
    }
  }
  const input = cases.map(([offset, limit]) => `${expected.length} ${offset} ${limit}`).join("\n");
  const proven = execFileSync(paging, { input, encoding: "utf8" }).trimEnd().split("\n");
  assert.equal(proven.length, cases.length);
  for (const [i, [offset, limit]] of cases.entries()) {
    const page = await listScreenshots({ offset, limit }, dir);
    const [first, last, next] = proven[i].split(" ");
    const rows = first === "-" ? [] : expected.slice(Number(first), Number(last) + 1);
    assert.deepEqual(
      page.screenshots.map((x) => x.filename),
      rows,
      `offset ${offset}, limit ${limit}`,
    );
    assert.equal(String(page.next_offset), next, `offset ${offset}, limit ${limit}`);
  }

  // 2. A stable walk returns the first listing exactly once each, while files come and go between calls.
  for (const limit of [1, 2, 5, 22]) {
    const seen = [];
    let page = await listScreenshots({ stable: true, limit }, dir);
    seen.push(...page.screenshots.map((x) => x.filename));
    for (let step = 0; page.next_offset !== null; step++) {
      await add(`new-${limit}-${step}.png`, 5000);
      await rm(join(dir, expected[expected.length - 1 - step]), { force: true });
      page = await listScreenshots({ snapshot: page.snapshot, offset: page.next_offset, limit }, dir);
      seen.push(...page.screenshots.map((x) => x.filename));
    }
    assert.deepEqual(seen, expected, `stable walk, limit ${limit}`);
    for (const name of expected) await add(name, 1000 + Math.floor(Number(name.slice(6, 8)) / 3));
    for (let step = 0; step < 30; step++) await rm(join(dir, `new-${limit}-${step}.png`), { force: true });
  }

  // 3. Control: the same changes make a live walk repeat a file.
  const first = await listScreenshots({ limit: 2 }, dir);
  await add("newer.png", 6000);
  const second = await listScreenshots({ limit: 2, offset: first.next_offset }, dir);
  assert.equal(second.screenshots[0].filename, first.screenshots[1].filename);
  console.log(`listScreenshots matched the proven paging on ${cases.length} pages and 4 stable walks`);
} finally {
  await rm(dir, { recursive: true, force: true });
}
