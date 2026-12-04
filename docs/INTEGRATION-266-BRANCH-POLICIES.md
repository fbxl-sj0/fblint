<!--
Project: fb-linter upstream coverage
File: INTEGRATION-266-BRANCH-POLICIES.md
Purpose: Record native branch advice, compiler observations and remaining comparisons.
Responsibilities: Product ownership, installed identities and exact validation scope.
This file intentionally does NOT claim complete comparison coverage or Clang speed parity.
-->

# Native branch policies, 2026.10.266

The optimized .266 core and its paired semantic producer are installed. All three
public commands pass automatic compiler discovery and engine ownership controls.
One original entry closes and three gain partial coverage: 119 of the original
586 entries are complete, with 467 still open. The full goal remains active.

| Upstream entry | Installed rule | Disposition |
| --- | --- | --- |
| Clippy branches_sharing_code | FBL-BOOL-040 | Native common-branch policy |
| Pylint R1714 | FBL-BOOL-039 | Partial, complete IF/ELSEIF predicates |
| Ruff PLR1714 | FBL-BOOL-039 | Partial, complete IF/ELSEIF predicates |
| Ruff SIM109 | FBL-BOOL-039 | Partial, whole repeated-equality groups |

Both new providers belong to lint, require explicit selection and accepted
compiler facts, and offer no automatic rewrite. BOOL-040 compares common leading
and trailing statements in complete IF/ELSEIF/ELSE and SELECT/CASE ELSE groups.
Selected calls, actual formal modes, statement order, proven scalar local
mappings, escape information and cleanup constrain extraction. Unknown ordering,
managed/aggregate/array mappings and unsafe transfers stay conservative. Original
local names and bindings are retained rather than equating similarly spelled code.

BOOL-039 handles OR/equality and AND/inequality groups over one bound storage,
including dynamic alternatives, mixed operand order, native numeric/pointer/enum/
string domains and grouped built-in power. Eager effects, selector storage,
scope and EXIT SELECT targets are checked. Other Boolean-expression carriers
remain open. SIM109 also covers comparison subsets interleaved with unmatched
operands; that broader behavior is not credited here. These three entries are
partial implementations, not aliases or closed mappings.

The retained primary sources include the
[Clippy implementation](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/ifs/branches_sharing_code.rs)
and [Pylint implementation](https://github.com/pylint-dev/pylint/blob/2fc059187cdd6e9eb332f7b6747c183f111599c5/pylint/checkers/refactoring/refactoring_checker.py).
Ruff documents [PLR1714](https://docs.astral.sh/ruff/rules/repeated-equality-comparison/)
and [SIM109](https://docs.astral.sh/ruff/rules/compare-with-tuple/) separately.

## Compiler observations and source identity

The producer exports the compiler's actual variable-cleanup decision instead of
inferring destruction from a type category. This distinguishes managed text,
fixed buffers, arrays, aggregates, references, parameters, pointers and static
storage. The full-model capability is unavailable in reduced modes.

Grouped built-in power retains the same AST allocation's earlier operation
receipt. The bounded walk follows strictly older parenthesis links. Selected
runtime identity, operand types and mathematical argument order remain required;
arbitrary source calls and imported pow lookalikes remain opaque. Native code
emission is unchanged in the qualified controls.

A normalized relink reproduces the installed predecessor before replacing three
observation objects and reusing 186 qualified objects. Runtime libraries are
unchanged. The canonical compiler sources, tests, changelog and documentation
contain the repairs; the dedicated producer retains its stable-v1 reader ABI.

Existing Boolean SELECT and trivial SELECT policies already mapped in .248/.255
receive no new credit. Their empty paths previously accepted stale fingerprints
quietly. They now use the shared source verifier even without findings. The empty
shared-branch fast path verifies source identity before returning, while avoiding
unneeded statement-key construction.

## Qualification

- Fourteen original packet groups pass 176 controls. Existing SELECT regressions
  use the current strict-default observation requests for their manual exports;
  their original findings, refusals and settings assertions are unchanged.
- Ten product suites pass: product_cli, assignment_rules, case_rules, logical_rules,
  comparison_rules, context_rule_cache, analysis_architecture, object_copy_policies,
  select_policies and branch_policies. The native schema27 fragment passes 468 cases.
- The maintained branch suite has eight modes on five files and 62 authored sites,
  including original shared prefix/tail counts and four quiet policy paths.
- Forty original producer controls cover three target exports, text/binary and
  full/reduced modes, opaque calls and native output parity. A canonical regression
  passes on GCC, Clang and gas64 using the sealed ABI reader matching this producer.
- Eight actual CLI healthy/stale empty-input controls and strict review of 25
  BASIC inputs pass. Five paired promotion/restoration scenarios pass.
- Twenty-seven installed controls verify all three commands through automatic
  compiler and engine discovery. The independent Templari qualification retained
  its old tool pair until its owning controllers finished; no process was stopped.

The source graph has 632 inputs and 800 IDs: 709 lint and 91 analyzer. Its 352
providers have 298 lint, 50 analyzer and four shared owners. There are 235 registered
suites; this checkpoint does not certify the whole registered suite, native Linux
execution or elapsed speed parity with Clang.

Core SHA256: `D7762614A4EE6C1F1D17454C7BF0E4B8B536DA1DA7434237738743A17CFAA640`.
Producer SHA256: `1EEFF260953069CB3780299EA3E4F86799F0372B4E75732CDF6C55DC1E162130`.
The discovery pointer is unchanged. One .265 core and its previous producer are
retained together for rollback. Owned superseded development/cache artifacts are
retired with exact inventories after verification.

Receipts are under `build/backlog-20261021/stage21-branch-policies`:
`rule-qualification.json`, `qualified-packets.json`, `installation.json`,
`installed-controls.json`, `inventory-acceptance.json`,
`inventory-reducer-controls.json` and `final-audit.json`.
Failed preliminary adapter/input attempts remain separate from the completed
original controls selected by the qualified packet receipt.

<!-- end of INTEGRATION-266-BRANCH-POLICIES.md -->
