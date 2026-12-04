# Integer division semantic completion: integration handoff

Existing default lint FBL-NUM-017 completes the FreeBASIC-applicable policy of
clang-tidy bugprone-integer-division. This private packet is ready for dedicated
integration. The official inventory remains partial until combined acceptance.
No installed-pair or global migration completion is claimed.

LLVM checker, header, tests, documentation and license are pinned at
`adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The original checker follows
built-in integer division into an integral-to-floating conversion, stopping at
explicit integer casts, integral-returning calls, integer conditional results,
bitwise, remainder, shifts, comparisons and logical operations. A floating
conversion inside a barrier remains independently eligible. Exact integer
constant divisions are included by the original policy. FreeBASIC's native
integer division operator is backslash; slash already performs floating division.

The old rule reported floating operands rounded before integer division. That
behavior, its physical operator sites and compound assignments are preserved.
The new rule additionally reports integer division whose integer result enters
a floating context. Original compiler inputs cover assignments, explicit casts,
calls and ByRef formal conversions, return values, defaults, typed constants,
fields, array elements, pointer stores, native floating intrinsics, constructor
arguments, floating IIf arms and unevaluated queries. Integer casts and calls
below a division remain operands rather than barriers above that division.
Selected overloads remain excluded. No automatic rewrite is offered.

Native size and integer index computations retain their integer boundaries.
FreeBASIC folds constant-condition IIf before common-type selection: an
unselected integer arm is deleted without accepting a floating conversion and
stays quiet. A nonconstant floating IIf arm is covered. These are native semantic
adaptations, not source-text exclusions or name-based guesses.

Compiler gap: folding and lowering lose several accepted conversion inputs,
including typed constants and unevaluated floating calls. Three BAS units and
one BI contract add integral-to-floating-inputs at the accepted astNewCONV
boundary, before constant mutation, merged casts or wide helper lowering.
Each module exports a namespace count and dense ordinal entries containing the
original E identity, selected source dtype/subtype and target dtype/subtype.
Both readers validate closure, unique ordinals, ownership, numeric domains and
subtype references using exported primitive facts, supporting stable and native
type ABIs. Older models remain readable by unrelated policies; FBL-NUM-017
requires the new full capability and refuses missing or contradictory inputs.
Only immutable observations are retained. No runtime library was rebuilt.

Qualified identities:

- Consumer BUILD01: `0E6D422E6B33B6F9FC4ED60A0B832EF57F1435F71CB5671E323B1A4898B7FD3E`.
- Producer PRODUCER01: `956AAEED805364AB0BE91CFD5B8E22AB7421F8850D8AF95655C6B858DDCDFA63`.
- Consumer adoption: `BDE1F3C3984EFFB0CE87E8FFBE93811229EDDE8F460BAC1A4A0C136EFBD0FBE9`.
- Compiler observations: `BF243AE4F7D76EB3C95103385776FC252789AD2B9F78823F35CC1FB075DAE785`.
- Independent reader: `3565970CCB608B77A6A404FC5ACA882A0370EB6B79BCF93978173731588029B5`.

Apply integer-division-adoption.patch to the captured/current consumer graph.
The compiler observation and reader patches apply to current canonical fbc.
Compiler/integral-floating-after-ready.patch is an alternative observer patch
for the ordered Boolean-literal, enum-operand, value-initializer, wide-FOR,
pointer-depth, NEW-count and allocation-result READY changes. Adjacent include,
reset and capability insertions required rebasing patch context; the alternative
retains the same implementation and all prior observers. Thirteen bounded
adoption checks pass. Do not apply both observer variants. Dedicated integration
owns combined source acceptance, build, installation and inventory credit.

All 68 focused controls pass. Eleven native cases verify 26 primary sites
and 12 additional type/conversion sites across Win64, Win32 and Linux, with
GAS64, binary transport and QB/fblite/deprecated dialect cases. Both readers
reject missing/unavailable capability, missing closure or observations,
underflow, foreign ordinals, unknown expressions, pointer source, integer target,
invalid subtype and duplicate observations. Stale and reduced models refuse
atomically. New and additive old-model reader controls pass. Public checks
cover default style/lint ownership, analyzer exclusion, explanation, no-semantic
mode, no-writing fix, includes/suppressions, physical #LINE, macro, continuation,
colon, BOM and actual two-root jobs1/4 behavior. Four neighbor checks preserve
native floating-operand and compound sites, FBL-NUM-027 and legacy FBL405.
Six producer comparisons preserve emitted C, structured diagnostics and console
output exactly on both fixtures across three targets. The accepted object graph
relinks identically after PE metadata normalization. Sixteen affected BASIC
files pass installed strict source lint at 0 errors, 0 warnings and 0 info.
Registry remains 359 providers and 807 public IDs. These focused checks do not
substitute for broad compiler or target runtime acceptance.

INTEGER-DIVISION-READY01.json pins final receipts and the bounded artifact
manifest. One private consumer and one private producer are retained. Owned
regenerable C/ASM outputs are removed only after terminal qualification. Shared
compiler/reader/linter implementation inputs, installed images, peer reservations
and sealed READY packets were preserved. No unrelated broad suite was repeated.

<!-- end of UPSTREAM-INTEGER-DIVISION-HANDOFF.md -->
