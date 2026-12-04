<!-- Project: fb-linter upstream audit
File: UPSTREAM-SINGLE-LOOP-HANDOFF.md
Purpose: Hand off the qualified native single-pass FOR consumer.
Responsibilities: Policy, exact inputs, focused evidence and integration hooks.
This file intentionally does NOT claim combined installation or inventory closure.
-->

# Single-pass FOR handoff, 2026-10-15

Ready for integration: Clippy `single_element_loop`, proposed explicit-only
informational FBL-LOOP-022. The current authoritative inventory is 595 open:
319 deferred and 276 partial. This target remains deferred until the owner
accepts the combined and installed implementation. It would then make 594.
The owner has separately installed .239 and accepted the earlier length-API
and missing-ELSE handoffs. This worker did not promote an executable.

## Policy and native facts

The [original Clippy matcher](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/loops/single_element_loop.rs)
checks a loop over a single-element array or its borrowed/iterator form,
with a nonempty body and no break/continue. FreeBASIC has intrinsic numeric
FOR counters rather than that array-iterator grammar. The native counterpart
proves a single pass from the compiler's selected integer counter, original
bounds, converted STEP and entry decision, without rewriting the loop.

Only intrinsic integer counters with a known entering condition qualify.
Sign-and-magnitude arithmetic computes the mathematical NEXT without host
signed overflow. The next value must remain inside the actual target counter
domain and cross the converted limit in the selected STEP direction. Floating,
Boolean, enum, pointer, custom and unknown-value loops stay quiet. Wrapping
increments stay quiet, including endpoints where the compiler does not guard
overflow. This is not a prediction of custom iterator semantics.

The body must contain a native parsed statement, with no transfer or mutation
of its counter. ACC plus surviving assignment/self-BOP nodes cover source and
macro writes. Native block ancestry attributes nested effects to enclosing
loops. Generated NEXT operations are not mistaken for source writes. Native
ADDROF and pointer storage facts exclude counters whose address escapes before
or inside a loop. REF, ByRef-parameter and descriptor storage are excluded.
Compiler-generated zero fill under that counter's own AST DECL does not
publish a pointer and is not treated as an escape. Static/shared/public and
other nonlocal counters are excluded, even when no lexical call is present.

Unstructured transfers or native assembly make the context quiet. EXIT,
CONTINUE, RETURN and END inside a candidate body make that candidate quiet.
QB's compiler-owned __ASM/__CONTINUE aliases are normalized from the native
keyword table, not from source identifier spelling. The native STE assembly
route independently excludes assembly. No interprocedural or arbitrary
pointer-retention proof is claimed.

Required available capabilities are for-counter-identities,
scalar-for-bound-inputs, scalar-for-selected-steps, scalar-for-entry-results,
for-counter-writes, statement-opening-tokens and macro-reference-origins.
Existing bound/entry readers validate each retained input group. A local
bounded BLK-to-counter cross-check also detects an entirely missing group.
That corruption is accepted by the independent reader but is now refused
atomically by this consumer, rather than silently losing a loop.

All source FILE identities are verified before publication. Original FOR
keyword or macro-invocation coordinates preserve physical includes, remapping
and encoded columns. Work, ancestry, site count and publication are bounded.
No source-only fallback and no automatic fix are offered. Removing a loop can
change the counter's final value, scope, cleanup and control-flow meaning.

## Stable inputs

All eight authored inputs are under `C:\fblint\build\single-loop-work`.

| File | SHA-256 |
| --- | --- |
| fb_linter_single_loop.bi | E1D6AF6C2308E36E4E7E5A627662D7222B91E8EC095DC71DAFAF66CF11D356B9 |
| test_single_loop.bas | AFB819072BA3EBCA726A2D3A8197F940DA84B9A48ACC89C9CC48B6481EE32F7C |
| test_single_loop_edges.bas | B1A2950C2483E9D5A50432EBE7F3A949207BF4D3502848AA03E739EA02BF5F31 |
| test_single_loop_legacy.bas | 1E5B449396A9DE666B8D78AA1D6C38DB2DF8D1A7D76ABC304B55800951359A8D |
| qualify-single-loop.py | 3E798FE636A12EB0838F4D5853AEC03F907DE9C24A279D1C4ACFCE05A3A49A86 |
| qualify-single-loop-edges.py | D7DFB845EEBC54D83E6183B7C8F47037E5A9AD3F9BDB3496672F745C53639537 |
| qualify-single-loop-opacity.py | 6CE43B321C39F76FFF480DF30079078F7BE2628B77A5335B94A1BC7DD13969B4 |
| qualify-single-loop-final.py | 8FF8F21D569F775478BE25FC6C1066C088506D0CF00C51E5635C244D33164454 |

