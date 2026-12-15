# Proof coverage

Main audited: `2252f3c0ca706a4d41d39fc89b719b058f0e42d7`.

| Production surface | Evidence and limits |
|---|---|
| `core.mjs`: filename eligibility | `Scan.lean` proves properties of the abstract filter. Node regression exercises directory enumeration and direct selection; proof does not cover I/O. |
| `core.mjs`: page marker | `Paging.lean` proves next offset strictly advances and is inside the static result set; exact-end and overflow-side absence. 50 real calls with 61 files checked against BigInt arithmetic and an independent selecting predicate, including MAX_SAFE_INTEGER. Actual JS arrays are far smaller than MAX_SAFE_INTEGER, so rounded sums beyond it cannot become a valid page marker. |
| Filesystem path/open/read, bytes, cancellation | Existing Node cases are tests, not proofs; filesystem races/metadata and image decoders not modeled. |
| Pi tool registration, Android/Termux runtime and CI | Not formally verified; no live Termux or full Pi runtime in this pass. |

Recheck with Lean 4.35.0; run the paging replay with `node docs/proofs/paging-replay.mjs`. No package or production contract added by this phase.

## Full pagination walks

`PagingSnapshot.lean` proves that following page markers reconstructs the exact
ordered suffix for **any finite fixed list**, any positive page size, and
any starting offset (including at or beyond the end). The fuel bound is a
termination witness: each next marker advances by at least one.
The source linkage is `slice(offset, offset + limit)` as drop then take and
`offset + limit < length` as the transition. JavaScript list construction and
its numeric implementation are not extracted into Lean.

`node docs/proofs/paging-walk-replay.mjs` matched 81 page walks (229 API calls)
against independent suffixes on a temporary filesystem including tied timestamps
and a maximum-safe-integer start. The changing-directory controls reproduced
both a duplicate after insertion ahead of the cursor and a skipped item after
deletion ahead of the cursor. These are limits of live offset pagination, not a
contradiction of the fixed-list theorem. The existing live-offset mode is unchanged.

## Production snapshot continuation

The new opt-in mode retains the filtered, ordered rows in process and does not
rescan while serving a valid continuation. `StablePaging.serve` models the
lookup as an optional cache entry, directory equality, strict expiration and
the implementation's exact slice/next operation. Five further Lean statements
cover acceptance, exact page and next offset, independence from all live files,
eviction without fallback and full traversal on valid retained pages.
No JavaScript or TypeScript code is extracted from Lean; source correspondence
is by inspection and endpoint differential tests.

All 11 Node tests passed with temporary fixtures. The actual TypeScript wrapper
executed in a test double with an injected fixture directory. Live Pi/Termux,
the runtime clock and cache implementation, and atomic initial scanning are
not proved. Snapshot metadata does not preserve file contents.
