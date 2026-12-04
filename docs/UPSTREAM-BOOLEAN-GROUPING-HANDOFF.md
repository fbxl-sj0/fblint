# RUF021: complete native logical grouping

Coordination: throughput-handoff-20261010, easy-worker, 2026-10-16.

Private implementation is complete for Ruff RUF021, retaining existing
explicit-only warning `FBL-BOOL-026`, category `bool`. The original installed
tool reports five core sites; the candidate reports all ten, retaining those
five locations. No FBC source, compiler, shared build input, public image,
catalogue or inventory was changed.

`BOOLEAN-GROUPING-READY01.json` freezes the actual candidate, implementation,
small integration seams and final controls. Official progress remains 590 open
until the sole integration owner adopts and qualifies the combined/installed
tool. This target alone would reduce that count by one. PIE796's preceding
qualification-only handoff is separate and remains frozen.

## Native policy

The original [Ruff checker](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/ruff/rules/parenthesize_chained_operators.rs)
and fixture are retained with Git blob/SHA-256 metadata and the MIT license.
Ruff diagnoses unparenthesized `and` operands inside Python `or` expressions.
FreeBASIC requires its own interpretation: eager Boolean AND/OR and intrinsic
ANDALSO/ORELSE belong to logical AND/OR families, but ANDALSO and ORELSE share
one precedence tier. The native rule uses the compiler's actual original edges,
never a copied Python precedence table or source-text approximation.

For eager operations, Boolean-valued storage/calls and direct built-in
comparison/AND/OR/NOT/short-circuit trees establish logical intent. Other
integer computations remain an unknown or bitwise domain, not inferred Boolean
logic from names, nonzero constants or guessed data flow. Built-in short-circuit
operators normalize their operands directly. Overloaded logical operations
remain distinct, including an overloaded AND returning Boolean beneath a
built-in OR. Explicit groups and casts are structural boundaries.

The pass reports once per mixed parent operator, covering either or both
ungrouped opposite-family children. This preserves established native warning
locations rather than copying Ruff's child-range diagnostic cardinality.
Longer original chains participate; homogeneous families, integer masks,
explicitly grouped adjacencies and manufactured compound-assignment edges do
not. Real mixed operations inside a compound RHS still participate.

An iterative, per-root memoized proof avoids the old recursive depth limit.
Its states describe normalized-truth proof, not an expression's runtime value.
There is no shared cache across model epochs or threads. Work and findings are
bounded. Complete native capabilities, statement-input counts, types, original
operands, source hashes and physical/macro origins are required. Findings are
staged and publication is planned before any report; missing facts fail
atomically rather than yielding a partial clean scan.

The message asks the developer to parenthesize the existing native order. It
never substitutes eager and short-circuit operators and offers no automatic
evaluation rewrite. The runtime fixture proves that importing Python grouping
into `a OrElse b AndAlso c` changes both result and call trace.

## Focused evidence

Final receipts are `BOOLEAN-GROUPING-QA03.json`,
`BOOLEAN-GROUPING-EDGES02.json`, `BOOLEAN-GROUPING-CONTRACTS01.json`,
`BOOLEAN-GROUPING-LIVE02.json` and READY. They cover core eager/comparison,
short-circuit and mixed forms; folded constants; calls, fields, arrays and
pointer values; overload boundaries; nested macro invocation/operator aliases;
compound lowering; names unrelated to the fixture; a 256-comparison chain;
continuations, Unicode comments, #line and suppression; opt-in defaults,
ignore/disabled semantics and no-rewrite mode; and exact jobs1/4 identity.

Actual exports cover Linux, Win64, Win32, FreeBSD and DOS; all six source
encoding modes; deprecated, fblite and QB syntax; included source ownership;
and full text/binary transport parity. Ordinary live compiler selection works
without `--require-semantic`; `--show-semantic` only exposes its optional
acceptance counters. This is not a native Linux linter build claim.

Twelve atomic refusals exercise missing counted operators, operands,
capabilities, macro provenance, operator locations, contradictory types,
stale source and both reduced transports. Four neighboring predicate IDs
produce identical full diagnostic objects before/after the isolated split.
The deliberate BOOL-004 subject has exactly native compiler warning38, recorded
separately rather than silenced. Six actual runtime assertions pass through a
B73-compiled Win64 object linked with the unchanged SDK.

The implementation, core fixture, runtime fixture and neighbor fixture lint
with zero findings. The edge fixture retains four reviewed FBL-PP-001 warnings
on intentional macro definitions: wrapping the operator-token macros would
make them invalid, and changing the deliberate parameter/grouping boundaries
would remove the subjects being tested. No blanket suppression was added.

Two durable full model/diagnostic/JSONL sets reference the retained core and
edge source files. READY replays them against the same actual candidate and
requires identical diagnostic objects and accepted semantics. Temporary
exports, runtime images and backend products were removed; one candidate is
retained, not executable archives or copied trees.

## Build and small integration seams

The accepted consumer build is `BOOLEAN-GROUPING-BUILD02.json`, candidate
`9F1B671464C28A1535D487EBD81D0DB7565935F6BFDF0C48C81C51F6C6B9FEC3`.
Its SDK build has zero warnings, source-read drift and post-build drift.
All483 conservatively pinned BASIC inputs still match at qualification.
The semantic producer remains B73 and was not rebuilt. BUILD01 exposed an
incorrect optional `ContractFactsComplete` gate: the new pass actually consumes
validated schema expression facts, not that separate symbol-contract index.
The corrected `Schema27FactsComplete` gate is covered by the refused-model
controls. The changed consumer was rebuilt in the same slot; no old image
archive was made. Later controller corrections reused valid retained exports
and four passing boundary controls after exact pins/freshness checks, not
failed policy controls or whole failed receipts.

Use `prepare()` in `build/boolean-grouping-work/qualify-boolean-grouping.py`
as the exact minimal integration reference. Dedicated integration owns the
canonical edits and actual combined build:

- Add `fb_linter_boolean_grouping.bi` after the existing precedence include.
  It reuses the typed expression API and compound-input proof already there.
- Split only BOOL-026 out of `fb_linter_boolean_predicate_rules.bi`: remove its
  obsolete truth/opposite helpers, bit4 calculation and report. Keep the four
  other predicate propositions and their messages/defaults unchanged.
- Add the distinct `RunBooleanGroupingChecks` context hook beside the predicate
  hook, and adopt the updated rule-summary text. No new public ID is needed.
- Qualify the actual combined and installed image, including live selection,
  defaults, retained source/macro controls and neighboring rule parity. Then
  update only RUF021's inventory row and durable generator override to mapped.

Keep the accepted worker inputs frozen; adapt a canonical qualification copy
instead of editing this packet or relabelling its build proof. These scoped
private receipts do not qualify newer combined source, a compiler corpus,
unrelated rules, any full-tree lint, release installation or inventory closure.

<!-- end of UPSTREAM-BOOLEAN-GROUPING-HANDOFF.md -->
