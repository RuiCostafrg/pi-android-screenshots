import assert from "node:assert/strict";
import { mkdtemp, writeFile, utimes, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { listScreenshots } from "../../extensions/screenshots/core.mjs";

const dir = await mkdtemp(join(tmpdir(), "pi-snapshot-replay-"));
const names = Array.from({length: 19}, (_, i) => "image-" + String(i).padStart(2, "0") + ".png");
async function add(name, time) {
  await writeFile(join(dir, name), "image");
  await utimes(join(dir, name), time, time);
}
try {
  await Promise.all(names.map(n => add(n, 200)));
  let walks = 0, calls = 0;
  for (const limit of [1, 2, 3, 5, 7, 10, 19, 20, 50]) {
    for (const start of [0, 1, 2, 6, 12, 18, 19, 20, Number.MAX_SAFE_INTEGER]) {
      const observed = [];
      let offset = start;
      do {
        const p = await listScreenshots({limit, offset}, dir);
        observed.push(...p.screenshots.map(x => x.filename));
        assert.ok(p.next_offset === null || p.next_offset > offset);
        offset = p.next_offset;
        calls++;
      } while (offset !== null);
      assert.deepEqual(observed, names.slice(start));
      walks++;
    }
  }

  // Negative controls: the public API restarts enumeration every call.
  const first = await listScreenshots({limit: 2}, dir);
  await add("newer.png", 300);
  const inserted = await listScreenshots({limit: 2, offset: first.next_offset}, dir);
  assert.equal(inserted.screenshots[0].filename, first.screenshots[1].filename);
  await rm(join(dir, "newer.png"));

  await rm(join(dir, first.screenshots[0].filename));
  const removed = await listScreenshots({limit: 2, offset: first.next_offset}, dir);
  assert.deepEqual(removed.screenshots.map(x => x.filename), names.slice(3, 5));
  console.log({walks, calls, insertionDuplicates: true, removalSkips: true});
} finally {
  await rm(dir, {recursive: true, force: true});
}
