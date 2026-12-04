<!--
    Project: fb-linter upstream audit
    File: NATIVE-UNSAFE-API-AUDIT-126.md
    Purpose: Record the compiler-bound unsafe native API family.
    Responsibilities: Explain storage proofs, API contracts and audit accounting.
    This file intentionally does NOT claim installation or complete audit closure.
-->

# Native unsafe API calls

Qualification passed on one fixed private image. Seven whole upstream entries
close, reducing the authoritative backlog from 767 to **760**. Five deferred
and two partial entries are now mapped. Three existing BSD API mappings gain
GCC builtin coverage; those repairs are not three additional closures.
No entry was reopened or reclassified as inapplicable in this batch.

## Implemented propositions

| Upstream entry | FreeBASIC policy |
| --- | --- |
| clang-tidy insecureAPI.gets | FBL-SEC-011: actual unbounded C input |
| clang-tidy insecureAPI.strcpy | FBL-SEC-012: copy/append capacity review |
| clang-tidy insecureAPI.mktemp | FBL-SEC-019: temporary-name race |
| clang-tidy insecureAPI.getpw | FBL-SEC-020: unbounded password-record API |
| clang-tidy insecureAPI.vfork | FBL-SEC-021: shared-state process occurrence |
| clang-tidy insecureAPI.mkstemp | FBL-SEC-022: malformed atomic-creation template |
| Ruff S306 | FBL-SEC-019: stable temporary-name call policy |

The old SEC-011/012 physical-line dispatch and declaration-alias scanners are
retired. The shared schema-27 query requires a direct bodyless external
procedure, compiler-decoded alias, C linkage and selected ABI types. Local
implementations, hidden instance receivers, indirect calls, mangled C++
symbols and incompatible prototypes are not treated as these APIs. Win32
STDCALL remains distinct from CDECL; Win64 uses the unified platform ABI.

Original expression and statement ownership identify discarded calls,
continuations, inline branches, included CRT prototypes and macro expansions.
Source hashes and work limits are checked before publishing any findings.
Missing required receipts produce an atomic analysis refusal, not a partial
successful report. There is no compiler-less source-name fallback or fix.

These useful propositions follow the
[Clang security checker's implementation](https://raw.githubusercontent.com/llvm/llvm-project/main/clang/lib/StaticAnalyzer/Checkers/CheckSecuritySyntaxOnly.cpp).
The separate child-control-flow check for unix.Vfork, unchecked privilege
returns, the broader unsafe-buffer family and weak randomness remain open.

## Fixed buffer capacity

The new focused buffer query reads original address operands, declared
storage sizes, fixed bounds and compiler-selected subscripts. It handles
scalar and field ZStrings, byte arrays, nonzero lower bounds and multidimensional
offsets. Extent arithmetic is checked and compared with the compiler's total
array-element receipt. Runtime arrays, heap allocations and arbitrary pointer
aliases do not provide a capacity proof.

Each fixed ZString array element owns its own buffer. Contiguous neighboring
strings are not spare capacity. A regression copying eight characters plus
NUL into a ZString * 8 element exposed and corrected that boundary error.
Exact-fit copies into both the first and last string elements remain exempt.

A strcpy exemption needs room for the known C string and its terminating NUL.
The first embedded NUL ends that string; FreeBASIC's dynamic STRING length is
not substituted for C termination. Checked variants also need a sufficient
compiler-selected size_t bound. strcat never assumes an empty destination,
and a fortified operation that can abort is not automatically safe.

The GCC backend recognizes seven exact builtin equivalents: strcpy, strcat,
their checked variants, bcmp, bcopy and bzero. Other backends and arbitrary
__builtin_ names are not normalized. The
[GCC library builtin documentation](https://gcc.gnu.org/onlinedocs/gcc/Library-Builtins.html)
and [object-size checking contract](https://gcc.gnu.org/onlinedocs/gcc/Object-Size-Checking.html)
describe the equivalents. GCC's
[builtin definitions](https://raw.githubusercontent.com/gcc-mirror/gcc/master/gcc/builtins.def)
also include bcopy, which its manual's enumeration omits. A real local C
compilation and object-symbol inspection confirm its lowering.

## Temporary files and process APIs

The race policy distinguishes generating a name from atomically creating a
file. It includes twelve C/CRT name routines, including narrow/wide and
size-checked Windows variants. Buffer bounds do not remove the race. See the
[Microsoft checked-name API contract](https://learn.microsoft.com/en-us/cpp/c-runtime-library/reference/mktemp-s-wmktemp-s?view=msvc-170)
and [Ruff's stable S306 call policy](https://docs.astral.sh/ruff/rules/suspicious-mktemp-usage/).
Preview-only Python function-reference checks are not claimed.

The template policy checks compiler-constant mkstemp, mkdtemp and mkstemps
arguments. Six consecutive X bytes must immediately precede the suffix.
Scattered X bytes, embedded-NUL truncation and negative or oversized suffix
lengths are diagnosed. Unknown runtime text or suffix length stays unknown.
When the stronger mktemp race policy is disabled, its template check remains
available without duplicate findings. This follows the actual
[atomic-creation template contract](https://man7.org/linux/man-pages/man3/mkstemp.3.html).

getpw advice preserves replacement buffer lifetime and threading concerns.
The vfork policy warns on the occurrence, without pretending to prove what
the child subsequently does.

## Fixed-image evidence

The final image passes all five selected suites: native unsafe calls,
native security calls, close-on-exec, schema 27 and the focused legacy
security section. That includes 49 new-family product cases, 38 surrounding
security cases, 33 close-on-exec cases and 22 legacy cases.

Checks cover four language dialects, five BOM encodings, suppression
consumption, no-fix behavior, real CRT headers, native target frontends and
missing-receipt refusals. Linux i686, ARMv7-A and AArch64 models are frontend
and replay evidence, not Linux runtime executions.

All 1,166 frozen inputs match their originals; all 172 production source
inputs match the build pins. The snapshot is 8,902,502 bytes. See the
[qualification receipt](UPSTREAM-AUDIT-NATIVE-UNSAFE-126-QUALIFICATION.json).
This is not a fresh run of all 121 registered suites. Intermediate image
gates are diagnostic history, not substituted for final-image qualification.

The complete build reports zero FreeBASIC errors and 25 generated-C GCC
advisories. Installed fblint checks all fourteen created or changed BAS/BI
files: zero errors, 196 reviewed warnings. Existing style/include advice,
intentional unsafe fixture text, an implicit FOR counter false positive and
inappropriate constness advice for mutable API buffers remain. No dummy work
or broad suppression was introduced.

FBC and the shared installations are untouched. One private output slot was
reused for five builds after actual production changes; no executable
backup chain was made. Scratch remains on E:, with a 32 MiB snapshot cap
and at most two regression workers.

The guarded cleanup of twelve generated/failed-test files totaling 40,365
bytes was rejected before execution. Nothing was deleted and no retry was
attempted. The exact targets remain recorded in the private cleanup receipt;
they are not to be retried by a continuation.

<!-- end of NATIVE-UNSAFE-API-AUDIT-126.md -->
