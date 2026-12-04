<!-- Project: fb-linter upstream audit
File: UPSTREAM-PRIVILEGE-STATUS-HANDOFF.md
Purpose: Hand off the native discarded privilege-status policy.
Responsibilities: Original predicate, result-use boundary and qualification.
This file intentionally does NOT install tools or change inventory dispositions.
-->

# Discarded privilege-change statuses, 2026-10-15

Ready for dedicated-owner combined qualification: clang analyzer
`clang-analyzer-security.insecureAPI.UncheckedReturn`, proposed explicit-only
warning `FBL-SEC-033`, category `sec`. Five qualified authored inputs under
`C:\fblint\build\unchecked-privilege-work` are frozen. Current inventory
remains590 open; this private acceptance closes no row.

## Original predicate and native contract

The [original checker](https://raw.githubusercontent.com/llvm/llvm-project/main/clang/lib/StaticAnalyzer/Checkers/CheckSecuritySyntaxOnly.cpp)
looks for direct discarded calls to setuid, setgid, seteuid, setegid,
setreuid and setregid. It checks one parameter for the first four and two
for the final pair, requiring integral or unscoped-enum arguments. It does
not follow a stored result to prove that failure was handled. It supplies
no automatic repair.

`RunPrivilegeStatusChecks` applies the policy to compiler-selected external
C contracts with32-bit signed int results and compatible32-bit scalar
identity parameters, matching the shipped Linux/Darwin bindings. Pointer,
ByRef, float, incorrect arity/result/convention, variadic and Sub declarations
are not assumed to be those C APIs. Signed and unsigned ABI representations
are accepted. Native enum parameters qualify on32-bit targets, but not when
the enum occupies64 bits. Native primitive widths and nominal identities,
not names of parameters or local variables, establish these facts.

The policy does not infer an OS library's presence from a platform name.
Compatible imported C contracts are also meaningful in a Windows POSIX/DLL
environment. Actual Linux CRT headers are exercised, not merely lookalike
hand-written prototypes. Other integer ABIs are outside this verified native
contract; do not describe this as universal libc discovery.

The accepted preload tree represents an explicitly discarded scalar function
result as a void CALL at a root edge. A root's parent field contains its
owning procedure ID, not zero. Assignments, initializers, comparisons,
arguments, output and returned values retain typed results/operand edges and
stay quiet. This is deliberately not a claim that every value use checks
failure: preserving or printing a status is not proof of safe control flow.

Selected linkage/signatures, formal-to-actual identity, accepted native phases,
original statement/expression sites, mapped macro ancestry and source
fingerprints are required before bounded atomic publication. Project bodies
with the same C alias are excluded even under another BASIC name. Win64
CDECL/STDCALL ABI equivalence is applied to both selected declarations and
interposing bodies; Win32 STDCALL declarations are not CDECL API contracts.
Ordinary local names, indirect calls, incompatible aliases and unevaluated
expressions stay quiet. No speculative builtin-prefix stripping is used.

The advice asks callers to check status and handle failure before relying on
changed privileges. It does not infer successful authorization, privilege
state, later error handling or setgid/setuid order, and offers no automatic
rewrite. Existing ordering/API rules remain independent.

Existing B73 supplies all facts; no compiler edit or rebuild was required.

## Final focused qualification

All50 focused controls pass against24 independently read full native models:

- PRIVILEGE-STATUS-QA04.json:38 controls and16 models. Seven exact baseline
  sites cover all six API identities, arities and bare/parenthesized calls.
  Eleven exact64-bit edge sites cover signed identity bindings, colon-separated
  calls, direct/wrapped macros, macro-only arguments, inline/block IF and loop
  bodies and a surrogate-pair column. Stored, compared, printed, passed,
  forwarded and unevaluated statuses remain quiet. Linux32/64, Darwin,
  FreeBSD and Windows32/64, four dialects, renamed BASIC names, physical #line,
  includes, UTF-16, text/binary, jobs1/4, optional/live models, honored/unhonored
  suppression, default opt-in and actual sec selection/ignore pass. Actual fix
  and dry-run modes plan/apply no edits and preserve source hashes.
- PRIVILEGE-STATUS-CONTRACTS04.json:12 controls and eight models. Six exact
  ordinary Extern C sites pass without explicit aliases. Export-case quiet
  controls, real Linux CRT bindings, Win64 ABI-equivalent declarations/body
  exclusion and Win32 incompatible-convention exclusion pass. The additional
  32-bit edge model includes the enum call, giving12 exact sites rather than
  the64-bit model's11. Three generated contract sources lint cleanly.
- Ten damaged contexts refuse atomically: missing linkage capability,
  selected linkage, callable type, identity type, target, source-body identity,
  source origins, mapped macro name, accepted phase or selected formal.
  Healthy encoded wire rewrites precede mutations. The source-origin control
  removes all LOC/MR evidence, not just an optional single origin route.
  The macro control follows inner MI parents to the actually mapped invocation.

The final E1F86718 image's actual O0/-exx/-mt build is warning-clean, with one
emitted C file and zero frontend/later source drift. All55 qualified input
pins and480 compiled canonical source inputs recheck without drift. Installed
strict source-only lint is clean for all three authored FreeBASIC files:
zero errors, warnings and information. The edge fixture has a narrow documented
FBL004 suppression for its intentional Unicode column control.

Earlier receipts are not added to these totals. QA01 exposed this consumer's
incorrect zero-parent assumption for native roots. QA02 reached the separate
QB fixture-transform errors. CONTRACTS01 lacked the installed CRT include path;
CONTRACTS02 reproduced the real Win64 interposer false positive. Those consumer
defects were fixed before the final QA03 build. QA03's edge expectation then
mistook a64-bit enum parameter for a32-bit identity contract; the native probe
proved the actual widths, and QA04/CONTRACTS04 independently qualify both
cases on the same final image. QB now uses legacy-compatible initialization,
function-result assignment and __SizeOf. No compiler rebuild was involved.

No privilege-changing operation was executed. No unrelated broad suite,
whole-source semantic lint, capacity gate or native Unix runtime/link proof is
claimed. Public BD09C9B7/B73 images and all shared sources are unchanged. All
test scratch was removed automatically. The authored work folder has no
generated C, ASM, object or model artifacts; probe-privilege-enum.py is a small
authored investigation, not a required qualified input. One fixed private
image slot was reused without an executable/archive chain.

## Dedicated integration action

PRIVILEGE-STATUS-READY01.json pins this packet. Preserve the active combined
qualification; when intake is available:

1. Adopt fb_linter_privilege_status.bi, include it after
   fb_linter_native_security_calls.bi and dispatch RunPrivilegeStatusChecks
   after RunNativeSecurityCallChecks. Those shared helpers are dependencies.
2. Add sorted FBL-SEC-033 catalogue/count and its explicit-only, non-fixing
   explanation, preserving other workers' SEC-028 through SEC-032. Use sec
   consistently in reporting and selection.
3. Retain contract/constant facts in SemanticContractRulesEnabled and
   SemanticConstantRulesEnabled for SelectedRuleCount >0 and
   RuleIsEnabled("FBL-SEC-033", "sec"). No new CLI/config option is needed.
   Adopt narrow hooks, not staged whole-file replacements.
4. Run both unchanged controllers against the combined --image/--compiler
   pair with fresh receipts and no --build, then perform installed acceptance.
   The contract controller explicitly supplies C:/FreeBASIC/inc to both the
   native export and linter context for the real installed CRT binding test.
5. Only after acceptance, adopt the exact one-row inventory mapping and durable
   late generator override, retaining the native ABI/result-discard boundary.
   Do not credit privilege ordering or path-sensitive failure handling.

Dedicated integration owns registration, combined/installed acceptance and
inventory adoption. Earlier packets remain frozen, including BOOL-038's
category note. The incomplete MmapWriteExec prerequisite remains parked.
No new target is reserved here.

<!-- end of UPSTREAM-PRIVILEGE-STATUS-HANDOFF.md -->
