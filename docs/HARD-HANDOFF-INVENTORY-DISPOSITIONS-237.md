<!--
    Project: fb-linter upstream rule audit
    File: HARD-HANDOFF-INVENTORY-DISPOSITIONS-237.md
    Purpose: Recommend current inventory dispositions for installed hard rules.
    Responsibilities: Separate whole useful mappings from qualified partial
                      adaptations and give the integration owner exact rule IDs.
    This file intentionally does NOT edit the generated inventory, regenerate
    catalogs, claim new qualification, or authorize product promotion.
-->

# Hard-rule inventory disposition recommendation

Ruleset `2026.10.237` contains the implementations listed below. The current
inventory still carries historical `deferred` text for all ten rows. These are
owner-ready recommendations; the sole integration owner retains inventory and
generator ownership.

## Recommended dispositions

| Upstream rule | Recommended disposition | FreeBASIC rule | Reason |
|---|---|---|---|
| `clang-analyzer-unix.Stream` | mapped | `FBL-IO-023` | Implements the useful FreeBASIC C `FILE Ptr` state machine: acquisition failure, aliases, closed and EOF/error states, invalid seek origins, escapes and leaks. Unknown or escaped ownership remains conservative rather than becoming a different missing rule. |
| `clang-analyzer-unix.StdCLibraryFunctions` | partial | `FBL-API-027` | The qualified policy explicitly implements portable, definite pre-call violations. General symbolic ranges, dynamic extents, postconditions and target-conditioned extensions remain outside the diagnostic. |
| `clang-analyzer-unix.Errno` | partial | `FBL-API-028` | Implements the upstream three-state errno discipline and portable result contracts for 96 aliases. General symbolic arithmetic, arbitrary interprocedural provenance and additional target extensions remain open. |
| `clang-analyzer-unix.cstring.BadSizeArg` | mapped | `FBL-API-029` | Implements the upstream narrow `strncat`, `strlcpy` and `strlcat` size-argument policy at compiler-selected C calls. General bounds checking is intentionally a different policy. |
| `clang-analyzer-unix.cstring.NotNullTerminated` | mapped | `FBL-STR-023` | Proves definite non-termination for fixed source storage and exact selected string arguments. Dynamic or ambiguous storage remains unknown, which is the sound analyzer boundary. |
| `clang-analyzer-unix.cstring.NullArg` | mapped | `FBL-API-029` | Diagnoses definite null arguments at exact compiler-selected C string and memory calls; unconstrained pointers remain unknown. |
| `clang-analyzer-unix.cstring.UninitializedRead` | mapped | `FBL-MEM-004` | Tracks initialized bytes and reports the first definite missing source byte for selected raw-memory reads. Heap and ambiguous regions remain outside this fixed-storage proof. |
| `clang-analyzer-core.CallAndMessage` | mapped | `FBL-PTR-040`, `FBL-PTR-001`, `FBL-INIT-001`, `FBL-INIT-003` | Covers all applicable FreeBASIC portions: unsafe procedure-pointer calls, ABI arity, hidden method receivers, delete inputs, scalar const inputs, plain-record inputs and a proved local pointee alias. Objective-C message behavior is not expressible in FreeBASIC. |
| `clang-analyzer-security.cert.env.InvalidPtr` | partial | `FBL-PTR-041` | The qualified policy explicitly covers the useful FreeBASIC FFI portion with exact C identities and intraprocedural pointer flow. Arbitrary interprocedural aliases and optional strict `getenv` invalidation are not included. |
| `clang-analyzer-security.PointerSub` | mapped | `FBL-PTR-042` | Adapts the checker to FreeBASIC semantics as an element-distance meaningfulness warning and proves distinct concrete storage paths. It correctly avoids claiming C undefined behavior. |

`clang-analyzer-security.PutenvStackArray` is already mapped to `FBL-PTR-043`
and requires no disposition change.

## Evidence boundary

`HARD-HANDOFF-CURRENT-STATUS-237.json` pins the installed image, current module
hashes, exact hook counts and eleven successful explanation runs. The original
policy and focused qualification documents remain authoritative for behavior:

- `UPSTREAM-AUDIT-C-LIBRARY-CONTRACTS-175.md`
- `UPSTREAM-AUDIT-C-ERRNO-178.md`
- `UPSTREAM-AUDIT-C-STRING-183.md`
- `UPSTREAM-CALL-AND-MESSAGE.md`
- `UPSTREAM-AUDIT-ENVIRONMENT-POINTER-194.md`
- `UPSTREAM-AUDIT-POINTER-SUBTRACTION-197.md`
- `UPSTREAM-AUDIT-HARD-HANDOFF-20261010.md`

The generator should use `-RefreshDisposition` for these historical rows so
their obsolete pre-integration rationales cannot survive regeneration. The
owner should run the existing fresh, stale and already-mapped reducer controls,
not a broad semantic matrix, because this change is inventory-only and all
runtime inputs are already pinned.

<!-- end of HARD-HANDOFF-INVENTORY-DISPOSITIONS-237.md -->
