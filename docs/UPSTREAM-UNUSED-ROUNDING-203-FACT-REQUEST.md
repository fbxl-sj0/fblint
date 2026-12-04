# Unused rounding .203: compiler-owner prerequisites

Project: fb-linter upstream audit
Coordination: throughput-handoff-20261010, after qualified .221 promotion.
Owner of this rule: 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Compiler/common-contract owner: 01a11122-c112-7b00-9ebe-3a57f9e92562.

## Implemented rule work

`src/fb_linter_unused_rounding_calls.bi` connects FBL-NUM-041 to selected
direct C floor/ceil/round/trunc calls and their Single variants. It verifies
the actual C alias, absent source body, applicable C ABI, scalar result and
zero-based formal, original argument before ABI conversion, literal identity,
finite whole value and reporting origin. Defaults, indirect calls, user bodies,
wrong signatures, integer operands, conversions and non-literal calculations
do not establish this diagnostic. Sites join the existing pending publication
list, so a failed proof publishes neither intrinsic nor C sites.

`UnusedRoundingLiteralText()` uses the already available complete
`original-float-text` receipt when the canonical numeric buffer is shortened.
No compiler source or installed binary has been changed by this worker.

Reference: [Clippy unused_rounding source](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/unused_rounding.rs).
The relevant source-level distinction is the original floating literal, not a
same-value variable, calculation or selected ABI conversion. There is no
automatic rewrite, including for native C calls with floating-environment effects.

## Missing definition payload provenance

Reproducer: `fixtures/test_unused_rounding_macro_payloads.bas`.
It stages an ordinary Int site, then calls floorf on a macro whose source
literal has a late exponent and represents 1.00000001 at Double precision.
The ordinary Single narrowing is not a reason to call that written literal whole.

The promoted producer hash is
`75F28ED3E7AEAE9F8FDD9F2B72E0F7EBE4BDFC7F22DDFBDD488EBEB38B276BD4`.
It parses the reproducer with exit zero and its expected warning 8. The
independent reader accepts 15,560 rows and their physical source identities.
The captured model is `build/unused-rounding-203-measure/macro221.fbcsem`.

The generated expression 4 reports a 63-character dot/zero prefix in both
`numeric-literal-text` and `original-float-text`, with both completeness flags
equal to 1, zero original digits and no exponent. Those receipts describe the
re-lexed expanded prefix, not the complete definition's original spelling.
This caused a concrete false positive before the uncertainty guard.

The ordinary lexer already has `FBTOKEN.numeric_original`, length, digits,
dot and exponent fields in `src/compiler/lexer/lex.bi`. Capture and export are
in `lexer/lex.bas` and `tooling/semantic-expressions.bas`. The bounded original
payload is not transported through numeric macro definition storage/expansion.

Required fact: retain the original definition/argument numeric payload and its
honest completeness/provenance across expansion, separately from canonical
clipping and current runtime value. Export a capability or explicit ownership
receipt that consumers can distinguish from a newly re-lexed prefix. Preserve
existing numeric parsing, warning 8, ABI and runtime behavior; this request is
for semantic transport, not silently changing macro execution.

Acceptance: the direct and macro fractional spellings remain quiet; complete
whole macro inputs report at their real invocation sites; source and current
Single value/type checks still hold. Dropped or contradictory payload receipts
must refuse atomically, with zero pending intrinsic/C diagnostics. The short
macro, alias, default, namespace, mismatch and worker-parity controls must remain.

Until that fact is available, the rule refuses ambiguous generated canonical
prefixes. It does not parse replacement text or treat clipping as completeness.
Do not mark Clippy unused_rounding complete on this partial safe implementation.

## Existing independent-root failure: reader grammar mismatch

The focused legacy `test_unused_rounding.ps1 -BoundaryOnly` passes
`header-occurrence-deduplication`, then fails `independent-root-deduplication`
with `unused rounding requires complete compiler ownership` and exit 2.
This occurs with both the private .203 candidate and the promoted .221 linter,
using the same promoted compiler. It is not introduced by the C-call adapter.

The owner's later bounded diagnostic resolves the immediate cause. Both
`--no-semantic-core-cache` and `--no-context-rule-cache` still fail; this is
not evidence that either cache loses ownership. Native compilation succeeds,
but the independent reader rejects expression 50's complete original spelling
`1E` with `Invalid complete original float literal`. The installed linter log
likewise reports `invalid schema 27 graph: references K expression:50
numeric-literal-kind` before the generic ownership error.

The compiler lexer accepts an optional exponent sign followed by zero or more
digits. The original-float reader contracts instead require at least one:
`tests/semantic-sidecar/sidecar.py` uses `[0-9]+` in the exponent branch;
`src/fb_linter_semantic_numeric_receipts.bi` rejects SeenExponent with zero
ExponentDigits. The existing fixture deliberately contains `Int(1E)` and
`Fix(1D+)`; the rounding rule already normalizes accepted missing exponents
to zero before VAL. No compiler execution change is needed for this defect.

Current owner evidence:

- `INTEGRATION-RELEASE-223-OWNERSHIP-DIAGNOSTIC.json`, SHA256
  `4429794C4BB7B011BE1824678128B84B9F658C4E6E65C313A10708CA7B3282E6`.
- `INTEGRATION-RELEASE-223-OWNERSHIP-NATIVE-PROBE.json`, SHA256
  `35C0A39975B60653298E83D5793DF80135C40792F8DDA5D12EB1AE1C19945908`.

The common-contract owner should align both readers with accepted exponent
grammar while retaining mantissa, sign position, single exponent, bounds,
digit counts, capability and subject ownership checks. Acceptance is native
zero-exponent spellings 1E/1D+/1E- accepted by both readers, malformed doubled
sign/exponent receipts refused, and one focused rerun of the existing
independent-root boundary controller on the corrected coherent pair. Do not
repeat the unchanged failure or weaken unrelated completeness checks.

