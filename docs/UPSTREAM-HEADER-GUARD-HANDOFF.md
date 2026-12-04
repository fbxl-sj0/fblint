# LLVM header guard policy

Status: ready for dedicated integration.
`build/header-guard-work/GUARD-READY01.json` is the acceptance manifest. Earlier
images and receipts do not replace its exact pair or earn inventory credit.

The easy worker owns clang-tidy `llvm-header-guard`, proposed explicit-only
`FBL-INC-020`, category `header-guard-policy`. All implementation and staging
are under `C:/fblint/build/header-guard-work`. Shared compiler, readers, main,
catalogue, inventory, build helpers and installed tools are unchanged.
Dedicated integration owns adoption, combined/installed qualification and credit.

## Reference and FreeBASIC behavior

The original LLVM checker, common guard checker, unit tests, documentation and
license are pinned at revision `88239f3ebc48fcf1324e3ae39352c462f8e69e96` in
`reference-pins.json`. In particular, the
[LLVM naming checker](https://github.com/llvm/llvm-project/blob/88239f3ebc48fcf1324e3ae39352c462f8e69e96/clang-tools-extra/clang-tidy/llvm/HeaderGuardCheck.cpp),
[common guard checker](https://github.com/llvm/llvm-project/blob/88239f3ebc48fcf1324e3ae39352c462f8e69e96/clang-tools-extra/clang-tidy/utils/HeaderGuard.cpp) and
[original tests](https://github.com/llvm/llvm-project/blob/88239f3ebc48fcf1324e3ae39352c462f8e69e96/clang-tools-extra/unittests/clang-tidy/LLVMModuleTest.cpp)
define the reference behavior. The linter reimplements the policy over native
FreeBASIC observations, not C++ syntax or a filename fixture pattern.

The policy checks these independent claims:

- A conventional whole-file `#Ifndef` / `#Define` guard is actually selected.
  Compiler PPB/PPT/PPD/PPE/ML identities prove the test, definition, branch and
  closing directive. Verified source gaps establish the physical layout, not
  condition evaluation or symbol recognition from a source-line approximation.
- A persistent guard encloses the file. Outside code/directives, alternatives,
  conditional definitions and an actual guard undefinition receive layout
  advice. Nested unrelated conditions inside the guarded body remain valid.
- Both written name spellings follow the physical path convention. The name
  at an ML range's start is read independently of its parameters/replacement
  body. Function-like and numeric-valued markers are valid guards too.
- An existing closing comment names the guard. An absent comment is allowed,
  as in LLVM's default check. Apostrophe, compiler-recognized REM and balanced
  block comments are supported. Internal newlines are not silently erased.

LLVM's ordered `include/`, `tools/clang/`, `llvm-project/`, `llvm/`, `clang`
and `flang` conventions are retained. Dot segments are removed lexically,
without resolving symlinks. The naming spelling retains case until the final
uppercase conversion. Remaining bytes invalid in BASIC identifiers become
underscores; leading underscores are removed and a leading digit gains `FB_`.
Names longer than FBC's 128-character limit use a 63-character prefix, one
underscore and the full uppercase SHA-256 of the unshortened identity.

`--header-guard-root <directory>` restricts the policy to a host directory and
derives names relative to it. This is useful for checkout-independent naming
outside an LLVM-style tree. Relative roots use the invocation working directory,
like compiler include paths; they are not relative to the config file. Root
matching is host-sensitive, not selected-target-sensitive. Ordinary directory
trailing separators are normalized before `fbGetAttr` validation on Windows.
`--header-guard-extensions <suffixes>` defaults to `bi;inc`; an empty suffix
selects extensionless files. These suffixes control missing-guard advice.
Existing recognized guards are checked in other user files too, like LLVM.
Both settings have matching config keys and `--show-settings` output.

Native once protection is a valid alternative to adding a guard. Crucially,
the existing once receipt includes caller `#Include Once` and compiler
preincludes, not only `#Pragma Once`. A proved existing whole-file guard still
receives naming checks under caller once protection. A pragma-once header's
unrelated feature condition is not invented into a header guard. Inactive
bodies are not reconstructed from source. A legacy comment metacommand in a
required boundary gap refuses rather than silently treating it as trivia.
`#If Not Defined(...)` remains a different layout, not proof of the preferred
`#Ifndef/#Define` convention. The advice does not claim that such code is
unprotected or invalid BASIC.

This is an optional naming/layout policy, disabled by default and without an
automatic fix. Renaming a macro can change external preprocessing contracts;
inserting a guard can break deliberate multi-pass includes. Neither is safe
merely because a preferred name was computed. Existing include heuristic IDs
were neither replaced nor reserved by this work.

## Additive compiler prerequisite

`guard-compiler/counted-preprocessor-events.patch` adds one observation-only
counter vector in `semantic-model.bas` on the exact installed `4B11C854`
object graph. One object was recompiled with the matching frozen primitive
header. That header is build scaffolding, not an adoption replacement.
Ordinary compiler/runtime sources and shared objects are unchanged.

Full models advertise `counted-preprocessor-events = available`. Bindings and
expression-only exports advertise it unavailable. One global-namespace K
receipt per committed module has this contract:

```text
K symbol GLOBAL preprocessor-event-counts:MODULE PPB<TAB>PPD<TAB>PPE<TAB>PPT<TAB>ML
```

The payload contains five unsigned decimal counts, escaped as a single wire
field. Counts increment only after a successful native observation append and
reset per serial module. Existing detail limits bound every counter. There are
no source pointers or parser decisions in this state. The consumer validates
capability, owner, module, cardinality, every count and duplicate receipts before
publishing any finding. Quiet events are included: erasing a quiet ML and its
LOC remains independently model-valid but fails this family at count closure.
Old producers and reduced contracts refuse atomically; no source-only fallback
tries to recreate missing compiler facts. An ignored new rule remains compatible
with the old producer. The installed linter accepts the additive new producer.

## Adoption and qualification boundary

The final private consumer is `9AAD0D26557BA78DDDD789BDB75D71C32E43CC2E7A0FB438E9AAFB39519C41AB`.
The private producer is `5509E113A439EEFB0F467CDD1FF00B5689403703B8840283A846B3F38485590E`.
Raw policy source is `2F3D6CFA87872B6427B86196AA6A7106BF67D984702607A62EF69A64679520C7`.
The production linter delta is `057F1E1547959B8EEDA5BBA2E9B9EDFAAA6B39912E0B19AE4ADA996F8EA6E822`;
the compiler delta is `F64D797CAB4A6B3E3250DCF468B6874F4917CACC4AB6CBA01A5B31C47FCD674F`.

All 107 focused controls pass. Their durable receipts are:

| Receipt | Controls | Scope |
| --- | ---: | --- |
| `GUARD-QA05.json` | 29 | 15 exact sites, three targets, text/binary, jobs1/4, five BOMs, healthy rewrite and atomic refusals |
| `GUARD-PROTOCOLS05.json` | 33 | Physical remaps/caller conditions, inactive body, suppressions, nonwriting fix, config/suffixes, original path cases, long names, real two-root jobs and stale source |
| `GUARD-BOUNDARIES03.json` | 14 | Installed-consumer compatibility, existing-operator parity/coexistence, macro/preinclude origins, once semantics and portable-root controls |
| `GUARD-PRODUCER01.json` | 21 | Unchanged GCC emission on three targets, Win64 GAS64 modes and an actual serial-module counter reset |
| `GUARD-CONSUMER-FRONTENDS01.json` | 2 | Actual Linux and Win32 linter frontend/emission checks |
| `GUARD-ADOPTION03.json` | 4 | Exact compiled explanation, clean normalized main/policy lint and both adoption dry-runs |
| `GUARD-FREEZE03.json` | 4 | Zero build/source drift, all 487 BASIC pins, exact 697-ID catalogue and source/adoption checks |

The two cross-source-condition compiler failures are expected refusals, not
valid-program detections. Both installed and private compilers reject the same
construct before lint. The independently accepted quiet-event erasure is a
separate real count-closure refusal. No failed early case is counted as a pass.
All five adopted BASIC files lint at zero errors/warnings/info. The qualified
raw source has two reviewed presentation advisories: its unwrapped explanation
and the CLI-error FBL012 false positive, both normalized in the adoption delta.

The image-build delta is `header-guard-policy.patch`. Production adoption uses
`header-guard-policy-adoption.patch`, which has only two presentation changes
relative to qualified code: wrapping the long explanation without changing its
compiled text, and a reasoned one-line FBL012 suppression on a fatal CLI option
error. That message is not debug output and must remain visible. The production
main/policy are independently strict-linted after normalization. Other changed
BASIC files and the compiler overlay are checked separately.

The private include router preserves original include order and routes nested
parents to the private contract/catalogue copies. Its absolute routes are build
scaffolding, not production replacement files. All BASIC inputs are pinned at
the actual source-read boundary; final source pins must reverify unchanged.

Earlier build/QA receipts are historical, not final acceptance. Initial controls
exposed incorrect assumptions about MD flags, whole definition ranges, once
origins and trailing-slash attributes; the final product addresses these.
The GAS64 consumer build experiment failed in the assembler and is not used for
acceptance. Its generated assembly was automatically removed by the SDK.
The consumer remains on the established GCC build path. Producer GAS64 emission
parity is a separate successful check, not a claim about that failed consumer.

Linux and Win32 consumer checks are frontend/emission evidence, not native
runtime claims. Subject-model controls cover Linux, Win32 and Win64. Broader
combined/installed acceptance remains dedicated integration's responsibility.
The public inventory remains 310 deferred and 276 partial, 586 open. No private
inventory closure or percentage-of-goal claim is made by this packet.

One private intermediate object, 272,466 bytes, was removed after its hash was
saved in `GUARD-CLEANUP01.json`. Sources, commands and rebuild metadata remain.
The final packet retains one linter and one necessary producer, with no generated
C/ASM/objects. No superseded executable archive was kept.

Next owner action: compose the additive producer observation with the pending
compiler changes, adopt the normalized linter delta, update generated metadata
and the durable inventory override, then run the dedicated combined/installed
acceptance. Only that acceptance should map `llvm-header-guard` to FBL-INC-020.
The worker reservation is released; earlier ready packets remain frozen.

<!-- end of UPSTREAM-HEADER-GUARD-HANDOFF.md -->
