<!-- Project: fb-linter upstream audit
File: UPSTREAM-WEAK-RANDOM-HANDOFF.md
Purpose: Hand off the selected weak C random API policy.
Responsibilities: Original policy, native ABI boundary and focused qualification.
This file intentionally does NOT install tools or change inventory dispositions.
-->

# Weak C random APIs, 2026-10-15

Ready for dedicated-owner combined qualification: clang analyzer
`clang-analyzer-security.insecureAPI.rand`, proposed explicit-only warning
`FBL-SEC-032`, category `sec`. Seven qualified authored inputs under
`C:\fblint\build\weak-random-work` are frozen. Current inventory remains590
open. This private acceptance closes no row.

## Original policy and native boundary

The [original checker](https://raw.githubusercontent.com/llvm/llvm-project/main/clang/lib/StaticAnalyzer/Checkers/CheckSecuritySyntaxOnly.cpp)
checks ten direct C APIs: rand, rand_r, random, drand48, erand48, jrand48,
lrand48, mrand48, nrand48 and lcong48. It restricts the recommendation to
Apple, FreeBSD, NetBSD, OpenBSD and DragonFly, using a fixed target policy
for arc4random availability. It does not prove cryptographic intent or seed
quality. The implementation preserves that target boundary, not a claim
about the installed libc version. Linux and Windows remain quiet here.

The [FreeBSD declarations](https://raw.githubusercontent.com/freebsd/freebsd-src/main/include/stdlib.h)
define the native contracts. rand/rand_r return32-bit C int; rand_r receives
an unsigned32-bit state pointer. The 48-bit family uses unsigned16-bit
state elements; drand48/erand48 return Double, the integer variants and
random return target C long, and lcong48 is a Sub. Array parameters decay
to pointers; this rule does not prove their allocation lengths. C long
uses the supported Apple/BSD ABI width, not Windows long or a guessed
FreeBASIC type spelling.

`RunWeakRandomChecks` requires an accepted complete native model, actual
compiler target, direct selected external identity and exact C signature.
Primitive widths come from compiler type records; pointer-storage bytes
are not mistaken for pointee size. ByRef scalar and ByVal pointer address
contracts are handled distinctly. Variadic/member/incompatible declarations,
unknown indirect calls and source-owned C interposers remain quiet. Source
body identities are required before trusting that a library alias is external,
including bodies declared under a different BASIC name. Ordinary BASIC
procedures have no inferred C alias merely because they are named rand.

Accepted native phases, selected formal/actual identities, original call
provenance, physical or validated macro sites and source fingerprints drive
bounded atomic publication. No source-name/literal heuristic, security-intent
inference, seed analysis, runtime Rnd-state tracking or automatic rewrite is
used. Deliberate reproducible game/simulation use is explicitly acknowledged.
State, range and reproducibility requirements remain the user's decision.

Existing NUM-045 generic rand/explicit CRT-generator advice stays unchanged.
Do not credit Ruff S311 or every FreeBASIC Rnd call to this narrower policy.
No speculative __builtin_ alias stripping is done: the authored C probe
confirms that the ten proposed builtin spellings are not provided by the
installed GCC. Its expected rejection is a separate language/tool control.

## Final focused qualification

All44 controls pass against19 independently read full native models:

- WEAK-RANDOM-QA03.json:25 controls,14 models and ten exact baseline sites.
  All five supported OS policies, FreeBSD32/64, Windows/Linux exclusions,
  four dialects, renamed BASIC procedures, physical remapping, text/binary
  transport, jobs1/4, live models, ignore and no-semantic behavior pass.
- WEAK-RANDOM-EDGES02.json:15 controls and three models, with nine exact
  boundary sites. Direct/wrapped macros, macro-only arguments, grouped and
  same-line calls, a surrogate-pair column, included/remapped headers,
  suppressed/unhonored live policy, default opt-in and actual sec selection/
  ignore pass. Wrong arities, result/state widths, Sub contracts, local
  functions, incompatible declarations, interposers, unevaluated calls and
  indirect lookalikes remain quiet. The expected GCC builtin rejection is
  counted as one control, not as an accepted model or subject execution.
- WEAK-RANDOM-STATEMENTS01.json:four controls and two models. All ten APIs
  also report when their results are discarded as standalone statements,
  in UTF-8 and UTF-16LE. Actual --fix and --fix-dry-run perform no changes
  and plan/apply no edits; source hashes remain unchanged.
- Eight damaged contexts refuse atomically: missing linkage capability,
  selected linkage, callable type, state type, target, source-body identity,
  complete call origin or macro invocation site. Healthy encoded wire
  rewrites precede mutations. The call-origin test removes all available
  origin routes, not an optional MR start with a valid fallback.

The actual O0/-exx/-mt build has zero warnings/output, zero frontend/later
drift and one emitted C file. All57 qualified input pins and480 compiled
canonical source inputs were rechecked without drift. The public BD09C9B7
linter and B73 compiler are unchanged. No compiler edit or rebuild was needed.
No subjects containing external random calls were executed. No unrelated
broad suite, whole-source semantic lint, capacity gate or native Linux
executable qualification is claimed.

Installed strict source-only lint of the three authored FreeBASIC inputs
reports zero errors, one reviewed FBL008 warning and zero information. The
warning mistakes the module header's explicit exclusion of seed/security
inference for a credential. There is no credential; the accurate header is
retained. The Unicode fixture has a narrow documented FBL004 suppression.

Earlier receipts are not final acceptance: QA01 rejected an empty flag used
as a preprocessor expression; QA02 exposed an invalid linter --target macos
test option. The corrected fixture uses #ifdef; Darwin uses the supported
analysis family with explicit --compiler-target darwin. EDGES01 removed only
an optional MR start while a valid origin survived; EDGES02 independently
tests removal of the complete required origin. These harness corrections do
not establish compiler regressions, and their partial observations are not
added to the final totals. QA03 also strengthens the consumer's body-identity
completeness requirement before its final build.

## Frozen packet and owner integration

WEAK-RANDOM-READY01.json pins the seven authored qualified inputs, candidate,
producer and four final receipts. Private image:
`C:\fblint\fb_linter_weak_random_candidate.exe`, SHA-256
5383EE0547E070C6ABA7E42EF5BC0A60EBB746CD139C74746289A13AEDCBAF4B.
The small probe_edge_metadata.py is an authored investigation, not a required
qualification input. No generated C, ASM, object or model remains in the
authored work directory. Successful and failed test scratch was removed
automatically. No backup-image chain or alternate tree was created.

Keep current combined qualification inputs stable. When intake is available:

1. Adopt only fb_linter_weak_random.bi. Include it immediately after
   fb_linter_native_security_calls.bi, which supplies required helpers, and
   dispatch RunWeakRandomChecks after RunNativeSecurityCallChecks.
2. Add SEC-032 to the sorted catalogue/count, preserving other workers'
   SEC-028 through SEC-031. Adopt the explicit-only, non-fixing explanation
   from the controller's staged RuleSummaryText hook. Use sec consistently.
3. Retain contract and constant facts in SemanticContractRulesEnabled and
   SemanticConstantRulesEnabled for SelectedRuleCount >0 and
   RuleIsEnabled("FBL-SEC-032", "sec"). No new CLI/config option is needed.
4. Run all three unchanged qualification controllers with --image and
   --compiler set to the combined pair, fresh receipts and no --build.
   Do not replace canonical main/readers/catalogue with staged whole files.
5. Only after combined and installed acceptance, map the one exact clang
   analyzer row and add its durable late generator override. Existing
   NUM-045 and broader Ruff S311 dispositions are independent.

Dedicated integration owns registration, combined/installed acceptance,
promotion and inventory/generator adoption. Earlier accepted packets remain
frozen, including the BOOL-038 bool-category adoption note. The incomplete
MmapWriteExec prerequisite stays parked. No new target is reserved here.

<!-- end of UPSTREAM-WEAK-RANDOM-HANDOFF.md -->
