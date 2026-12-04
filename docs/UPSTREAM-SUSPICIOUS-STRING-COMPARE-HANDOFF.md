# Suspicious comparison-result semantic contribution

Owner: medium worker `01a11122-c112-7b00-9ebe-3a57f9e92562`.
Private root: `C:\fblint\build\suspicious-string-compare-work`.
Target: clang-tidy `bugprone-suspicious-string-compare`, `FBL-STR-039`.
Parent: configured comparison packet `COMPARE-CONTRACT-READY01.json`,
SHA256 `4B09BA9356A179814B55693A3AAC6A7AE180D41919544D2388FE749E9F0A0F38`.

The inventory's current exclusion applies to normalized FreeBASIC StrComp;
it does not account for imported C comparison APIs. This implementation uses
actual selected bindings, external aliases, complete procedure bodies, parameter
roles, target wchar/size widths and calling conventions. It covers all 44 names
in the pinned upstream checker, plus `_strcmpi` and the four concrete Win32
lstrcmp/lstrcmpi A/W aliases. Win32 STDCALL is allowed only for the corresponding
Windows APIs; the generic CRT helper's C ABI boundary remains unchanged.

The checker reviews nonzero magnitude assumptions, arithmetic/bitwise result use,
implicit non-integer conversions, unsigned ordering and implicit truth. Logical
Not of explicitly normalized Boolean truth is separately configurable. Ordinary
FreeBASIC integer Not is bitwise and receives its own diagnostic. Explicit
value-changing casts are retained; integer widening can preserve the contract.
Typed IIf result arms retain the consuming context. No automatic edit is offered.

Documented `_NLSCMPERROR` tests remain quiet for the corresponding Microsoft CRT
families. Valid integer boundaries `< 1`, `>= 1`, `<= -1` and `> -1` are not
mistaken for exact-magnitude assumptions. Selected unsigned/floating conversions
are assessed independently. Unknown runtime expressions are not treated as
constant merely because their source spelling looks constant.

Public settings:

```text
--no-suspicious-string-compare-implicit
--suspicious-string-compare-logical-not
--sign-only-compare-functions CustomOrder.Compare;CustomOrder.Item.Order

suspicious-string-compare-implicit=true
suspicious-string-compare-logical-not=false
sign-only-compare-functions=""
```

The function list is an explicit contract for exact canonical selected functions,
including methods and actual source definitions. It does not give that contract
to other same-named procedures. Source bodies masquerading as CRT aliases remain
outside automatic library recognition. Builtin StrComp is not sign-only by
default. The new rule follows the existing private contribution convention:
explicit selection, no default-profile expansion and no inventory credit.

The compiler producer is unchanged: `CA47EC00`. The qualified consumer is
`2AA8B970A30B86A8302507814E17E6C498D5063BC45684D5C18AEB16195BF857`.
Receipts `SUSPICIOUS-COMPARE-*01.json` record:

- Six win64/win32/Linux target-model analyses with 204 exact findings: 63
  context sites and 141 API-profile sites. Wrong return/descriptor/count/arity
  signatures and documented CRT error checks are included as quiet controls.
- Six option/custom-binding checks and four CLI/configuration checks, including
  actual demand-time binary-model export and analysis.
- Twenty semantic-refusal/publication controls, including unavailable capabilities,
  a late missing selected operand, binary transport, changed source, encoding,
  suppressions, ignored rules and informationally read-only fixing behavior.
- 4,046 win64 runtime comparisons at O0/O2, with 1,024 independent magnitude,
  bitwise and unsigned-conversion counterexamples. The installed native CRT's
  observed -1/1 magnitudes are recorded without treating them as a portable promise.
- Seven preceding-rule replays preserving 55 UDT/native/CRT comparison findings.
- Clean strict lint of sixteen BASIC files.
- Forty-eight compile-time native C prototype checks against the SDK. The POSIX
  wcscasecmp signature is independently retained from glibc source because that
  function is absent from the native Windows C headers.
- Exact eleven-file consumer patch application/postimages, registry idempotence,
  and a clean current-source preimage check for the one-file CRT-header patch.

The compiler distribution also has a verified ABI defect in `inc/crt/wchar.bi`:
wmemcmp is declared with native Integer instead of C int. On the existing win64
SDK, comparing valid wide buffers reads -1 as positive 4294967295. The private
header correction to Long reads -1 and preserves the negative comparison. Both
native executable receipts and six old/corrected target-model checks are retained.
The correction is `wmemcmp-abi.patch`; it applies cleanly to current compiler
source and is not applied or installed. Other wchar declarations are outside
this correction. No compiler semantic-interface or core layout change is needed.

Integration inputs are `suspicious-comparison-adoption.patch` above the exact
parent, `wmemcmp-abi.patch` above the current checked header, and the source
manifest/build receipt. Compose the consumer, regenerate the registry, include
the corrected CRT header in the compiler distribution, and qualify the combined
pair under the integration task's build handoff. No shared build input or
installed tool was changed by this worker.

The private implementation reservation is released when
`SUSPICIOUS-COMPARE-READY01.json` verifies. Shared acceptance, installation and
original-row inventory credit remain pending with integration. The global
upstream-rule goal remains active.
