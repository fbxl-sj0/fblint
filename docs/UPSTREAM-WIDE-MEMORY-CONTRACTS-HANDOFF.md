# Native wide memory contracts

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\wide-memory-contracts-work`.
Parent typed-pointer READY:
`B7E1B0C21D2D51381ED5A529A8091B6019FB378B623010587D6C532D9629B7C5`.

Existing FBL-STR-027 now accepts the actual CRT wchar_t pointer declarations
for wide memory/string calls and includes wmemchr zero-character searches.
The parent accepts WString Ptr views but misses all five marked SDK calls on
each of Win64, Win32 and Linux. Those calls are wmemcpy, wmemmove, wmemchr,
wcsncmp and wcsxfrm with their exact selected wcslen source/count relation.

The local formal adapter uses native parameter modes, pointee depth, nominal
identity, the target wchar width and native integer layouts. Windows/Cygwin
integer wchar profiles require a two-byte UShort unit. Listed POSIX profiles
require a four-byte integer unit; pointer-sized Integer qualifies only at the
correct scalar width. A scalar wchar search character is distinct from a
pointer formal. Canonical target IDs may include CPU suffixes. Unknown
profiles and incompatible native prototypes do not inherit a host typedef.
Original WString pointer views retain their existing contract.

Original source argument receipts are recovered before peeling a built-in
pointer cast. The former grouping-only traversal stopped at same-type parser
snapshots and missed the operation. The new traversal preserves statement,
module, width and decreasing-origin constraints. It does not turn integer
round trips, pointer arithmetic or arbitrary pointers into fixed buffers.

Required call identity, fixed formals and result types must be complete.
Missing metadata refuses publication atomically, rather than treating the
call as a known incompatible prototype. The initial missing-result-type false
clean summary is retained in INITIAL-RESULT-TYPE-GAP01.json. Exact length and
source storage identity remain necessary. Nonzero character searches, counts
including the terminator, other-buffer lengths, self-copies, unevaluated
calls, source lookalikes and incompatible prototypes are quiet controls.
Pointer and heap capacities, arbitrary length variables and general aliases
remain outside this packet. Arguments are preserved; no rewrite is offered.

Two logical consumer changes:

- src/fb_linter_not_null_terminated.bi: native wide formals and receipt traversal.
- src/fb_linter.bas: updated rule explanation.

Patch: `wide-memory-contracts-consumer-adoption.patch`, SHA256
`33A737C742278B709CF77BCA86852CD8ACE4B555332BFC85B65F5071AA66B475`.
Exact preimages and byte-exact replay are retained in the adoption receipt.
Compose after the sealed parent and reconcile intervening shared changes.
This worker has not applied shared implementation sources.

Consumer: `C:\fblint\build\wide-memory-contracts-work\fb_linter.exe`
SHA256 `F59AF3204E6E481FB92A2A1EC4B093E3EDB563D384EF123B254C88BEB97BB7C4`.
Reused producer: `C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The streamed runtime-checked build passes with 820 source graph files,
878 actual includes and zero source drift. Nine existing regex link archives
were pinned without copying and reverified after the build. No compiler
rebuild, semantic format, registry or default-membership change was needed.

All 39 focused checks pass: direct 6, scope 2, controls 13, workflows 10,
neighbors 4, native 1, project 2 and adoption 1. Three actual SDK header models
report all five marked sites where the exact parent reported zero. Separate
small Win64/Win32 text and Linux stable-v1 binary models cover canonical
typedefs and negative source/count relations. These are compiler-model
checks, not native Win32/Linux execution. Headers, macros, continuations,
wrong scalar width, passing mode and pointee type are checked. Twelve atomic
refusals cover capabilities, scalar/formal/result types, original arguments,
linkage, call kind and stale source. CLI, worker, ignore, no-semantic,
suppression, stable fixes and three source encodings pass. Two actual roots
with jobs 1/2 retain three findings with shared-header deduplication. Original
narrow/WString and adjacent pointer-policy findings exactly match the parent.

The native initialized-buffer program executes actual Windows CRT wmemchr
and wcslen calls. The count excluding the terminator returns null; the count
including it returns a pointer to zero. It prints:

    WIDE_SEARCH_NATIVE 1 1 0

Strict installed source lint covers 19 changed/fixture BASIC files:
zero errors and four inherited main-file warnings, identical by rule/message
to the parent. Generated consumer/fixture C and objects were removed,
freeing 112416770 bytes. One current consumer and one small native
executable remain. No source-tree or executable archives were created.

Official LLVM source, wide tests and license are retained under upstream with
URL/content pins in upstream/PIN01.json. The upstream matcher generates its
wide function names from the narrow memory/string families:
[NotNullTerminatedResultCheck.cpp](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/bugprone/NotNullTerminatedResultCheck.cpp).
Local SDK typedef/declaration files are pinned without redistribution.
Whole-upstream equivalence and remaining capacity/dataflow cases are unclaimed.

Dedicated integration owns shared composition, combined acceptance,
installation and official inventory decisions. Shared application 0,
combined/current-source acceptance 0, installed 0 and inventory credit 0.
Preserve peer reservations and sealed parents. The full campaign remains active.
