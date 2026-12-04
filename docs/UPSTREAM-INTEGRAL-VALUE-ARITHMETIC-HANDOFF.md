<!--
Project: fb-linter upstream audit
File: UPSTREAM-INTEGRAL-VALUE-ARITHMETIC-HANDOFF.md
Purpose: Preserve the qualified arithmetic and caller-private value prerequisite.
Responsibilities: Exact pins, native proofs, resource bounds and remaining targets.
This file intentionally does NOT close MmapWriteExec or authorize installation.
-->

# Native integer arithmetic and caller-private state

Historical4F18 snapshot: superseded by
[UPSTREAM-INTEGRAL-STORAGE-HANDOFF.md](UPSTREAM-INTEGRAL-STORAGE-HANDOFF.md).
The four storage cases listed below are fixed in that continuation. Its
region/call-result acceptance probes retain the next concrete work. The old
hashes and current-image wording below refer to the recorded4F18 snapshot.

This supersedes the0CB component snapshot in
[UPSTREAM-INTEGRAL-VALUE-FLOW-HANDOFF.md](UPSTREAM-INTEGRAL-VALUE-FLOW-HANDOFF.md).
It is a qualified prerequisite, not whole-target acceptance. The accepted
inventory remains mapped381/deferred314/partial276/NA2131:590 open of3102.
MmapWriteExec / proposed explicit-only FBL-SEC-028 remains deferred.

## Changes

The private value provider now preserves an unescaped automatic scalar across
unrelated calls, including calls in other arguments. This does not declare
callees pure. They may modify globals, heap and I/O state, but cannot access
the caller-private scalar through the observed program interfaces. Native
address, OFFSET, retyped/offset access and reference facts still prevent that
proof. Explicit argument writes, copybacks and unsupported effects do not
inherit it. Missing call-copyback metadata refuses analysis.

A native DECL-owned zero-fill no longer counts as an address escape. The
provider checks the exact DECL -> MEM-fill -> ADDROF -> VAR path, destination
identity and type, zero offset/fill byte and constant size equal to the owned
object's storage extent. This also supplies the scalar's actual zero value.
An address used by source code is not granted that exception. ANY declarations
remain unknown. Ordinary zero-filled locals can now be assigned and queried.

`fb_linter_integral_arithmetic.bi` is a separate reusable leaf. It evaluates
already-converted words, not source text: addition, subtraction, multiplication,
integer quotient/remainder and left/right shifts. Unary plus/negation integrate
with the existing bitwise and conversion query. Signed overflow, zero divisors,
the signed-minimum/-1 trap pair and out-of-width shifts remain unknown. Unsigned
wrap and signed right shift are handled without host signed overflow or traps.

The provider uses the selected operator NT width, then the destination's native
conversion. Actual Linux64 models show Long operands promoted to native Integer;
assuming32-bit arithmetic from the declarations would be incorrect. Shift
counts retain their full selected word so truncation cannot invent a valid
count. LongInt and ULongInt source storage are included using the actual
compiler datatype IDs13/14, not guessed from host Integer size.

The same bounds remain:1024 tracked variables,131072 cells per state vector,
depth64 and charged work budgets. There is no source parser, shared cache,
new compiler capability or compiler build.

## Current pins

All paths below are under `C:\fblint`, except the existing producer.

| Input | SHA-256 |
| --- | --- |
| `fb_linter_write_exec_candidate.exe` | `4F18E7037A67C3CE0D7D915B15681DFC8E7CA24FD28693D7023028128B2B8735` |
| `build/write-exec-work/fb_linter_write_exec.bi` | `186B52D236430A6EB476FDA0EC8D4D28A30DB7E10BEC5BE3C6179EFD891AEE5F` |
| `build/write-exec-work/fb_linter_integral_value_flow.bi` | `F1E0E99F27263EC40EEBD0676A643ED116D9101DDADD6DE5F3590E8965138FBE` |
| `build/write-exec-work/fb_linter_integral_arithmetic.bi` | `D4F01D5EA916130D06367323B8BD82B4718CA9CBA6E72455266AE1097DD83163` |
| unchanged `fbc/bin/fbc-semantic.exe` | `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8` |

