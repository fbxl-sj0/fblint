# Repeated comparison alternatives: FBL-BOOL-039

Medium worker packet, 2026-10-16. Private qualification only. Dedicated
integration owns adoption, combined/installed acceptance and inventory credit.

Pylint R1714 `consider-using-in` is the upstream reference, pinned at
`2fc059187cdd6e9eb332f7b6747c183f111599c5` in
`build/repeated-alternatives-work/upstream-sources.json`. The actual checker
intersects Name/Attribute operands across OR equalities or AND inequalities,
rejects calls, and supports dynamic alternatives and mixed operand order.
Retained original checker, functional fixtures, expected output and license
document that scope. FreeBASIC has no generic native membership operator;
this explicit-only informational rule suggests considering CASE alternatives,
including CASE ELSE for exclusions. It supplies no automatic rewrite.

## Adoption

Copy `fb_linter_repeated_alternatives.bi` and
`fb_linter_repeated_alternative_inputs.bi` from
`build/repeated-alternatives-work` into `src`. Apply
`repeated-alternatives-adoption.patch` from the fblint root. Its changes are
the include, per-context runner, explanation, explicit contract-retention hook
and catalogue insertion/count. Private harness paths, reader copies and the
object-initialization dependency shadow are build scaffolding.

Apply `power-compiler/grouped-power-storage.patch` from the fbc root. It fixes
an existing observation defect in `tooling/semantic-expressions.bas`, without
a schema or consumer-reader change. A grouped power expression reuses its
RTL CALL allocation but replaces its current parser receipt with a group.
The previous implementation therefore made that original storage opaque.
The repair retains the same allocation's immediately preceding operand
receipt for parentheses only and walks strictly older group links within the
existing depth bound. The existing runtime/cdecl/selected-numeric checks still
identify built-in exponentiation and restore mathematical operand order.
Arbitrary source calls, including a source declaration aliased to `pow`, stay
opaque. General parsed-expression provenance is not value equivalence.

Private producer `fbc-grouped-power.exe` recompiles only this observation
object against the exact qualified installed4B11 graph and frozen primitive
header. Do not copy that frozen header over current compiler sources. Shared
headers and nine pending compiler revisions differ from that graph; integration
must rebuild its combined source normally. No shared object or installed image
was changed. `prepare-power-compiler.py`, `build-power-compiler.py` and their
receipts retain the exact baseline, source/header selection and commands.

## Semantic policy

- The complete original IF or ELSEIF predicate must consist of two or more
  built-in equalities joined by OR/ORELSE, or inequalities joined by
  AND/ANDALSO. Matching polarity can mix eager and short-circuit operators.
  Grouping is transparent. Comparison operand order can differ.
- Typed original comparison forests, canonical symbols and exact storage
  paths establish one common variable, primitive field or numeric reference.
  Original operand owners must agree with the containing statement. Numeric
  selection receipts are required within the shared numeric contract's domain;
  pointers and nominal enums retain their original typed forests instead.
- Alternative values can be dynamic, repeated, arithmetic, indexed reads or
  selected built-in power. Source calls, overloads, getters, temporaries and
  opaque paths exclude a group. Identity conversions preserve a storage key;
  narrowing/reinterpreting a variable does not establish that same storage.
- Eager groups require only quiet local integral/pointer reads and constants.
  Floating/text operations, reference/global/static reads, indexing, arithmetic
  work and runtime power cannot establish safe skipped work for eager CASE
  matching. Short-circuit groups retain ordered alternative evaluation.
- Direct named strings can use SELECT's effective-VAR reuse path. Managed
  text fields and ByRef text are excluded because capturing a selector can
  introduce allocation. The diagnostic requires preserving conversions,
  evaluation order, scopes, exit targets and cleanup; it is review advice,
  not a universal equivalence or performance claim.
- Complete IF/SELECT closures and actual pre-load branch targets identify
  EXIT SELECT transfers that would cross a newly introduced SELECT. Affected
  arms and their predecessors are excluded. Earlier completed exit arms do
  not exclude a later ELSEIF; exits to already nested SELECT blocks stay local.
  Qualified outer exits are excluded. Missing EXIT targets/kinds or SELECT
  closing labels refuse atomically rather than making the transfer harmless.
- Verified physical source revisions protect findings through includes,
  #LINE and macro invocation anchors. Pending findings publish only after all
  required contracts, bounded work, scratch storage and source checks pass.
  There is no source-text heuristic fallback when semantics are disabled.

## Focused evidence

`REPEATED-ALTERNATIVES-READY01.json` records the final private images, product
and adoption hashes, all input pins, exact receipts and storage size. It combines
only final consumer results, the independently qualified producer, checked
runtime executions, retained real model replays and strict source lint.

The native gate checks 19 independently marked main sites on Win64, Win32 and
Linux, text/binary transport, jobs1/4, checked compilation, physical #LINE,
includes, live producer invocation and an empty unit. Three target boundary
controls check 15 further sites and their exclusions: fields, references,
strings, conversions, dynamic values, arithmetic and power, mixed connective
forms, macro IFs, different receivers, source calls and SELECT exit boundaries.

Twenty healthy/damaged contract controls require atomic refusal for unavailable
capabilities, missing original inputs/owners/locations, reduced bindings and
damaged EXIT/SELECT facts. Opaque storage suppresses only its ineligible site,
preserving valid neighbors. Five protocol controls check explanation, actual
nonwriting --fix, real two-root jobs1/4 parity and no semantic fallback.

Twenty producer controls use independent readers on text/binary/full/reduced
exports. They verify all three forest families, typed base/exponent children,
runtime procedure identity and opaque source-call counterexamples. The old
producer retains only two bare power nodes; the repair retains all ten expected
power nodes. GCC output is identical across full/off/reduced/binary modes and
the installed baseline on three targets; Win64 GAS64 full/off also agrees.

Two checked programs, built with the SDK and repaired producer, execute both
native forms for dynamic values, exclusion tests, signed/unsigned domains,
Single/Double, strings and power. They also demonstrate why eager calls cannot
be mechanically changed to short-circuit CASE matching. Three retained real
model/diagnostic pairs replay against the final image. Eight changed/authored
BASIC files, including the repaired compiler module, pass strict source lint
at zero errors, warnings and information. Source lint is separate from semantic
acceptance. Both adoption patches pass their dry-run checks.

Earlier baseline/native/edge/contract failures and producer harness expectation
corrections remain historical. They are not final qualification receipts. One
linter and one necessary producer image are retained; generated C/ASM and the
rebuildable private observation object are removed before READY. No unrelated
broad test, installed promotion, inventory closure or consumer qualification is
claimed by this packet.

<!-- end of UPSTREAM-REPEATED-ALTERNATIVES-HANDOFF.md -->
