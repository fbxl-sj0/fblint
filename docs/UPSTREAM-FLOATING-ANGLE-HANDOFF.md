# Angle arithmetic and label-scope lifetime: integration handoff

Qualified 2026-10-29 by medium worker 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:\fblint\build\floating-angle-work.
Shared source composition, compiler interfaces, original-row closure and
installation remain integration-owned. Both patches below are unapplied.

## Angle implementation

FBL-NUM-058 now recognizes degree/radian arithmetic using the nearest selected
Single or Double representation of pi and exact 180. It covers multiplication
before division, division before multiplication, and either operand order for
the multiplication. Both operations must be builtin and retain the same selected
precision. Coefficients must have compiler-proven values and be effect-free.
The remaining input evaluates once and can therefore contain an effectful call.

FreeBASIC advice uses an ordinary constant-factor expression, pi/180 or 180/pi,
rather than inventing Rust conversion methods. It is informational, explicit
lint with no automatic edit. The message requires preserving selected precision,
evaluation and the numeric contract, including reassociation differences in
rounding, signed zero, NaNs, range, exceptions and performance.

Nearby constants, unknown/effectful coefficients, intermediate precision changes,
reciprocal shapes, fully constant expressions and already factored expressions
remain quiet. Actual binary32 rounding is applied to Single accumulator payloads;
decimal spelling and variable names do not establish angle units or constants.

The new module is src/fb_linter_floating_angle_inputs.bi. Two existing floating
modules provide its enum entries, dispatch and messages. The unchanged copied
main file is excluded from floating-angle-adoption.patch. Its three-file SHA256:
15B918D87C5FA5D6881535F896F85CEC28FEC8B23DDC6DB394F0A29AAB6B3264.

The original Clippy radians.rs and tests remain archived in the first floating
prerequisite at revision aa80f9e2cf8e01661a1b679f65d3831b05b58c16. Existing
selected-operation, source-expression and constant facts were sufficient for
the angle matcher. Registry, catalogue, dispatch metadata and reader format
remain unchanged.

## Compiler repair

Analyzing the exact native range examples exposed an existing B723 producer
defect. Late label metadata read lbl.parent after parser blocks could be recycled.
The captured runtime model acquired a label-scope target with an S identity but
no T metadata. The unchanged reader correctly rejected it as shared symbol
metadata failure, before any rule could publish suggestions.

The repair captures the label, parent metadata and label-scope relationship at
label declaration while their storage is live. It handles both a new declaration
and completion of a forward label. The late symbol inventory retains the other
label properties without dereferencing the expired parent again. An exporter
hook owns this capture; symbol code uses the public semantic-hooks interface.
The hook is inert when full export is disabled. No reader checks are relaxed.

compiler/label-scope.patch changes three compiler files:

- src/compiler/symbols/symb-label.bas
- src/compiler/tooling/semantic-symbols.bas
- src/compiler/tooling/semantic-hooks.bi

Patch SHA256:
823953585B3289321E385C9132B123F93098F4241C08D87D9C603ED5AC96222B.

Only two private compiler objects were rebuilt, using the retained ABI and link
recipe. Rebuilding and linking their unmodified preimages first reproduced the
sealed B723 producer after PE timestamp/checksum normalization. The repaired
objects then produced the new image. No runtime library was rebuilt. Four
adoption checks prove that the patch applies to the actual current dirty fbc tree,
applies to three small current-source copies, and retains both the live capture
and public-hook contracts. The shared compiler source was not modified.

The repaired producer and this consumer pass 39 fresh model analyses across
win64, win32 and linux, including the exact runtime source. Every label-scope
target has metadata identifying a procedure or scope. The old incomplete model
is still rejected, proving that acceptance comes from corrected facts.

## Exact identities and prerequisites

Consumer: C:\fblint\build\floating-angle-work\fb_linter.exe,
SHA256 771390EEC6C4B933F93D9D34D81F930E4E109087A202FA4CB8687A8BB63A4F4B.
Current producer: C:\fblint\build\floating-angle-work\compiler\fbc-label-scope.exe,
SHA256 C66B3B9158C014F33E8A2816EB25F2D30F46A2593D6D9EF57FCDA6B766FD4809.
Legacy producer retained for earlier model compatibility:
C:\fblint\build\return-copy-completion-work\fbc-return-copy.exe,
SHA256 B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137.

Apply the linter patch above these four unchanged sealed floating prerequisites:

- suboptimal-flops-work/FLOATING-ACCURACY-READY01.json: E48E9534.
- floating-call-work/FLOATING-CALL-READY01.json: C42B30F8.
- floating-abs-flow-work/ABS-FLOW-READY01.json: 0DD30844.
- natural-log-work/NATURAL-LOG-READY01.json: 635CE0BD.

ANGLE-BASE01.json retains their full SHA256 values. All four complete manifests
are verified before sealing. Source resolution inherits the existing graph and
overrides only the small editable layer; no additional complete tree was copied.

## Qualification

ANGLE-READY01.json seals the exact recipes, inputs and following receipts:

- ANGLE-BUILD01: warning-free stable-input native -O 0 consumer build, 57.10 seconds.
- ANGLE-NATIVE01: 36 analyses on the legacy producer context. All 19 new sites
  and 114 retained sites per target match, 399 entries total. Existing models
  are read unchanged, with their real B723 producer identity.
- LABEL-PRODUCER01: baseline normalization proof and repaired two-object build.
- LABEL-PRODUCER-QUALIFICATION01: 39 fresh analyses on the repaired pair, with
  411 expected entries: 19 angle sites, four runtime-source sites and 114 retained
  sites per target. A fortieth check keeps the old malformed model rejected.
  These are semantic-target checks, not execution on three operating systems.
- ANGLE-CONTROLS01: 15 current-producer checks cover missing capabilities,
  selected operands and physical locations; independent selectors; no automatic
  fix; stale-source atomicity; suppression; physical include and line-map
  locations; binary transport; and two actual roots with jobs 1 and 4.
- ANGLE-RUNTIME01: four actual native Windows SDK counterexamples in precise
  floating-point mode with contraction disabled. In each direction and precision,
  the original multiply overflows while the constant-factor form stays finite.
  The exact source also receives its four expected semantic suggestions on the
  repaired pair. This establishes range examples, not universal numerical gains.
- ANGLE-LINT01: all six linter/math BASIC inputs pass installed strict source lint.
- ANGLE-ADOPTION01: four linter patch/registry checks, applied=false.
- LABEL-COMPILER-ADOPTION01: four current-source compiler patch checks; all three
  current compiler preimages and postimages pass installed strict source lint
  with zero diagnostics and zero introduced findings, applied=false.

There are 61 current-pair focused controls, 36 separate legacy-model compatibility
checks and eight adoption checks. Nine distinct linter/math/compiler source inputs
are covered by source lint. No unrelated broad suite or installation was performed.
Temporary fresh models reuse one bounded slot. Unpinned exploratory and backend
scratch is removed only within this worker's directory after all handles terminate.

## Remaining work

The reserved angle arithmetic scope is implemented. The remaining known original
family work under FBL-NUM-058 is integer custom-abs, including promotion and signed
minimum behavior. That is this worker's next bounded reservation, using the new
producer as the base. Generic Rust method APIs without a corresponding FreeBASIC
operation are not fabricated.

CompleteTargets remains empty and official inventory credit is zero. Integration
must adopt the source and compiler patches, build its combined source and qualify
that exact pair before promotion or whole-row closure. Preserve all sealed packets.

End of UPSTREAM-FLOATING-ANGLE-HANDOFF.md.
