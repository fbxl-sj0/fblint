<!--
    Project: fb-linter
    File: UPSTREAM-BOOLEAN-COMPARISONS.md
    Purpose: Record completed native Boolean-comparison audit targets.
    Responsibilities: Explain evidence, query boundaries and qualification limits.
    This file intentionally does NOT approve installation or automatic rewrites.
-->

# Boolean comparison audit, checkpoint .185

`FBL-BOOL-014` now covers the useful FreeBASIC behavior of Clippy
`bool_comparison` and `bool_assert_comparison`, Pylint `C0121`, and Ruff `E712`.
These are four upstream targets sharing one policy, not four new diagnostics.
The implementation is in `C:\fblint`; no alternate audit tree is needed.

## What changed

Original schema-27 parser inputs and storage receipts cover runtime and fully
folded equality/inequality with an exact Boolean constant. Calls, fields,
properties, array and pointer values, groups, casts, IIF and short-circuit
results, includes, continuations and compiler-expanded macros use those facts.
The complete result type matters: replacing an Integer comparison with a
Boolean value can change overload resolution. Advice retains the required
cast and one evaluation. QB advice uses the dialect's supported aliases.

Four fully folded comparison cases previously went unreported. They now
require the original comparison operator, both typed constant inputs, original
storage and a consistent folded result. Unevaluated SIZEOF expressions no
longer produce comparison advice. Removing their provenance records does not
silently turn them into runtime expressions; it fails analysis.

Numeric truth guesses, two dynamic operands and overloaded comparisons stay
quiet. Two-constant Boolean comparisons are included for Ruff/Pylint. Ordered
Boolean relations are rejected by the actual compiler on win32, win64 and
Linux-selected frontends, so no runtime simplification is invented for them.

## Assertions and original coverage

Enabled assertions use original typed comparisons. When native lowering also
creates truth tests, original H/E/EX ownership identifies the source relation.
An IIF's nearest original logical/IIF inputs distinguish its generated truth
predicate from a second user comparison. Diagnostic-only assertion statements
must have the exact bound runtime routine, compiler-owned literal profile and
invocation ancestry of an already covered assertion. Missing coverage or a
different binding is an operational error, not a quiet successful run.

This allows a comparison-only query to avoid needless whole-program
preprocessing when original inputs already cover the native relations.
Actual replay still uses the existing exact frame matcher; it was not weakened.

Disabled assertions have no runtime argument tree. The existing assertion
query asks the same producer to enable assertions on the original input.
Only after matching accepted configuration, invocation, source binding,
constant values and the non-assertion AST can its typed comparisons be staged.
Queries retain the accepted target and backend, including frozen semantic-root
bundles. Primary identities are owned before suspending the model. A failed
query publishes none of this rule family's staged findings.

This covers multiline and custom macro assertions, compound operands and QB
built-in aliases. A user-defined QB `Assert` function is not a built-in macro.
The existing assertion test/security policies and diagnostic IDs are unchanged.

Rust's assertion macro names and ownership/Copy/Not traits, Python None/is
identity and Python comparison chains do not have direct same-semantics
FreeBASIC counterparts. Their language-specific rewrites are not transplanted.
No automatic repair is offered, including under `--fix`.

## Measured qualification

The final private image is `fb_linter_boolean_candidate.exe`, BUILD11 SHA-256
`66754BBD2AFA035085AE84170A587045E77C9540DBC3F112B1D7CE48DCD0F509`.
The [qualification receipt](UPSTREAM-AUDIT-BOOLEAN-COMPARISONS-185-QUALIFICATION.json)
checks unchanged source, producer, fixture and controller inputs for:

- 49 source controls, including 25 ordinary sites, four enabled-context sites,
  26 broad assertion sites enabled and disabled, six QB/fblite sites, six
  encodings, Windows/Linux selections, suppression, non-writing behavior and
  ordered one/four-worker parity.
- 38 independently read fact, refusal and native controls: four frontend
  models with identical full/off emission, 17 atomic operational refusals,
  valid frozen-bundle assertion querying, twelve rejected ordered relations,
  and 162 Windows native observations on GCC/gas64. Native observations prove
  result values, overload argument types, evaluation counts and short circuiting.
- The existing 32-case comparison and 38-case assertion-policy suites, plus
  the core product CLI suite.
- Static lint on thirteen changed FreeBASIC files: zero errors and 181 reviewed
  advisories. This is not a warning-free or semantic full-tree lint claim.

The previous whole default-profile comparison attempt still has an unrelated
`API expansion has no physical invocation anchor` failure, preserved in
`UPSTREAM-AUDIT-BOOLEAN-COMPARISONS-185-REGRESSION02.json`. The default-profile
convention switch is tested on an isolated source; the exact comparison fixture
remains covered by explicit selections. No whole-profile or combined release
qualification is claimed. Linux-selected models are not native Linux execution.

No compiler change or rebuild was needed. The .182 assignment producer was
reused. Installed tools and previous qualified assignment images remain intact.
Small receipts are retained, generated scratch is removed and no SDK is copied.
The four durable inventory overrides pass twelve fresh/stale/already-mapped
in-memory reducer controls without rerunning network catalog collection.

## Upstream references

The six original source/test identities are recorded in
[REFERENCES](UPSTREAM-AUDIT-BOOLEAN-COMPARISONS-185-REFERENCES.json). No upstream
archive is retained. Reviewed implementations are pinned at these revisions:

- [Clippy ordinary comparisons](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/bool_comparison.rs)
  and [assertion comparisons](https://github.com/rust-lang/rust-clippy/blob/932444c1ed6d3060d80d432dbaa7a67dcfae5a55/clippy_lints/src/bool_assert_comparison.rs).
- [Ruff literal comparisons](https://github.com/astral-sh/ruff/blob/874539b0b411239b07743a6bac2092e283227f02/crates/ruff_linter/src/rules/pycodestyle/rules/literal_comparisons.rs).
- [Pylint singleton comparisons](https://github.com/pylint-dev/pylint/blob/78530ed7689b5814b4206926726b7fffd0223c75/pylint/checkers/base/comparison_checker.py).

<!-- end of UPSTREAM-BOOLEAN-COMPARISONS.md -->
