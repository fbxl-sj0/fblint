# Reallocation overwrite: private integration handoff

Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`. Packet:
`C:\fblint\build\realloc-overwrite-work`, above shared-array READY `C724036D`.
Existing rules: `FBL802` and `FBL-PTR-006`. No new rule ID, registry entry,
default change, shared adoption, installed product or official inventory credit.

Consumer: `8A188E3E19450B933DB0137609F825492AC9679618337283A499E8877ACF9EAB`.
Reused producer: `B4BE0618643D151867D30A411C7D9C08AC4C9CD9C2325027C8098A33B1B5A1ED`.
The final exact pin set is `REALLOC-OVERWRITE-READY01.json`.

## Behavior and upstream reference

The existing runtime-only checker now also recognizes imported C `realloc`.
It requires the compiler-selected direct procedure, exact case-sensitive external
alias, body-free C linkage, cdecl convention, Any Ptr result, two ByVal formals
and the target's actual unsigned size type width. BASIC spelling is irrelevant.
The declared type width comes from `NT`; a parameter's ABI slot can be wider
than that type and is not sufficient evidence. Wrong signatures, other aliases,
project bodies and indirect calls stay quiet.

The pointer destination and first argument must denote the same native storage.
Existing canonical variables, fields, pointer-member chains and pointer casts
remain supported. A different field or receiver, a temporary result, or a
call-producing storage expression does not establish that identity. The native
FreeBASIC zero-size release exemption remains. Imported C zero-size calls do
not acquire that language contract.

The packet pins the original LLVM implementation, its C++ test and the LLVM
license at revision `355c2aba516ab857960d40b123886e5fc9ed7be5` in
`upstream/PIN01.json`. The relevant checker is
[bugprone-suspicious-realloc-usage](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/suspicious-realloc-usage.html).
Its earlier-copy exemption motivated the retained-copy analysis here. This
implementation uses compiler CFG paths instead of accepting any earlier copy.

## Retained-copy proof

Two scalar slots have an unknown/unequal state or an equal-value state. Copying
between them establishes equality. Other writes, pointer memory writes, relevant
call barriers and the backup scope's end invalidate it. CFG joins retain both
possibilities; suppression requires equality at the selected call on every
represented incoming path. A copy on one branch, a copy made after the call,
an overwritten backup, a changed original and an old copy outside a repeated
reallocation loop do not suppress. Recopying on every loop iteration can suppress.

Compiler-owned default initialization writes a pointer slot without exposing it
to user code. That address use is distinguished from an actual escape. Exposed
slot addresses and opaque control flow prevent a retained-copy proof. A local
backup can protect a global target, but an intervening unknown call invalidates
the nonlocal target's equality. Nested block copies count while their scope is
active. This is pointer-value availability, not a heap ownership analysis.

Copy candidates are indexed once by their source slot. Sparse phase ranges bound
the fixed-point walk to the relevant procedure; each call does not rescan the
whole native graph looking for copies. All walks share the existing finite
memory-analysis work budget. Exhaustion refuses before publication.

Known limits remain explicit: scalar retained copies are proved only for direct
variable slots with unexposed addresses. Aggregate/global backups, reference and
arbitrary pointer aliases, other allocation APIs, general interprocedural effects
and heap ownership are not inferred. This warning is a review of a potentially
lost pointer, with no automatic rewrite or assertion that a leak always occurs.

## Qualification and adoption

Thirty-three focused checks pass on the exact image:

- Four Win64 native-text / Win64 stable-v1 binary / Win32 stable-v1 text /
  Linux native-text cases, each with ten exact sites.
- Two copy-lifetime and incompatible-interface cases.
- Ten baseline, missing-capability/type/prototype/linkage/CFG and stale-source
  controls. Missing required facts refuse atomically, rather than silently
  making a selected C call disappear.
- Eight automatic-model, jobs, ignore, no-semantic, configuration, suppression
  and no-write-fix workflows.
- Five independent-ID, ignored-ID and explanation checks.
- One native program with ten checks: an impossible-size request fails while
  its retained eight-byte buffer remains intact; tiny native/C growth preserves
  data; FreeBASIC zero-size release returns null. No libc shim or large live
  allocation is used.
- Two parent/current neighboring-provider cases with the same four exact
  allocation-size and managed-storage findings.
- One byte-exact three-file patch replay.

Strict installed source lint checks thirteen BASIC files: zero errors and four
inherited main-program help/pattern warnings. The changed helper/provider have
no new findings. The streamed consumer build retains runtime checks. Discarded
generated C/object intermediates are recorded before sealing; no source tree
copy or executable archive was made.

`realloc-overwrite-consumer-adoption.patch` changes the existing memory-size
provider, adds its focused input/CFG helper and updates the existing explanation.
Other allocation-size and managed-storage decisions remain with their existing
provider and match the parent. No compiler or reader grammar change is needed:
the required typed ABI, storage and CFG facts already exist. The inherited private
producer/current shared compiler boundary from the parent still applies.

Dedicated integration owns composition, combined source acceptance, promotion
and upstream inventory mappings. This packet does not claim those outcomes.

<!-- end of UPSTREAM-REALLOC-OVERWRITE-HANDOFF.md -->
