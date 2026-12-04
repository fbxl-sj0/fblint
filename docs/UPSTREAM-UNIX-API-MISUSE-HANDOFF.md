<!--
Project: fb-linter upstream rule qualification
File: UPSTREAM-UNIX-API-MISUSE-HANDOFF.md
Purpose: Hand the isolated clang-analyzer-unix.API rules to integration.
Responsibilities: Scope, semantic contracts, evidence and ownership boundaries.
This file intentionally does NOT claim installation or inventory closure.
-->

# Clang Static Analyzer `clang-analyzer-unix.API` handoff

Status: isolated candidate qualified, shared integration pending.

Proposed explicit-only warning rules:

- `FBL-IO-024`, category `io`: invalid `open` and `openat` mode contracts;
- `FBL-API-042`, category `api`: invalid `getline` and `getdelim` pointer and
  buffer-size contracts;
- `FBL-THREAD-004`, category `thread`: automatic local `pthread_once` control
  storage.

Private qualification aliases are `FBL-PTR-046`, `FBL-PTR-045`, and
`FBL-PTR-044`. They only reach a frozen dispatcher hook and must not survive
integration.

## Upstream boundary

The packet pins LLVM revision
`5d85b8770a6d322645b982948a10ba99f79d759d`, `UnixAPIChecker.cpp`, and
`unix-fns.c` through the already frozen `build/unix-api-work` source copies.
Their SHA-256 values are `8857D2C3` and `48DD82B7` respectively.

This packet implements the FreeBASIC-relevant parts of `unix.API`:

1. `open` and `openat` with a proven active `O_CREAT` bit but no mode;
2. a supplied mode whose original typed expression is not integral;
3. arguments beyond the single permitted variadic mode;
4. null outer line-pointer or size-pointer addresses for `getline` and
   `getdelim`;
5. a proven non-null fixed buffer whose available extent is smaller than the
   caller-supplied size;
6. `pthread_once` control storage that is an automatic local object.

The neighboring `optin.portability.UnixAPI` allocation checker is already
frozen as the separate `FBL-API-041` packet and is not duplicated here.
Apple `dispatch_once` is excluded because its block-based API has no native
FreeBASIC call shape. The C-only undefined `*n` branch of the line-input check
is also excluded. Native FreeBASIC local scalars have deterministic
initialization, while an externally supplied or otherwise unknown pointee has
no value proof and remains quiet.

Existing C-library contract, stream-state, unsafe-permission,
close-on-exec, and condition-wait rules remain distinct. This packet does not
replace or broaden any of them.

## Semantic contracts

### Exact imported identity

Every rule requires a compiler-selected direct procedure identity, body-free C
linkage, the exact external alias, and the target signature. Similar spelling,
a project body, non-C linkage, or an incompatible signature stays quiet.

`open` and `openat` require the selected path, flags, and trailing vararg
positions. `getline` and `getdelim` require the target-width signed result,
character double pointer, target-width unsigned size pointer, delimiter where
applicable, and a typed stream pointer. `pthread_once` requires a typed control
pointer and a procedure-pointer initializer.

### `open` and `openat`

The active `O_CREAT` definition is resolved from compiler macro symbols and
repeatable replacement records. Nested object-like definitions are followed
with a depth limit. Identical replacement duplicates are accepted; conflicting
facts abort publication. Apple receives the same fallback as upstream only
when the active definition is unavailable.

Compiler known-bit flow proves the selected flags argument. A direct constant,
stored local, join, or bitwise expression reports only when the complete
`O_CREAT` mask is certainly set. A declaration initializer is accepted only
when it is the unique dominating assignment and the scalar has no address use.
Unknown flags remain quiet.

Argument counts come from the selected call. The noninteger-mode decision uses
the original typed source expression, not lowered vararg storage. Findings use
the exact flags, mode, or first excess argument location and have no rewrite.

### `getline` and `getdelim`

Null outer pointers are reported directly. A non-null outer line pointer is
followed only through a unique dominating local pointer assignment. The
pointee must resolve to fixed one-dimensional source storage. Repeatable array
bound records must agree, and the target element size determines available
bytes.

