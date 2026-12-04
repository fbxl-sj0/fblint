# Native C standard discarded results

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. Private root:
`C:\fblint\build\discarded-c-results-work`.
Parent original-status READY:
`DDFB43B741B4D25AC95804AC6FE8F805E1CB8013409BFA4AB7DBE247668358C0`.

Existing FBL-RET-008 now also reviews the28 C-standard-library names in the
pinned clang-tidy default checked-function set. Before this packet, an actual
SDK model containing standalone strcmp, isalpha and bsearch was accepted with
zero findings. The current consumer reports those three calls.

Checked names: bsearch, feof, ferror, isalnum, isalpha, isblank, iscntrl, isdigit, isgraph, islower, isprint, ispunct, isspace, isupper, iswalnum, iswprint, iswspace, isxdigit, memchr, memcmp, strcmp, strcoll, strncmp, strpbrk, strrchr, strspn, strstr, wcscmp.

The classifier uses selected external aliases and native C ABI classes,
not source procedure names. It requires a body-free direct callee, fixed
formal count, correct return class, pointer/integer/size_t formals, supported
target wint_t widths and bsearch's Cdecl comparator returning C int from two
addresses. Fixed-formal omissions refuse; an actual vararg marker is an
incompatible prototype and stays quiet. A source body sharing the checked
external alias also prevents classification, including when it belongs to a
different FB declaration than the selected import.

Existing result-consumption, physical/macro origin, source-revision and atomic
publication machinery reports the sites. Known C declarations require explicit
procedure-linkage, selected-call-argument, expression-origin and statement
capabilities. Missing selected identity, return/formal types or nested comparator
metadata refuses the policy without partial results. Calls with consumed values,
local bodies, wrong ABI classes, variadic prototypes, C++ linkage or unresolved
indirect targets stay quiet. Win64's compatible Stdcall convention is accepted;
Win32 Stdcall is excluded.

This is result-use advice, not a purity claim. The executed bsearch control has
a comparator that updates a counter. Calls and their arguments can have effects;
there is no automatic removal or rewrite. FBL-ERR-009 retains its independent
source/runtime status policy. Shell/ImageCreate and original String/ByRef status
calls exactly match the sealed parent. Existing rule IDs and profile membership
are unchanged. The broader clang-tidy POSIX/C++ defaults and configurable checked
function/type lists remain outside this packet; no upstream row is closed here.

Three logical changes:
- src/fb_linter_discarded_c_results.bi: bounded C contract matcher.
- src/fb_linter_discarded_status_rules.bi: selected native call integration.
- src/fb_linter.bas: FBL-RET-008 explanation.

Patch: `discarded-c-results-consumer-adoption.patch`, SHA256
`68784A139B365F1DFE6A6D5F393D11354AD7660A579695B28982EE60C7AD02FE`.
`DISCARDED-C-RESULTS-ADOPTION01.json` has exact pre/postimages and a byte-exact
patch replay. Compose after the parent packet, reconciling shared-source edits.
No shared source was applied by this worker.

Consumer: `C:\fblint\build\discarded-c-results-work\fb_linter.exe`
SHA256 `41F8F28607DC966C3D0DB3E47B9F2B579F0E8F2549444DC60887B85C13BF6D23`.
Reused producer:
`C:\fblint\build\unused-procedures-work\compiler\fbc-procedure-contexts.exe`
SHA256 `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The exact runtime-checked streamed build passes with818 graph files,876 actual
includes and zero source drift. Existing compiler facts suffice; compiler,
semantic format and registry changes are zero. No producer rebuild or copy.

All46 focused checks pass: direct6, scope5, controls17, workflows11, neighbors3,
native1, project2 and adoption1. Every one of28 contracts matches an exact site
on native Win64, stable-v1 binary Win64, stable-v1 Win32 and native Linux models;
each corresponding consumed result is excluded. These are frontend model
checks, not native Linux execution. The scope cases include macros, headers,
incompatible prototypes and comparator types, variadic comparators, unevaluated
SizeOf, local bodies, symbol interposition and Win32/Win64 ABI differences.
Fifteen refusals include missing capabilities/types/selected identity and stale
included source; FBL-ERR-009 still accepts its independent inputs. Workflows
cover automatic export, workers, ignores, suppression, no-semantic operation,
no-write fixes and UTF-8 BOM/UTF-16 little- and big-endian sources. Two actual
roots with jobs1/2 produce the same three deduplicated findings.

The native SDK program executes strcmp, isdigit and bsearch and prints:

    C_COMPARE_NATIVE -1
    C_CHARACTER_NATIVE -1
    C_BSEARCH_NATIVE 3
    C_BSEARCH_CALLBACK -1

Consumed/discarded results are distinguished at three exact reported sites.
Strict installed lint covers23 BASIC source, fixture and routing files, errors0
and warnings4 identical to inherited main-file advisories. Generated C/objects
were removed, freeing112192501 bytes. Only one current consumer and
one small native example executable remain; no executable or source-tree archive.

Original reference: the parent's retained clang-tidy
[UnusedReturnValueCheck.cpp](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/UnusedReturnValueCheck.cpp),
SHA256 `676BF248374325939C05C533BD9267BF80CC2A0BEE90BA9976665846F2AEF3C8`. The test independently extracts its complete C-standard
name set and compares all28 names with the checked contracts. SDK stddef/ctype
headers provide the target typedef evidence and are pinned in the ready receipt.

Dedicated integration owns shared composition, combined acceptance, installation
and official inventory. This packet claims shared application0, installed0,
combined/current-source acceptance0 and inventory credit0. Preserve all peer
reservations and sealed parent packets. The full upstream campaign remains open.
