# Bitwise shift control-flow completion handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-BITWISE-SHIFT-HANDOFF.md`

Purpose: Freeze the private FreeBASIC completion and qualification evidence for
clang-analyzer `core.BitwiseShift`.

Responsibilities: Record the upstream predicate, the conservative FreeBASIC
mapping, exact evidence, refusal boundaries and dedicated integration steps.

This file intentionally does not claim shared adoption, installed-tool
acceptance, official inventory credit or completion of the broader audit.

## Upstream rule

The reference is pinned to LLVM revision
`1f54b8458a00666e04831071b718befca263e559`:

- [implementation](https://github.com/llvm/llvm-project/blob/1f54b8458a00666e04831071b718befca263e559/clang/lib/StaticAnalyzer/Checkers/BitwiseShiftChecker.cpp)
- [documentation](https://clang.llvm.org/docs/analyzer/checkers.html#core-bitwiseshift-c-c)
- [LLVM license](https://github.com/llvm/llvm-project/blob/1f54b8458a00666e04831071b718befca263e559/LICENSE.TXT)

`UPSTREAM-LLVM.json`, SHA-256
`0CDD2F629BC6F666F1BA11C3067034C966AF9B05B67163E042581D1EE15BDB6B`,
pins the local source, license and revision record. The pinned checker source is
SHA-256
`DD6F467070408FDF0A48A90767F240601BF68D725459DF5390025E3712BBBD9D`.

The default Clang analyzer rule diagnoses a negative right operand or a right
operand greater than or equal to the bit width of the selected left operand.
Its optional pedantic mode also applies C and C++ signed-left-shift undefined
behavior. This packet adopts the default count predicate. It does not import
the pedantic C/C++ predicate because it is not the FreeBASIC shift contract.

## FreeBASIC implementation

`fb_linter_shift_range_rules.bi` extends existing `FBL-NUM-006`; it does not
add a diagnostic ID. Existing constant-count checks remain in
`fb_linter_numeric_comparison_rules.bi`, while existing command and environment
input policy remains under `FBL430` in `fb_linter_shift_count_rules.bi`.

The new pass consumes accepted schema-27 compiler facts and:

- uses compiler-selected left and right shift operands and the exact selected
  left operand width;
- tracks negative, valid and width-exceeding states for direct local scalar
  integer shift-count symbols;
- transfers state through direct assignments and safe widening conversions;
- refines `<`, `<=`, `>`, `>=`, `=` and `<>` comparisons in either operand
  order where the compiler facts prove a useful boundary;
- follows compiler evaluation order, branches, joins, loops and no-return
  reachability;
- reports only when every reaching count state at the shift is invalid, while a
  path that can contain a valid count keeps the site quiet;
- preserves exact physical-source attribution for included `.bi` files;
- stages findings until graph construction and the bounded fixed point finish.

The pass rejects aggregate storage and symbols spanning multiple compiler
phases. It refuses a symbol whose address genuinely escapes or which is passed
through a writable argument. Compiler-generated address nodes used as ordinary
assignment destinations are recognized and do not count as escapes. Arbitrary
count arithmetic, opaque flow, assembly phases and incomplete no-return data
remain quiet rather than being guessed.

Every participating module must advertise `selected-numeric-operands`. Missing
or inconsistent capabilities and malformed graph relationships fail closed
with zero findings. Existing semantic facts are sufficient; no compiler,
schema or independent-reader change is required.

## Focused qualification

`BITWISE-SHIFT-QUALIFICATION01.json`, SHA-256
`6F8413E1675850135C4E4D7A9BF37DF3690A2AE6A1F7C8B6B2A8B857418F2752`,
records 21 passing cases against threaded checked optimized candidate SHA-256
`15F3B40917DECB0BFF1DFB3FCBB0F94B11D4F8603495B3C33C858E0097CB8371`.

The main flow fixture emits exactly ten findings. Positive cases cover direct
negative and oversized assignments, guarded comparisons in both operand
orders, equality guards, an invalid-only join, a loop-carried assignment and
an unsigned count guard. Quiet controls cover fully bounded guards, a mixed
valid/invalid join, writable `ByRef` escape, arbitrary compound arithmetic and
a masked count.

Exact findings agree under Win64 text jobs 1 and 4, Win32 text, Linux text,
Win64 binary and a live Win64 compiler invocation. The physical include fixture
emits exactly two findings at its `.bi` shift expressions. Lint and combined
engines include the rule; the analyze engine, explicit ignore, disabled
semantics and line suppressions exclude it. `--fix` leaves the source byte
identical. Damaged capability and parent-relationship models both fail closed
with exit 2 and zero findings. The installed linter reports zero source-only
findings for the two implementation inputs and three fixtures.

The existing `test_shift_input_semantics.ps1` neighbor suite passes all 20
cases against the final candidate. Existing constant `FBL-NUM-006` behavior is
unchanged: `test_shift_count_semantic.bas` emits the established two Win64
sites and four Win32 sites. No unrelated broad suite was run.

## Frozen private inputs

All implementation and test work is under
`build/bitwise-shift-completion-work`.

| File | SHA-256 |
| --- | --- |
| `candidate/src/fb_linter_shift_range_rules.bi` | `7D2CF80C602FF8577666E839081D76EDDDD86C20F18E99E5C109F58AD13CBF4A` |
| `candidate/src/fb_linter_shift_count_rules.bi` | `D5D360A48555184DD66B7EC50201DE8A3BA1A540CFB18061813A27C29AC1706F` |
| `candidate/fb_linter-bitwise-shift.exe` | `15F3B40917DECB0BFF1DFB3FCBB0F94B11D4F8603495B3C33C858E0097CB8371` |
| `qualify_bitwise_shift.ps1` | `0CC554C34011F3E162DAC4554BE99636C48C7A5D9F94B6E60C5714D34E10B552` |
| `BITWISE-SHIFT-QUALIFICATION01.json` | `6F8413E1675850135C4E4D7A9BF37DF3690A2AE6A1F7C8B6B2A8B857418F2752` |
| `UPSTREAM-LLVM.json` | `0CDD2F629BC6F666F1BA11C3067034C966AF9B05B67163E042581D1EE15BDB6B` |
| `upstream/BitwiseShiftChecker.cpp` | `DD6F467070408FDF0A48A90767F240601BF68D725459DF5390025E3712BBBD9D` |
| `upstream/LLVM-LICENSE.txt` | `8D85C1057D742E597985C7D4E6320B015A9139385CFF4CBAE06FFC0EBE89AFEE` |
| `bitwise_shift_flow.bas` | `5CBE399BB8EFAD41CFD0D628C2F52ED7D36D210B47E4804D7207C1496A08124D` |
| `bitwise_shift_include.bi` | `FCC85476306A9CE4DD299CED80F503BA104F96728ABFE087C6C0E88897A5B7FE` |
| `bitwise_shift_physical.bas` | `23D597E2487D12455EB47DD2C24BB14E9C79980E283377CC16549CAA36841FB2` |

The receipt pins all five semantic bundle pairs. The semantic producer is
SHA-256
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
The installed linter used only for strict source lint is SHA-256
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.

## Integration sequence

The dedicated integration task should use the READY manifest as its entry point
and make only these changes in its current combined checkpoint:

1. Reverify the READY manifest and current shared-input hashes.
2. Copy `candidate/src/fb_linter_shift_range_rules.bi` to
   `src/fb_linter_shift_range_rules.bi` unchanged.
3. In the current shared `src/fb_linter_shift_count_rules.bi`, add
   `#Include Once "fb_linter_shift_range_rules.bi"` immediately before
   `RunShiftInputChecks` and call `RunShiftRangeChecks RootPath` first in that
   routine.
4. Do not copy the private shift-count file wholesale because that would
   discard concurrent integration changes.
5. Do not add rule IDs or change catalogue, severity, selection or engine
   policy. The module deliberately extends existing lint rule `FBL-NUM-006`.
6. Build the combined candidate with `-w all -exx -mt -O 2` and run
   `qualify_bitwise_shift.ps1 -LinterPath <combined-candidate>`.
7. Run `test_shift_input_semantics.ps1` and the integration task's bounded
   combined and installed acceptance.
8. Update `docs/UPSTREAM-RULE-INVENTORY.csv` only after combined and installed
   acceptance. This private packet claims zero inventory credit.

At final qualification, the shared adoption anchors were:

| Shared input | SHA-256 |
| --- | --- |
| `src/fb_linter.bas` | `280A4320880625055306D929F609322E06098FCAC83797F2527564ABFC1AF197` |
| `src/fb_linter_shift_count_rules.bi` | `33CAA27A74077565C099E6A15076D7718DC656D4EDC9BDFE5F3FC73B3C7E4B36` |
| `src/fb_linter_numeric_comparison_rules.bi` | `54AF6FEF7AD6A69E04E6F336640E00CF87434CD1AABCA8ABEF9A3C9EF8219FDC` |
| `generate_rule_catalog.ps1` | `7043DFA8AA8E043D359BE47BB5AB9575788D9DD21FE43BC62B6EDD959055E333` |
| `generate_upstream_rule_inventory.ps1` | `76029D3BBD79F291D463E7AC468DEEF0190B3BFC1160D378475C1D3EB83F217E` |
| `docs/UPSTREAM-RULE-INVENTORY.csv` | `C77DF937494AAA7A5CC5F82290E5F2B6D708415756E11C3A3788231C6002224A` |

## Known conservative limits

The completion intentionally remains quiet for aggregate count storage,
dynamic-array elements, arbitrary arithmetic expressions, unproven aliases,
symbols crossing compiler phases, writable or address escapes, opaque
mutation, incomplete reachability and assembly-only flow. Direct local scalar
state is the accepted proof boundary. These are false-negative boundaries, not
evidence that the count is valid.

The packet does not diagnose C or C++ signed-left-shift undefined behavior,
does not duplicate `FBL430` command/environment taint policy, and does not
alter the existing constant-count evaluator.

## Shared-state disposition

This lane changed no shared linter source, compiler source, reader, catalogue,
engine policy, inventory, build input or installed executable. It changed only
its private packet, this handoff and its coordination entry in
`UPSTREAM-RULE-AUDIT.md`. The dedicated integration task retains exclusive
ownership of promotion, combined qualification, installation and inventory
credit.

<!-- end of UPSTREAM-BITWISE-SHIFT-HANDOFF.md -->
