# Paging proof

`listScreenshots` in `extensions/screenshots/core.mjs` returns `items.slice(offset, offset + limit)` and sets
`next_offset` to `offset + limit` while that is below the item count, else `null`.

`Paging.lean` proves, for every list, page size above zero and starting offset:

- Following `next_offset` from any start returns that start's suffix of the list in order, each item once
  (`walkReturnsOrderedSuffix`). From offset 0 it returns the whole list (`allPagesRecoverInput`).
- Each next offset is larger than the last and inside the list (`nextAdvancesInside`).

The proof is about a model of that arithmetic, not about the JavaScript; LemmaScript reads TypeScript only.
`replay.mjs` ties the two together. It runs the real `listScreenshots` on a temporary folder and compares
88 pages with the compiled model, including offsets near `Number.MAX_SAFE_INTEGER`. It then walks a stable
snapshot while files are added and deleted between calls, and checks that the walk returns the first listing
exactly.

Outside the proof: the filesystem scan and its races, the snapshot cache's timing and eviction, image reads,
and the Lean compiler that builds the model for the replay.

## Run it

On Linux x64 or arm64 with Node 24.20 or later:

```sh
bash proofs/prove.sh
```

The script installs the pinned pdd-kit and Lean, builds the proofs, and runs the replay. The `pdd` CI job runs
the same script. `AxiomAudit.lean` fails the build if a proof uses `sorry`, `native_decide` or an axiom of its own.
