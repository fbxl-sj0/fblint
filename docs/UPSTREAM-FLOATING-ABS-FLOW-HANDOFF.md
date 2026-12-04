# Statement-level floating absolute value: private integration handoff

Qualified 2026-10-29 by medium worker 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:\fblint\build\floating-abs-flow-work.
This extends FBL-NUM-058 above the two sealed floating packets. Shared adoption,
combined acceptance, original-row credit and installation remain integration-owned.

## Implementation

The rule recognizes manual absolute value and negative absolute value in complete
If/Else assignments, Return statements and assignments to the function result.
A single-arm If is also eligible when it conditionally negates the same storage
that was tested. Inline and block forms share the same compiler-owned proof.

The compiler supplies complete arm membership, original conditions, original
assignment/result inputs and typed assignment storage trees. Both arms must have
one action of the same kind, with the same destination and the same floating
source value. The condition must be a builtin comparison against exact zero;
one selected value must be the builtin negation of the other. The existing IIf
classifier now shares that sign-and-choice proof, preserving its old behavior.

Source values must be stable local or ByVal floating values. Output identity is
separate from value identity: ByRef and shared outputs can be eligible without
assuming that their contents are stable. Typed field and array destinations
require complete storage trees and effect-free address computation. Calls,
effectful indices, unknown storage, mismatched destinations, incomplete arms,
extra statements and mixed Return/result-assignment actions remain quiet.
Builtin numeric destinations retain their downstream conversion. Integral and
Boolean assignments and returns are explicitly covered by the fixtures.

The new module is src/fb_linter_floating_abs_flow.bi. Its scratch maps belong to
one synchronous accepted model. Nested constructs use indexed membership rather
than adjacency guesses. Function-result inputs must belong to the precise action
statement, and declared result types must agree with native storage widths.
Required facts are checked before publication; damaged receipts cannot publish
partial suggestions. Physical include, line-map and macro locations retain byte
checks. A source replacement of fabs/fabsf blocks this pass just as it blocks IIf.

Existing compiler facts were sufficient. No compiler or reader-format change was
needed. Advice remains explicit informational lint with no automatic edit.

## Exact integration inputs

Apply floating-abs-flow-adoption.patch above the sealed C-call overlay:

- C:\fblint\build\floating-call-work\FLOATING-CALL-READY01.json,
  SHA256 C42B30F82EAE47CC651C2A116B5F0FAAAE5CEC7551F88EBF9911FB0E2FB146CB.
- Its prerequisite C:\fblint\build\suboptimal-flops-work\FLOATING-ACCURACY-READY01.json,
  SHA256 E48E95346DDCD5FB301790720DB07980BB83A55ACE18807D6E28C53C97478357.

Both sealed manifests are reverified before this packet is sealed. The patch has
three files: the two existing floating modules and the new flow module. The
copied main file is byte-identical to the prerequisite and is excluded. The
overlay resolves the frozen source graph without making another full copy.

Patch SHA256:
62D5F5240A40C029B93901D747C6E11A57AB8AA39D9097719E74B97E3726AA42.

Consumer: C:\fblint\build\floating-abs-flow-work\fb_linter.exe,
SHA256 4B024027DEC6634A8EF4D4C16D2DA5DDC421A9D05D209D610357844A46A6ADD8.
Producer: C:\fblint\build\return-copy-completion-work\fbc-return-copy.exe,
SHA256 B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137.

Four adoption checks verify captured-preimage application, exact postimages and
unchanged generated registries through the generator's read-only overlay API.
No shared implementation, dispatch, policy metadata, catalogue or installed
executable was changed.

## Qualification

ABS-FLOW-READY01.json seals these receipts and their exact input identities:

- BUILD01: warning-free optimized build with stable inputs and a resolved
  source manifest. The final build took 63.96 seconds.
- NATIVE01: 30 target-model analyses. Nine new cases cover three fixtures on
  win64, win32 and linux, with 23 expected physical sites per target. Twenty-one
  retained cases preserve 66 sites per target from both sealed floating packets.
  All 267 expected entries match. The final consumer revision reused unchanged
  compiler exports; the public reader still verifies source and target identity.
  These are semantic-target checks, not execution on three operating systems.
- CONTROLS01: 29 checks cover six unavailable capabilities; missing arm,
  condition, assignment, storage and result receipts; missing origins; wrong
  result ownership; atomic stale-source refusal; no automatic fix; suppression;
  physical includes and line maps; live and binary models; selector isolation;
  disabled semantics; analyzer exclusion; two encodings; and two actual roots
  with jobs 1 and 4.
- BODY01: a source fabs replacement suppresses all seven otherwise eligible
  statement suggestions without a semantic failure.
- LINT01: installed strict source lint accepts all nine persistent BASIC inputs
  with zero diagnostics.
- ADOPTION01: four focused patch and registry checks, applied=false.

There are 61 focused controls including the source-lint gate, plus four adoption
checks. This pass executes no new mathematical primitive. The two sealed
prerequisites retain their native numerical counterexamples and precision
vectors unchanged. No unrelated broad suite was repeated. Only unpinned backend
scratch inside this private directory is removed after qualification terminates.

## Remaining scope

Only complete one-action arms and single-arm in-place negation are recognized.
Early-return/fall-through rewrites and arbitrary effectful bodies are not inferred.
The floating family also has a remaining natural-log ratio specialization,
Log(x)/Log(e), including compatible selected C log/logf forms. This is the next
bounded implementation scope; this packet does not claim whole-row completion.

CompleteTargets is empty and inventory credit remains zero. Integration must
compose current shared changes and qualify the combined product before marking
original upstream rows complete. Preserve all three sealed packets and peer work.

End of UPSTREAM-FLOATING-ABS-FLOW-HANDOFF.md.
