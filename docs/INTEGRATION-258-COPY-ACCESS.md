<!--
Project: fb-linter native copy access integration
File: INTEGRATION-258-COPY-ACCESS.md
Purpose: Record expanded copy policies, qualification and remaining native gaps.
Responsibilities: Exact call contracts, mutation ownership, product identity and rollback.
This file intentionally does NOT claim complete upstream coverage or Clang speed parity.
-->

# Native copy access, 2026.10.258

The optimized core is installed as all three public entry points. Guarded
promotion and automatic compiler/product-discovery checks passed. The original ledger remains 88 complete and 498 open.

The three existing copy rules now share candidate-specific value-access analysis.
This replaces the value-parameter rule's whole-body purity and private-only
restrictions. Unrelated body operations do not establish that a parameter is
mutated. The policy now supports public/private definitions, prototypes, methods,
constructors, operators, optional and unused parameters, ordinary const/value calls,
logical constness through pointer fields, and virtual const receivers.

This follows the concern implemented by Clang's
[value-parameter mutation analysis](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/performance/UnnecessaryValueParamCheck.cpp).
The native adaptation retains the existing exported-API policy. It offers review
advice, not a signature rewrite or a proof that a reference preserves every value
snapshot. In particular, a caller can pass an object also reachable through global
storage. The maintained caller-storage example now records the copy cost while
the diagnostic explicitly requires preserving ABI, snapshots and lifetime effects.

Local copy initialization also accepts formal sources and selected read-only calls.
Indexed copy advice accepts both fixed and dynamic local arrays. ReDim, Erase,
mutable receivers, mutable field references, target writes and address escapes
remain separate from read-only use. Three false positives in .257, involving
mutable local objects or mutable loop receivers, are rejected by the new paths.

Two compiler relationships matter:

- A written ByRef formal can have a lowered ARG tagged ByVal because the argument
  being passed is a pointer. Original G modes and selected formal identity decide
  value access. The fresh contract receipt retains this exact trap.
- Virtual arguments belong to a pointer signature, while the original method is
  retained as a static target. Both receiver types must agree. Dispatch-table reads
  and the receiver argument are checked separately; a mutable receiver is rejected.

Reading a pointer field and accessing its pointee does not change the copied
object's own pointer value. The fixture compiles the same operations through
ByRef As Const alternatives. Passing the address of the object or a writable
reference to its pointer field remains unsafe for this policy.

Argument-owner lookup is shared with the member-const rule. Its per-root cache
records every checked linked-list prefix, avoiding repeated full prefix walks in
wide calls. Fresh native 128- and 512-argument cases each produce the one authored
finding. Their end-to-end timings include compiler export and import; they are
not a Clang performance comparison. No compiler format or library change is needed.

Qualification on the optimized image includes:

- 24 target/transport controls: Win32, Win64 and Linux text exports plus Win64
  binary transport, across the main access and pointer/virtual fixtures.
- Twelve missing-call-fact controls, each requiring atomic refusal.
- Two wide-call controls and two fresh wide-fixture strict source reviews.
- Four affected maintained suites: product CLI, declaration policies, flow policies
  and copy policies. The flow suite retains its 58 controls, including six
  assembler/C target combinations. This is not an all-suite run.
- 38 independently marked copy-policy sites across three maintained fixtures,
  with quiet mutation/escape controls. Strict source review has zero findings
  across 12 changed implementation/fixture paths plus the remaining-scope fixture.
- Guarded promotion and failure-restoration controls.

All three upstream entries remain partial. The current compiler accepts these
three native counterexamples, and the candidate still reports no finding:

| Rule | Remaining demonstrated native case |
| --- | --- |
| FBL-PERF-001 | A local copy initialized from a const reference-returning function |
| FBL-PERF-002 | A read-only expensive ByVal parameter in a macro-generated definition |
| FBL-PERF-003 | A read-only element copy while traversing an array formal |

These are retained in `stage13-copy-access/copy_remaining_scope.bas`; none is
classified inapplicable. The goal remains active, with no new upstream closure
claimed for this batch.

The core contains the same 769 IDs and 322 providers: 681 lint IDs, 88 analyzer
IDs, 271 lint providers, 47 analyzer providers and four shared providers.
The normal runner still has 228 registered suites; its copy suite now retains all
three fixtures. All 578 source inputs are pinned. Evidence is under
`build/backlog-20261021/stage13-copy-access`.

The installed shared core is SHA256
`7B31F02F8CF630264C8C6F3CE24BCA9FED13E0138763B1756DC5FFB5278F8568`.
Eight release validations seal 720 inputs. Public commands reproduce all 38
expected findings with correct lint/analyzer ownership. The semantic compiler
and its 43 qualified canonical files are unchanged, SHA256
`84ABE34C9D7444732319B03E14E2A5A6555425F4B28449B8511A1106F5E7AE8C`.
The .257 rollback is `stage13-copy-access/installed-2026.10.257-fb_linter.exe`,
SHA256 `4CE26183CBA5CDF718A8D462090450322B35634FEC91AF11E4F47ADDB93E4EC6`.
All 97 persisted dispositions pass fresh, stale and current reducer scenarios.
The inventory remains 472 mapped, 256 partial, 242 deferred and 2132 not applicable.

<!-- end of INTEGRATION-258-COPY-ACCESS.md -->