The later owner .222 closure leaves 627 audit targets open. This worker closes
none. BUILD04 and `UNUSED-ROUNDING-203-QUALIFICATION01.json` now qualify the
safe partial rounding implementation, including atomic generated-prefix
refusal. All 41 qualification pins match; nine cases retain 19 exact sites.
The complete Clippy target remains open until the payload and reader-grammar
prerequisites above are qualified. The owner may accept this stable
partial implementation into the combined pair without claiming target closure.

## Corrected-reader observation after the private handoff

The owner has now updated both reader sources to accept omitted exponent
digits. A single read-only validation of the retained originally failing model
with the corrected independent reader accepts all 23,935 rows and their
physical source identities. Expression 50 still has original text `1E`.
Model SHA256 before and after validation:
`A45955B35A04DC3E6869DB643CF36602622AA6FE90339F7E4A2F28D33DE4B974`.
Corrected independent reader SHA256:
`80739797074CA32A1E98EF1FD8F5511FF48BF3ECF1681843E5E04C80A1DF6593`.
Corrected native reader SHA256:
`E16F1676FCA0DB66A04CB2967F44CB8EC26C29F755FE135227E51834D67B2445`.

This proves the retained model is accepted by the corrected Python reader,
not that the installed linter contains the fix or that a combined build is
qualified. A bounded comparison of all 446 BUILD04 source pins (8,268,393
bytes) now finds only `src/fb_linter.bas` and the native reader changed.
The private image still matches BUILD04. Its earlier nine-case qualification
and reader pins are historical to that compiled snapshot; reuse only unchanged
evidence and refresh affected acceptance on the owner's coherent combined pair.
No source, installed image or retained model was changed by this observation.

## Compiled combined-reader observation

Owner BUILD01 for `.223` has native exit zero, SourceReadQualified=true and
zero source drift. Its candidate SHA256 is
`23EE4CDEA50C352BD74A3FE405AB9480C0F963ACF0011D5A4DEEBBFFBF27510A`.
The subsequent selected-check receipt passes six omitted-exponent sites and
six damaged original-float models with zero findings and atomic refusal.
This worker matched all nine selected raw logs to their exact recorded ordered
sites and operational-error summaries, and matched the actual candidate hash;
no test was rerun. Putenv retains 18 sites and grouping 29 in those logs.
Receipt: `INTEGRATION-RELEASE-223-SELECTED.json`, SHA256
`9BED62C73411583C1B473988E4B166BC755D89CBA139841D27B94C1B9CDB7121`.

This closes the narrow compiled-reader grammar proof, not the full root
boundary, rounding qualification, ordered default gate or installed promotion.
Those remain owner qualification steps. Macro payload provenance remains an
open target prerequisite. The `.223` shared-input freeze remains active; this
coordination note is not a pinned freeze input.

## Reader and root-boundary prerequisites qualified on .223

The owner's combined rounding acceptance now passes all nine cases and 19
exact sites, including ordered jobs 1/4 parity, accepted bundle, Linux compiler
facts and all five atomic-refusal controls. All 41 current acceptance pins
match. Receipt: `INTEGRATION-RELEASE-223-ROUNDING-ACCEPTANCE.json`, SHA256
`11ADC581822CBDC6E9766D4F7F6C7909C77CA80CA1D5641C15A760645FBC4475`.

The legacy boundary controller also finishes with native exit zero: 30 cases,
nine accepted native frontends, including independent-root deduplication,
fixture identifier renaming, 512 sites, line endings, source-preserving fix
modes and damaged evidence. Its final raw log explicitly records the earlier
independent-root case passing. The affected-controller receipt reports no
input drift; all four raw log pins match. Receipt:
`INTEGRATION-RELEASE-223-AFFECTED-CONTROLLERS.json`, SHA256
`A871B1943A6C8C44EA5361659242E72774FCBD3FCD58BEFB282CCD1A034FCF41`.

The reader-grammar and root-boundary items in this note are now resolved on
the coherent .223 candidate. Do not keep treating them as open prerequisites
or rerun the historical .221 failure. The remaining target prerequisite is
complete original macro numeric payload provenance. Default-output acceptance
and installed promotion remain owner release steps, not proof supplied by
these focused rounding tests. No native Linux execution is claimed.

## Original macro payload prerequisite qualified on .224

The integration owner has implemented and promoted the compiler payload facts
and both reader contracts. Capability `macro-numeric-payloads` distinguishes
written source, transported definition/argument payloads and generated output.
The original spelling retains its independent completeness and length bounds;
canonical parsing and native code/warnings remain unchanged.

Seven focused compiler methods, 14 native contract cases, ten malformed
provenance controls in both readers, the 30-case legacy boundary controller,
selected output parity and the single ordered default gate pass. All six
installed smoke checks pass, and the shared-input freeze is closed.
Receipts: `NUMERIC-MACRO-224-QUALIFICATION.json` and
`NUMERIC-MACRO-224-INSTALL.json`. Exact installed hashes, contract and reserved
worker next action are in `NUMERIC-MACRO-224-HANDOFF.md`.

The compiler prerequisite in this note is resolved. The rounding target remains
partial until its assigned worker consumes verified provenance in the old
uncertainty guard and qualifies the complete adapter/controller. No `.224` audit
closure is claimed; 626 upstream entries remain open. Earlier observations above
remain historical to their recorded snapshots. Do not repeat their resolved
failures or unrelated broad matrices.

<!-- end of UPSTREAM-UNUSED-ROUNDING-203-FACT-REQUEST.md -->
