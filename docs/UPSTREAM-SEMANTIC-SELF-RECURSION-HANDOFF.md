<!--
Project: fb-linter semantic recursion
File: UPSTREAM-SEMANTIC-SELF-RECURSION-HANDOFF.md
Purpose: Hand off the FBL-RET-006 semantic migration.
Responsibilities: Exact scope, shared provider, qualification and adoption limits.
This file intentionally does NOT install tools or claim original-row closure.
-->

# Semantic self-recursion, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private packet:
`C:\fblint\build\semantic-self-recursion-work`. Parent normal-result READY:
`5782BA1468A980265E41640BA456FF9FBD952397DC8A869452914B11D243782F`.

FBL-RET-006 used an accepted self-call plus the absence of IF/SELECT constructs
as its warning predicate. It missed functions with unrelated branches followed
by an unavoidable self-call, and warned on loop or conditional-expression base
cases, dead calls behind jumps and calls following program termination. Each
of three parent target models reports direct.bas lines 6,20,26,32,35,38. The
semantic consumer instead reports 6,9,13,35: two preserved real findings, two
newly detected omissions and four false positives removed per target.

The legacy rule now shares FBL-DESIGN-020's qualified compiler-evaluation and
recursion-free-exit predicate. A small provider interface exposes preparation
and proof while keeping the original implementation's diagnostic scope and
publication intact. Its context is owned by each invocation, stamped with the
accepted epoch/row count and checked against the graph owner. No writable
global projection is introduced. The original branch-count shortcut, blanket
overload exemption and separate native self-call scan are removed.

RET006 remains function-only, with its existing Naked/assembly boundaries.
It uses the qualified source graph constructor for parsed unused private
functions. Exact selected identities distinguish true self-recursion from
another overload or namespace member. When both diagnostics are explicitly
selected, DESIGN020 takes priority and produces one finding per procedure.
No check schedule, registry, inventory, compiler or wire-format change is made.

The runtime-checked consumer SHA256 is
`E4C0D4469B3236854323E7E8C6834187C37141E9E8479E582DAFCBDAAD1C84C9`.
Reused producer `unused-procedures-work/compiler/fbc-procedure-contexts.exe`
SHA256 is `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The final streamed build completed in 95.253 seconds with zero diagnostics or
input drift, 824 graph inputs and 882 actual includes. Existing regex archives
are pinned without copies and reverified after linking.

All 36 focused checks pass:

- Thirteen direct/scope checks cover Win64, Win32 and Linux text, Linux
  stable-v1 binary, Clang/LLVM/GAS/GAS64, four direct sites and five private,
  namespace, macro, method and overloaded sites. Cross-overload calls and Subs
  remain outside the function-only warning. DESIGN020 retains exact parent
  findings, and combined selection produces no duplicate diagnostics.
- Nine damaged evaluation, capability, call-identity and flow models refuse
  atomically. Missing facts do not revive the old branch-count heuristic.
- Twelve workflow/native/neighbor checks cover export, workers, ignore,
  no-semantics, unchanged fixes, suppression, shared headers at jobs 1/2,
  stale input and unchanged RET001/002 findings.
- One ordinary default CLI run accepts its model and reports exactly the
  expected RET006 finding without explicit selection or operational errors.
- One adoption check performs git apply --check and byte-exact patch replay.

Safe native execution prints `SELF_RECURSION_BASE_NATIVE 0 0`: a recursive loop
base case and a lazy conditional-expression base case both return normally.
Reported unbounded recursion and terminating fixtures are not executed. The
overload control declares both candidate signatures before the call; a later
definition cannot retroactively change the compiler's selected callee.

Strict installed lint covers 13 owned/fixture BASIC files with zero errors and
four inherited main-file advisories, identical to matching parent preimages.
Four logical changes are delivered in
`semantic-self-recursion-consumer-adoption.patch`:

- src/fb_linter_result_rules.bi
- src/fb_linter_unconditional_recursion.bi
- src/fb_linter_unconditional_recursion_inputs.bi
- src/fb_linter.bas

The shared engine's existing upstream analysis is recorded in
`docs/UPSTREAM-UNCONDITIONAL-RECURSION-HANDOFF.md`; this packet reuses that
implementation and preserves its broader explicit policy. Dedicated integration
must compose the provider/header extraction with the result-rule parent and
perform combined qualification. READY pins current sources, tools, model
outputs and receipts. Generated C/objects are removed; no executable or tree
archives are created.

This is direct unconditional self-recursion, not general cycle detection or
arbitrary indirect-call resolution. Unsupported opaque evaluation still
refuses; the default native DESIGN020 emission boundary is unchanged. Legacy
dialects are not newly qualified here. Shared application, combined/current-
source acceptance, installation and original-row credit are zero. The full
rule campaign remains active.

<!-- end of UPSTREAM-SEMANTIC-SELF-RECURSION-HANDOFF.md -->
