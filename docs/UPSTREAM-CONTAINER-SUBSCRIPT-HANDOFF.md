# Configured container subscript implementation

Medium worker: 01a11122-c112-7b00-9ebe-3a57f9e92562. This is a private
continuation of clang-tidy `readability-simplify-subscript-expr` in
`C:\fblint\build\simplify-container-subscript-work`. Shared composition,
inventory credit, compiler/reader interface acceptance and installation belong
to the dedicated integration task. Neither patch has been applied.

The parent is the sealed `simplify-array-subscript-work/ARRAY-SUBSCRIPT-READY01.json`,
SHA256 `07A2C7BC0AFA7B1EC0E8F8FCB19B63C676E6009271D8BAF8DB77A9BA30A1B08F`.
Its native string and array packets remain unchanged. The original LLVM source,
tests, documentation and license are retained by the string parent at revision
`6097412457a14310a3ca58e9f9e009e253643472`; no additional download was needed.

## Rule and explicit library contract

`FBL-ARR-019` is explicit informational advice. It is disabled by an empty
contract list, which is the default. Example:

```text
--select FBL-ARR-019 --data-subscript-equivalent-types "MyLibrary.Buffer;MyLibrary.OtherBuffer"
```

The corresponding configuration key is `data-subscript-equivalent-types`, a
quoted list of exact canonical qualified type names. Matching is case
insensitive; an unqualified name does not match every namespace or derived type.

Configuring a type asserts its library contract: its zero-argument `Data()`
method and direct indexing describe the same storage, origin, lifetime and
observable API behavior for the intended valid indexes. The linter cannot infer
that contract from a class or method name. It checks the selected getter symbol,
actual original pointer/index expressions and the compiler's hypothetical
replacement binding before giving advice. There is no automatic rewrite.

The replacement must be accessible, accept a compatible receiver and return
the same qualified element type ByRef. Its ByVal integer index conversion must
either use the same native signed width or preserve the same value over the
proved input domain. Pointer parameters are excluded even when their primitive
name and storage width resemble an integer. Stable field, pointer-member and
array receivers are covered. Temporary object results and opaque/effectful
receiver or index inputs remain quiet. No equivalence of ByVal/proxy results is
claimed by this reference-container contract.

## Compiler additions and repair

The compiler records the receiver's source type before inherited-owner and ABI
lowering can hide its identity or qualification. At a pointer-getter subscript,
the real overload scorer runs in silent probe mode. It reports selection,
ambiguity, absence, access, parameter type/mode, declared result qualification,
ByRef result and receiver compatibility. It constructs no replacement call.

`subscript-replacement-inputs` announces the additive version-1 K payloads.
Per-module `subscript-replacement-count:<module>` receipts make omitted facts
detectable. The consumer validates the declarations, counts and corresponding
pointer-index relationships before atomic publication. No reader relaxation or
replacement overload resolver was introduced.

This work also exposed an actual compiler bug: the implicit inherited-method
owner cast discarded `Const`. A const derived object could invoke a mutable
base method. The repair preserves the source object's const mask. The old
producer accepts the focused invalid program; the candidate rejects it with
error 276. Mutable receivers and inherited const methods remain accepted.
Two standalone compiler regression tests are included in the current-source
adoption patch.

Five compiler objects were rebuilt on the exact retained C66 graph. Recompiling
their original source paths reproduces the parent after normalizing only the PE
timestamp and checksum. The private producer is independently qualified; the
current canonical compiler has not been built by this worker.

## Evidence and adoption

- `CONTAINER-NATIVE01.json`: 12 target-model analyses, 82 exact advice sites
  across Win64, Win32 and Linux, online binary compiler demand, and 2816 actual
  Windows comparisons of address identity, values, writes and conversions.
- `CONTAINER-REPLACEMENT01.json`: 75 replacement observations, identical code
  and diagnostics for valid canaries, actual syntax failures and the const-owner
  regression on all three targets. Its 33 checks distinguish model acceptance
  from runtime-only evidence.
- `CONTAINER-CONTROLS01.json`: 31 configuration, malformed/missing-fact,
  capability, suppression, encoding, include and changed-source controls.
- `CONTAINER-NEIGHBOR01.json`: all 21 array and 14 string neighbor findings are
  preserved. `CONTAINER-LINT01.json` records zero diagnostics on 34 BASIC inputs.
- `CONTAINER-ADOPTION01.json`: the eleven-file consumer patch applies to its
  captured parent and reproduces the generated registry exactly.
- `COMPILER-ADOPTION01.json`: the nine-file compiler patch passes read-only
  `git apply --check` against its pinned current canonical source. Two nearby
  include/access/capability context changes were preserved during rebasing.

Consumer patch: `simplify-container-subscript-adoption.patch`.
Current compiler patch: `compiler-current-adoption.patch`.
Review postimages: `compiler-adoption/`.
The exact qualified compiler delta is also retained in
`compiler/subscript-replacement.patch` with its build recipe and source pins.

The independent executable counterexample `probe.bas` also reproduces an
existing C66 parent model rejection, `original logical operand storage`.
Both parent and candidate reject that model; native execution passes. It is not
counted as an accepted model or as a new regression. Integration must replay the
combined current compiler/reader and resolve any remaining current-tree gap
before promotion. No whole-compiler corpus or combined release claim is made.

The packet is sealed by `CONTAINER-SUBSCRIPT-READY01.json`. Original upstream-row
closure and global migration completion remain unclaimed.

End of UPSTREAM-CONTAINER-SUBSCRIPT-HANDOFF.md.
