# Logarithm specialization: private integration handoff

Qualified 2026-10-29 by medium worker 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:\fblint\build\natural-log-work.
This extends FBL-NUM-058 above the three sealed floating packets. Shared adoption,
combined acceptance, original-row credit and installation remain integration-owned.

## Implementation

Equal-base logarithm ratios now recognize the canonical representation of e in
the actual selected Single or Double domain. The recommendation is the natural
logarithm. Selected C log2/log2f and log10/log10f also participate in equal-base
ratios for denominator arguments 2, 10 and e. The numerator and denominator must
have the same logarithm base and match the division's precision. Existing natural
log inputs and the existing base-two/base-ten recommendations remain supported.

The original Clippy log_base.rs specializes bases 2, 10 and e; log_division.rs
recognizes ratios with matching log bases. Those archived source files and tests
are retained in the first prerequisite at revision
aa80f9e2cf8e01661a1b679f65d3831b05b58c16. This FreeBASIC adaptation uses compiler
bindings, selected signatures, argument inputs and constant payloads. BASIC names
do not identify C functions. Foreign prototypes must retain the checked C ABI,
arity, passing modes and native result/parameter widths.

Single constants can remain in a binary64 accumulator in the model. The policy
uses the existing integer IEEE rounding implementation to compare the actual
selected binary32 operand. The nearest representations of e are compared by
exact bits, with no decimal tolerance. The power-base and logarithm-base policies
share that canonical-e check. Neighboring Double and Single values remain quiet.

Mixed log bases, intermediate precision changes, unknown denominator values and
effectful denominator inputs are excluded. Once-used numerator effects remain
eligible. Log2(1+x) and log10(1+x) do not become natural-log cancellation advice.
Source replacements of log/logf block the new natural-log recommendation;
replacements of log2/log2f and log10/log10f block their input or output roles.
Missing facts refuse the whole analysis before staged findings can publish.

Both floating IDs remain explicit informational lint with no automatic edits,
bit-equality promise, universal target-library claim or speed guarantee. No new
compiler information or reader-format change was required.

## Exact integration inputs

Apply natural-log-adoption.patch above these unchanged sealed prerequisites:

- C:\fblint\build\suboptimal-flops-work\FLOATING-ACCURACY-READY01.json,
  SHA256 E48E95346DDCD5FB301790720DB07980BB83A55ACE18807D6E28C53C97478357.
- C:\fblint\build\floating-call-work\FLOATING-CALL-READY01.json,
  SHA256 C42B30F82EAE47CC651C2A116B5F0FAAAE5CEC7551F88EBF9911FB0E2FB146CB.
- C:\fblint\build\floating-abs-flow-work\ABS-FLOW-READY01.json,
  SHA256 0DD30844B69EB610D0FD2CCC5AFAECD26BC19B903D237018D8346EB9986303B4.

All three complete sealed manifests are reverified before sealing this packet.
The patch modifies three existing modules: fb_linter_floating_accuracy.bi,
fb_linter_floating_accuracy_inputs.bi and fb_linter_floating_call_inputs.bi.
The copied main file is byte-identical to the statement prerequisite and is
excluded. The build resolves source layers without duplicating their full graph.

Patch SHA256:
A63D158DFA4C6B75B0994282B125DB08B832CF389E9D465CF196334C6C6CF7C8.

Consumer: C:\fblint\build\natural-log-work\fb_linter.exe,
SHA256 34EF25A53EE1185BFC64004EA463605FC1FA7549DA9AC5160A4C2C6474662EB9.
Producer: C:\fblint\build\return-copy-completion-work\fbc-return-copy.exe,
SHA256 B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137.

Four adoption checks verify preimages, actual patch application, exact postimages
and unchanged generated registries through the read-only overlay API. No shared
implementation, catalogue, dispatch, policy metadata or installed image changed.

## Qualification

NATURAL-LOG-READY01.json seals the following exact-context receipts:

- BUILD01: warning-free native -O 0 build with stable inputs and a resolved
  source manifest, 67.43 seconds. The preceding statement handoff's word
  "optimized" was inaccurate: its recorded recipe also used -O 0. The correction
  is recorded in the shared audit without modifying that sealed handoff.
- NATIVE01: 33 target-model analyses. Three new analyses check 25 annotated sites
  on each of win64, win32 and linux. Thirty retained analyses preserve 89 sites
  per target from all three prerequisites, using their unchanged compiler exports.
  All 342 expected entries match. These are semantic-target checks, not execution
  on three operating systems.
- CONTROLS01: 18 checks cover three unavailable capabilities; missing selected
  constants, source arguments and linkage; all six log/log2/log10 source-provider
  replacements; selector isolation; no automatic fix; atomic stale-source
  refusal; and incompatible binding fixtures on all three target models.
  Binding controls include lookalike BASIC names, incorrect result/formal
  widths, ByRef parameters/results, wrong arity, variadics, omitted default
  arguments and indirect calls. Negative numeric and mixed-base cases also run
  within each annotated native fixture.
- LINT01: installed strict source lint accepts all six persistent BASIC inputs
  with zero diagnostics.
- ADOPTION01: four focused patch and registry checks, applied=false.

There are 52 focused controls including the source-lint gate, plus four adoption
checks. No new mathematical primitive or rounding kernel was implemented. The
prerequisites retain their native library counterexamples and precision vectors.
No unrelated broad suite was repeated. Only unpinned generated backend scratch
inside this private directory is removed after qualification terminates.

## Remaining scope

This closes the reserved logarithm specialization gap. Arbitrary-base ratios
already use the ordinary FreeBASIC change-of-base idiom; no Rust-style arbitrary
log-base or generic integer-power method is invented.

The original family still needs an assessment and implementation of its integer
custom-abs forms, plus its degree/radian arithmetic forms. The current manual-abs
matcher deliberately admits floating subjects only. Integer promotion, selected
negation and minimum-value behavior must be checked against FreeBASIC semantics.
Angle arithmetic can be reviewed as constant-factor expressions using ordinary
FreeBASIC operators even though the Rust conversion methods are absent. The next
bounded reservation is that degree/radian expression work under FBL-NUM-058.

CompleteTargets is empty and inventory credit remains zero. The whole upstream
row is not marked complete by this finite extension. Integration must compose
current shared changes and qualify its combined product before promotion.
Preserve all four sealed packets and peer reservations.

End of UPSTREAM-NATURAL-LOG-HANDOFF.md.
