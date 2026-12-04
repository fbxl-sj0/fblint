# Raw memory operations on nontrivial records

Owner: medium implementation worker `01a11122-c112-7b00-9ebe-3a57f9e92562`.
Private root: `C:\fblint\build\raw-memory-nontrivial-work`.
The integration task owns shared composition, acceptance and installation.

This packet completes the meaningful FreeBASIC branches of clang-tidy
`bugprone-raw-memory-call-on-non-trivial-type`, including its `cert-oop57-cpp`
alias, through existing `FBL-PTR-024`. It adds no rule ID. The CSV's older
alias rationale about the removed memory-comparison rule is stale: OOP57 is
an alias of the raw-memory rule, not suspicious-memory-comparison.

## Behavior and compiler facts

Keep three distinct operations: filling records with construction/lifetime
operations, copying records with nontrivial copy operations, and comparing
records that declare value-comparison operators. The existing CLEAR/memset
storage policy is retained and publishes once. New copy classification uses
the compiler's selected mutable/Const copy constructors and LET procedures,
recursive value fields, runtime arrays, base records and virtual storage.
An ordinary default constructor or destructor alone does not prove that copy
operations are nontrivial. Plain records and pointer-only fields are controls.

The new copy/comparison paths read original selected-argument expressions
before the C ABI erases pointee types. Explicit Any/byte pointer views remain
representation-access controls in those paths. Counted APIs require an actual
SizeOf query of the destination record type. An equal numeric literal, an
unrelated equally sized type, a zero count, or a pointer-size query is not
that evidence. This is review advice; no automatic rewrite is supplied.

Actual direct C ABI aliases, arities and formals are checked for memset,
memcpy, memmove, memccpy/_memccpy, strcpy, strncpy, stpncpy, memcmp, strcmp and
strncmp. The LLVM test uses artificial three-argument strcpy/strcmp and
void-returning prototypes. This adaptation checks real ABI forms, including
two-argument string calls and four-argument memccpy. Source-body impostors
and incompatible return/size signatures are controls. FreeBASIC comparison
operators are nonmember procedures; accepted selected formals identify the
record types for all six comparison operators.

Three semicolon-delimited canonical-name policies implement the upstream
configured API counterparts: `--raw-memory-set-names`,
`--raw-memory-copy-names`, and `--raw-memory-compare-names`. The same keys work
in configuration files and appear in help/effective configuration output.
Configured counterparts consume two operands and a target-sized byte count;
they may have source bodies. A call matching conflicting contracts fails
analysis rather than choosing a policy arbitrarily.

No producer changes were needed. Selected special-member edges, record and
field inventories, original arguments, SizeOf queries, ABI observations and
evaluation phases are already supplied by the pinned compiler. Missing
required observations fail before this check publishes its findings.

## Private composition

The parent is sealed `container-size-empty-work/COLLECTION-EMPTY-READY01.json`,
SHA256 `E47A620C4FE4718A88C529B7421FCFB810F7718DEF66B6651B12F92ADFCF57E0`.
Its producer is retained by reference, SHA256
`1E236AFE3D037B995757918CD74E93F2825D21ECC01279CF3BBEC1D2C02DF468`.
There are 676 pinned BASIC source inputs and only three private overlays:

- `src/fb_linter.bas`: option storage, parsing, help and configuration output.
- `src/fb_linter_memory_raw_rules.bi`: helper include, staged findings and reporting.
- `src/fb_linter_raw_memory_nontrivial.bi`: new semantic classifier.

`raw-memory-adoption.patch` replays against the sealed preimages. Two patch
check/apply steps pass. Current shared entry-point changes need reconciliation
by the integration owner. Five inherited generated registry/policy outputs
are unchanged and hash-checked; no shared registry generation is requested.

## Qualification and adoption boundary

`RAW-MEMORY-RULE01.json` records twelve models and fifteen analyses on win64,
win32 and linux-x86_64, with 123 exact physical diagnostic sites. It covers
custom LET/copy construction, nested and array-managed fields, dynamic arrays,
bases/virtual objects, all six comparisons, C aliases, configured wrappers,
and positive/negative type and size controls.

`RAW-MEMORY-CONTROLS01.json` records seventeen controls: unavailable required
capabilities, removed original-argument observations, atomic failure, binary
transport, ignored rule, source-preserving fix mode, counterpart configuration
and conflicts, stale source, and public help.

`RAW-MEMORY-RUNTIME01.json` records two native win64 runs at O0/O2 and six
deterministic witnesses. They show construction invariants, custom assignment
and value comparison differing from raw byte operations using integer-only
storage. Cross-target models are not claims of native Win32/Linux execution.

`RAW-MEMORY-LINT01.json` records installed strict text/style review separately
from private semantic qualification. `RAW-MEMORY-NEIGHBORS01.json` checks the
adjacent fill rules and inherited collection rule. No unrelated broad suite
or shared build was run.

Use `RAW-MEMORY-READY01.json` as the final manifest. Shared acceptance is false,
installation is false and inventory credit is zero until integration adopts
and qualifies this packet. The global rule campaign remains incomplete.

<!-- end of UPSTREAM-RAW-MEMORY-NONTRIVIAL-HANDOFF.md -->