`WRITE-EXEC-ARITHMETIC-QA02-BUILD.json` records the actual O0/-exx/-mt build.
Compiler output/warnings, frontend source drift and later build drift are zero.
Final canonical-source comparison also has zero drift. No source comment or
executable statement was changed after this build's qualification.

## Focused acceptance

The current image passes36 CLI controls with19 independently validated native
models and zero focused-input drift:

| Receipt | Cases | Models |
| --- | ---: | ---: |
| `WRITE-EXEC-FLOW-MATRIX01.json` | 14 | 10 |
| `WRITE-EXEC-VALUES-EXTENDED01.json` | 12 | 5 |
| `WRITE-EXEC-CORE-EXTENDED01.json` | 10 | 4 |

The new baseline fixtures have ten call-state sites and thirteen arithmetic
sites. Coverage includes joint selection, jobs1/4, binary and live collection,
Linux32, FreeBSD, macros, physical #Line locations, UTF16, fblite/deprecated,
real reference escapes and damaged consumed metadata. Earlier value/branch/
loop, interposition, ABI, no-fix, ignore and semantic-mode controls also pass.
The prior16-platform matrix is prior compatibility evidence, not rerun current
image acceptance. No unrelated whole-tree or capacity scan was repeated.

`INTEGRAL-ARITHMETIC02.json` independently compiles and executes the actual leaf
against typed native FreeBASIC operators:7548 comparisons pass,1916 unsafe or
unsupported combinations remain unknown, and20 explicit boundary controls pass.
The test executes integer arithmetic only, not the foreign API fixtures.

All14 authored BASIC inputs pass installed strict source-only lint with zero
errors/warnings/information. This is not semantic self-lint or whole-tree proof.

Retain the measured failures. CALL-STATE-GAP01 demonstrates seven misses in
the0CB image. CALL-STATE-QA01 finds nine of ten extended sites before the
DECL-fill distinction; QA02 passes ten. INTEGER64-GAP01 finds eleven of
thirteen sites before the datatype13/14 repair; ARITHMETIC-QA02 passes thirteen.
None of those failed receipts has been relabelled as passing.

## Measured work still open

`test_write_exec_remaining_storage.bas` and
`WRITE-EXEC-STORAGE-REMAINING01.json` are intentionally failing acceptance
probes. The native model is valid and accepted, but the current image reports
zero of four required sites:

1. An assigned BYVAL scalar parameter.
2. Explicitly assigned shared storage.
3. Explicitly assigned static storage.
4. A known local whose address is observed but not written.

These are concrete remaining cases, not only a hypothetical whole-engine gap.
Do not mark MmapWriteExec mapped or describe this prerequisite as its completed
implementation. Callee return values, general aliases and symbolic refinements
also remain outside the current provider. No inventory credit is claimed.

The least complex next step is the assigned BYVAL parameter. Its automatic
copy starts unknown and must remain distinct from BYREF/BYDESC storage. The
current candidate mask explicitly excludes PARAMVARBYVAL. No extra compiler
fact has yet been shown necessary for this case.

For subsequent shared/aliased work, distinguish unknown/untrackable storage
from tracked storage that calls may clobber. Never merely remove the current
escape/static/shared exclusions while preserving those facts through calls.
Nested argument calls must invalidate potentially accessible storage before a
value query. Different external/global symbols can also name the same storage;
direct writes must not leave stale sibling facts through an unproved alias.
Keep the accepted caller-private case and atomic publication invariant.

The integration owner retains common source/readers/catalog/version/inventory,
combined builds and installation. The three modules, ten protection fixtures
and one arithmetic unit remain private; owner adoption is not requested as a
completed upstream rule. Existing type/SELECT handoffs and public images are
unchanged. All owned handles are terminal. Temporary C/ASM/object/model outputs
are cleaned; there is one fixed worker image, not an executable archive chain.

<!-- end of UPSTREAM-INTEGRAL-VALUE-ARITHMETIC-HANDOFF.md -->
