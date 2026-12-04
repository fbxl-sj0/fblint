<!--
Project: fb-linter upstream rule qualification
File: UPSTREAM-UNIX-API-HANDOFF.md
Purpose: Hand the isolated Unix allocation portability rule to integration.
Responsibilities: Scope, semantic contract, evidence and integration boundaries.
This file intentionally does NOT claim installation or inventory closure.
-->

# Clang Static Analyzer `optin.portability.UnixAPI` handoff

Status: isolated candidate qualified, shared integration pending.

Proposed public rule: `FBL-API-041`, explicit-only warning, category `api`.

Private qualification alias: `FBL-PTR-046`. The alias only reaches a frozen
dispatcher hook. It must not survive integration.

## Upstream boundary

The packet pins LLVM revision
`5d85b8770a6d322645b982948a10ba99f79d759d`, its
`UnixAPIChecker.cpp`, and `unix-fns.c`. The source file contains two different
checkers. This packet implements only `optin.portability.UnixAPI`, whose sole
predicate is a proven zero-byte allocation. It does not absorb the neighboring
`unix.API` checks for `open`, `openat`, `getline`, `getdelim`, or
`pthread_once`.

The selected allocation families are:

- body-free C `malloc`, `calloc`, `realloc`, `reallocf`, `alloca`,
  `__builtin_alloca`, `__builtin_alloca_with_align`, and `valloc` declarations;
- FreeBASIC runtime `Allocate` and `CAllocate`, which select `malloc` and
  `calloc` directly.

FreeBASIC `ReAllocate(pointer, 0)` is deliberately excluded. The existing
memory-size and ownership rules treat that form as a release operation, and
compiler/runtime code documents and uses the same contract. An explicitly
declared body-free C `realloc(pointer, 0)` remains reportable.

## Semantic predicate

The implementation accepts a call only after all of these facts agree:

1. The compiler selected a direct procedure identity.
2. A source procedure is a body-free C prototype with the exact external alias,
   target-width unsigned size formals, `Any Ptr` result, and the expected
   arity. A project implementation or incompatible declaration stays quiet.
3. A runtime procedure is the exact compiler-owned `Allocate` or `CAllocate`
   identity and signature. Similar spellings do not match.
4. The selected argument chain, formal bindings, default origins, original
   typed expressions, source-expression origin, phase membership, and target
   pointer width are complete.
5. The call is reachable in a complete compiler CFG.
6. At least one allocation-size argument is certainly zero. The proof supports
   constants, exact known-bit arithmetic, local stores and joins, and direct
   local scalar refinement on branches such as `If bytes = 0 Then`.
7. Address escape, opaque flow, incomplete edges, indirect calls, unstable
   values, wrong signatures, or missing facts cannot create a finding.

`calloc` produces one finding when either factor is zero. The rule does not
guess the product when neither factor is proven zero. Findings use the verified
physical call origin, are source ordered, publish atomically, and have no fix.

## Packet

The isolated work is under `build/unix-api-work`:

- `fb_linter_unix_api.bi`: proposed rule implementation;
- `fb_linter_unix_api_private.bas`: frozen-shell adapter;
- `fb_linter_unix_api_candidate.exe`: private multithreaded candidate;
- `unix_api_probe.bas`: 17 positive sites plus negative controls;
- body, signature, and empty controls;
- retained Win64 text/binary, Win32 text, and Linux text model pairs;
- `qualify_unix_api.py` and `UNIX-API-NATIVE01.json`;
- `qualify_unix_api_contracts.py` and `UNIX-API-CONTRACTS01.json`;
- pinned upstream sources and `REVISION.txt`.

The packet reuses the frozen integral known-bits provider from
`build/vla-size-work` and the current divide-zero branch-refinement machinery.
This is an integration dependency, not permission to edit either frozen packet.

## Qualification result

`UNIX-API-NATIVE01.json` records 12 passing cases:

- retained Win64 text at jobs 1 and 4 with identical output;
- retained Win32 and Linux text models;
- retained Win64 binary transport;
- live Win64 compiler generation;
- dry-run proof that no rewrite is offered;
- body-owning, incompatible-signature, and empty zero-finding controls;
- fresh Linux text and fresh Win64 binary transports.

Every positive transport reports exactly the 17 marked sites. Those sites cover
all upstream allocation identities, both `calloc` factors, native
`Allocate`/`CAllocate`, stored zero, a same-zero branch join, dominating zero
guards, and known-bit arithmetic. Positive-size, unknown-size, mixed-join,
project-body, wrong-signature, native `ReAllocate(pointer, 0)`, and unrelated
controls remain quiet.

`UNIX-API-CONTRACTS01.json` records 16 passing cases. Eleven damaged-fact cases
and one truncated model refuse atomically with no findings. Three complete but
incompatible identity/signature mutations remove only the affected `reallocf`
finding and keep the other 16 findings intact.

The installed linter's strict nonsemantic pass over all six authored `.bas` and
`.bi` files reports 0 errors, 0 warnings, and 0 information findings.

## Dedicated integration steps

Integration owns every shared edit and combined qualification:

1. Assign public `FBL-API-041` in the catalogue as an explicit-only warning in
   category `api` with no automatic fix.
2. Move or adapt `fb_linter_unix_api.bi` into `src`. Remove the private alias
   branch and use only `FBL-API-041`/`api`.
3. Replace the packet-relative integral-flow include with the integrated
   provider path. If `FBL-ARR-014` has not yet integrated that provider, import
   the two frozen VLA provider modules once and share them rather than creating
   divergent copies.
4. Include this module after the integral-flow and divide-zero providers, add a
   distinct `RunUnixApiChecks` dispatch, and add `FBL-API-041` to the semantic
   activation predicate so the compiler model is requested for explicit use.
5. Preserve the source-body, exact-signature, C-linkage, native
   `ReAllocate(pointer, 0)`, unknown-flow, and atomic-publication boundaries.
6. Rebuild the combined multithreaded tool, run the packet controllers against
   it under the public ID, then run only the integration-owned combined gate.
7. Installation, version updates, inventory closure, and audit retirement are
   integration-owned. This packet claims none of them.

Schema 27 already provides every required fact. No compiler, semantic reader,
contract reader, shared catalogue, main program, version, installed binary, or
FreeBASIC source change is justified by this rule.

<!-- end of UPSTREAM-UNIX-API-HANDOFF.md -->