The fixed private candidate is `C:\fblint\fb_linter_single_loop_candidate.exe`,
SHA-256 `92B39BEB8EA910E3238D2DCFF9DDC15B2017E9CCF5B4B858A9F083DF7C2386C6`.
Existing producer `bin/fbc-semantic.exe` remains
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.
No compiler rebuild or new shared reader contract was required.

## Focused acceptance

All final inputs remained pinned. These 41 controls pass:

- SINGLE-LOOP-QA05.json: 24 CLI cases and 19 independently accepted models.
  Three baseline sites; jobs 1/4 parity, no fix, compilerless quiet behavior,
  Linux/Win64/Win32/FreeBSD/DOS frontend contexts, five BOM encodings, all four
  dialects, renamed counters, #LINE, suppression, physical includes, empty
  input and atomic damaged-bound/capability/source-identity refusals.
  SHA-256 463AE17F9F35B670F6C8151D5485CA92B2F8D6ED1D5C6747D8FF7F06073DDBE4.
- SINGLE-LOOP-EDGES04.json: one independently validated context, six exact
  sites, with signed/unsigned 64-bit limits, narrow wrap controls, pre-loop
  aliases, nonlocal counters, unknown STEP, macro opening and macro writes.
  SHA-256 AAFD3F1839F12A8EE327C8AD7DD7EF507D968957BD525BD466AD51B2FAC68A00.
- SINGLE-LOOP-OPACITY03.json: four independent contexts, QB/FB assembly and
  CONTINUE all quiet with semantic acceptance and no operational errors.
  SHA-256 D3B4DBCAFA4DA2BCA63D958E44ABFF3E307B360971CE8AA529D7A2BE102A27BD.
- SINGLE-LOOP-FINAL02.json: seven atomic corruption refusals; three fresh
  compiler runs without supplied bundles/cache reproducing 3/6/1 sites;
  style-default opt-in control and CLI explanation. Entire input-group loss
  and the two unavailable-capability models are independently accepted but
  refused by the selected consumer. Remaining corruptions are reader-refused.
  SHA-256 7003EC0CC15C16A814C9640C2AF21664EF6403FD28076D84A22A24F761EAAB3B.

SINGLE-LOOP-QA05-BUILD.json records a clean warning-enabled fixed-slot build,
one emitted C and observed GCC boundary, with zero source-read or later source
drift. SHA-256
0D22198ABD88CB1B4F968450DA630790F8B1328C87695B17FFA22CB8EB55E05F.
The earlier FINAL01 receipt preserves the missing-group defect and its two
incorrect residual findings; it is not acceptance evidence for the final image.

Installed strict static lint of the consumer and three authored fixtures,
with --no-config --no-semantic --target windows --honor-suppressions,
reports files=4, errors=0, warnings=0, info=0. Full-source semantic lint is
not claimed. Subject fixtures intentionally contain counterexamples that
could loop indefinitely; no subject program was executed. Cross-target
frontend acceptance is not native runtime qualification.

Temporary controller trees were removed automatically. Four earlier generated
probe C/model files were removed after recording results, reclaiming 1,584,851
bytes. Authored inputs, receipts and one fixed candidate image remain.

## Owner integration

Place the consumer in src/, three fixtures in fixtures/ and four controllers
in audit-tools/. The main qualifier supports canonical placement without
--draft. Adjust sibling fixture resolution in the edge/final controllers;
the edge controller also accepts --source. Do not copy generated temporary
main, semantic or contract files into shared source.

Include fb_linter_single_loop.bi after fb_linter_default_call_rules.bi.
Dispatch FblintRunContextRule(RunSingleLoopChecks, FilePath) after
RunDefaultArgumentCallChecks. At the start of SemanticContractRulesEnabled:

    If SelectedRuleCount > 0 AndAlso RuleIsEnabled("FBL-LOOP-022", "loop") Then Return -1

Register LOOP-022 after LOOP-021 in numeric catalog order and increment the
count by one. RuleSummaryText:

> Explicit selection: review native integer FOR loops proved to have a single pass, preserving counter effects, final value and scope. No automatic removal.

Document the bounded intrinsic-integer counterpart and no-fix policy in
RULES.md. Qualify the actual combined source snapshot and installed candidate,
including explicit live dispatch and default opt-in behavior. Then map Clippy
single_element_loop to LOOP-022 and add a durable generator override replacing
the old iterator-only deferral. Use the existing fresh/stale/already-mapped
reducer controls. One upstream row closes, not one per site or target.

<!-- end of UPSTREAM-SINGLE-LOOP-HANDOFF.md -->
