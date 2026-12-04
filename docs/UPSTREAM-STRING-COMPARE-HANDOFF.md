# Native and CRT string comparison packet, 2026-10-29

Owner: medium implementation worker `01a11122-c112-7b00-9ebe-3a57f9e92562`.
Private root: `C:\fblint\build\string-compare-work`.
This is an explicit informational **FBL-STR-038** contribution toward
clang-tidy `readability-string-compare`. No shared production source,
compiler interface, installed image or inventory credit changed.

The native adapter recognizes the actual `fb_StrComp` runtime alias,
bodyless C/runtime linkage, FBCALL signature, const String descriptor formals
and a pure selected binary mode. It checks original String, fixed String and
ZString inputs. Text/unknown/invalid modes, narrowing WString conversions,
UString domains and retained ordering results remain quiet. Native StrComp
updates Err; the diagnostic states that this observable effect must be
retained. No equivalence of all call effects and no automatic rewrite is
claimed.

The C adapter recognizes compiler-bound `strcmp` and `wcscmp`, their actual
C ABI/formals and original terminated string views. Target `wchar_t` code
units are checked against the producer's wchar width. Native ZString/WString
pointers, compatible numeric character pointers, fixed terminated storage,
explicit pointer views and ordinary literals are covered. Advice requires
comparison of terminated contents and explicitly warns against comparing
pointer addresses. Numeric character pointers need ZString Ptr/WString Ptr
views before dereferencing. Managed/fixed descriptor domains, known nulls,
locale collation and bounded comparison APIs are not silently substituted.
Existing C buffer validity/lifetime/termination preconditions still apply.

Both adapters recognize equality/inequality against pure semantic zero in
either operand order and compiler-owned truth contexts: If/ElseIf, loops,
IIf, Boolean casts, Boolean assignments/results/formals and short-circuit
operands. Numeric bitwise Not is kept separate from Boolean Not. Source
procedures, methods without an equivalence contract, indirect calls and
source bodies carrying a runtime/C alias remain quiet. No expression parser
or procedure-name heuristic was added. Existing compiler facts were sufficient;
the compiler producer is unchanged.

Runtime counterexamples are retained. With the qualified SDK/library pair,
StrComp clears a prior Err while native equality retains it. An escaped
embedded-NUL literal can be truncated by StrComp's descriptor conversion
while native constant comparison retains later units. Decoded compiler value
receipts therefore guard that literal case. Runtime managed and fixed byte
strings keep their separate domains. Integer Not and pointer-address equality
also have independent negative canaries. The Err canaries deliberately omit
`-exx`, whose statement instrumentation can clear Err and mask the difference.

| Receipt | Result |
| --- | --- |
| STRING-COMPARE-BUILD01.json | One private consumer; all build pins unchanged |
| STRING-COMPARE-QUALIFY01.json | Twelve source/target analyses; 111 exact expected sites; Win64, Win32 and Linux; binary demand transport |
| STRING-COMPARE-QUALIFY01.json | 12,800 runtime comparisons and twelve canaries across `-O0` and `-O2` |
| STRING-COMPARE-BINDINGS01.json | Three additional accepted target models; source-body aliases and indirect calls produce no findings |
| STRING-COMPARE-CONTROLS01.json | 22 refusal/publication checks, including defaults, mandatory capabilities, atomic refusal, suppression, include origins, CRLF/BOM and changed source |
| STRING-COMPARE-NEIGHBORS01.json | FBL-STR-037 and FBL-ARR-020 preserve all seventeen expected findings |
| STRING-COMPARE-LINT01.json | Seventeen BASIC files; strict lint has zero findings |
| STRING-COMPARE-CLI01.json | The explicit explanation identifies both domains and their semantic limits |
| STRING-COMPARE-ADOPTION01.json | Eleven-file delta; exact parent application/postimages and idempotent registry generation |

The parent is `container-data-pointer-work/DATA-POINTER-READY01.json`, SHA256
`3ED629F97BAB6334E3E84CB1F61AC4687C57F5973B1714DB8E5893697CB62D60`.
The consumer is `fb_linter.exe`, SHA256
`3871CE5EA832B4D70875B8C5DD2479E29E79CBC61EFDAD7B0A777976888A68F8`.
The unchanged producer is
`container-data-pointer-work/compiler/fbc-container-data-pointer.exe`, SHA256
`D8AAE4398D894893B4E2D2BBE29C0C6B1D217003E7B0B5735C153E4CAA3D0C06`.
`string-compare-adoption.patch`, SHA256
`38AB7CA36A8A769694F658D05F1AEC4D8826DE85A064B0FCE2F728C511EDF572`,
applies above that exact consumer parent. The dedicated integration owner
must reconcile the parent chain with current shared sources and qualify the
combined pair. This packet neither builds nor accepts the current source cut
and does not install its image.

The original checker, header, test and documentation are retained under
`upstream/`, pinned to LLVM revision
`6097412457a14310a3ca58e9f9e009e253643472` in `UPSTREAM-LLVM.json`. The retained
LLVM license is also pinned there. The original
[readability-string-compare documentation](https://clang.llvm.org/extra/clang-tidy/checks/readability/string-compare.html)
describes compare-result equality/truth checks and configured string-like
classes. The native and CRT adapters above are the qualified FreeBASIC work.

The original target is **not declared complete**. The same medium worker
retains the reservation for configured UDT Compare/equality contracts. That
extension must obtain actual hypothetical equality-operator selection and
conversion facts from fbc and require an explicit library contract. Arbitrary
methods named Compare are not such a contract. Continue in a new private
companion above this sealed packet; do not change the sealed files.

`STRING-COMPARE-READY01.json` seals this contribution and its receipts.
CompleteTargets is empty, inventory credit is zero and the global goal remains
active. No separate successor target is reserved.

<!-- end of UPSTREAM-STRING-COMPARE-HANDOFF.md -->
