<!-- Project: fb-linter upstream implementation
File: UPSTREAM-UNUSED-NONTRIVIAL-HANDOFF.md
Purpose: Hand a qualified nontrivial-local policy to the dedicated integrator.
Responsibilities: Exact FreeBASIC semantics, configuration hooks and acceptance receipts.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Unused nontrivial locals, 2026-10-15

Ready private implementation of clang-tidy
`bugprone-unused-local-non-trivial-variable`, proposed explicit-only warning
`FBL-DATA-011`. The medium worker owns this bounded implementation. Shared
compiler/readers/main/catalogue/version/inventory and promotion belong to the
dedicated integration task.

The original [implementation](https://clang.llvm.org/extra/doxygen/UnusedLocalNonTrivialVariableCheck_8cpp_source.html)
and [configuration](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unused-local-non-trivial-variable.html)
were read directly. It selects automatic, unreferenced nontrivial record
objects by configurable type inclusion and exclusion. A written reference,
including a write or address use, is enough to exclude an object. This is
not a never-read warning or a recommendation to remove lifetime effects.

## FreeBASIC behavior

The implementation uses complete current compiler declaration/type metadata,
canonical source bindings, macro references and implicit FOR-counter facts.
It excludes formals, pointers, references, outer arrays, compiler temporaries,
function results and persistent/module storage. Included definitions and
macro declarations retain their physical source origins. Generated constructor,
copy and cleanup nodes do not invent written uses of an otherwise unused local.

Nontrivial copy/lifetime evidence includes both mutable and const copy
constructors, selected destructors, user copy-assignment operators, RTTI and
nontrivial value fields/base types. Synthesized LET for plain storage is
trivial. A default constructor alone is insufficient. A bounded cached type
walk handles aggregate composition and refuses invalid value cycles. The
existing common aggregate-field validator supplies complete field membership.
Every selected copy/destructor procedure is checked against its owning type,
native kind, parameter count and exact BYREF self parameter. Compiler-provided
named types such as OBJECT retain their real nominal identity.

The compiler's ABI-only `symbCompIsTrivial()` omits its separate const-copy
slot. Initial edge qualification exposed that limitation; the final policy
uses the accepted const-copy and assignment facts directly. No compiler change
or compiler rebuild was needed. Intrinsic String variables remain with the
existing FBL311 policy; this rule selects record objects.

Type policies are semicolon-separated PCRE2 expressions over canonical
qualified FreeBASIC type names. Matching is case insensitive. No source type
spelling, variable-name convention or guessed RAII class establishes a match.

- `unused-nontrivial-include-types` / `--unused-nontrivial-include-types`, default `.*`.
- `unused-nontrivial-exclude-types` / `--unused-nontrivial-exclude-types`, default empty.
- Empty inclusion disables the policy. Exclusion takes precedence.
- Patterns are bounded to2048 input bytes/128 entries, with bounded compile
  nesting, match/depth limits and a total root work budget.

The FreeBASIC policy is explicit-only and covers all nontrivial record types
by default. Projects can select their own type families and exempt intentional
lifetime guards. It never deletes or rewrites an object. Standard honored
line suppressions remain available.

## Qualified private inputs

Directory: `C:\fblint\build\unused-nontrivial-work`.

- `fb_linter_unused_nontrivial.bi`: consumer and configuration validation.
- `unused_nontrivial.bas`: ten baseline findings and negative storage/use controls.
- `unused_nontrivial_edges.bas`: seven inferred/grouped/const-copy/assignment/builtin findings.
- `build_unused_candidate.py`: exact main/options/config/help/CLI/dispatch,
  contract-retention and catalogue changes, available as structured changes
  in `unused-candidate-build.json`.
- `qualify_unused_nontrivial.py`, `qualify_unused_contracts.py`,
  `qualify_unused_live.py`: focused native controllers.

Private candidate `fb_linter_unused_nontrivial_candidate.exe`, SHA-256
`B91B58E26AC3EABDF2CA23188B7CD4AC7D3457404BFDB1EACA2B034645205D28`,
was built O0/-exx/-mt with no diagnostics and zero shared/private source drift.
It stays inside the private directory; installed tools are unchanged.
The producer is installed B73, pinned by every final native receipt.

Final receipts:

- `UNUSED-NONTRIVIAL-NATIVE05.json`:15 passing controls. Exact baseline objects,
  jobs1/4 parity, binary transport, Linux/Win32/Win64, regex inclusion/exclusion,
  aliases/case folding, configuration, disabled/unknown policies, remapped
  physical sites and invalid/excessive pattern refusal.
- `UNUSED-NONTRIVIAL-CONTRACTS03.json`:nine passing controls. Seven edge sites,
  healthy raw-wire rewrite, five isolated malformed contracts, reduced-mode
  refusal and an empty unit. Wrong destructor ownership and copy signatures
  reach the consumer's intended lifetime refusal. No partial findings escape.
- `UNUSED-NONTRIVIAL-LIVE02.json`:four passing controls. Automatic live model
  selection without a bundle or `--require-semantic`, honored versus unhonored
  exact declaration suppression, and explicit rule selection.
- `UNUSED-NONTRIVIAL-SOURCE-LINT01.json`: three-file static review, zero findings.

Earlier native01 exposed the private macro-origin lookup error, fixed by using
the declaration observation's actual owner. Contracts01 exposed const-copy
classification; contracts02 accepted its two positive controls before a test
controller's raw-symbol name lookup failed. Live01 needed `--show-semantic`
to request optional counters. Use the final receipts above for acceptance.
No broad tests or subject execution were performed.

## Integration steps

Adopt the consumer, both fixtures and focused controllers with their pinned
bytes. Apply the structured main/option/config/help/CLI/dispatch changes from
the private builder to the current shared main. Enable DATA-011 contract
retention and regenerate the current catalogue. The include belongs after
the existing assertion/contract/site/regex helpers are available. Dispatch
`RunUnusedNontrivialChecks` through the context-rule wrapper.

Do not copy the private main, semantic or catalogue snapshots over shared
sources. They only route this private build's nested includes and retain the
baseline captured by its build receipt. Adopt only the authored module/hooks.
Run the actual combined source acceptance and installed controls before updating
the upstream inventory and its durable generator override. The inventory row
remains deferred and this worker claims zero installed closures.

All accepted private inputs are frozen for integration. No shared-source hold
is needed. See `UNUSED-NONTRIVIAL-READY01.json` for complete current pins.

<!-- end of UPSTREAM-UNUSED-NONTRIVIAL-HANDOFF.md -->
