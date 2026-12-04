# Floating accuracy policies: private integration handoff

Worker: 01a11122-c112-7b00-9ebe-3a57f9e92562. Qualified 2026-10-29.
Private root: C:\fblint\build\suboptimal-flops-work.
The integration owner retains shared composition, final acceptance, inventory
and installation. This packet does not install a competing tool or claim a
completed original upstream row.

## Product change

Proposed explicit lint policies FBL-NUM-058 and FBL-NUM-059 implement floating
patterns from Clippy's suboptimal_flops and imprecise_flops. They use original
compiler expressions, selected operand types and values, intrinsic identities,
pure storage identities, source-body linkage and physical locations. Source
tokens locate published diagnostics; they do not determine mathematical meaning.
The two focused modules are fb_linter_floating_accuracy_inputs.bi and
fb_linter_floating_accuracy.bi under the private candidate/src directory.

FBL-NUM-058 covers multiply/add and multiply/subtract on either side, squares
written as powers or multiplication inside those operations, compound
assignments, powers with base two or canonical e, half powers, stable squares,
natural-log ratios with bases two and ten, and conditional absolute values of
either sign. FBL-NUM-059 covers Exp minus one, Log of one plus a value,
square-root of a sum of squares, and canonical one-third powers.

Selected precision must agree across stages. Unknown effects and differing
precision prevent transformations that would duplicate, discard or reorder
evaluations. Effectful arguments used exactly once remain eligible for Exp/Log
accuracy advice. Local replacement math bodies block their affected patterns.
Larger enabled patterns suppress nested recommendations. Disabling the parent
rule permits independently enabled child advice. Findings publish atomically
after complete contract and source verification.

Both rules are explicit, informational and have no automatic fix. Rounding,
signed zero, NaNs, overflow, underflow, exceptions, negative cube-root domains
and target performance can differ. Review messages state those constraints and
require a same-precision counterpart available on the target.

## Exact inputs and adoption

Consumer: C:\fblint\build\suboptimal-flops-work\fb_linter.exe,
SHA256 1BD8ACBCE7ACBEF62D0F56E1707E21A7F0B5FBE6EB9DDA803877FC663C12ADF7.

Producer: C:\fblint\build\return-copy-completion-work\fbc-return-copy.exe,
SHA256 B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137.
Prerequisite RETURN-COPY-READY01.json in that directory has SHA256
716F9EAA164C03A54DA40AB4AF6DADBB509D2C396F0ACA26779D335CB53B02AE.
No compiler, runtime, reader format or schema changes were necessary. Private
retention predicates add these selectors to the existing arithmetic and contract
projections. The existing native regex archive is a frozen graph dependency,
not new floating-rule logic; its identity remains in BUILD01.

floating-accuracy-adoption.patch in the private root has SHA256
096C994E2DB760179E7F6F9A58C77618EE2C2B6EF36F5B4D52C0C21EF2847DCB.
It contains two new modules and eight wiring/generated-file changes. Four
adoption checks verify application to the eight captured preimages, exact
postimages and current registry generation. The patch is based on the frozen
658-source graph from 2026-10-24. It has not been applied to current shared
sources; integration must compose intervening changes and qualify its resulting
image and compiler. preimages/, source-pins.json and ADOPTION01 preserve the
necessary baseline. Do not rerun the non-idempotent initial wiring scripts.

upstream-sources.json retains original Clippy checker sources, UI tests and
licenses at aa80f9e2cf8e01661a1b679f65d3831b05b58c16. The new source logic
was compared with powf, powi, mul_add, hypot and logarithm checks. The historical
SQUARE-GAP01 observation demonstrates the former nested-square recommendation;
NATIVE01 proves the final recommendation at the enclosing fused operator.
That historical observation references the replaced consumer and is not a
current-input qualification receipt.

## Qualification

FLOATING-ACCURACY-READY01.json seals the exact artifacts and dependencies.
Its Passed receipts are:

- BUILD01: successful warning-free private build, unchanged captured inputs.
- NATIVE01: four fixtures on win64, win32 and linux semantic targets; all 36
  independently annotated physical rule/line/column sites match per target.
  This is target-model evidence, not execution on three operating systems.
- CONTROLS01: 28 checks covering independent selectors, nested precedence,
  live/binary transport, UTF-8 BOM and UTF-16 LE, absent capabilities and facts,
  atomic stale-source refusal, include and #Line locations, suppression,
  no automatic edits, engine isolation, explicit defaults, explain/catalogue
  and two actual roots with jobs 1 and 4.
- NEIGHBORS01: FBL-NUM-052, FBL-NUM-017 and FBL-NUM-022 match the preceding
  frozen private consumer on a focused numeric fixture.
- RUNTIME01: ten native Windows SDK counterexamples, compiled with contraction
  disabled, demonstrate cancellation, overflow/underflow, fused rounding,
  negative cube-root domains, exp2/log2/log10 and signed zero. Original executable,
  SDK, runtime library and source pins still match; this evidence was retained.
- LINT01: installed strict source lint, semantics disabled, accepts all 16
  changed/generated BASIC files and authored fixtures with zero diagnostics.
- ADOPTION01: four focused patch/registry checks; applied=false, inventory=0.

These comprise 54 focused controls including runtime cases and the source-lint
gate, plus four adoption checks. No unrelated broad suites were run.

## Scope and remaining ownership

Native C99 calls prove that the old blanket claim that imprecise_flops has no
FreeBASIC counterpart is too broad for this Windows SDK. They do not establish
universal C-library availability. Source recognition in this packet covers the
FreeBASIC intrinsic and arithmetic patterns above. A general adapter for explicit
C pow/log/sqrt/fma call inputs, including Clippy's already-fused hypot variant,
is outside this packet and remains implementation work. FreeBASIC has no
corresponding standard arbitrary-base log, integer-power method or degree/radian
conversion methods; custom helpers cannot be identified by spelling alone.
User overloads, whole-program library interposition and unknown effects remain
outside the demonstrated proof.

CompleteTargets is empty and InventoryCredit is zero. Integration must review
the applicability row, retain these scope limits and qualify the combined
product before granting original-row credit. Installed tools and all peer READY
packets remain untouched. The global linter goal remains incomplete.

End of UPSTREAM-FLOATING-ACCURACY-HANDOFF.md.
