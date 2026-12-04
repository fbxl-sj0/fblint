# Interleaved stable comparison alternatives: FBL-BOOL-039

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

Existing explicit rule `FBL-BOOL-039` now recognizes repeated storage tests
separated by other compiler-proven stable predicates. For example,
`x = 1 OrElse ready OrElse x = 2` can receive advice when `ready` is a stable
local value. The preceding packet required a homogeneous comparison subtree.
No new ID, default-profile change or automatic rewrite is introduced.

## Original rule and native proof

The original Ruff SIM109 checker, examples and license are reused from the
sealed comparison-carriers packet at Ruff commit
`6f86f83bf58cbf80af51536c4b4e9de8697af177`. Reference qualification verifies
those existing files and their pin instead of downloading another copy.
Ruff groups repeated equality targets within OR expressions and can retain
unmatched operands around an unsafe membership edit. Native evaluation and
value behavior require a separate proof; no Python membership operator or
unsafe regrouping assumption is imported.

The new helper walks original EX operands in source evaluation order, flattening
the matching OR or AND family through parser-owned grouping. The entire sequence
must pass before an indexed storage match can qualify. A later effectful operand
cannot validate a whole-expression finding merely because an earlier prefix
contained two matching comparisons. Independently proven child subtrees retain
their established eligibility.

Each repeated comparison reuses the parent's exact storage/domain keys and
no-work/no-trap forest evidence. Equality OR and native inequality AND groups
participate. Both operand positions can supply the repeated storage, including
reversed comparisons and two candidate storage operands. One comparison such
as `x = x` cannot count as two separate comparisons.

Intervening predicates can include stable local/ByVal scalar loads, integral
constants, supported comparisons, logical combinations and built-in Not.
Calls, indirect/reference loads, floating work, arithmetic, opaque operations
and compiler-generated conditional value trees do not acquire purity from a
lowered type or source spelling. The focused IIf fixture verifies effectful
true/false arms, conversion wrappers and unsupported conditional values remain
quiet.

A wholly short-circuit chain consumes truth values, so stable raw integral or
pointer predicates can participate. Eager/mixed chains require normalized
intervening predicates. Otherwise regrouping can change the actual integer
result even without side effects. Native execution demonstrates that
`((x = 1) OrElse mask) Or (x = 2)` returns -1 for x=3/mask=2, while a naively
regrouped membership result OR mask returns 2. A separate native mutation
counterexample proves why an unknown call is a barrier.

The existing context/use and ancestry indexes remain responsible for executable
carriers, constant-required/unevaluated exclusions and maximal findings. One
maximal expression finding can review repeated-target subsets within that
expression; independent call arguments retain separate sites. New advice reports
at the original logical operator. Homogeneous whole-IF messages/sites and
SELECT/EXIT safeguards retain exact parent parity.

## Resource and publication contract

The new helper owns only synchronous query-local scratch. Flattening, predicate
walks, hashing, probing, copied keys and reporting share the existing work limit.
Recursion uses the existing expression depth bound. Open-addressed buckets remain
below half full, and a comparison's two possible keys share one leaf identity.
FNV-1a uses a bounded unsigned 64-bit product followed by an explicit 32-bit mask.

Leaf arrays, index entries, buckets and copied keys have a separate 32 MiB
admission cap, included in the complete query's memory estimate. Exceeded bounds
refuse atomically. The parent physical-source verification, final revalidation
and planned publication remain in place.

## Qualified artifacts

Root: `C:\fblint\build\interleaved-alternatives-work`.

| Artifact | SHA-256 |
| --- | --- |
| Qualified consumer | `A3130912BDDF14525D7B4818CF63DB7B30FE9A2825E60487FA2CDDE260DCDC4D` |
| Reused assertion-replay compiler | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent comparison-carriers READY | `67F3F4A2DB39E2A777C37DD9F62300303F9021367D9CAA61601AB02C9F577A00` |

Build: 154.624 seconds, zero diagnostics and input drift, 793 source entries
and 851 actual includes. Three product files change: the main explanation,
the query and one added helper module. The exact adoption patch replays both
modified parent preimages and the absent new-file preimage. No compiler fact,
reader format, registry, runtime or lowering change was needed.

All 45 focused checks pass:

* Direct 4: Win64 text/binary, Win32 and Linux, 24 exact sites each. Cases include
  interleaved comparisons/Boolean loads, raw short-circuit values, reversed
  operands, multiple repeated targets, normalized eager/mixed predicates,
  nested qualifiers, independent arguments and meaningful effect/trap negatives.
* Scope 10: physical includes despite #Line, three BOM encodings, FB/FBLite/
  Deprecated/QB, macro values/whole expressions and continuation.
* Stress 1: 48 distinct bound storage candidates precede a reversed repeat,
  producing one maximal finding.
* Controls 12: a passing baseline plus eleven unavailable/damaged capability
  or comparison-inventory cases, refusing without partial findings.
* Types 3: explicit signed/unsigned 128-bit comparison qualifiers pass on Win64,
  Win32 and Linux; raw eager wide-value cases remain quiet.
* Effects 1: five IIf/conditional-value examples remain quiet, including calls
  in both arm positions and a conversion wrapper.
* Wide 2: bare signed/unsigned wide scalar truth qualifiers are accepted and
  produce their two expected sites on Win64 and Linux.
* Workflow 8: auto export, config, suppression, ignored/disabled rules,
  non-writing fixes and exact parent whole-IF messages/scope exclusions.
* Actual modules 3: two units retain independent sites, while late-module
  capability or comparison damage refuses atomically.
* Native runtime 1: 200 observed value/evaluation cases pass. Three independently
  checked advice sites cover short-circuit inclusion/exclusion and normalized
  eager predicates; unsafe mutation and mixed-value counterexamples stay quiet.

The private producer compiles the native runtime object. The SDK driver only
links it. Execution prints `NATIVE_INTERLEAVED_ALTERNATIVES_PASS=200` and exits
zero. Other target models are not native runtime qualification.

Strict installed lint covers all 26 owned BASIC files: zero errors and six
reviewed advisories. Two are intentional long stress-fixture lines (1070/767
characters). Four are inherited: the help-line length and three password-domain
word matches. No broad suppression or production-name obfuscation was added.

## Explicit boundaries

The reused private compiler rejects bare 128-bit scalar OrElse truth tests on
Win32 with error 337. `INTERLEAVED-ALTERNATIVES-WIDE01.json` retains the actual
command, source hash, output and target. That is a private-producer limitation,
not a claim about the current shared compiler. Accepted Win64/Linux bare tests
and all three explicit-wide-comparison targets are recorded separately. No
linter result is claimed for the failed Win32 export.

Unknown/effectful/trapping intervening operations, floating comparisons, managed
indirect selector capture and general Boolean equivalence remain outside this
proof. Unsupported original IIf value trees remain unknown. No whole upstream-row
closure or current shared compiler acceptance is claimed. The inherited
[private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit.

Dedicated integration owns composition, combined/current-source qualification,
installation and official mapping/credit. Shared application, acceptance,
installation and inventory credit remain zero. One current consumer and the
reused producer avoid duplicate checkouts, compiler copies or binary archives.
Sealed ancestors and peer edits remain untouched. The reservation is released
when the READY hash is recorded in the shared audit. The full goal remains active.

<!-- end of UPSTREAM-INTERLEAVED-ALTERNATIVES-HANDOFF.md -->