The size scalar is accepted at the call only through normal integral flow or a
unique dominating assignment with exactly one address use, which must belong
to the current call. Earlier aliasing, another address observation, multiple
writes, runtime bounds, nonzero offsets beyond the object, or incomplete flow
keeps the comparison unknown. A null inner buffer is permitted because the API
may allocate it.

### `pthread_once`

The control argument is followed through conversions and a unique dominating
local pointer assignment. A finding requires exact source storage with local
automatic duration and zero offset. Static local, shared, external, reference,
temporary, result, instance, and parameter storage is excluded. The diagnostic
names the actual control object, including through a pointer alias.

### Transaction and limits

All three checks require complete compiler capabilities, complete emitted
control-flow phases, bounded graph and value work, and physical expression
origins. Repeatable model facts are scanned with explicit budgets. Findings are
staged, source ordered, and published only after the full model transaction
succeeds. Missing, conflicting, truncated, stale, over-budget, or opaque facts
cannot produce partial output.

## Packet

The isolated packet is under `build/unix-api-misuse-work`. It contains 27 files
and 21,420,884 bytes, with no retained `.c`, object, assembly, or temporary
compiler products.

Important artifacts are:

- `fb_linter_unix_api_misuse.bi`, rule implementation, SHA-256 `FFF008E0`;
- `fb_linter_unix_api_misuse_candidate.exe`, warning-clean multithreaded
  private candidate, SHA-256 `1FB95A1F`;
- `unix_api_misuse_probe.bas`, ten marked positive sites plus safe and unknown
  controls, SHA-256 `ABCAB58F`;
- retained Win64 text and binary, Win32 text, and Linux text model pairs;
- incompatible-signature, source-body, and empty controls with retained Win64
  models;
- `UNIX-API-MISUSE-NATIVE01.json`, SHA-256 `4359C439`, with 14 passing cases;
- `UNIX-API-MISUSE-CONTRACTS01.json`, SHA-256 `8338B66E`, with 17 passing cases;
- `UNIX-API-MISUSE-READY01.json`, SHA-256 `1DDFD130`, which pins the packet,
  shared inputs, compiler, and installed linter.

The packet reuses the frozen integral known-bits provider from
`build/vla-size-work`. That is an integration dependency, not permission to
edit the provider packet.

## Qualification result

All 31 focused cases pass.

The native controller covers retained and fresh Win64 text, Win64 binary,
Win32 text, and Linux text transport; jobs-1/jobs-4 parity; live compiler
generation; dry-run proof that no rewrite is offered; and three zero-finding
identity controls. Every positive case reports the same ten marked sites with
exact location parity.

The contract controller covers five unavailable required capabilities, missing
argument count, missing phase membership, conflicting array bounds,
conflicting macro replacements, and a truncated model. Every damaged case
refuses atomically with no findings. Complete mutations for wrong external
aliases, an unknown create definition, a larger fixed buffer, and an incomplete
open phase remove only the findings whose proof was invalidated.

The installed linter's strict nonsemantic pass over all six authored
FreeBASIC `.bas` and `.bi` files reports 0 errors, 0 warnings, and 0 information
findings.

Schema 27 and the current B73 compiler provide every required fact. No compiler
or semantic-reader change is justified.

## Dedicated integration steps

Integration owns every shared edit and combined qualification:

1. Add `FBL-IO-024`, `FBL-API-042`, and `FBL-THREAD-004` to the catalogue as
   explicit-only warnings in categories `io`, `api`, and `thread`, with no fix.
2. Move or adapt `fb_linter_unix_api_misuse.bi` into `src`, remove the private
   alias branch, and replace the packet-relative integral-flow include with the
   integrated provider path.
3. Add a distinct `RunUnixApiMisuseChecks` dispatch and add all three public IDs
   to semantic activation. Do not merge this runner with the separate Unix
   allocation portability runner.
4. Preserve exact C identity, active macro resolution, original argument type,
   target-width extent, automatic-storage, unknown-flow, and atomic-publication
   boundaries.
5. Rebuild the combined multithreaded tool, rerun both packet controllers under
   the public IDs, then run only the integration-owned combined gate.
6. Installation, version changes, inventory closure, audit retirement, and any
   release claim remain integration-owned.

This packet claims no combined-tool acceptance, installation, or inventory
credit.

<!-- end of UPSTREAM-UNIX-API-MISUSE-HANDOFF.md -->
