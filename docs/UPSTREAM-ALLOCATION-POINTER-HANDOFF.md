# Allocation-result arithmetic semantic completion: integration handoff

Existing selected lint FBL-PTR-025 completes the FreeBASIC-applicable policy of
clang-tidy bugprone-misplaced-pointer-arithmetic-in-alloc. This private packet
is ready for dedicated integration. The original inventory row remains partial
pending combined acceptance. No installation or inventory credit is claimed;
the global migration remains open.

LLVM checker, header, tests, documentation and license are pinned at
`adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The original matcher
requires an allocation on the left of built-in addition/subtraction and an
integer expression on the right. It recognizes malloc/calloc/realloc/alloca,
constant function-pointer variables initialized directly to those functions,
array NEW and scalar NEW whose selected constructor has a final integral or
enumeration argument. Scalar primitive construction, empty constructors,
pointer/floating constructor arguments, mutable allocator pointers, transitive
target aliases, commuted addition and pointer subtraction remain distinct.
The direct-allocation or one-cast policy preserves whole-expression grouping
and rejects nested explicit casts. BASIC pointer casts around NEW are covered
as the native counterpart of cast allocation results. No rewrite is offered.

The earlier approximation recognized only native allocators and accepted
commuted or wholly grouped operations. It omitted C APIs, constant allocator
targets and all NEW forms. Canonical linkage and complete ABI signatures now
identify C/native allocators, including typed pointer returns. Compiler-owned
initialization facts select immutable callable variables. Accepted operand
types cover target widths, 128-bit offsets and implicit UDT-to-integer coercion.
Selected constructor inputs distinguish defaults, Boolean/enumeration values,
ByRef scalars and array descriptors. Nested arithmetic reports its direct
allocation operation once. Macro, continuation, colon, include, physical #LINE
and BOM locations are verified before atomic publication.

This packet extends the sealed STRLEN-ALLOC-READY01.json dependency
`46FE6C4682D9982A52F6C6524058E2F750AE15085827EBD2B6D0BEDB7EE70772`. The private consumer includes
that already qualified policy and original NEW-count reader. Its 20 exact
length-allocation sites remain unchanged. The untouched FBL-PTR-013 Any-pointer
policy also agrees exactly with the installed baseline on this stress fixture.
The registry remains359 providers/807 public IDs; the existing pointer provider
routes FBL-PTR-025 to its focused helper. Dispatch and engine ownership stay
with that existing provider.

Three demonstrated compiler gaps required observations. Unevaluated SIZEOF
keeps the original expressions but discards the lowered NEW and indirect-call
nodes. Two new capabilities, source-new-result-inputs and
source-call-target-inputs, retain original NEW result/temporary/constructor/
argument-count/final-type tuples and every CALL's direct/variable/computed
target role. Existing independent NEW counts close the result observations.
Pointer arithmetic bypasses the scalar numeric operand exporter, so
pointer-arithmetic-inputs retains its accepted operand types before unit
scaling. Successful UDT coercion retries carry the original observation;
failed candidates do not publish types. Four compiler BAS units and one BI
contract change. These are semantic metadata changes; no runtime source or
library was changed or rebuilt.

Both readers enforce owned expression/temporary identity, complete CALL/NEW/
pointer-operation coverage, unique observations, selected constructor/formal
agreement, argument cardinality, type references and known dtype bits. Native
and stable type vocabularies use primitive facts rather than a fixed function
type ordinal. Older models remain readable; selecting this rule requires its
new capabilities. Scratch limits are explicit and refuse atomically.

Qualified identities:

- Consumer BUILD01: `DB10B6A0E0A505CCFC612707C52C8C4DBF0F63AA0B1A144B4E4A4A94EEC2FA32`.
- Producer PRODUCER01: `664B40C6A1B4E980A0CEA4094E6056E747829CE85E74C2DF83B683065361C71B`.
- Consumer extension: `581A828F7AAECCAD275F7997A8078285C4595CD46DFA23E53D12230442F79BB8`.
- Compiler extension: `49A00679DF74E9FC7F1F1CF2E6D6BE5B720283E804FA1F63FDBA2DC82A1C2565`.
- Independent reader extension: `2F4777B122665A6B445BC2BA0A8C66D4F98ECF9345BB9C8A02DEB1EB6DD3113E`.

Apply the sealed string-length packet first. Then apply the three incremental
extensions listed above. compiler/source-new-inputs.patch is a cumulative
build-provenance artifact and must not be applied again after the parent.
Current shared consumer plus parent passes extension applicability. Compiler
hunks compose after the earlier Boolean, enum-operand, value-initializer,
wide-FOR and pointer-depth READY observers, followed by the parent. The reader
extension applies after the parent's reader. Dedicated integration owns the
combined source/build acceptance, installation and official inventory credit.
This packet does not perform that promotion.

All 72 focused controls pass:8 native,38 completeness/refusal,13
ownership/source transport/actual worker controls,2 independent-reader cases,
2 neighboring policies,6 exact producer emission comparisons, strict source
lint, registry and adoption. Main and shape oracles have18 and12 exact sites.
Win64/Win32/Linux, GAS64 and binary packets agree. Both readers reject missing
capabilities or observations, duplicates, wrong targets, invalid temporaries,
nonconstructor selections, argument-count/type disagreement and pointer
operations without a pointer input. Stale/reduced/older selected models refuse
with no partial findings. Actual two-root jobs1/4 output agrees. Thirteen
affected BASIC files pass installed strict source lint at0 errors/0 warnings/
0 info. Final preparation transformations reproduce the qualified source.

The .269 baseline relinks identically after PE normalization. All six final
C/structured-diagnostic/console comparisons match the accepted compiler across
two fixtures and three targets, including implicit UDT offset coercion. This
is focused producer evidence, not broad compiler or target runtime acceptance.
The lint-engine style ownership gate passes. A full combined-style run of this
stress fixture encounters the separate analyzer's incomplete indirect-call
ownership model; that unrelated path was not rewritten or claimed qualified.
Initial preparation/probe receipts are superseded prototypes. Only the final
receipts named by READY are used for acceptance.

One private consumer and one private producer are retained. Owned regenerable
C/ASM outputs are removed after terminal checks. Shared implementation inputs,
installed images, peer reservations and earlier READY packets were preserved.
No unrelated broad suite was repeated.

<!-- end of UPSTREAM-ALLOCATION-POINTER-HANDOFF.md -->
