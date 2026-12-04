<!--
Project: fb-linter upstream audit
File: UPSTREAM-WRITE-EXEC-CHECKPOINT.md
Purpose: Preserve the memory-protection component and the measured value-flow gap.
Responsibilities: Record actual proof, remaining scope and a stable continuation.
This file intentionally does NOT close the upstream target or authorize promotion.
-->

# Writable and executable memory requests

Status: active, incomplete. `clang-analyzer-security.MmapWriteExec` remains
deferred, with590 audit entries open. Proposed explicit-only warning
FBL-SEC-028 is reserved by the easy worker under `build/write-exec-work`.
This is a component checkpoint, not a complete-rule integration handoff.

Current continuation: the initial local-value and four later storage misses
are fixed. The provider handles caller-private values, call-clobbered scalar
storage, DECL zero-fill and concrete arithmetic. See
[UPSTREAM-INTEGRAL-STORAGE-HANDOFF.md](UPSTREAM-INTEGRAL-STORAGE-HANDOFF.md)
for currentD435F606 proof:49 CLI controls/27 independent models and sixteen
clean source-lint inputs. The unchanged arithmetic leaf retains7548 native
comparisons. REGIONS-REMAINING01 records four missed reference/field/array/
callee-value sites. Older receipts below are historical, not current pins.
The whole target stays deferred;590 open remains authoritative.

## Implemented component

