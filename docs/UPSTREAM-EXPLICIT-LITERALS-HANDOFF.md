# ISC003 original literal-operand handoff

Project: fb-linter upstream audit
File: UPSTREAM-EXPLICIT-LITERALS-HANDOFF.md
Purpose: Describe complete native explicit-literal checking for combined adoption.
Responsibilities: Original policy, semantic evidence, integration seams and acceptance.
This file intentionally does not install tools or grant inventory credit.

## Policy and original reference

Retain existing `FBL-STYLE-009`, category `style`, warning severity, explicit-only
activation and its established precedence over STYLE-007/008. Both original
operands of a selected built-in string `+` or `&` must be literal syntax.
Parenthesized literals and implicit literal groups qualify. A nested explicit
operation does not become literal syntax merely because FBC folds its result.
For example, `"a" + "b" + "c"` has one qualifying inner operation, not two.
Two separately parenthesized literal pairs have two independently reported
operations. Named constants, variables, intrinsics, conversions, user overloads
and other calls do not qualify through value equality.

The pinned Ruff checker is Git blob
`0ca92a8ec6b61c436a73ef98b3982df4a3998757`, with the shared ISC and dedicated
docstring fixtures. Exact paths, Git identities, URLs and SHA-256 values are in
`build/explicit-literal-work/original-checkers.json`. The original implementation
checks actual literal-like operands of a binary `+`, including parenthesized
operands, and distinguishes a nested binary expression from a literal.

Current Ruff limits this diagnostic to multiline `+` expressions and disables
it when its Python-specific allow-multiline setting is false. FreeBASIC's
existing STYLE-009 intentionally also covers same-line operations and native
`&`; retain that established policy rather than removing working coverage.
Its actual native explicit-selection precedence is independently qualified.
Do not invent Python f-string/template-string or docstring semantics in FB.
The advice makes no automatic rewrite, escape-boundary or behavior-safety claim.

## Existing compiler evidence

Reuse frozen `build/initializer-literal-work/fbc-initializer-closure.exe`,
`09ECBC2565E9544FCAE3D37CE87D7032921C723F4CB55FFC10474A5D1417B045`.
There was no FBC rebuild, new capability, schema change or shared compiler edit.

Existing typed EX operation receipts preserve both original operands before
constant folding. Existing grouping, literal-token/lexeme, capability126
adjacency, snapshot-predecessor and physical/macro origins establish literal
syntax and locations. Snapshot links require actual decreasing identities,
matching statement/class/symbol/type and bounded traversal; pooled string
values and nearby IDs establish nothing. Known literal/group origins stop the
walk rather than repeatedly traversing every prefix.

All required capabilities, fresh source bytes, original tokens, adjacency
closure and locations are validated before publication. Physical operator
spelling is independently checked against its native receipt; generated
operators require their actual macro anchor. Keep STYLE-009's established
right-literal location rather than changing existing diagnostics to the
operator column. Framework publication coalesces a shared visible macro site.
Missing grouping/operators/operands/origins, contradictory operator selections,
reduced models and stale sources refuse atomically.

## Integration

Private module `fb_linter_explicit_literal_inputs.bi`:
`EC3C2A80D1EAD5850B63B2B88657ACA396B60C89CA28487719EB83F752F10CFA`.

Private candidate `fb_linter_explicit_literal_candidate.exe`:
`6247E1485A1D21FAD8198FDB5AC2C7DF2A72168809EF110C67F363E805435738`.

Adopt the module after the native literal/adjacency/origin helpers. Replace its
private absolute include with the canonical relative include. The reused
implicit module supplies coverage helpers but does not dispatch STYLE-007/008
by inclusion. Add `FblintRunContextRule(RunExplicitLiteralChecks, FilePath)`.
Retain full contract/constant facts when STYLE-009 is explicitly selected and
update its explanation. No new ID or catalogue count is needed.

In legacy `RunStringLiteralRuleChecks`, after its shared options call, disable
only `CheckExplicit` and return if no other branches remain. Compose this with
the two previous literal packets, which independently disable the same-line/
continued and initializer branches. Do not restore an earlier legacy branch
while adopting a later packet. Preserve `StringLiteralRuleOptions` itself;
all three consumers use that existing selection and precedence policy.
`qualify-explicit.py` contains the mechanical private staging seams.

## Accepted evidence

`EXPLICIT-LITERALS-READY01.json` is the final index. All 66 focused controls
pass with 32 independently read native full models, 16 expected atomic
refusals and zero source drift. The final freeze rechecks 495 pins, including
480 canonical consumer build inputs. The one actual private build is
warning-clean and uses one fixed candidate image slot.

- QA02: 18 controls and 18 exact main sites across Linux/Win32/Win64, live and
  bundle analysis, text/binary models, jobs4, disabled semantics, ignore,
  unchanged fix bytes and damaged original-input contracts.
- BOUNDARIES01: 32 controls and 24 models cover all four dialects, three Option
  Escape modes, multiline/comment/grouped/adjacent/nested operands, macros and
  selected overload exclusions, wide strings, includes/remap, five BOM source
  encodings, suppression, exact public/private STYLE-007/008 and STR-018
  preservation, actual two-root jobs1/4 finding-object parity and stale-source
  refusal. A private-generated main object linked by the existing standalone
  SDK executes six assertions and prints `EXPLICIT_RUNTIME_PASS`. The runtime
  model has five independently expected literal-operation sites.
- CONTRACTS01: 14 controls prove grouping/macro/operand/operator disagreement
  refusal, reduced modes, a genuine empty domain, unchanged strict/style
  unselected profiles and explicit precedence over both implicit preferences.
- READY01: both retained real full model/diagnostic pairs validate and reproduce
  all expected main/runtime sites. Four authored FB sources have zero errors
  and two reviewed PP-001 warnings on deliberately ungrouped macro definitions.
  The 26 generated boundary/runtime sources have one corresponding reviewed
  macro warning; both generated contract sources lint cleanly. No advice was
  hidden by broad suppression.

QA01 records an invalid CStr fixture before any consumer build. QA02 is the
accepted native Str fixture. This was a fixture correction, not a compiler or
linter defect; do not count the failed receipt as acceptance.

All accepted `build/explicit-literal-work` inputs are frozen. No shared build
source, catalogue, generator, inventory or installed image changed. Temporary
C/ASM, objects and runtime executables are removed with their bounded scratch
directories. Only the fixed candidate and two small retained model pairs are
kept. No unrelated broad scan or native Unix execution is claimed.

The authoritative inventory remains 590 open: 314 deferred and 276 partial.
Dedicated integration owns combined/installed acceptance and the exact ISC003
inventory/generator credit. This private completion receives zero closure
credit until that acceptance succeeds.

<!-- end of UPSTREAM-EXPLICIT-LITERALS-HANDOFF.md -->
