<!--
Project: fb-linter upstream coverage
File: INTEGRATION-261-TYPE-CONTRACTS.md
Purpose: Record native type-contract policies and their actual coverage boundaries.
Responsibilities: Product ownership, qualification, options and remaining native cases.
This file intentionally does NOT claim all-suite coverage or Clang speed parity.
-->

# Native type-contract policies, 2026.10.261

The optimized .261 core is installed in all three public products. The semantic
compiler and its discovery pointer are unchanged. Installed-product verification
and inventory acceptance passed: seven entries are mapped and the whole-binding
cast entry has installed partial coverage. The original ledger is 99 complete
and 487 open; the full goal remains active.

| Upstream entry | Native rule | Predicate | Proposed disposition |
| --- | --- | --- | --- |
| Clippy `large_types_passed_by_value` | FBL-API-037 | Large immutable trivial ByVal aggregate | mapped |
| Clippy `trivially_copy_pass_by_ref` | FBL-API-038 | Small trivial Const reference with protected identity/lifetime | mapped |
| clang-tidy `bugprone-sizeof-container` | FBL-STR-030 | String/UString expression SizeOf returns descriptor bytes | mapped |
| Clippy `size_of_in_element_count` | FBL-PTR-053 | Byte-size factors in typed-pointer element offsets | mapped |
| Clippy `cast_ptr_alignment` | FBL-PTR-051 | Written cast increases immediate-pointee alignment | mapped |
| Clippy `manual_midpoint` | FBL-NUM-055 | Selected addition can overflow before averaging scale | mapped |
| clang-tidy `cppcoreguidelines-special-member-functions` | FBL-DESIGN-021 | Incomplete written copy/assignment/destruction interface | mapped |
| Clippy `needless_type_cast` | FBL-NUM-056 | Every use of an initialized numeric local casts to one other type | partial |

All eight are opt-in lint policies. NUM-056 is informational; the others are
warnings. They consume original compiler expression/declaration identities,
target layout and bounded use summaries. None adds a default heuristic scan,
performs an automatic rewrite, or promises a faster result on every backend.
The semantic compiler and runtime libraries are unchanged in this batch.

## Native contracts and configuration

The two parameter policies use the compiler's actual trivial-copy predicate,
source passing mode, native body storage, target size and complete use evidence.
Writes, mutable/address escapes and nontrivial lifetime behavior prevent advice.
The small-reference graph retains reference results and aliases across known
call chains; unknown reference results remain conservative. Existing
`avoid-breaking-exported-api` defaults to true and protects both policies.
Changing a passing mode still requires manual ABI, aliasing and call-effect review.

`pass-by-value-size-limit` defaults to 256 bytes and compares strictly greater.
`trivial-copy-size-limit` defaults to `auto`, the actual target pointer width in
bytes. Both accept nonnegative signed 64-bit limits without overflow; `auto`
can reset the small-reference setting after configuration. Help, settings,
invalid values and CLI/configuration precedence have dedicated packet controls.

Descriptor-size policy distinguishes expression queries from type queries,
fixed storage, entire arrays and intentional sizeof-expression ratios. Native
String and UString are recognized by type identity. This does not infer custom
containers from method names. The pointer-units policy recognizes FreeBASIC's
scaled pointer offsets/indexes; native memory-copy byte counts are not element
counts. Exact type identity, one-byte strides, denominator cancellation and
unevaluated expressions constrain the advice.

Pointer-alignment policy compares immediate pointees using module-specific
layout, including pointer slots, packing, aliases and nominal aggregate identity.
Any/opaque pointees do not invent an alignment requirement. A warning does not
prove the runtime address is misaligned or that a dereference occurs.

Midpoint policy checks the selected addition domain before division, one-half
multiplication or unsigned shift. Integer bounds use guarded arithmetic; floating
bounds avoid overflowing the linter itself. Promotions can make an original sum
safe. It does not invent a native midpoint intrinsic, replace checked arithmetic,
or promise an algebraic rewrite preserves rounding and evaluation effects.

Special-member policy counts written copy constructors, copy Let operators and
complete destructors. Generated or inherited members do not count as a written
interface. FreeBASIC has no C++ move/deleted/defaulted-member syntax to emulate.
`special-member-ignore-macros` defaults true and can be disabled for whole
macro-defined types. Expanding only a type name is a distinct source case.

## An implementation that remains partial

