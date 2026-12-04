# Native integer domains and comparisons, ruleset 2026.10.115

The fixed-image qualification closes two complete entries, taking the open
count from 806 to 804: 429 deferred and 375 partial. The complete mappings are
Clippy `invalid_upcast_comparisons` and `absurd_extreme_comparisons`.
Infrastructure does not itself close additional entries. The authoritative
count and batch history are in [the progress ledger](audit-progress.json).
`tools/show_audit_progress.ps1` recounts its hash-checked inventory and reports
the latest net change. Counts measure entries, not equal-sized tasks or an ETA.

## Shared infrastructure

`fb_linter_integral_domains.bi` owns a small, checked mathematical kernel.
Endpoints use a sign and unsigned magnitude, so the signed 64-bit minimum and
unsigned 64-bit maximum need no overflowing negation or signed conversion.
Canonical decimal parsing checks before multiply/add. Primitive widths are
8, 16, 32 and 64 bits, independent of the linter host's Integer width.

Domains contain one or two ordered inclusive intervals. Integer conversion
projects through the destination's modular representation, then its sign bit.
For example, a signed byte widened to ULongInt has these intervals:

    [0, 127] and [18446744073709551488, 18446744073709551615]

It can be greater than 300, but cannot equal 300. Taking only a minimum and
maximum would lose that distinction. Widening, narrowing and same-width sign
changes are supported. Arbitrary disconnected caller sets that need more than
two output intervals get an explicitly inexact full-type superset, never a
silently truncated set. Universal relation proofs remain sound on supersets.
Full primitive type conversions remain exact.

`fb_linter_semantic_integral_domains.bi` attaches these sets to accepted
native E/NT/Y/C snapshots. It rechecks handles, target storage, signedness,
canonical constants and conversion consistency. Groups retain their actual
original child. Runtime expressions initially have their full primitive type
range; this is not local constant propagation or path-sensitive analysis.

The caller owns all domain values. Compiler handles belong to one accepted
synchronous model epoch and cannot survive reset. Budget checks precede
subtraction. This infrastructure does not require, or claim, a complete
control-flow access provider.

## Independent propositions

FBL-NUM-043 is opt-in. An actual EX cast must widen a primitive integer child.
The child domain is converted first to the written cast type, then to the
comparison's compiler-selected type. The opposite operand must have an actual
native constant payload. All six relations can be proved true or false.
Narrowing, equal-width sign changes, floating comparisons and nominal/pointer
conversion contracts do not become upcasts because their names look similar.

FBL-NUM-020 uses actual original/selected comparison operands and target type
endpoints. It reports unconditional or impossible ordering at a boundary,
and also an inclusive ordering for which only equality can succeed. Ordinary
endpoint equality, and strict ordering which can still differ, remain useful
comparisons. Calls, fields, indexed elements, dereferences, named/folded
constants, grouping, continued lines and includes are not lexical exclusions.

The relevant upstream definitions and implementations are the official
[invalid-upcast rule](https://rust-lang.github.io/rust-clippy/stable/index.html#invalid_upcast_comparisons),
[boundary rule](https://rust-lang.github.io/rust-clippy/stable/index.html#absurd_extreme_comparisons),
[upcast implementation](https://github.com/rust-lang/rust-clippy/blob/0f3b7915f18d9b142055bfe36c49a3ec9ad731a3/clippy_lints/src/operators/invalid_upcast_comparisons.rs)
and [boundary implementation](https://github.com/rust-lang/rust-clippy/blob/0f3b7915f18d9b142055bfe36c49a3ec9ad731a3/clippy_lints/src/operators/absurd_extreme_comparisons.rs).
Their useful primitive integer propositions are implemented, not merely
recognition of a cast or a boundary-shaped source line. Ordered Boolean
comparisons are not FreeBASIC operations; the upstream Boolean ordering cases
therefore have no direct FreeBASIC translation. Pointer and enum/UDT contracts
are separate from primitive integers. Target-sized types use the selected
target, not a guessed host width or an inference about other build targets.

No comparison is rewritten. Findings explicitly retain evaluation and selected
conversions, including calls and storage reads. A known result does not prove
that either operand can be discarded. A folded native result must agree with
the proved operand relation.

## Publication and adversarial controls

The publisher verifies current source bytes, decoded UTF-16 coordinates and
the actual physical operator. Generated sites use verified macro invocation
anchors. It stages findings before publishing, with site and work limits.
Missing required capabilities or damaged evidence fail explicitly selected
analysis without publishing a partial list. Optional older producers skip the
new native policy; the retired physical variable/literal approximation is not
used to fill missing native coverage.

Several genuine comparisons can share one macro invocation anchor. Opposite
results or an endpoint-only case at that anchor are merged into an accurately
worded finding about the separate comparisons, not a claimed truth for the
whole macro. Conflicting physical observations still reject the transaction.
The original failing macro counterexample is retained with its pre-fix output.

## Qualification scope

The fixed image passes 33,948,700 mathematical checks, 64 independent BigInteger
type projections, 12 native dialect/target combinations, 17 API guards and
55 product cases, including 11 damaged-model refusals. Windows executes
12 runtime controls and preserves all four expected operand calls. Nine modern
and six older-producer compatibility suites pass against the same image.
The candidate SHA256 is
924D513B9880894AE77B4FF3CDF2EEF01909F2713FBE59BF68260606C0A0B5B2.
The [qualification receipt](UPSTREAM-AUDIT-115-QUALIFICATION.json) pins the
actual source and evidence dependencies. Linux is frontend coverage, not a
claim of native Linux execution; no fresh 111-suite aggregate is implied.

Seventeen current FreeBASIC inputs lint with zero errors and 55 reviewed
advisories. The new comparison query has 35 branches, the contract gate grows
from 33 to 34, and the central rule summary grows from 623 to 627 code lines.
Those changed metrics are acknowledged. Existing CLI/cache/catalog budgets,
SDK cycles and synchronous contract caches keep their documented ownership.
Two legacy assigned-only reports refer to implicit For control-variable reads,
not justified unused-variable removals. The statement-bearing include and
shared runtime counter are intentional test controls, not public library APIs.
No new suppression or automatic source edit is applied. Production compilation
has no FreeBASIC warnings; all 13 GCC diagnostics match the normalized .114
messages and function contexts. Source advice is not semantic self-lint.

FBC and shared installations are not changed. There is one candidate executable
slot and no executable archive. The installed linter is used read-only for
source advice. The new resource guards check commit and physical memory before
builds and test batches; a native WMI probe works when PowerShell's CLR cannot
start. Neither tool terminates unrelated jobs or changes the pagefile.

<!-- end of UPSTREAM-AUDIT-115-INTEGRAL-DOMAINS.md -->
