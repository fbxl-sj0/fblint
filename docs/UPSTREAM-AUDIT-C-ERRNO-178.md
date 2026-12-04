<!--
    Project: fb-linter upstream rule audit
    File: UPSTREAM-AUDIT-C-ERRNO-178.md
    Purpose: Record the diagnostic boundary and private qualification of the
             FreeBASIC adaptation of clang-analyzer-unix.Errno.
    Responsibilities: Source pins, state transitions, C identity rules,
                      semantic requirements, limits and qualification evidence.
    This file intentionally does NOT claim shared integration, installation,
    native Linux execution or complete Clang Static Analyzer parity.
-->

# C errno policy, checkpoint .178

## Status

`FBL-API-028` is privately qualified on a warning-enabled O1 candidate. The
shared include, semantic selector, dispatcher, catalog, explanation, version
and inventory closure remain reserved while other checkpoints own overlapping
shared files. The private candidate was not installed.

The adaptation is deliberately classified as partial. It preserves the
upstream checker's three-state errno discipline and the portable result
contracts that can be proved from current FreeBASIC semantic facts. It does
not claim Clang Static Analyzer's complete symbolic value or memory-region
model.

## Pinned upstream reference

The implementation was checked against llvm-project commit
`35a10827d093d5890948c9ac362ac546464a67bc`.

| Upstream file | Local pinned copy | SHA-256 |
| --- | --- | --- |
| `clang/lib/StaticAnalyzer/Checkers/ErrnoChecker.cpp` | `build/c_errno_work/upstream_ErrnoChecker.cpp` | `1EA6A3451C26609054F247DE2F9869FEB6DCC5CBDEA25EB325680FCDF33EA7C9` |
| `clang/lib/StaticAnalyzer/Checkers/ErrnoModeling.cpp` | `build/c_errno_work/upstream_ErrnoModeling.cpp` | `BD4734B343DEDC2E9062520AF806540A6551C122A33AC9BEC8EC66AD9B68E770` |
| `clang/lib/StaticAnalyzer/Checkers/ErrnoModeling.h` | `build/c_errno_work/upstream_ErrnoModeling.h` | `0B24599EEBBD08A46F4B3AFC6D58EC80C1752DDC258B88DCA861E84CE9D92102` |
| `clang/test/Analysis/errno.c` | `build/c_errno_work/upstream_errno.c` | `79768B15EDD676FD0B522D261BBD2140EE7D38546064CBB9F369AF84DE076632` |
| `clang/test/Analysis/errno-stdlibraryfunctions.c` | `build/c_errno_work/upstream_errno-stdlibraryfunctions.c` | `F4EC2F9BF72B522C3A3B35661A2682FB905583CD39DEAA31695186EAB9DC4EA0` |
| `clang/lib/StaticAnalyzer/Checkers/StdLibraryFunctionsChecker.cpp` | `build/c_errno_work/upstream_StdLibraryFunctionsChecker.cpp` | `B6877293A2878A2AE19DC082F43924F3F11B8BDE64F455F05C1B4AA1D302F3D5` |

`StdLibraryFunctionsChecker.cpp` is pinned because its summaries define the
success, failure and unchanged-errno transitions consumed by the upstream
errno checker.

## Diagnostic state machine

The analysis carries one of three states on every retained control-flow path:

| State | Meaning | Relevant transition |
| --- | --- | --- |
| Irrelevant | No pending errno obligation. | Reads and writes are allowed. |
| Must be checked | A call such as `rewind` can report failure only through errno. | A read consumes the obligation. A write or another bodyless C call reports the unchecked value first. |
| Must not be checked | A modeled call succeeded and left errno unspecified. | A condition read reports an undefined value. A write makes errno usable again. |

The invalid-read policy follows the upstream default that allows a plain read
outside a condition. It diagnoses a Must-not-be-checked read when it controls
an `If`, `Select`, loop or conditional expression.

The three messages are kept distinct:

- `An undefined value may be read from 'errno'.`
- `Value of 'errno' was not checked and is overwritten here.`
- `Value of 'errno' was not checked and may be overwritten by function '<name>'.`

## FreeBASIC C identity boundary

Only a compiler-selected direct call to a bodyless external C procedure can
change the modeled state. The external linker alias is exact and
case-sensitive. Return family, fixed arity and the narrowly admitted `open` or
`openat` vararg suffix must match before a result contract can apply. A local
FreeBASIC routine whose source name resembles a C routine is therefore quiet.

The recognized errno accessors are:

`__errno_location`, `___errno`, `__errno`, `_errno`, `__error`, `_errnop` and
`__stdc_geterrnoptr`.

Their ABI must return the required pointer shape. Calls to an accessor do not
invalidate a pending obligation. The checker also recognizes an exact
bodyless external global alias named `errno`, including its compiler-recorded
read, write, read-write, address and ByRef roles. FreeBASIC `Err` and a local
identifier merely named `errno` are unrelated.

Procedure-local `Long Ptr` aliases retain an exact bit-set relationship with
the accessor result or the external global. Assignment, conditional `IIf`,
dereference, argument exposure and unknown-call escape are evaluated in
compiler order. An ambiguous or incomplete alias observation causes an
atomic refusal instead of a guessed diagnostic.