[Clang's checker](https://raw.githubusercontent.com/llvm/llvm-project/main/clang/lib/StaticAnalyzer/Checkers/MmapWriteExecChecker.cpp)
reviews the third argument of mmap and mprotect for simultaneous write and
execute requests. It is deliberately opt-in, since JIT implementations can
intentionally use these permissions.

The private consumer now uses compiler-native C linkage, prototype roles,
converted argument nodes, known integer bits, CFG reachability and original
physical/macro sites. It does not parse source expressions or identify APIs
from their BASIC names. A source-defined C symbol under a different BASIC
name prevents assuming the imported prototype calls the OS implementation.
Both plain pointer and reference-to-object C pointer bindings are supported.
Compiler-inserted protection defaults report at the actual caller.

Unknown expression inputs remain unknown, but forced bits such as `value Or 6`
are proved. The actual 32-bit C argument conversion is applied first. Mapping
flags are a different argument from protection flags and do not trigger this
policy. Missing required ABI facts now refuse the entire root before reporting;
a complete but incompatible prototype stays quiet. Ellipsis has no native
value type by design and is not mistaken for a damaged fixed parameter.

The target table uses native WRITE=2/EXEC=4 contracts for Linux/Android, BSDs,
Darwin, Haiku, Solaris, Cygwin and NuttX. Windows/DOS and unaudited targets stay
quiet. mmap64 is additionally recognized only on Linux/Android/Solaris, where
the large-file API is declared. Warnings describe requests, not proof that the
mapping succeeds or that the OS enforces protection. No rewrite is offered.

Primary contracts reviewed:

* [Linux protection bits](https://github.com/torvalds/linux/blob/master/include/uapi/asm-generic/mman-common.h)
  and [glibc declarations](https://raw.githubusercontent.com/bminor/glibc/master/misc/sys/mman.h).
* [Android declarations](https://raw.githubusercontent.com/aosp-mirror/platform_bionic/master/libc/include/sys/mman.h).
* [FreeBSD](https://raw.githubusercontent.com/freebsd/freebsd-src/main/sys/sys/mman.h),
  [NetBSD](https://raw.githubusercontent.com/NetBSD/src/trunk/sys/sys/mman.h),
  [OpenBSD](https://raw.githubusercontent.com/openbsd/src/master/sys/sys/mman.h)
  and [DragonFly](https://raw.githubusercontent.com/DragonFlyBSD/DragonFlyBSD/master/sys/sys/mman.h).
* [Darwin](https://raw.githubusercontent.com/apple-oss-distributions/xnu/main/bsd/sys/mman.h),
  [Haiku](https://raw.githubusercontent.com/haiku/haiku/master/headers/posix/sys/mman.h),
  [Solaris/illumos](https://raw.githubusercontent.com/illumos/illumos-gate/master/usr/src/uts/common/sys/mman.h),
  [Cygwin](https://raw.githubusercontent.com/cygwin/cygwin/master/winsup/cygwin/include/sys/mman.h)
  and [NuttX](https://raw.githubusercontent.com/apache/nuttx/master/include/sys/mman.h).

## Exact current proof

The private image is `fb_linter_write_exec_candidate.exe`, SHA256
`D4641CE684B0D33B029C214E1C8B2A9B3FB66653FEDB2FE85BFF8F35A01F8F17`.
The module SHA256 is
`BB77951F16DCDE60BF7CF013E6136540EDEECF3AE7C2A0C70897A26DC452279C`.
The producer remains public B73CDB58; no compiler source or image was changed
or rebuilt by this worker.

Accepted current-image receipts:

* `WRITE-EXEC-BASELINE06.json`: one native context, five exact sites.
* `WRITE-EXEC-BASELINE06-BUILD.json`: actual O0/-exx/-mt build, no warnings,
  zero BASIC source-read drift. Two later peer edits affect
  `src/fb_linter_padding_performance.bi` and `src/fb_linter_struct_pack_rules.bi`;
  the captured image is coherent, but it is not the later combined tree.
* `WRITE-EXEC-CORE02.json`: ten controls, including four default/reference/
  large-file/macro edge sites, known source-symbol interposition, wrong ABI,
  jobs4, live compiler discovery, binary input, no fix, ignored and no-semantic.
* `WRITE-EXEC-CONTRACTS02.json`: healthy wire roundtrip and four actual fact
  deletion refusals, with no findings from refused transactions.
* `WRITE-EXEC-GRAMMAR01.json`: seven controls covering all four dialects,
  three BOM encodings and physical Line remapping.

Thus23 focused current-image controls pass. Six authored BASIC inputs pass
installed strict source lint with zero errors/warnings/information.
`WRITE-EXEC-TARGETS01.json` also passed16 target contexts, including Linux32
and the BSD mmap64 exclusion, but on the preceding328473FD image. Reuse that
as prior compatibility evidence, not final-image target acceptance. Do not
repeat it solely to decorate this incomplete component checkpoint.

All owned build/qualification handles are terminal. Scratch C/ASM/object/model
files were automatically removed; no such artifact remains in the authored
work directory. One fixed private image slot was reused, without executable
archives, duplicate trees or installed-tool replacement. Main/catalog/retention
hooks exist only in disposable private harnesses. Include the eventual module
after `fb_linter_c_library_contract_rules.bi`, not before its definitions.

## Measured remaining infrastructure

`WRITE-EXEC-LOCAL-VALUE-GAP01.json` is an intentional failing acceptance probe,
not a passing qualification. The native source and model validate, but the
current consumer produces zero of three required findings for:

* a local initialized to6;
* a local overwritten with `4 Or 2`;
* a branch joining6 and7 before the call.

The intervening assignment to2 and final unknown parameter assignment must
remain quiet. The fixture is `test_write_exec_values.bas`. The existing
`SemanticNativeKnownBits` explicitly does not assume variable/call/alias values;
expression-only proof is therefore not the complete upstream rule.

Next action: add native program-point scalar value facts in the private lane,
using observed executable assignments and compiler CFG edges. Establish actual
local/static/global/reference and address-escape facts first, and invalidate
on unsupported writes, aliases, opaque flow or calls where appropriate. Do not
infer values from variable names, source line order, or initializer text.
Prototype and qualify this infrastructure on small native-model fixtures before
another monolithic linter build. Shared readers/known-bit helpers stay untouched
unless the dedicated integration owner adopts a separately qualified change.

The probe exports the local as symbol10, T storage `local`, source origin
`source`, attributes128, and procedure owner8. Its declaration and direct-source
write facts are present. Exact ABI/storage meaning still needs inspection of
the current compiler constants and declaration/storage contracts, not guessed
numeric flags. No new fbc facts have yet been shown necessary.

Keep this entire upstream target deferred until the value-flow scope and final
candidate/installed acceptance are complete. Current590 open remains correct.

<!-- end of UPSTREAM-WRITE-EXEC-CHECKPOINT.md -->
