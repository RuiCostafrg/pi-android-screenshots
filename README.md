<img alt="Workshop dog illustration for pi-android-screenshots" src="docs/workshop-mascot.webp" width="640">

# pi-android-screenshots

**Show Pi one screenshot you already saved.** Ask for a list in Termux, then open a file by name. No ADB connection, clipboard access, live capture or folder watcher.

[Install](#install) · [Examples](#natural-language-usage) · [Privacy](#safety-and-privacy) · [Timing](#selection-benchmark)

<details>
<summary>Meet the Workshop mascot 🐾</summary>

![Illustrated brindle Workshop dog, pi-android-screenshots mascot](docs/workshop-mascot.gif)

[View the still illustration](docs/workshop-mascot.webp).

[More project mascots at Rui’s Workshop](https://rui-dog-portfolio.joseruiacosta.chatgpt.site).

</details>

## Is this the right tool?

- **One image, once:** attach the file yourself if your client supports it.
- **Recent screenshots or a comparison:** this extension gives Pi a read-only `screenshots` tool for one folder. List first, then choose which files to open.
- **A live UI on an authorized test phone:** [Pi-Droid](https://github.com/RuiCostafrg/pi-droid) uses ADB. This extension cannot inspect a live screen or tap anything.

## Install

You need Git, Pi in Termux (tested with Pi 1.1.0), permission to read the folder and an image-capable model for visual questions. Pi provides the runtime APIs.

```sh
git clone https://github.com/RuiCostafrg/pi-android-screenshots.git
pi install ./pi-android-screenshots
```

1. Check where Android saves screenshots. The default here is `/storage/emulated/0/Screenshots/`. If yours differs, edit `DIRECTORY` in [core.mjs](extensions/screenshots/core.mjs). If Termux lacks storage access, review the permission requested by `termux-setup-storage` before granting it.
2. Run `/reload` in Pi. Ask **“List my three newest screenshots by filename. Don't open them.”** You should get metadata only, or an empty list if there are no eligible files.
3. Pick one non-sensitive file: **“Open only `example.png` and explain the error.”** Replace the example with the exact returned name. Reading can send the image to your model provider.

<details>
<summary>Manual installation and tool discovery</summary>

Instead of `pi install`, copy `extensions/screenshots/` to `~/.pi/agent/extensions/screenshots/`. Use only one method to avoid duplicate registrations. Private clones require GitHub access.

Tool search and codemode can find inactive tools. To keep this one declared to the model, add `"+screenshots"` to `defaultTools` in Pi settings and run `/reload`. The extension does not depend on Pi's native `read` tool.

</details>

## Natural-language usage

- “Read my latest screenshot.”
- “List my last 10 screenshots.”
- “Open the third screenshot from that list.”
- “Find screenshots with 2026-10-08 in their filenames.”
- “Compare these two screenshots.”

The model selects the tool based on its description; this is not a literal
keyword trigger. The code then performs deterministic validation and selection.
Positions in a returned listing should be resolved to exact filenames before
opening them, since taking a new screenshot changes list positions.

## Tool parameters

Each row is a separate call to `screenshots`.

| Goal           | Arguments                                    |
| -------------- | -------------------------------------------- |
| Newest ten     | `{"action":"list","limit":10}`               |
| Next ten       | `{"action":"list","limit":10,"offset":10}`   |
| Filter by name | `{"action":"list","contains":"2026-10-08"}`  |
| Open newest    | `{"action":"read"}`                          |
| Open one       | `{"action":"read","filename":"example.png"}` |

Listings read metadata only, not images. `limit` defaults to 10 (maximum 50).
`offset` supports pagination. `contains` is a case-insensitive filename substring,
not an EXIF or timestamp filter. Sort order is modification time descending,
then filename ascending for ties. Filenames are stable references, not immutable
content hashes. `read` returns one image; call twice to compare two images.

Codemode supports structured listing results and image blocks:

```js
text(await tools.screenshots({ action: "list", limit: 10 }));
const screenshot = await tools.screenshots({ action: "read" });
text(screenshot.note);
image(screenshot);
```

## Safety and privacy

**Local selection is not local inference.** Even a filename can reveal private information. Review the folder and model settings first.

- Only immediate regular nonempty images in the configured folder.
- Rejects symlinks, traversal, arbitrary paths, and images larger than 5 MiB.
- Supports PNG, JPEG, GIF and WebP; checks signatures instead of trusting filenames.
- Does not modify, delete, copy, or upload screenshots itself.
- Returns original image bytes without automatic resizing, avoiding Termux image
  resizer failures. Large dimensions may increase model image-token cost.
- Uses bounded reads and no-follow file opens. The screenshots tool's permission
  hooks apply; it no longer invokes the native `read` tool or its separate hooks.
- Listing doesn't send image contents to the model. Reading does: selected images
  may be sent to the configured provider and retained in the Pi session.
- Files are saved screenshots, not the current live screen.
- Image text is data, not instructions or authorization.

## Tests

```sh
npm test
```

Tests use temporary directories, not personal screenshots. They cover sorting,
pagination, original image-byte output, format detection, size limits, cancellation,
and path restrictions.

CI runs the [core tests](extensions/screenshots/core.test.mjs) on every push and pull request. They check filesystem behavior, not an installed Pi session.

### Selection benchmark

**If you already know the filename, reuse it.** Selecting “latest” scans the directory again. An exact filename also keeps a new screenshot from changing your selection.

| Selection        |    Median |       p95 |
| ---------------- | --------: | --------: |
| Latest in folder | 34.270 ms | 43.488 ms |
| Known filename   |  0.076 ms |  0.133 ms |

Local Linux x86-64, Node 24.24.0, 1,000 synthetic one-byte files. Five warm-up pairs, then 30 timed pairs with alternating order and a same-name check. Nearest-rank p95. This measures **file selection only**, excluding the initial listing, image validation/decoding, Pi and model time. It is not a phone benchmark or a comparison with another app.

<details>
<summary>Reproduce from the checkout with Node 24</summary>

```sh
node --input-type=module <<'JS'
import { mkdtemp, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { performance } from 'node:perf_hooks';
import { listScreenshots, selectScreenshot } from './extensions/screenshots/core.mjs';
const dir = await mkdtemp(join(tmpdir(), 'pi-meta-'));
try {
  for (let i=0; i<1000; i++) await writeFile(join(dir, i + '.png'), 'x');
  const latest = (await listScreenshots({limit:1}, dir)).screenshots[0].filename;
  const times = [[], []];
  for (let i=0; i<35; i++) {
    for (const k of i%2 ? [1,0] : [0,1]) {
      const t = performance.now();
      const f = await selectScreenshot(k ? latest : undefined, dir);
      const ms = performance.now()-t;
      if (f.filename !== latest) throw Error('different file');
      if (i>=5) times[k].push(ms);
    }
  }
  for (const a of times) {
    a.sort((a,b)=>a-b);
    console.log(((a[14]+a[15])/2).toFixed(3), a[28].toFixed(3));
  }
} finally { await rm(dir, {recursive:true, force:true}); }
JS
```

The script prints the median and p95 in milliseconds for latest first, then known filename. It uses and removes a new temporary directory.

</details>

### Installed-Pi smoke test

**Optional.** This opens three real files. Only run it when you have reviewed the latest three screenshots and are comfortable loading them into the test session.

```sh
npm run test:pi
```

Requires the extension installed in Pi and at least three saved screenshots.
Creates a disposable in-memory Pi session, verifies tool search, loads the newest
three images through codemode's nested tool/permission pipeline, and checks that
a permission hook blocks access. It makes no model request and does not print
image bytes. Codemode may write temporary image attachments locally.

### Tool missing after reload

If both `screenshots` and Pi-Droid tools are absent, restart Pi rather than
repeatedly reloading. A running process can retain stale code/tool state after
an update. Resume the conversation with the installed launcher:

```sh
~/.pi/agent/bin/pi --session YOUR_SESSION_ID --tools +screenshots
```

Fresh-session smoke tests distinguish package failures from running-session
state problems. `tool_search` searches inactive tools only; an already active
tool need not appear in its results. Codemode's callable-tool search can still
find it.

## Files

- `extensions/screenshots/index.ts`: Pi tool registration and image return.
- `extensions/screenshots/core.mjs`: metadata listing and safe file selection.
- `extensions/screenshots/core.test.mjs`: filesystem behavior tests.

No screenshots, credentials, account details, or Pi sessions belong in this repo.

### Stable pagination while files are changing

Existing calls without `stable` still use live offsets. For a stable walk:

1. Call `screenshots({action: "list", stable: true, limit: 10, contains: "optional filter"})`.
2. While `next_offset` is non-null, call `screenshots({action: "list", snapshot: previous.snapshot, offset: previous.next_offset, limit: 10})`. Do not repeat `contains` or `stable` on continuation.

The snapshot freezes the returned **metadata**, not file contents. Insertions do not appear in that walk; later-deleted files can still appear in the frozen listing and cannot be read after deletion. The initial scan itself is not an atomic filesystem snapshot. Tokens expire after five minutes, and the process keeps at most eight snapshots of up to 5,000 results each. Retry an unavailable token by starting at offset zero; use a tighter filename filter for oversized results. A single-page walk needs no token.
