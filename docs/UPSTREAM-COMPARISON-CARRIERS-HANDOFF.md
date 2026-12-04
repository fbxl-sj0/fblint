# Repeated comparison expression carriers: FBL-BOOL-039

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

Existing explicit rule `FBL-BOOL-039` now checks homogeneous comparison groups
inside executable expressions, including initializers, assignments, returns,
call arguments, IIf conditions/arms and loop predicates. Nested groups also
participate when an enclosing expression does not qualify. The previous query
considered only complete IF/ELSEIF predicates.

## Original rule and native behavior

The original Ruff SIM109 checker, fixture and license are pinned under
`C:\fblint\build\comparison-carriers-work\upstream\RUFF-PIN01.json` at commit
`6f86f83bf58cbf80af51536c4b4e9de8697af177`. Its checker lives in
`ast_bool_op.rs`, rather than a separate compare-with-tuple file. Ruff collects
repeated equality targets within OR expressions, rejects effectful comparator
expressions and offers an unsafe tuple-membership edit. It can also select
comparisons interleaved with unrelated predicates.

FreeBASIC has no native tuple-membership expression. This query retains its
existing native equality-OR and inequality-AND group policy and original typed
storage keys. It does not import Ruff's unsafe edit or reorder interleaved
predicates. Other control/value simplification queries remain independent.

Each candidate requires complete original comparison forests, selected numeric
operands where applicable, accepted statement ownership and a positive code
use. Compiler-owned context distinguishes executable initializers from
constant-required declarations and unevaluated SizeOf/TypeOf operands.
Source spelling never establishes a comparison, storage identity or use.

The existing code-use/ancestry index chooses maximal proven groups and suppresses
nested duplicate reports. Original EX ancestry survives folding. Native ancestry
distinguishes an expression subtree from separate argument wrappers, so two
independent call arguments retain two findings. Effectful or incompatible
enclosing expressions do not hide independent valid subtrees.

Complete IF predicates retain their existing statement locations and messages.
Their SELECT/EXIT scope safeguards remain active. Other carriers report at the
original logical operator, with advice suited to expression contexts. It asks
the reader to consider a membership helper or a separately evaluated CASE result
when clearer, while preserving comparison types, evaluation, scopes and cleanup.
No automatic rewrite or universal equivalence transformation is offered.

## Datatype correction

The first fixture exposed an inherited fixed-datatype-number assumption in the
comparison input helper. The compiler's current primitive table places Double
outside the old numeric range. The helper now classifies original native forest
types through the accepted model's Y primitive names, including wide integers,
rather than assuming historical datatype positions. Floating/text eager-work
guards use the same vocabulary.

This repairs the observed Double omission and consistently recognizes direct
local managed strings. Managed indirect/string-field selector capture remains
excluded because introducing a SELECT capture can add allocation or cleanup.
FBC represents String parameters through indirection, including written ByVal
parameters; they are deliberately negative controls here. Numeric reference
storage retains the existing supported short-circuit path. Integer<128> and
UInteger<128> are the source spellings; integer128/uinteger128 are semantic
primitive names.

No compiler fact, schema or lowering change was needed. The relevant original
operand, type, code-use, construct and physical-source evidence already exists.

## Qualified artifacts

Root: `C:\fblint\build\comparison-carriers-work`.

| Artifact | SHA-256 |
| --- | --- |
| Qualified consumer | `290E0B3442102C664CE52B6C47EA39E77B5FE7466B5B5472E253057CDFA99A0C` |
| Reused assertion-replay compiler | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent IF-history READY | `CF3253C2B6135FDF5B61DB5D75EE14CF60EC7EE65E02126514985E07BB9A89A2` |

Final build: 131.925 seconds, zero diagnostics and input drift, 792 source
entries and 850 actual includes. The bounded private overlay contains three
product files: the comparison query, its input helper and the main explanation.
The exact adoption patch replays against parent preimages. The unqualified first
image's build receipt and findings remain as prototype evidence; its executable
was overwritten, without a binary archive. Sealed ancestors remain untouched.

All 43 focused checks pass:

* Direct 4: Win64 text/binary, Win32 and Linux, with 22 exact sites each.
* Scope 11: physical includes despite #Line, three BOM encodings, four dialects
  including the main FB case, macro values/whole expressions, continuation and
  supported field/reference storage.
* Types 3: signed/unsigned 128-bit, Boolean, enum and pointer groups on three
  target models, five sites per target.
* Stress 1: 48 alternatives yield one maximal finding, while two independent
  call arguments retain their separate findings.
* Controls 12: a passing baseline and eleven unavailable/damaged capability or
  comparison-inventory cases, all refusing without partial findings.
* Workflow 8: automatic export, config, suppression, disabled/ignored rules,
  non-writing fixes and exact parent whole-IF messages/scope exclusions.
* Actual modules 3: two independent units plus late-module capability and
  comparison-inventory damage, with atomic refusal.
* Native runtime 1: 45 observed value/evaluation cases, including integer
  inclusion/exclusion, floating/text groups and a mutating call which prevents
  a whole-group finding. Four intended advice sites are independently checked.

The private producer compiles the runtime object. The SDK driver links it
without reparsing BASIC. Execution prints `NATIVE_COMPARISON_CARRIERS_PASS=45`
and exits zero. Other-target exports are model checks, not native runtime proof.

Strict installed lint covers all 25 owned BASIC files: zero errors and five
reviewed advisories. One deliberate long-chain fixture line is 666 characters;
the remaining four are the inherited help-line length and three password-domain
word matches. No broad suppression or production-name obfuscation was added.

All arrays, native-use links, keys, traversals and publication retain explicit
scratch/work/finding bounds. Additional context arrays are included in the
query's memory admission estimate. Physical sources are verified and rechecked
before atomic publication. One current consumer and the reused producer keep
the packet bounded, without a duplicate checkout or compiler copy.

## Integration boundary

Dedicated integration owns composition, current-source/combined qualification,
installation and official mapping/credit. Shared application, acceptance,
installation and inventory credit remain zero. The inherited
[private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit. No current shared compiler qualification is implied.

Interleaved arbitrary predicates, effectful repeated reads, managed indirect
selector capture and general Boolean equivalence remain outside this query.
No whole upstream-row closure is claimed. The reservation is released when the
sealed READY hash is recorded in the shared audit. The full goal remains active.

<!-- end of UPSTREAM-COMPARISON-CARRIERS-HANDOFF.md -->