## Portable result contracts

The maintained table has 96 distinct, case-sensitive C aliases in 31 builder
rows. It implements five transition forms:

| Transition | Representative routines | Behavior |
| --- | --- | --- |
| Split success and failure | `fopen`, `open`, `close`, `socket`, `stat` | A proved success makes errno unavailable; a proved failure leaves it usable. |
| Preserve on success | `fgetpos`, `fsetpos`, `ftell`, `fileno` | The successful path preserves the incoming errno state. |
| Must check | `rewind` | The call creates an obligation to read errno before an overwrite or another C call. |
| Count relation | `fread`, `fwrite` | The result is related to the requested element count, including the zero-size boundary. |
| Zero-size boundary | `readlink`, `readlinkat`, `recv`, `recvfrom`, `send`, `sendto` | A zero request cannot be misclassified as a positive success or failure result. |

`ftello` intentionally uses the ordinary split contract. Result reasoning is
bounded to signed zero/positive/negative classes, pointer nullness, and the
two explicit count relationships. The checker does not infer arbitrary
symbolic inequalities.

## Control flow, source origins and publication

The module uses compiler-owned statement phases, sparse control-flow edges,
no-return reachability and original expression links. It evaluates nested
calls, short-circuit Boolean operators, compiler-lowered logical `IIf`
expressions and branch joins without depending on source-text order.

Physical include and macro origins are hash-verified. A macro-generated global
errno access must have the owning statement, macro reference and exact symbol
receipt before it is accepted. Reports point to the physical invocation. All
findings are staged first and published only after every referenced source and
reporting site has been verified.

## Atomic failure and resource limits

Every module must advertise current producer receipts for procedure linkage,
selected call arguments, parsed expression origins, pointer addresses and
pointer dereferences. Global binding roles, expression links, macro receipts,
control-flow facts and source hashes must also form a complete model. Missing,
damaged or contradictory evidence rejects the entire context.

The explicit limits are:

| Resource | Limit |
| --- | ---: |
| Contract aliases | 192 |
| Alias hash buckets | 257 |
| Concurrent states at an expression | 64 |
| Procedure-local errno aliases | 63 |
| Findings per context | 4,096 |
| Sparse state cells | 262,144 |
| Work units | 64 times the semantic identity ceiling |

Finding storage grows geometrically only within the fixed 4,096-entry ceiling.
State insertion deduplicates complete state records before allocating another
sparse cell.

## Private qualification

The exact O1 candidate is
`0CE7B1858933CFAE2150743F2932F5AD0BDCBD1E9A2C1841A360E2F53C4A3CCB`
and is 8,573,818 bytes. It was built with `-w all -exx -O 1`. The whole-product
build has 65 existing GCC warning lines and zero warning lines naming the new
module or any `CERRNO` function.

`test_c_errno_semantics.ps1` passed 37 cases and 25 exact diagnostic sites:

- 21 core sites and 4 external-global sites agree across Windows/gas,
  Windows/gcc and Linux/gcc frontend models;
- UTF-8, UTF-8 BOM, UTF-16 LE/BE and UTF-32 LE/BE pass for both Windows and
  Linux frontend targets;
- all six native fact sets have unchanged semantic-enabled and
  semantic-disabled compiler emission;
- suppression, ignore, semantic-disabled and non-writing fix modes pass;
- one-worker and four-worker CSV results are byte-identical;
- failed compilation and two genuine model replays behave as specified;
- five transport failures plus damaged capability, source hash, access role,
  access link and macro-symbol models refuse atomically with no findings.

The controller receipt is
`build/c_errno_work/private-qualification-o1.json`, SHA-256
`B11627EB42C5BD2BCFB88268ADA7E6837E14CA40E7AE953877445DCE9EAD8819`.
It pins 15 inputs, records 37 result rows and retains six independent native
fact summaries.

The installed linter reviewed the module and four fixtures with semantic
analysis disabled: 5 files, 0 errors, 97 warnings and 0 information findings.
All warnings were classified. The standalone include module has 94 `FBL310`
context warnings because its normal shared declarations are absent. The two
`FBL613` findings are deliberate FreeBASIC `Err` negative controls. The one
`FBL-INC-001` finding is the deliberately single-use include fixture. There
are no complexity findings after the access-index routines were separated.

The machine-readable audit record is
`docs/UPSTREAM-AUDIT-C-ERRNO-178-PRIVATE-QUALIFICATION.json`.

## Remaining limits

- The analysis is intraprocedural. It models exact local pointer aliases and
  unknown-call exposure, not arbitrary interprocedural pointer provenance.
- The 96-alias table is the portable selected subset needed for current LLVM
  errno behavior. It does not claim every platform extension.
- General symbolic arithmetic and unconstrained result relationships are not
  inferred.
- Linux frontend facts and emission parity are qualified, but native Linux
  execution was not performed.
- No automatic repair is offered for path-sensitive errno misuse.
- Shared integration, inventory disposition and installed-image replacement
  are not part of this private qualification.
- This checkpoint required no FreeBASIC compiler source or binary change.

<!-- end of UPSTREAM-AUDIT-C-ERRNO-178.md -->