NUM-056 follows every compiler-bound use of an ordinary initialized numeric local
and requires one common type-changing cast target. Other reads, writes, address
observations and ByRef temporary/storage differences retain the original local.
Initializer conversion, value representability and floating-environment effects
are checked before suggesting a declaration review.

The native `binding_scope.bas` program also contains a Static numeric local and
a Const numeric binding, each used only under Double casts. Both toolchains
execute the assertions and print `BINDING_SCOPE_RUNTIME_PASS`. The rule reports
the ordinary local but leaves the Static and Const examples undiagnosed.
`binding-scope-audit.json` retains that evidence. These are remaining native
opportunities, so this upstream entry stays partial and open. No source-language
absence or deliberate safety boundary is used to award a closure here.

## Evidence and limits

Evidence is under `build/backlog-20261021/stage16-type-contracts`.
The maintained `type_contract_policies` suite has 18 independently marked fixtures
and 140 expected Win64 sites, including a current-producer UString case.
The original prepared packets retain their target, transport, malformed-input,
macro, source-byte, configuration and runtime assertions. Replay adapters change
receipt/retention destinations and select the current qualified independent
stable-ABI reference reader. A missing retention parent in the first adapter was
corrected in v2; the two completed v1 packets are retained without replay.

The Unicode descriptor runtime control now uses the current producer for object
generation and the SDK driver for runtime linking, with assertions explicitly
enabled. This corrects the frozen producer's incompatible direct-link layout.
V3 records both commands and the runtime archive identity; fixture assertions,
finding sites and output checks remain unchanged. Current-producer Unicode facts
also pass Win32, Win64 and Linux frontend checks. Other runtime controls record
their actual SDK/producer commands.

Strict installed source review is clean across 37 changed BASIC paths. The
candidate has 601 compiled inputs, 781 IDs (692 lint and 89 analyzer), and
333 providers (281 lint, 48 analyzer and four shared). There are 230 registered
suites. Those counts describe ownership and implementation, not measured speed.

The original predicates are documented in the official [Clippy index](https://clippy.rust-lang.org/stable/index.html),
[sizeof-container reference](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/sizeof-container.html)
and [special-member reference](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/special-member-functions.html).
The native conditions and exclusions above determine this implementation's scope.

## Installed qualification

The optimized core passes all 27 prepared packet groups, totaling 331 controls.
Seven maintained suites pass: parameter modes (51 cases), product CLI, analysis
architecture, copy policies (55 sites), the new type-contract policies (18
fixtures/140 sites), receiver policy (53 cases), and unnecessary casts (50 cases).
Actual public executable names reproduce all 140 expected sites through automatic
compiler discovery, with no compiler or engine override supplied.

New option-cache qualification has 18 cases: three cold compiler launches,
nine finding-cache hits and six compiler-artifact hits. Same-path configuration
edits change findings, warm runs reuse them, and CLI overrides invalidate the
finding result while preserving compiler artifacts. Counters, not elapsed time,
establish this behavior.

Two older test issues were kept distinct. The numeric-policies suite has existing
intended-site mismatches: .260 and .261 agree on its first 19-finding case, and all
41 original test shapes have identical complete numeric finding rows. That
compatibility result does not make the intended-site suite pass or close those
numeric backlog entries. Its original source and failing receipt are preserved.
The cast suite's negative cases omitted `--require-semantic` and expected an old
console error prefix. Four .260/.261 controls establish the same optional/required
contract; the harness now explicitly requires facts for refusal cases and checks
structured operational errors. Exit-2, zero-finding and source-byte assertions
remain mandatory, and all 50 corrected cases pass.

The release seals 34 validations and 909 input pins.
All 109 persisted dispositions survive the actual reducer's fresh, stale and
current scenarios. Inventory totals are 483 mapped, 257 partial, 230 deferred and
2132 not applicable. Seven entries close; no new inapplicable classification is
awarded. Existing copy entries and the new whole-binding cast entry stay partial.

`installation.json` retains one .260 core rollback image with its original hash.
The unchanged compiler remains `2C3751F75967CD5856583AD011AE80FAA2EBE3E9EA839A91B5FBC0889D5D97CC`.
The installed core is `BBFEAC49A94E3046DA500D7E84A18AB43DCF875429D3801B7CDB17A68C041B4A`.
`final-audit.json` reconciles tools, source sets, sealed controls, ledger and docs.
This is a focused qualification, not execution of all 230 registered suites or
a claim of Clang speed parity.

<!-- end of INTEGRATION-261-TYPE-CONTRACTS.md -->
