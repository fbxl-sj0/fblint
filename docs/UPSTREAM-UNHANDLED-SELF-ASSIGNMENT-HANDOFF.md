# FBL-ASSIGN-008 unhandled-self-assignment handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-UNHANDLED-SELF-ASSIGNMENT-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
clang-tidy `bugprone-unhandled-self-assignment` and its `cert-oop54-cpp`
alias.

Responsibilities: Record upstream semantics, the FreeBASIC boundary, exact
inputs, focused results and the remaining integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rules

The implementation is pinned to LLVM revision
`14f8ac90350a8a1c5238beb24e4e6286d560a250` and these authoritative inputs:

- [bugprone-unhandled-self-assignment documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/unhandled-self-assignment.html)
- [pinned checker source](https://github.com/llvm/llvm-project/blob/14f8ac90350a8a1c5238beb24e4e6286d560a250/clang-tools-extra/clang-tidy/bugprone/UnhandledSelfAssignmentCheck.cpp)
- [pinned checker declaration](https://github.com/llvm/llvm-project/blob/14f8ac90350a8a1c5238beb24e4e6286d560a250/clang-tools-extra/clang-tidy/bugprone/UnhandledSelfAssignmentCheck.h)
- [CERT OOP54-CPP alias documentation](https://clang.llvm.org/extra/clang-tidy/checks/cert/oop54-cpp.html)

LLVM examines user-defined copy-assignment definitions and suppresses a
warning when it recognizes a comparison with `this`, a copy construction, a
copy-and-swap form or a nested assignment of the same class. Its normal
configuration warns only when the class directly contains a pointer, C array
or recognized smart pointer. The CERT alias disables that field filter.

FreeBASIC has neither a distinct move-assignment operator nor a portable
native smart-pointer type. The implementation therefore does not invent
either exemption. It also tightens the suppression boundary: an identity
comparison must control the assignment body or exit the self-assignment path,
and a copy-and-swap proof must cover every direct field.

## FreeBASIC boundary

The proposed explicit-only warning is `FBL-ASSIGN-008`, category `assign`.

`fb_linter_unhandled_self_assignment.bi` uses accepted schema-27 facts. It:

- selects only a compiler-identified `Operator Let` whose owning UDT has one
  explicit ByRef source parameter of the same UDT type;
- accepts only the compiler's `CopyAssignmentId` or
  `ConstCopyAssignmentId` identity;
- binds the receiver, source parameter, source origins and finalized direct
  field order through compiler facts rather than source spelling;
- treats a direct pointer field or fixed non-runtime array field as
  suspicious in the normal bugprone scope;
- expands to every direct field when its `AllFields` argument is nonzero,
  which supplies the `cert-oop54-cpp` scope;
- proves a safe whole-body guard only when `@This <> @Other` controls the
  assignment work;
- proves a safe early exit only when `@This = @Other` controls an
  `Exit Operator` path;
- proves copy-and-swap only when an owner copy constructor initializes a
  local from the exact source and an exact three-assignment swap covers every
  direct field without unrelated direct statements;
- stages findings and publishes them only after the complete rule succeeds;
- applies bounded work and traversal-depth limits.

Merely evaluating an identity comparison does not suppress the rule. Neither
a comparison against another local object, a copy without a complete swap,
nor a swap without the required source copy proves safety. Nested UDT pointer
members and runtime arrays do not enter the normal suspicious-field scope
because the upstream predicate examines direct fields. They do enter the
broader all-field scope.

The consumer requires `aggregate-field-order`, `if-condition-inputs`,
`procedure-exit-inputs` and `procedure-typing-inputs`, and calls
`Schema27ValidateAggregateFields()`. The B73 compiler model already exposes
all required facts. No compiler change is needed.

## Frozen private inputs

The work is contained in `build/unhandled-self-assignment-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_unhandled_self_assignment.bi` | `A026591F6B99A66048B403660C645EDF607D546F3E80D359AB9A358645ECAE83` |
| `compile_unhandled_self_assignment.bas` | `19BECC77C8656BED219EE8C38832A6B130150D08E122F19984B69C54E816D995` |
| `unhandled_self_assignment_probe.bas` | `500D24F3C0D39571A5C453888752F20B26ACBD397BEEA82B9AD5B70B85DF8A02` |
| `unhandled_self_assignment_probe.fbcsem` | `F72F0ABED2352FE0453B004F0F4E590A03CEE50071E6FC9CD1F01DFAE3369E61` |
| `unhandled_self_assignment_probe.fbcdia` | `2AC97E65DA172CB2FC754484FC5FFE98E816E147028FA598033E4329AA22FEFA` |
| `qualify_unhandled_self_assignment.py` | `63F2F7EB87C716E906C773A5A8B25D548BD8277010F2AAC2EC2FF87E37B9DB30` |
| `qualify_unhandled_self_assignment_malformed.py` | `78425FEB6E93DE1B4EB6D22999D661F8880A94F33E5E9041A4961303D8BA8622` |
| `qualify_unhandled_self_assignment_private.py` | `6DA86223B18911F066872EE61A810B47962700E118E63C9A4BB36A8ED418E0CF` |
| `qualify_unhandled_self_assignment_live.py` | `A119C2FF9039C34AC12F5C65874EBC845E67869332B330B5E42352CAB33B58B4` |

The focused receipts are also frozen:

| Receipt | SHA-256 |
| --- | --- |
| `UNHANDLED-SELF-ASSIGNMENT-PREDICATE01.json` | `B67707DFE4E64CF6BC1C7B0E6E130F06C192CFE7A1D09B902761028E8DA3108A` |
| `UNHANDLED-SELF-ASSIGNMENT-MALFORMED01.json` | `5E75E8F789674696111F3C2C405FEB8D9C29C43BBE259D58A6F6752C33AFE198` |
| `UNHANDLED-SELF-ASSIGNMENT-PRIVATE01.json` | `2C2853EE3F82BE87DA9C96E8D028E44453716B90FC3B9AFD3C50F68DD938E0ED` |

The compiler was
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`UNHANDLED-SELF-ASSIGNMENT-PREDICATE01.json` records six exact normal-scope
findings:

- line 35, `BadOwned`;
- line 98, `ArrayOwned`;
- line 128, `ComparedOwned`;
- line 149, `CopyOnlyOwned`;
- line 165, `SwapOnlyOwned`;
- line 175, `WrongGuardOwned`.

The broader all-field scope adds line 89 `ScalarOnly`, line 196
`NestedOwned` and line 205 `DynamicArrayOwned`. The safe controls are
`GuardedOwned` with a whole-body inequality guard, `SwappedOwned` with a
complete copy-and-swap and `ExitGuardOwned` with an equality-controlled
`Exit Operator`.

`UNHANDLED-SELF-ASSIGNMENT-MALFORMED01.json` records eight fail-closed
mutations: missing completion, missing aggregate-field-order capability,
wrong field count, a source changed from ByRef, a guard using the wrong
operand, a missing procedure-exit input, a missing copy-constructor relation
and a broken swap temporary.

`UNHANDLED-SELF-ASSIGNMENT-PRIVATE01.json` records a zero-exit narrow consumer
compile, byte-for-byte model and diagnostics reproduction, the independent
normal/all-field predicate, all eight damaged-contract refusals, clean
source-only lint of the consumer, harness and fixture, unchanged shared
binaries and removal of temporary outputs.

Model reproduction must retain the basename
`unhandled_self_assignment_probe.c`. The compiler derives a module-level
constructor alias from that basename, so a generic output name is not
byte-identical even when the source and compiler are unchanged.

The installed linter currently rejects `FBL-ASSIGN-008` as unknown. The live
gate therefore remains properly pending on the dedicated integration
candidate. No shared source, compiler source, catalog, version, inventory,
build input or installed image was changed.

## Dedicated integration steps

The integration task is the sole owner of these actions:

1. Recheck the frozen hashes before copying the consumer to
   `src/fb_linter_unhandled_self_assignment.bi`.
2. Include the consumer only after semantic contracts and aggregate field
   facts are available, then call `RunUnhandledSelfAssignmentChecks` after a
   semantic model is accepted.
3. Register `FBL-ASSIGN-008` as an explicit-only `assign` warning. Its
   explanation must name both `bugprone-unhandled-self-assignment` and
   `cert-oop54-cpp`, describe the two field scopes and avoid promising an
   automatic rewrite.
4. Add `Options.UnhandledSelfAssignmentWarnOnlyIfSuspiciousField As Integer`
   with a default of `-1`. Parse, document and report the effective setting
   `unhandled-self-assignment-warn-only-if-suspicious-field`. Invoke the
   consumer with `AllFields =
   (Options.UnhandledSelfAssignmentWarnOnlyIfSuspiciousField = 0)`.
5. Map `bugprone-unhandled-self-assignment` to `FBL-ASSIGN-008` in
   `audit-migration-mappings.csv`. Map `cert-oop54-cpp` to the same rule and
   replace its older partial `FBL-ASSIGN-005` mapping. Record that CERT scope
   requires the false configuration value above.
6. Build the combined candidate without changing the shared compiler or
   other worker handoffs.
7. Run `qualify_unhandled_self_assignment_live.py` against that candidate
   with B73 and `C:\Nextcloud\games\FreeBASIC_packages\fbc\inc`. It checks
   six normal-scope and nine all-field findings, all quiet controls, jobs 1
   and 4 identity, explicit-only activation, no-semantic quiet and both
   upstream identities in the explanation.
8. Reconcile the inventory and authoritative count only after combined and
   installed acceptance pass.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records an accepted result.

<!-- end of UPSTREAM-UNHANDLED-SELF-ASSIGNMENT-HANDOFF.md -->
