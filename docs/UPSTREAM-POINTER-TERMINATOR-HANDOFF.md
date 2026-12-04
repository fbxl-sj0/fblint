# Pointer terminator searches

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\pointer-terminator-work`.
Parent wide-memory READY:
`AC3144EC9B7601A58CC4948086350D0E35C33B1952A440DA36DD16DE4E5D3AE8`.

Existing FBL-STR-027 now joins selected zero-character memchr/wmemchr
searches to strlen/wcslen when the original source pointer expressions match.
This boundary does not require guessing a pointer's allocation or capacity:
the matching length excludes its terminating zero. The parent reported only
the fixed-buffer example and missed the four pointer/data-address examples
on each of Win64, Win32 and Linux.

The new helper constructs bounded keys from compiler-bound source symbols,
grouping, address-preserving pointer views, built-in integer/offset trees and
explicit string-data addresses. Dtype, nominal subtype, selected operations
and exact integer payloads remain part of the proof. Wider unavailable
constant payloads are not truncated into an identity. Repeated user calls,
integer-address round trips, unrelated pointers/offsets, unsupported memory
expressions and unknown aliases do not establish equality. Key depth, bytes
and total work are bounded, and findings remain staged until all facts pass.

Implicit ByRef reads use the existing native source-expression links and
formal/body-variable map. T/G retain the logical type; the native VAR below
the implicit DEREF has one extra address level. FBC's low nine dtype bits
contain the base type and pointer depth; each extra pointer level adds 32.
Both native offsets must be recorded and zero, the caller's formal must be
ByRef, and every matching observation must agree on the body variable. No
binding is inferred from the parameter spelling. The source-link index is a
lazy part of the common context; it is explicitly initialized before access
and its bounds are checked. The initial bounds failure and exact image
identity are retained in INITIAL-BYREF-INDEX-GAP01.json.

The intra-call reasoning uses selected readonly C length contracts and a
literal zero character. Concurrent unsynchronized mutation is not modeled.
Fields, arbitrary indirect memory loads, general alias flow and user-call
purity remain outside the expression proof. Copy/destination and comparison
policies keep their existing fixed-storage requirements. No source call,
argument or allocator is removed or rewritten.

Three logical consumer changes:

- src/fb_linter_terminator_pointer_inputs.bi: original pointer and ByRef identities.
- src/fb_linter_not_null_terminated.bi: search-specific relation and zero guard.
- src/fb_linter.bas: updated rule explanation.

Patch: `pointer-terminator-consumer-adoption.patch`, SHA256
`CEDB70F7CCFD9F3FD1F051D94C3DEC6F02A003FCBFE83E3D70CAEF3A3B5CBCB3`.
Exact preimages and byte-exact replay are retained in the adoption receipt.
Compose after the sealed wide-memory parent and reconcile intervening shared
edits. This worker has not applied shared implementation sources.

Consumer: `C:\fblint\build\pointer-terminator-work\fb_linter.exe`
SHA256 `F25EC827A3068AE07FA1E23AF25A73F2D45D24E52E6DBC1FFAFCC99AD6262D4C`.
Reused producer: `C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The streamed runtime-checked build passes with 821 source graph files,
879 actual includes and zero source drift. Nine existing regex link archives
were pinned without copying and reverified after the build. Existing facts
suffice; no compiler rebuild, format, registry or default-membership change.

All 45 focused checks pass: direct 7, scope 2, controls 18, workflows 10,
neighbors 4, native 1, project 2 and adoption 1. Five narrow sites agree across
Win64/Win32/Linux text and Linux stable-v1 binary models; three wide pointer
sites agree on each target's text model. The original parent reports one
narrow site on the same source. These are compiler-model checks, not native
Win32/Linux execution. Seven exact header/macro/grouped/offset/ByRef/shared/
continuation sites agree on Win64/Win32. Pointer-returning calls, ByRef-returning
calls, pointer-mutating zero-character functions, zero-multiplied effectful
offsets, effectful IIf and integer round trips stay quiet.

Seventeen atomic refusals cover capabilities, pointer symbol/expression types,
offset values, binary inputs, ownership, original arguments, linkage, pointer
view widths, reference formal/offset/type/source links and stale source.
Automatic export, workers, ignore, no-semantic, suppression, stable fixes and
three source encodings pass. Two actual roots with jobs 1/2 retain three
deduplicated findings, including ByRef roots. The parent's five real SDK-wide
findings and the fixed copy/search findings retain exact messages and sites;
unproved pointer-copy destinations and pointer comparisons remain unchanged.

The safe native program exercises narrow pointers, a ByRef pointer and wide
pointers. Counts excluding the terminator return null; counts including it
find the zero in the initialized buffer. It prints:

    POINTER_TERMINATOR_NATIVE 1 1 1

Strict installed source lint covers all 20 changed/fixture BASIC files:
zero errors and four inherited main-file warnings, identical by rule/message
to the parent. Generated C and objects were removed, freeing 112520900 bytes.
One current consumer and one small native executable remain. No source-tree
or executable archives were created.

The parent retains the original LLVM implementation, wide tests and license.
Their existing URL/content pins are included by reference in this seal.
Whole-upstream equivalence and remaining capacity/dataflow cases are unclaimed.

Dedicated integration owns shared composition, combined acceptance,
installation and official inventory decisions. Shared application 0,
combined/current-source acceptance 0, installed 0 and inventory credit 0.
Preserve peer reservations and sealed parents. The full campaign remains active.
