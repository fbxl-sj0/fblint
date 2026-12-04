# No-effect replacement handoff, 2026-10-15

Integration-owner acceptance, 2026-10-15: installed in qualified main-tree .233.
All 19 final combined cases, four policy controls, 23 Win64 runtime value checks
and five installed controls pass. Clippy no_effect_replace is mapped in both CSV
and durable generator; 615 targets remain open. See COMBINED-233-COMPLETION01.json.
The original private evidence below is historical; its module bytes are retained.

Owner: easy-target worker, thread 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Target: Clippy `no_effect_replace`. Proposed opt-in ID: FBL-STR-025.
Status: privately qualified and placed in normal folders. Not installed or mapped.
The shared compiler, catalog, dispatcher, inventory and version are unchanged.

The [Clippy implementation](https://raw.githubusercontent.com/rust-lang/rust-clippy/master/clippy_lints/src/methods/no_effect_replace.rs)
checks identical replacement arguments, including consumed return values. The
inventory's old discarded-result prerequisite is not an upstream requirement.
FreeBASIC's optional Replace has additional controls and must not inherit a
generic string-method implementation without checking those independently.

## Integration inputs and hooks

The four byte-identical qualified inputs are now in their normal folders:

- `src/fb_linter_no_effect_replace.bi`:
  `107C721E693801A8B8E56F1D8DD6B8F891CE90317CD5D43DEEAC96BACFBE650F`.
- `fixtures/test_no_effect_replace.bas`:
  `F6E075F2B396AEF7C476DEB786DBB11A33AC76E0C6C5E9B70AD9751BE8DF125C`.
- `fixtures/test_no_effect_replace_runtime.bas`:
  `3E27E9A54B532F52B65608E5058502ED268C616E1A6AEBED70E3296E75FC5FCE`.
- `audit-tools/qualify-no-effect-replace.py`:
  `70590403839913D9D17CB9FD31E3183C9BE1D5A205526CAB643A37D748D85E4A`.

Include the module after `fb_linter_default_call_rules.bi`. Dispatch
`FblintRunContextRule(RunNoEffectReplaceChecks, FilePath)` in the context pass.
Register FBL-STR-025 in the string family, severity info, explicit selection
only. The controller's private main supplies this exact integration surface.
The sole integration owner owns shared registration and inventory closure.

## Compiler and runtime facts

Require complete native ownership, procedure linkage, selected original argument
inputs and default-origin coverage. The actual selected callable must bind
`fb_StrReplace` or one of the eight `fb_TextReplace_s**` adapters, rtlib linkage,
the target's runtime calling convention, correctly typed ByRef text arguments,
native signed start/count parameters and a 32-bit signed comparison mode. It
must return String through the runtime descriptor-pointer ABI and have no
local body. A function name or a C alias with a different ABI proves nothing.
The local binding check intentionally does not weaken the shared C-only helper.
All nine byte-source signatures participate, including mixed wide/UTF-8 search
and replacement. Wide/UTF-8 source adapters can normalize or roundtrip the input
itself; their result is not declared byte-identical merely from equal patterns.

The selected start must equal one. Count must be proven nonnegative or minus
one, and comparison mode must equal binary zero or ASCII-text one. These are
independent proofs after the compiler's actual ABI conversions. Then content
identity follows from zero count, empty search, or equal search/replacement.
Text-mode equality additionally requires a known search containing no ASCII
letters. Otherwise matching changes case in the input. Count/sign-mask and
default arguments use native known-bit facts, not reconstructed source text.

Constants come from compiler payloads and target wchar facts. ZString-to-String
temporary conversion terminates at NUL, unlike dynamic CHR strings. The local
conversion query preserves this distinction instead of equating raw payloads.
Mixed Unicode constants must be ASCII-invariant before their bytes can be
compared to narrow constants. Equal native addresses additionally require the
same conversion domain, not a String descriptor reinterpreted as UString.
Unknown locale-dependent conversions remain unknown. For nonconstant binary
inputs, identical live descriptor storage can be proved from selected pure
native address trees, including byte offsets and index scales. Calls and other
effectful/unknown address nodes never establish equality merely by repeating.

Source hashes and native physical call/macro locations are checked before
atomic publication. Work is bounded to 32 million steps, keys to 4096 bytes,
recursion to 64 levels and staged findings to the existing 100000-site limit.

## Compatibility and qualification boundary

There is no automatic fix. Calling Replace can still allocate, set Err, consume
temporaries and evaluate arguments. The advice describes byte-content identity
under the proven controls, not a side-effect-free removable call. Runtime tests
check the shipped Win64 library, including Err clearing and case/NUL/suffix
counterexamples. Cross-target models do not prove native runtime execution.

## Passing focused evidence and next owner action

Candidate `fb_linter_no_effect_replace_candidate.exe`:
`895C56486E13C694DDAD4411398B7F1914082B7AD25604239A2A2900A3C02430`.
Producer `bin/fbc-semantic.exe` remains
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.
No compiler source or executable was rebuilt for this rule.

- `NO-EFFECT-REPLACE-QA03.json`:
  `C476670BA6B165F6B7AC788C3E67064689396875BE3FD327BF2366D895ED5579`.
- `NO-EFFECT-REPLACE-QA03-BUILD.json`:
  `18572B53BDB6ECD1ACB6338495B43BAFCEAA70674EE931662D1B61743A4BC49F`.

Nineteen actual CLI cases pass with fourteen independently accepted models and
23 shipped Win64 runtime checks. Baseline has 25 positive physical call sites.
Coverage includes all nine byte-source signatures, selected defaults, masked
nonnegative counts, invalid and unknown controls, text-case counterexamples,
descriptor/field/index/pointer identity, effectful-call negatives, embedded NUL,
mixed Unicode conversion, macros, jobs 1/4 exact parity, no fixes, compilerless
quiet, Windows/Linux/FreeBSD/DOS frontend facts, three BOM encodings, renaming,
#Line, suppression, included-file ownership, alias/arity negatives and atomic
capability/damaged-parent refusals. Successful semantic cases have zero
unavailable/skipped models and zero operational errors. Negative controls
explicitly require operational refusal and no partial findings.

The warning-enabled O0 private build has zero diagnostics and zero observed
source hash drift. Its immutable generated main/catalog are not qualification
of the current shared combined source head. QA01 and QA02 remain historical
receipts: Windows calling convention and real mixed-overload selection exposed
consumer omissions; neither is full acceptance. No unchanged product was
rebuilt merely to rerun tests. The three product builds contain actual changes.

Placement checked the live process scope first. Peer main-tree build PID 12644
was already in GCC after frontend emission. Main does not reference this new
module, and no whole-src semantic scan was active. The other observed linter
job targeted Midisoft, not this tree. No existing src file or build input was
changed, and no process was interrupted. All 48 focused pins match after exactly
four old-to-new path remaps. The three placed BASIC files pass installed static
lint with zero warnings. All owned generated probes and temporary qualification
directories were removed; the empty draft directory was removed, not archived.

Owner: register the module and explicit-selection ID, run this controller from
its audit-tools path against the actual combined candidate WITHOUT --draft or
--build, then use the existing paired release and installed smoke procedure.
No common reader/compiler prerequisite is pending for this target. The optional
header requires `C:/FreeBASIC/inc`; -prefix alone does not provide that root here.
After combined acceptance, update the Clippy row and durable override together,
correcting the old rationale's intrinsic/discarded-result assumptions. Inventory
and promotion authority remain with the sole integration owner.

The current audit count is 616 open after the owner's installed .232 batch;
this target has not been subtracted. No unrelated broad tests are required.

<!-- end of UPSTREAM-NO-EFFECT-REPLACE-HANDOFF.md -->
