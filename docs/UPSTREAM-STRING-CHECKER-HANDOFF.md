# clang-analyzer-cplusplus.StringChecker disposition handoff

Date: 2026-10-16

Owner: hard-rule worker

Status: qualified as not applicable; dedicated integration owns inventory adoption

## Upstream contract

LLVM revision `3f38810694ad36f3aa8282b412f580f07fdd0d2f` was pinned before the
decision. The checker recognizes the two-argument `std::basic_string`
constructor whose first argument is a character pointer. Its path state splits
that pointer into null and non-null alternatives. A proved null path reports
`The parameter must not be null`; an unknown pointer is constrained non-null to
satisfy the C++ constructor precondition.

Pinned evidence:

- `build/nullable-string-work/upstream_StringChecker.cpp`, SHA-256
  `D4855A068C7CFA296DBD8BC04CDB3CC0F7DB4B2D8D2752C2487BCD7393D03D44`
- `build/nullable-string-work/upstream_std-string.cpp`, SHA-256
  `30BCEDCB3822949A398FCEBC414BB4003B5807F958934E8F1FE020BE89DD5B6D`
- `build/nullable-string-work/upstream_LLVM-LICENSE.txt`, SHA-256
  `8D85C1057D742E597985C7D4E6320B015A9139385CFF4CBAE06FFC0EBE89AFEE`

Primary references:

- <https://clang.llvm.org/docs/analyzer/checkers.html#cplusplus-stringchecker>
- <https://github.com/llvm/llvm-project/blob/3f38810694ad36f3aa8282b412f580f07fdd0d2f/clang/lib/StaticAnalyzer/Checkers/StringChecker.cpp>
- <https://github.com/llvm/llvm-project/blob/3f38810694ad36f3aa8282b412f580f07fdd0d2f/clang/test/Analysis/std-string.cpp>

## FreeBASIC semantic boundary

FreeBASIC accepts a `ZString Ptr` or `WString Ptr` as string data through the
language's explicit dereference spelling. That surface similarity does not
inherit the C++ `std::basic_string` precondition.

On Win64, Win32 and Linux, the current compiler lowers the narrow cases to
`fb_StrAssign` and the wide cases to `fb_WstrAssignToA`. The pointer is passed
to the runtime routine as the source value. It is not emitted as a machine
dereference at the source `*InputValue` token.

The runtime defines the null case:

- `FB_STRSETUP_FIX` maps a null narrow source to `ptr = NULL` and `len = 0`.
- `fb_StrAssignEx` handles `src_len == 0` by clearing or initializing the
  managed destination.
- `fb_WstrAssignToAEx` maps a null wide source to `src_chars = 0` and handles
  that value as an empty destination string.

Pinned FreeBASIC runtime sources:

- `src/rtlib/fb_string.h`, SHA-256
  `D87847E83098A5C3D50ED2A2242E4CEC17F9EFED0E33524F66D9098491ABA8B3`
- `src/rtlib/str_assign.c`, SHA-256
  `E22025B74E00F092A0B9B39BB8A1E34577EEB336CCC760C7E0BE54E459D11431`
- `src/rtlib/strw_convassign.c`, SHA-256
  `360A3462B0392389EEF65B57E464A6A63559C02A354349119A4038CF634315CF`

## Qualification

`build/nullable-string-work/STRING-CHECKER-DISPOSITION01.json`, SHA-256
`93FF35CD2C7640D4AE8A7AA4F94DB35FC43955F0EF163B397219B0C69B6F4332`,
records the first accepted run.

The retained probe covers direct, guarded and assigned-null narrow and wide
pointers, plus a temporary managed string created for a ByRef String call.
Qualification proved:

- Win64, Win32 and Linux semantic compilation succeeded.
- Each target emitted four narrow runtime assignments and three wide runtime
  assignments with the original pointer as the runtime source.
- A native `-exx` build executed all null cases with exit status zero.
- Installed `FBL-PTR-001,FBL-PTR-002` produced no finding, one accepted model
  and zero operational errors. This is correct because the runtime receives a
  nullable value rather than performing an invalid dereference.
- All shared linter hashes remained fixed.
- The compiler worktree remained clean.

The qualifier creates generated sources, models and its executable in a system
temporary directory and removes them on exit. The retained staging directory
contains no executable, object, generated C or semantic model.

## Integration action

Change the `clang-analyzer-cplusplus.StringChecker` inventory disposition from
`deferred` to `not applicable`. Use this rationale:

> The checker enforces the non-null precondition of the C++
> `std::basic_string(const CharT *, allocator)` constructor. FreeBASIC's
> pointer-to-managed-string syntax lowers to `fb_StrAssign` or
> `fb_WstrAssignToA`; both runtime contracts define a null source as an empty
> string. Three-target lowering and native `-exx` execution confirm that the
> C++ defect does not carry over. Ordinary invalid pointer dereferences remain
> covered separately.

Withdraw proposed `FBL-STR-034`. Do not add a catalogue entry, consumer,
compiler fact, build input or installed-image change for this upstream row.

## Ownership boundary

This packet changes only the coordination ledger, this handoff and private
evidence. Dedicated integration owns the CSV update and combined inventory
counts. No private inventory credit is claimed.

<!-- end of UPSTREAM-STRING-CHECKER-HANDOFF.md -->
