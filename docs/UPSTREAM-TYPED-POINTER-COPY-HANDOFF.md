# General typed pointer copies

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\typed-pointer-copy-work`.
Parent configured-return READY:
`AA4BA45467117562C8381CD985D10B2F7BD1B514CBDC92163685A9B72186EA70`.

FBL-PTR-045 now reviews selected native C memcpy calls whose original source
and destination arguments both point to pointer objects. The previous policy
required direct address-of source pointer slots and one target-pointer-width
copy. That restriction missed typed pointer parameters, deeper pointer levels,
record fields, array elements, offsets, selected pointer-returning functions,
explicit typed casts, dynamic counts and partial or zero byte counts.

The matcher reads original argument types before conversion to C void*.
Pointer depths of two or more establish the review predicate. It does not
need to guess the reached object or prove that a variable count transfers one
complete representation. The precise existing message remains unchanged
when direct storage and the exact pointer-width count do prove a complete
pointer-object copy. Other matched calls receive review advice that explicitly
withholds that claim. Argument effects are preserved; no rewrite is offered.

Ordinary object pointers, explicit Any Ptr type erasure, indirect call targets,
source procedure bodies and incompatible native prototypes remain excluded.
Call identity, fixed-formal and original-argument type records must be present.
Missing records refuse before publication, independently of whether the root
would otherwise report zero findings. Complete but incompatible arity is a
known exclusion. The first damaged-linkage test exposed a false clean result;
the corrected native identity guard now refuses it. The observed initial
summary is retained in INITIAL-LINKAGE-GAP01.json.

Two logical consumer changes:

- src/fb_linter_bitwise_pointer_cast.bi: typed argument predicate and identity gate.
- src/fb_linter.bas: updated rule explanation.

Patch: `typed-pointer-copy-consumer-adoption.patch`, SHA256
`14ECA785B0CA6764ADFDA9274836501B44368BF1BD10F9807DD665D002A71F71`.
The adoption receipt retains exact preimages and byte-exact replay. Compose
after the sealed configured-return parent and reconcile intervening shared
edits. This worker has not applied shared implementation changes.

Consumer: `C:\fblint\build\typed-pointer-copy-work\fb_linter.exe`
SHA256 `AEA92925B6B64E7DD7484BAA08CC1DA0E1CCE7C292FB494CB6C37E2F013321BB`.
Reused producer: `C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The runtime-checked streamed build passes with 820 source graph files,
878 actual includes and zero source drift. Nine existing regex link archives
were pinned without copying and reverified after the build. No compiler
rebuild, format, registry or default-rule membership change was needed.

All 35 focused checks pass: direct 4, scope 2, controls 11, workflows 10,
neighbors 4, native 1, project 2 and adoption 1. The direct fixture has 13 exact
sites on Win64/Win32 text models and a Linux stable-v1 binary model; the parent
reports one site on the exact same Win64 input. These are compiler-model
checks, not native Win32/Linux execution. Headers, macros, continuations,
unevaluated calls, source lookalikes and incompatible arity/types are checked.
Ten atomic refusals cover missing capabilities, original types/arguments,
linkage, call kind, fixed formals and stale source. Automatic export, workers,
ignore, no-semantic, suppression, stable fixes and three source encodings pass.
Two actual roots with jobs 1/2 retain three deduplicated findings. Exact parent
findings remain unchanged for the precise complete-copy case, the distinct
FBL-PTR-054 crosspointer-transmute policy and configured checked returns.

The native program safely copies a pointer to a Long containing 42 through
typed pointer parameters and a source-address function. It prints:

    TYPED_COPY_NATIVE 42 1

This proves the copied value and exactly one source-argument side effect.
Partial, zero and unproved-address cases are model-only and are not executed.

Strict installed source lint covers all 17 changed/fixture BASIC files:
zero errors and four inherited main-file warnings, identical by rule/message
to the parent. Generated consumer/fixture C and objects were removed,
freeing 112376352 bytes. One current consumer and one small native executable
remain. No source-tree or executable archives were created.

The official LLVM implementation, test and license are retained under upstream
with exact URLs/content hashes in upstream/PIN01.json. The source predicate is
the reference for accepting general typed pointer-to-pointer arguments:
[BitwisePointerCastCheck.cpp](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/bugprone/BitwisePointerCastCheck.cpp).
FreeBASIC has no std::bit_cast. Source-function memcpy contracts and arbitrary
wrapper recognition remain outside the native C API policy, and whole C++
equivalence is not claimed.

Dedicated integration owns shared composition, combined acceptance,
installation and official inventory decisions. Shared application 0,
combined/current-source acceptance 0, installed 0 and inventory credit 0.
Preserve peer reservations and sealed parents. The full campaign remains active.
