<!--
Project: fb-linter native string contracts
File: UPSTREAM-C-BODY-BINDINGS-HANDOFF.md
Purpose: Hand off compiler-selected source-body exclusions for native API policies.
Responsibilities: Scope, exact identities, focused evidence and integration boundaries.
This file intentionally does NOT install tools or grant original-row inventory credit.
-->

# Selected C string body bindings, 2026-11-07

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\c-string-body-bindings-work`. The parent is the sealed
`pointer-subtraction-work/POINTER-SUBTRACTION-READY01.json`, SHA256
`95D9A27AD7EB515CD81765EBEB336D38BB4CD508F4867F3C0F94C9D4262070CA`.

FBL-API-029, FBL-STR-023, FBL-MEM-004 and FBL-STR-027 previously excluded an
exact selected source procedure, but a separate declaration could bind to
that same source body through its external object name. Such calls still
received the standard C library contract. Four concrete false positives are
null input, a procedure address used as string input, an alleged uninitialized
memcpy read and an alleged terminator-excluding length. The source definitions
in the counterexample do not implement those C library operations.

The new `fb_linter_c_body_bindings.bi` joins accepted P bodies to their unique
pre-load PH records. PH's emitted flag retains the actual backend decision:
a parsed unused private routine contributes no definition. The module's
count-complete selected-emission-names inventory supplies the actual names.
Object names preserve mangling and calling-convention decoration for GCC,
Clang, GAS and GAS64. LLVM's selected IR tokens also identify private functions
whose final object spelling is unavailable. The guard compares exact selected
names within one compilation unit; a shared alias spelling is insufficient.

The private reader checks capability availability, canonical counts, dense
observation ordinals, subject ownership, unique symbol/stage pairs, four-field
payloads, nested name escapes, state/name/reason agreement and bounded work.
Every P body needs exactly one PH record. Every emitted body and selected call
needs the relevant selected name. GCC/Clang builtin contracts require both
the explicit backend-intrinsic observation and the exact selected builtin
token. Unavailable names otherwise refuse the policy. Unevaluated calls do
not acquire an unnecessary native-binding requirement. The rule owns adaptive
hash indexes scoped to the accepted model epoch and module; no writable cache
is shared across roots or workers.

The guard runs after reachability in both native-string call collectors.
The original fixed-storage, type, effect and provenance proofs remain in
place. No compiler, semantic wire format, common reader, registry, default
membership or automatic rewrite changes are required.

The runtime-checked consumer SHA256 is
`BFE36721ECCC29DDF74F8D678730D0E23F20C241455F005C8759D1DC469785D1`.
Reused producer `unused-procedures-work/compiler/fbc-procedure-contexts.exe`
SHA256 is `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The streamed build took 100.012 seconds with zero diagnostics or input drift,
822 source-graph inputs and 880 actual includes. Existing regex archives are
pinned in place and reverified after the build.

All 83 focused checks pass:

- 51 direct checks cover six source-binding variants on Win64, Win32 and
  Linux; text and stable-v1 binary models; Clang, LLVM, GAS and GAS64; and
  wide wcslen/wmemchr imports and source bodies.
- Five scope checks cover actual executable-root export, compiler builtins
  and unevaluated calls.
- Eleven damaged-fact checks refuse atomically, including independent
  terminator-policy coverage. Missing counts, names, phases and capability,
  incomplete inventories, invalid ordinals, repeated symbol/stage pairs,
  contradictory states, unknown stages and invalid nested escapes are covered.
- Fourteen workflow/native/neighbor checks cover automatic export, jobs 2,
  unchanged fixes, no-semantics mode, line suppression, two actual roots at
  jobs 1/2, one native run and three exact adjacent-policy comparisons.
- Two further LLVM checks prove Win32 stdcall/cdecl separation and Win64's
  shared calling-convention identity.

Eighteen parent baseline models each retain the original four findings. The
new consumer excludes matching emitted bodies, preserves unused private
declarations, preserves C++ mangling distinctions and respects Win32 decorated
names. Real imports still produce the expected findings. No source body in one
root suppresses another root's imports. A harmless custom alias links a foreign
declaration to its separately named source definition and prints
`C_BODY_BINDING_NATIVE 1 42`, proving the native binding mechanism. Standard C
function replacement fixtures are compiler-model evidence only.

Strict installed lint covers all 19 owned/fixture BASIC files: zero errors and
four inherited main-file advisories identical by rule and message to the parent.
`C-BODY-BINDINGS-ADOPTION-LINT01.json` records exact preimages and successful
`git apply --check` plus byte-exact patch replay. The three logical changes are
the new helper, `fb_linter_c_string_rules.bi` and
`fb_linter_not_null_terminated.bi`; the main include ancestor is byte-identical.
Use `c-body-bindings-consumer-adoption.patch` after the exact parent, reconciling
any shared preimage differences through dedicated integration.

`C-BODY-BINDINGS-READY01.json` pins the final graph, tools, receipts and sources.
`INTERMEDIATE-CLEANUP01.json` records generated C/object removal. One current
consumer and a small native checker remain; no compiler, tree or executable
archives were created. The earlier small BODY-BINDINGS-PROBE01 discovery
receipt is historical and is not counted as current acceptance.

This change proves compilation-unit source-body bindings. Arbitrary linker or
runtime interposition, separately compiled definitions, custom library profiles,
general memory effects and whole-upstream equivalence remain open. Shared
application, combined/current-source acceptance, installation and original-row
inventory credit are zero. Dedicated integration owns those actions. The full
medium-rule campaign remains active; no unrelated broad suite was repeated.

<!-- end of UPSTREAM-C-BODY-BINDINGS-HANDOFF.md -->
