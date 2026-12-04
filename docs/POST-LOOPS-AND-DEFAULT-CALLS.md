<!--
    Project: fb-linter
    File: POST-LOOPS-AND-DEFAULT-CALLS.md
    Purpose: Describe two completed compiler-backed upstream policies.
    Responsibilities: Selection, evidence, exclusions and exact qualification.
    This file intentionally does NOT claim a full release or rewrite source.
-->
# Post-tested loops and actual default argument calls

These are distinct project policies, not correctness errors. Neither provides
an automatic fix. The normal strict profile does not prohibit either feature.

## Post-tested DO loops: FBL-LOOP-019

Explicit selection or the style profile reviews an actual `Do ... Loop While`
or `Do ... Loop Until` at its original DO opening. The rule uses accepted
compiler BLK/BEND pairs and original loop-condition-kind observations. A
pre-tested loop or unconditional loop is not a post-tested loop.

`--post-test-loop-ignore-macros` excludes generated openings only. A physical
DO remains eligible when its condition or closer is generated. Nested macro
expansion is handled at its physical invocation. This follows the scope of
[LLVM's IgnoreMacros option](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/cppcoreguidelines/AvoidDoWhileCheck.cpp).

Moving the condition can change first-iteration effects, body-local scope and
CONTINUE behavior. The diagnostic asks for a review, not a mechanical rewrite.
It is the useful FreeBASIC mapping of
[cppcoreguidelines-avoid-do-while](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/avoid-do-while.html).

## Actual default uses: FBL-API-025

This policy requires explicit `--select FBL-API-025`. It is not enabled by the
normal or style profile. A legal optional signature alone proves nothing about
whether a particular call uses a default. `FBL-DESIGN-012` remains the separate
declaration-default policy.

The native CALL/ARG chain and each ARG's `default-argument` observation identify
actual omissions, including omitted slots, callbacks and source-owned implicit
construction. Explicit arguments equal to the default stay quiet. ARG.symbol
selects the real formal, independent of CDECL's reverse load order; G supplies
its ordinal. Separate unnamed defaults at one call remain distinct findings.

Accepted expression ownership locates function calls. Statement ownership
locates SUB calls and implicit construction. Physical LOC receipts remain
authoritative under #Line, including a generated call whose legacy MI physical
flag was cleared. Macro locations are reporting anchors, not editable expansion
bytes. Fresh file revisions and bounded publication are checked before advice.

This implements the useful call-site policy of
[fuchsia-default-arguments-calls](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/default-arguments-calls.html).
[LLVM's original checker](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/fuchsia/DefaultArgumentsCallsCheck.cpp)
likewise matches actual default argument uses rather than optional signatures.
FreeBASIC's default expression semantics are retained; no rewrite or evaluation
of a default is performed by the linter.

## Qualification and limits

The same pinned native Windows candidate passed all 29 post-tested-loop cases
and all 24 default-call cases. The candidate build had no source drift. Its
SHA-256 and native child exits are in
`UPSTREAM-AUDIT-POST-LOOPS-REMAP-REPAIRED-BUILD.json` and
`UPSTREAM-AUDIT-POLICIES-REMAP-FINAL-GATE.json`. The earlier stable candidate
also passed 118 independent default-declaration cases. Receipts identify both
images instead of presenting them as one whole-tree pass.

The final 29-case loop matrix adds two #Line controls to the initial 27 cases.
The retained preimage gate proves that the legacy statement-location helper
refused valid remapped loops. The corrected policy uses independent mapped LOC
receipts and decoded source-range validation for both physical openings and
macro invocation names. This is a refinement of one completed target, not an
extra reduction of the backlog. Both suites retain individual case receipts
beside the final gate logs.

Tests cover positive and deliberate negative sites, macro origins, nested
calls/loops, multiple defaults, suppressions, unchanged fix bytes, five BOM
encodings, supported dialects and unavailable or damaged evidence. Explicit
analysis refuses atomically when required capabilities, ownership, arguments
or source revisions are incomplete. Compilerless mode invents no findings.

Linux-target models were tested on Windows; native Linux execution is not
claimed. Neither policy required a compiler change or rebuild. The installed
`.099` linter was not replaced. The earlier 12 unresolved migration suites are
not declared repaired by these focused tests.

The authoritative open count is now 704, down from 706 before these two policy
completions. The inventory generator retains both mapped overrides, and
`audit-progress.json` records the count transitions.

<!-- end of POST-LOOPS-AND-DEFAULT-CALLS.md -->
