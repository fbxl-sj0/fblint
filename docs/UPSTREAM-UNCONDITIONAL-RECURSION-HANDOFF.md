# FBL-DESIGN-020 unconditional recursion handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-UNCONDITIONAL-RECURSION-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
Clippy `unconditional_recursion`.

Responsibilities: Record the upstream predicate, the FreeBASIC semantic
mapping, refusal boundaries, exact inputs and dedicated integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to Rust/Clippy revision
`4379e17445ed1613be8f8d6fc8da17cb141a3f2c` and these authoritative inputs:

- [pinned Clippy implementation](https://github.com/rust-lang/rust-clippy/blob/4379e17445ed1613be8f8d6fc8da17cb141a3f2c/clippy_lints/src/unconditional_recursion.rs)
- [pinned Clippy tests](https://github.com/rust-lang/rust-clippy/blob/4379e17445ed1613be8f8d6fc8da17cb141a3f2c/tests/ui/unconditional_recursion.rs)

The upstream lint reports a function when every path that can return must
first call the same function again. A genuine base case keeps the function
quiet. The primary diagnostic is on the procedure and points back to a
recursive expression. Rust-specific trait implementations and language
items are not copied into the FreeBASIC rule.

The proposed FreeBASIC mapping is the explicit-only warning
`FBL-DESIGN-020`, category `design`. Existing `FBL-RET-006` remains separate.
That rule is a narrower self-recursive-function heuristic based on accepted
branch presence. `FBL-DESIGN-020` instead proves exact procedure identity and
recursion-free normal-exit reachability for functions, Subs, properties,
methods and operators.

## FreeBASIC implementation

`fb_linter_unconditional_recursion.bi` uses accepted schema-27 facts only. A
recursive call must be a compiler-selected `direct` call whose target symbol
is the current procedure symbol. Source names are never compared. Overloads,
same-name procedures, mutual recursion and indirect function-pointer calls
therefore stay quiet. A call to the same nonvirtual method on another object
is still the same procedure and is correctly treated as recursion.

The consumer builds the native procedure flow graph and carries only paths
whose expression evaluation can avoid a direct self-call. A reachable Return,
Exit Function, Exit Sub or ordinary procedure-exit edge on such a path proves
a base case. Program termination and an infinite loop are not normal returns,
so a recurse-or-terminate or recurse-or-diverge procedure is diagnosed.
Unreachable self-calls do not create findings.

Expression evaluation uses ordered `EV` facts. Ordinary nodes require a
complete order. Indirect calls retain the compiler's reserved call-target
ordinal. `IIf` requires exactly one condition, true arm, false arm and result,
with its compiler-defined parallel-arm ordinal. A constant condition checks
only its selected arm; otherwise either recursion-free arm is a base path.
The native flow reader marks lowered `IIf` internals opaque, so that opacity is
accepted only on a root with the complete four-role `IIf` contract. Other
reachable opacity refuses analysis. Constant and variable short-circuit
expressions are handled by their compiler-selected lowered flow: inactive
constant calls disappear, conditional calls retain a bypass, and a first
operand self-call has no bypass.

Physical call locations prefer exact compiler source bindings. Expression
origins are the next fallback. Macro-only statement calls use the mapped
invocation chain. An implicit special-procedure call, such as an overloaded
cast with no token binding, uses its compiler-owned statement range. Header
locations use the accepted procedure-typing input. Includes and macro
invocations therefore report their physical files and lines.

The rule requires these capabilities in every module:

- `procedure-linkage`
- `procedure-typing-inputs`
- `parsed-expression-origins`
- `macro-reference-origins`
- `statement-control-operations`
- `procedure-exit-inputs`
- `sequence-tail-branch-contracts`

Call, binding, return, phase, evaluation and flow indexes are built once under
bounded work and recursion limits. Missing capabilities, duplicate or
incomplete phases, damaged evaluation roles, inconsistent call ownership,
unavailable physical locations, unknown relevant flow, cycles, and exhausted
budgets record an analysis failure. Findings and all report locations are
fully validated before atomic publication. No automatic rewrite is offered.

Existing compiler B73 supplies every required fact. No compiler source or
compiler binary change is part of this handoff.

## Frozen private inputs

All work is contained in `build/unconditional-recursion-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_unconditional_recursion.bi` | `E70ED579220DCBA6CDDB8F7E002D528E1A7537C9F92DF866AFFD5DC186EFA9AD` |
| `fb_linter_unconditional_recursion_private.bas` | `F44A97D200BC6D054BEFF7BEB4EE31B5A17B8AAF18CF820C6044066FF457893A` |
| `unconditional_recursion_probe.bas` | `1DCBB79213DF1D100D654C4E8B98CFE0D5DE81C39E9B1B9ADBEEA7BF07C4D149` |
| `unconditional_recursion_expressions.bas` | `3ED2E1380F527988CFA6DC97543F1CD4F5FBD2BE07F2AA5FB4513CE4AEB5BA62` |
| `unconditional_recursion_flow.bas` | `F86EF4C7ACF2E5FC3A81ED4A22B554983E88BBF266E77FC31BA6DABF0207B93E` |
| `unconditional_recursion_includes.bas` | `0BFECD80C5ECE296EEA14853CE403484242EBA0567E4A10AE69D3E2075E3F210` |
| `unconditional_recursion_include.bi` | `87AE8266F1B55409D80838FDFA2E8024041D229A7456EC10182FAD9286B7B346` |
| `unconditional_recursion_special.bas` | `F943A14AB0F013C94D135EF30EC695B320977A6D49F609485D8D0236BAA99729` |
| `qualify_unconditional_recursion_live.py` | `0285FD595787423FEC31E2DB1245EF5F1144716B1A2AF9F7CEFBCCCC2BF4B22B` |
| `qualify_unconditional_recursion_malformed.py` | `9D2A801EC38738EBE09F1E0F86AE88F520FE53A57DAA03B1855EB9F52B8C5C02` |
| `qualify_unconditional_recursion_transport.py` | `F83480334CC3D07C440D30ADBBB7FEEB8B1B619D09CEC7571B2875E295097F18` |
| `prepare_unconditional_recursion_handoff.py` | `A244194C08DD671E066D69A2FBA2732360E40247989818D8A2EFCCBC57DDED4E` |

The five text models and diagnostics reproduce byte-for-byte. Their hashes
are recorded in `UNCONDITIONAL-RECURSION-READY01.json`. Focused receipts and
the evidence-only candidate are frozen:

| File | SHA-256 |
| --- | --- |
| `UNCONDITIONAL-RECURSION-LIVE01.json` | `313DF8459F590CE027F1042136386E06070F16CCDD1F122629351762A229AFB0` |
| `UNCONDITIONAL-RECURSION-MALFORMED01.json` | `200668D6FD28AD08487DFC4C2F63786BC368A69FBA49E9E75DE354ABFCBF50C2` |
| `UNCONDITIONAL-RECURSION-TRANSPORT01.json` | `69DC1E4D6C2411DF494AC92BCED9ACC2E620C93DA053806C3E9AFCC32ED7FF16` |
| `UNCONDITIONAL-RECURSION-READY01.json` | `CC4980A4A275A5B3718DA7CD3F3A72ACA04A160BB8FF41B3F5A88BA087B0E57F` |
| `fb_linter_unconditional_recursion_candidate.exe` | `AA3F36AF24A030A37DE6927AD17E78204A65D65D3E0834C1E29A9493BC1BED14` |

The compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`UNCONDITIONAL-RECURSION-LIVE01.json` records 22 exact findings across five
semantic roots:

- six baseline function/Sub/divergence findings;
- seven expression and method findings, including both-arm and selected-arm
  `IIf`, active short circuit, first-operand recursion and another-instance
  method dispatch;
- four SELECT, label and loop-flow findings;
- three property/operator findings;
- two physical include and macro findings.

Base cases, unreachable recursion, overload selection, mutual recursion,
callbacks, inactive constant short circuit, variable short-circuit bypasses,
missing SELECT cases, explicit exits, bypassed calls, loop exits and zero-trip
paths remain quiet. Exact jobs 1/4, Win32/Win64/Linux, selection, no-semantic,
suppression and include/macro parity all pass with semantic acceptance 1 and
operational errors 0.

The private shell reuses `FBL-PTR-046`, so default explicit-only catalogue
policy cannot be represented without colliding with the existing private
array-delete rule. The live controller proves the selection gate by selecting
a different rule. Dedicated integration must register `FBL-DESIGN-020` as
explicit-only and prove default quietness on the combined image.

`UNCONDITIONAL-RECURSION-MALFORMED01.json` records 17 atomic refusals: all
seven missing capabilities, missing completion, missing/duplicate/incomplete
phase data, missing direct-call kind, evaluation edge and physical location,
missing procedure typing, and invalid/duplicate `IIf` roles. Every case
published zero findings.

`UNCONDITIONAL-RECURSION-TRANSPORT01.json` records exact binary and text
transport parity for all six baseline findings.
`UNCONDITIONAL-RECURSION-READY01.json` records a successful private rebuild,
candidate and compiler hashes pinned across all behavioral receipts,
byte-for-byte reproduction of all five models and diagnostics, zero-finding
source lint for all eight authored FreeBASIC files, unchanged shared inputs
and removal of bounded temporary outputs.

The rebuilt PE hash is intentionally not a reproducibility claim. Behavioral
receipts pin the evidence-only candidate itself.

No shared source, compiler source, semantic reader, main, catalogue, version,
inventory, build input or installed image was changed.

## Dedicated integration steps

The dedicated integration task is the sole owner of these actions:

1. Recheck every frozen hash, then copy only
   `fb_linter_unconditional_recursion.bi` to
   `src/fb_linter_unconditional_recursion.bi`.
2. Include it with the other semantic context rules and dispatch
   `RunUnconditionalRecursionChecks` through `FblintRunContextRule` after an
   accepted model is active. Do not reuse the private array-delete shell.
3. Activate `FBL-DESIGN-020` in the semantic-contract selection gate.
4. Register `FBL-DESIGN-020` as an explicit-only `design` warning. Its
   explanation must distinguish exact direct self-calls from overloads,
   callbacks and mutual recursion, explain normal base-case exits, state that
   termination and divergence are not normal returns, and say that no
   automatic rewrite is available.
5. Map Clippy `unconditional_recursion` to `FBL-DESIGN-020` in the migration
   inventory. Keep `FBL-RET-006` separate.
6. Build one combined candidate without changing B73 or another frozen worker
   handoff.
7. Run all four private controllers against the combined candidate. Remove
   `UNCONDITIONAL_RECURSION_PRIVATE_RULE_ALIAS` or parameterize the controllers
   to select and expect `FBL-DESIGN-020`. The ready controller's private
   rebuild remains evidence-only and must not replace the combined build.
8. Add a combined-image control proving `FBL-DESIGN-020` is quiet by default
   and active only under explicit selection.
9. Run the normal combined and installed acceptance gates. Reconcile the
   authoritative inventory count only after both succeed.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records accepted adoption.

<!-- end of UPSTREAM-UNCONDITIONAL-RECURSION-HANDOFF.md -->
