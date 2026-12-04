# Darwin spinlock API policy

Status: privately qualified, pending combined and installed acceptance.
Target: clang-tidy `darwin-avoid-spinlock`; proposed explicit-only
`FBL-THREAD-003`. This offers one new target. Official inventory remains
586 open, comprising 310 deferred and 276 partial.

## Adoption

Work: `C:\fblint\build\darwin-spinlock-work`.

- Consumer: `fb_linter_darwin_spinlock.exe`, SHA-256
  `F167BB0B951562A2D927FEB1940A688389B2D78413D05E628235975E0FB7F96C`.
- Reused combined producer: `build/misnamed-getter-work/fbc-member-expressions.exe`,
  SHA-256 `DAF6F6B40755A8B05AD6CA63817C096D726B3A21EF9ACA7A15ADD9225AA0DFA2`.
- Policy: `fb_linter_darwin_spinlock.bi`, SHA-256
  `E753E01A54B7C8EABB08A1857CC59C55109CEC68D46C23051EC9BABD1EA5FAC2`.
- Own-after-similar-names adoption: `darwin-spinlock-policy.patch`, SHA-256
  `87F70F8B35670C7EF8F8AE1D198938F1B85C067AC3DC64AE3ACF8F009B7C5F2A`.
- Combined consumer adoption: `darwin-spinlock-combined.patch`, SHA-256
  `F790B54FEFFFA7978CC3411F17B67B5FC79E31B27E86421FCFC8B0D06DD49DB0`.

Only BUILD02 is accepted. Its 501 BASIC build inputs were stable at the
frontend boundary, with zero compiler diagnostics. BUILD01 and early failing
QA/protocol receipts remain historical. The combined consumer has 702 unique
IDs and retains the qualified include, getter and similar-name policies.
No compiler rebuild, compiler copy or new observation capability was needed.

Review the new policy and narrow main/catalogue/constant-retention hooks,
qualify the actual combined and installed pair, then update only this target
and its durable inventory override. Both adoption paths pass nonmutating checks.
Shared compiler/readers/main/catalogue/inventory/build/install and installed
images remain unchanged and integration-owned. Earlier packets stay frozen.

## API identity and reporting

The policy reviews actual direct, bodyless C calls to `OSSpinLockLock`,
`OSSpinLockTry` and `OSSpinLockUnlock` in native Darwin models. It checks the
resolved external alias, calling convention and compatible native signature:
one address of signed 32-bit lock storage, void lock/unlock results and the
one-byte Boolean try result. Both ByVal pointer and ByRef scalar declarations
are supported, including typedef aliases and target-sized Integer only where
it is really 32 bits. BASIC procedure names may be renamed, namespace-qualified
or differently cased. The C linkage name remains case sensitive.

Local implementations, C++ linkage, unrelated C aliases, indirect calls,
incompatible signatures, uncalled declarations, address-taking, comments,
inactive code and non-Darwin targets stay quiet. This is a deprecated API review,
not proof of lock ownership, shared-state safety or an actual runtime deadlock.

The existing native-call index distinguishes real calls from names. SUB calls
have no result-expression receipt, so their exact source-binding links are
used rather than nearby expressions. Generated invocations use counted exact
macro-reference identities and the real introducing invocation. Quiet native
contracts, source files and included declarations are verified before atomic
publication. Missing linkage, formals, types, source associations, capabilities,
reduced bundles and stale inputs refuse without partial findings. Erasing a
macro link still refuses after its count is repaired.

Each API receives its corresponding `os_unfair_lock` operation as review advice,
with deployment-availability, storage and lifetime cautions. Higher-level
pthread or dispatch synchronization can be appropriate. No automatic rename,
lock-layout cast or synchronization rewrite is offered.

The original matcher, Objective-C fixture and LLVM license are pinned at LLVM
revision `372a4c35991023298bbb35d3371f9010656fa176`. Apple's unmodified
`OSSpinLockDeprecated.h` and license are independently revision/hash pinned in
`reference/reference.json`. The original LLVM fixture uses `OSSpinlock...`
spellings and a void try declaration. This FreeBASIC adaptation deliberately
uses the actual Apple C spellings and Boolean try contract, not those fixture
approximations. No Apple implementation code is copied into the linter.

The native Q target, not the generic analysis-profile label, controls eligibility.
The existing `--target` menu has no Darwin label. Use the existing explicit
`--compiler-target darwin` or `--compiler-target darwin-x86` with
`--select FBL-THREAD-003` and the qualified compiler. Do not pass an unsupported
`--target darwin`. This packet does not change unrelated platform policies.

## Qualification and limits

All 44 focused controls pass on consumerF167BB0B/producerDAF6F6B4:

- `SPINLOCK-QA01.json`: 23 native API, ABI, target, nonwriting and atomic-refusal
  controls, including namespaces, macros, two calls in one physical line,
  separate included declarations, local bodies and incompatible signatures.
- `SPINLOCK-PROTOCOLS01.json`: 17 controls covering six source encodings,
  source-case/C-alias distinctions, narrow suppression, binary transport,
  default-off behavior, native-target authority, Darwin x86/x86-64 and Integer
  pointee widths, combined-policy coexistence and two real root lanes.
- `SPINLOCK-SOURCE01.json` and `SPINLOCK-FIXTURES01.json`: two scoped installed-
  linter controls. All 21 product and 18 fixture files have zero errors,
  warnings and information findings.
- `SPINLOCK-ADOPTION01.json`: two nonmutating source-adoption contexts.

Both jobs1/4 live lanes accept two models with zero operational errors and
identical ordered findings. The second root contains no selected API, checking
that findings do not leak between roots. Win32/Win64/Linux models remain quiet;
Darwin compiler targets are model/code-generation evidence, not native Darwin
execution. This packet does not qualify the entire compiler or other projects.

The first consumer correctly handled API calls but silently skipped a deleted
linkage receipt. BUILD02 closes that measured gap and explicitly checks required
signature receipts too. An initial protocol expected column35 rather than the
actual column33; that expectation is corrected. Failed attempts are retained,
not represented as accepted results. All final functional receipts use BUILD02.

`SPINLOCK-STORAGE01.json` records bounded cleanup after an exact, durable
pre-deletion plan and source/tool/receipt checks. Source, models, references,
licenses, receipts and one consumer remain. Disposable adoption contexts and
lane caches are removed; generated C/ASM/objects do not remain. There is no
private producer copy. No heuristic-backed ID conversion or unrelated broad
test occurred.

<!-- end of UPSTREAM-DARWIN-SPINLOCK-HANDOFF.md -->
