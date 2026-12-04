# Misplaced widening casts: integration handoff

The existing selected lint FBL-NUM-030 now implements the original clang-tidy
bugprone-misplaced-widening-cast policy. This private packet is ready for
dedicated integration. The original inventory row remains partial pending
owner acceptance; no inventory credit or installation is claimed here.

The original matcher, header, three tests, documentation and license are pinned
at LLVM `adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The provider reviews
built-in integer addition, subtraction, multiplication, left shift and Not
converted in initializers, assignments, results, selected arguments and comparison
operands. The recursive maximum-width policy preserves explicit-cast barriers,
literal active bits, evaluated modulo bounds and known/unknown shift behavior.
Subtraction uses its selected result width, as in the original, and is normally
quiet. Named constants are typed leaves except where the original evaluates
modulo or shift operands. Macro-generated casts and calculation starts are
excluded. A physical calculation with a macro only on its right remains eligible.
No source spelling is used to determine types, values, symbols or conversions.

`misplaced-widening-implicit-casts` is false by default and supports CLI,
configuration, effective configuration and workers. BASIC argument groups are
transparent to the matcher; every selected argument/comparison operand is
reviewed. Advice offers no rewrite and preserves ByRef evaluation behavior.
Integer/native and fixed-width ranks, compiler-selected promotions and bitfield
destination widths determine eligibility. FBC diagnoses and masks constant shift
counts, so the rule uses that accepted effective count, including negative and
oversized counts. Enums have native INTEGER storage, including eight bytes on
Win64. INTEGER<128> provides actual wider arithmetic targets on both host widths.
Win32 forbids 64-bit bitfield containers; its fixture uses legal native bitfields
and ordinary 64-bit fields separately. This is not a C++ bitfield ABI claim.

Demonstrated compiler gap: original enum operands suppressed selected primitive
snapshots, including integer128-to-enum comparisons. The two-unit compiler patch
admits canonical scalar enum source domains while preserving the requirement
that selected operands are primitive, subtype-free and compiler-chosen. It adds
the full-model capability enum-selected-numeric-operands. Matching native and
independent Python readers gate that domain on the capability, enum declaration
role and same-module ownership. Exact selected types, expression ordering,
constant payloads and module checks remain intact. The native consumer is tested
with stable-ABI exports and the Python reader with native-ABI exports, applying
equivalent mutations to each vocabulary. This packet does not add general native
ABI support to the linter or stable ABI support to the reference reader.

Adoption order:

1. Apply the Boolean-literal packet's compiler prerequisite
   build/bool-literals-work/compiler/constant-initializers.patch, sealed by
   `88EE4ED20D32D03844A3C6C5169CC6AA725779867B838D1B86E6B4A9D704DBD2`. Its existing constant-initializer targets are required.
2. Apply compiler/enum-selected-operands.patch and compiler/reference-reader.patch
   from this packet to fbc.
3. Apply widening-adoption.patch to fblint. It includes the matching native reader,
   options, provider extraction, dispatch, generated catalogue and RULES.md row.
4. Build and qualify the combined compiler/consumer pair under integration ownership.

The consumer and reference-reader patches pass current nonmutating applicability
checks. The compiler patch intentionally requires step 1: both patches apply in
that order to bounded copies of current canonical sources. Captured dependency
preimages also accept it exactly. No shared source is overwritten by a snapshot.

Qualified identities:

- Consumer BUILD04: `02DE38915084DB011D250CE3DFD35CF49DE2DDB136DFEEEC637DE4CE1ED3E247`.
- Producer: `DA7A104344A9CB4190E2C642040140FB6BECEE2C63F10F7DBED32EF4F54F7E22`.
- Consumer patch: `31070074A0DE2FA9B4228F0144714544727AEC18DF68695FA97667243C99DC96`.
- Compiler patch: `15AB304B44708332B6B3635BE183914D68D9863B89FF8D56EB034223AB123B18`.
- Reference-reader patch: `16E31C29F17F988D29A151BEE18F4333E4ACB24392C788DB715CFD18E37D3F0D`.

All 67 focused controls pass. The 12 native controls
cover Win64/Win32/Linux, GAS64, binary packets and both explicit/implicit policies.
The main source oracle expects 11/14 sites on Win64 and Linux and 19/27 on Win32;
the separate enum shift/comparison source has exactly one site on both targets.
All 19 capability, missing-value, bitfield, reduced-model
and staleness controls pass with atomic refusal. All 7
paired native/Python acceptance and damage controls agree. Four unchanged numeric
rules retain identical positive findings against the pinned prior consumer.
All 16 CLI/configuration, engine, profile, no-fallback,
include, suppression, remap, no-fix and actual two-root jobs1/4 controls pass;
default and implicit policies preserve identical ordered findings across jobs.
Twelve affected BASIC files pass installed strict source lint 0/0/0. The generated
registry matches 360 providers and 807 IDs. Lint, registry and adoption are counted
once each in the total.

Only two compiler translation units were rebuilt. The relinked baseline matches
the Boolean-literal dependency after PE timestamp/checksum normalization. Six
final producer controls preserve generated C, diagnostics and console output
exactly against that dependency across both fixtures and three targets. No
runtime library was rebuilt. The inherited SDK relink/optional-fact limits are
documented by the Boolean-literal handoff; this is bounded producer evidence,
not whole-compiler or installed-pair qualification.

BUILD01-03 and NATIVE01-02 are superseded prototypes. The legal Win32 fixture,
native enum width and the reference reader's native ABI vocabulary are explicit
in final receipts. No failed prototype is counted as acceptance. No unrelated
broad suite was repeated. Source pin verification, immutable upstream references,
bounded cleanup and exact artifact manifests are recorded in WIDENING-READY01.json.
Shared build/install inputs, prior READY packets and peer reservations remain
integration-owned and unchanged by this packet. The global goal stays open.

<!-- end of UPSTREAM-MISPLACED-WIDENING-HANDOFF.md -->
