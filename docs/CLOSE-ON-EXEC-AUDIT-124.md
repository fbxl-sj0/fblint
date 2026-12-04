<!--
    Project: fb-linter upstream audit
    File: CLOSE-ON-EXEC-AUDIT-124.md
    Purpose: Record native descriptor policies and their audit closures.
    Responsibilities: Binding contracts, limits, evidence and remaining gaps.
    This file intentionally does NOT claim an installed release or finished audit.
-->

# Native close-on-exec review

Ruleset 2026.10.124 replaces the line-text implementation of FBL-SEC-008.
One shared policy closes fourteen clang-tidy Android close-on-exec entries.
The verified count is **788 to 774**, with 426 deferred, 348 partial, 204
mapped and 2,124 not applicable entries out of 3,102. The audit remains open.

The useful proposition is creation-site review at a known C API call, not proof
that a particular child process leaks a handle. Intentional inheritance remains
valid. Calls that cannot request close-on-exec receive an alternative-API
recommendation. Flag-bearing calls distinguish a protective bit, a definitely
absent bit and a runtime value whose protection is not established. There is no
automatic rewrite. See the upstream
[open check](https://clang.llvm.org/extra/clang-tidy/checks/android/cloexec-open.html)
and [fopen check](https://clang.llvm.org/extra/clang-tidy/checks/android/cloexec-fopen.html).

## Shared native infrastructure

fb_linter_semantic_native_calls.bi indexes accepted AST child links and original
expression bridges once. It uses decoded aliases, CDECL linkage, bodies and ABI
types. CDECL reverses argument load order, so formal parameter identity selects
an argument, not serialized position or source commas. ByRef Const ZString and
ByVal Const ZString Ptr represent the same C address convention. C++ names,
incompatible prototypes, bound local bodies and unknown indirect targets are
not treated as these APIs.

Grouping and no-op result casts can retain the same native CALL node. Their
separate expression receipts are wrappers, not alternate call locations. The
index selects the original call and refuses contradictory remaining observations.
It is bounded by observed rows rather than sparse IDs, and cannot survive an
accepted-model epoch change.

fb_linter_semantic_known_bits.bi reads selected integer constants, bitwise
operations and conversions. It tracks independently proven one and zero bits
at the target width, validates canonical endpoints and handles sign extension
and truncation without full-width shifts. Variables, unknown calls and unsupported
operations do not acquire values from names or initializers. Work and recursion
are bounded.

The policy covers accept/accept4, creat/creat64, dup, epoll_create/create1,
inotify_init/init1, memfd_create, open/open64/openat/openat64, pipe/pipe2 and
socket. Decoded fopen/fopen64 modes stop at the first C terminator. An e after
NUL is not protection. Runtime modes stay unknown, matching the upstream
constant-mode scope. Constant constructors use the shared string-value query.

Linux masks use the accepted target architecture, not CPU tuning names or the
Windows host. The generic bit has architecture overrides; unrecognised ABIs
receive no guessed mask. See
[generic flags](https://github.com/torvalds/linux/blob/master/include/uapi/asm-generic/fcntl.h),
[SPARC](https://github.com/torvalds/linux/blob/master/arch/sparc/include/uapi/asm/fcntl.h),
[Alpha](https://github.com/torvalds/linux/blob/master/arch/alpha/include/uapi/asm/fcntl.h)
and [PA-RISC](https://github.com/torvalds/linux/blob/master/arch/parisc/include/uapi/asm/fcntl.h).

Source digests and supplied argument ranges are checked before atomic
publication. Colon-separated calls keep distinct columns. Continuations,
includes, macros and line remapping keep physical sites. Missing capable-producer
receipts refuse the whole family without partial findings. No-semantic mode
has no text fallback. Later fcntl calls and external wrapper effects are outside
this creation-site policy.

## Verification and limits

One final private image passes 33 product cases: real CRT headers, escaped
aliases, misleading flag names, narrowing, runtime flags, grouping, no-op casts,
binding exclusions, suppressions, unchanged fix bytes, five source encodings,
four dialects and six atomic refusals. QB uses explicit FB pointer keywords and
a CDECL alias prototype. Compiler outputs cover Linux x86-64, i686, ARMv7-A and
AArch64, plus Android ARMv7-A. These are frontend/model checks, not native runs.

Ten selected surrounding suites have passing results on the same image.
C-format initially failed manual header lookup. Explicit compiler prefix/include
routing and the expanded target spelling check were repaired, then that suite
passed without rebuilding the linter or repeating its already passing peers.

The frozen set contains 170 production inputs and 1,153 source/test files,
8,815,511 bytes. No live production differences remain. Three production
changes required three builds in one candidate slot. The build retains 25 GCC
advisories. Installed source-advice checks have no errors. Standalone globals,
intentional ABI fixture variants and the atomic publisher's branch budget were
reviewed without weakening the implementation.

The newer credential compiler snapshot separately refused the full descriptor
fixture as model-invalid, with zero partial findings. It is not qualified for
this policy here. Infrastructure-107 is the qualified native producer. This
compatibility gap is recorded for follow-up, not replaced with textual guesses.

The suite is registered in the 119-suite aggregate. No fresh complete aggregate,
FBC change or rebuild, shared installation, commit or push is claimed.
The [qualification](UPSTREAM-AUDIT-CLOSE-ON-EXEC-124-QUALIFICATION.json) pins the
image and evidence. The native call provider can serve command-processor and
legacy BSD API policies next; its infrastructure is not an additional closure.

<!-- end of CLOSE-ON-EXEC-AUDIT-124.md -->
