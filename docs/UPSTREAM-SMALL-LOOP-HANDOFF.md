# Small-loop counter semantic completion: integration handoff

Existing lint FBL-LOOP-011 completes the FreeBASIC-applicable policy of
clang-tidy bugprone-too-small-loop-variable. This private packet is ready for
dedicated integration. The official original-rule row remains partial until
owner acceptance; no installation or inventory credit is claimed. The global
goal stays open.

The original LLVM implementation, tests, documentation and license are pinned
at `adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The policy compares
integer magnitude bits, excluding the sign bit. Native and 128-bit counter
widths and actual bound bit-field widths come from compiler facts. Immediate
binary operands retain the original checker's constant-like exceptions and
maximum magnitude policy. Groups and implicit conversions are transparent;
explicit conversions retain their type. Constant and enum root bounds and
floating/Boolean limits are excluded. This does not infer arithmetic ranges.

The counter filter now follows the original configurable MagnitudeBitsUpperLimit:
`--small-loop-magnitude-bits` and config `small-loop-magnitude-bits` accept
0..4294967295 and default to16. CLI overrides config; effective settings expose
the value. Native Integer width follows the target. FreeBASIC requires an
actual scalar FOR counter and matching NEXT ownership; record-field counters
are rejected by compiler grammar error52. Record fields and bit fields remain
valid limit operands.

FreeBASIC converts its TO limit to the counter and NEXT advances before testing
the inclusive endpoint. The existing endpoint advice is retained for direct
full-domain nonconstant leaves, calls and casts, including equal magnitude and
signed-to-unsigned limit conversion. A known zero step suppresses this endpoint
extension. Binary bounds use the original magnitude policy, without guessed
value ranges. The diagnostic reports the physical FOR opening, including
continuations, colon statements, macros, includes and #LINE. No rewrite is offered.
The separate FBL-LOOP-003 compiler-selected empty-entry policy is preserved.

Demonstrated reader gap: accepted 128-bit FOR counters always store their step
in a runtime temporary, even for an implicit unit or explicit constant. The
compiler already emits exact selected dtype with selected-expression zero.
One compiler model unit adds the full-model capability wide-for-runtime-steps;
it does not invent a constant or alter parser lowering, codegen or runtime.
Both readers accept wide runtime selection only with that capability, exact
128-bit storage width, complete original inputs and the zero sentinel. Ordinary
constant-step checks remain intact. The independent reader also uses the correct
native ABI distinction:15/16 are integer128,17/18 are floating types. The native
linter reader uses stable ABI27/28 for integer128.

Qualified identities:

- Consumer BUILD01: `3795353589E1833BA08EEA45DA2C54352D9BCBA146CD24D5A5255CD999DAA022`.
- Producer: `052971DD48582B25A9012DE24B93848AD321EDCA6C97DE742383DD6BB58F661F`.
- Consumer adoption: `F312301E5BC5F1CF025D35D30E619DB86ADC6D1B51D7BE9BDDCF7C69847B0C16`.
- Compiler capability: `74D57ACCF8CD6F799DABE6F04F6EAC41A291F9A4DA3AA93531470EE41FA662E3`.
- Independent reader: `712353D82599DBE426FD8216C2EC6C8A49736CC06BF7A73941BED9FC6E4C6D04`.

Apply small-loop-adoption.patch to fblint and both compiler patches to fbc;
the consumer patch already includes native-reader.patch. Dedicated integration
owns application to its current main/catalogue/dispatch, combined qualification,
installation and official inventory credit. Current nonmutating applicability
checks pass. The compiler capability also composes with prior Boolean-literal,
enum-selected-operand and value-initializer READY patches. No shared snapshot
should replace the integration owner's tree.

All 72 focused controls pass:17 native,19 completeness/refusal,5 neighboring
policy/reader,22 configuration/ownership/physical transport/worker/grammar,6
producer emission comparisons, and one each for strict source lint, registry
and adoption. The main oracle has10 default sites and the policy oracle7;
the latter has10 with wide counters enabled. Win64/Win32/Linux, GAS64 and
binary packets agree. Thresholds0/7/31/63/1024 cover signed magnitude and
target-native width. Both readers reject missing capabilities, missing wide
groups, wrong widths, fake snapshots and missing ordinary units. Stale and
reduced packets refuse atomically. Actual two-root jobs1/4 output agrees.
All11 affected BASIC files pass installed strict source lint with0/0/0.
The registry retains807 public IDs and adds one private provider, bringing the
frozen candidate to360 providers. Rule ownership and version are unchanged.

The accepted .269 producer baseline relinks identically after PE metadata
normalization. Only one compiler translation unit was rebuilt, using the
accepted object graph; no runtime library was rebuilt. All six comparisons
preserve final C, diagnostics and console output exactly. This is focused
compiler evidence, not installed-pair or cross-target runtime acceptance.

SMALL-LOOP-READY01.json pins all final receipts and a bounded artifact manifest.
One private consumer and one private producer are retained. Owned temporary
root C/ASM outputs are removed after terminal verification. Shared implementation
inputs, installed images, peer reservations and prior READY packets were not
modified. No unrelated broad suite was repeated.

<!-- end of UPSTREAM-SMALL-LOOP-HANDOFF.md -->
