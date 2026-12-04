<!--
    Project: fb-linter upstream audit
    File: NATIVE-THREAD-AUDIT-134.md
    Purpose: Record native POSIX signal and cancellation policies.
    Responsibilities: Rule contracts, platform assumptions and qualification scope.
    This file intentionally does NOT claim an installation or native target execution.
-->

# Native POSIX thread policies

Ruleset 2026.10.134 replaces the one-line signal-name approximation with
compiler-bound calls and adds an independent asynchronous cancellation check.
Four catalog reviews are qualified: 726 to 722 open, with no inapplicability
decisions or reopened entries. The two CERT aliases share the two independent
checks; they are not additional predicates or infrastructure closures.

## Independent policies

| FreeBASIC rule | Native operation | Upstream reviews |
| --- | --- | --- |
| FBL-THREAD-001 | `pthread_kill` with the target SIGTERM value | bugprone-bad-signal-to-kill-thread, cert-pos44-c |
| FBL-THREAD-002 | `pthread_setcanceltype` with the target asynchronous value | concurrency-thread-canceltype-asynchronous, cert-pos47-c |

The [signal check](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/bad-signal-to-kill-thread.html)
reviews SIGTERM used to terminate one thread. The default signal disposition
terminates the process. Intentional handlers require review; the linter does
not assert that an application has no handler.

The [cancellation check](https://clang.llvm.org/extra/clang-tidy/checks/concurrency/thread-canceltype-asynchronous.html)
reviews asynchronous interruption, which may occur while a thread owns locks
or resources. Deferred cancellation and controlled cleanup are suggestions,
not automatic changes or a proof that cancellation in signal handlers is safe.
The two CERT IDs are aliases of these checks, not additional predicates.

## Native call evidence

Both checks reuse the accepted schema-27 call index, C linkage and argument
bindings. They require an external procedure without a body, no hidden instance
receiver or indirect target, two ABI-compatible formals and a C int result.
`pthread_kill` also requires the target's unsigned integer, signed integer or
opaque pointer thread-token ABI. C int pointer parameters may use the
equivalent `ByRef As Long` form.

The selected argument is read after its actual C int conversion. Exact native
constant bits establish a finding. Named constants, folded expressions,
macro-expanded values and omitted defaults can supply that proof. Runtime
variables remain unknown, including a variable named SIGTERM. User-defined
same-name functions, instance methods and incompatible external declarations
do not become POSIX APIs by name alone.

The former `CompThreadSigtermCallFinding` helper and its scanner publication
were removed. Compiler-less scans no longer invent a signal finding.

## Target constants

The compiler module's target, not the Windows host or the source identifier,
selects the constants. SIGTERM is 15 in these native POSIX profiles, including
[DragonFly's signal header](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/master/sys/sys/signal.h).

| Platform profiles | Asynchronous cancellation value |
| --- | --- |
| Linux, NetBSD | 1 |
| Darwin | 0 |
| FreeBSD, OpenBSD, DragonFly, Haiku, Solaris | 2 |

The values follow the platform headers:
[glibc](https://github.com/bminor/glibc/blob/master/sysdeps/nptl/pthread.h),
[NetBSD](https://github.com/NetBSD/src/blob/trunk/lib/libpthread/pthread.h),
[Apple](https://github.com/apple-oss-distributions/libpthread/blob/main/include/pthread/pthread.h),
[FreeBSD](https://github.com/freebsd/freebsd-src/blob/main/include/pthread.h),
[OpenBSD](https://github.com/openbsd/src/blob/master/include/pthread.h),
[DragonFly](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/master/include/pthread.h),
[Haiku](https://github.com/haiku/haiku/blob/master/headers/posix/pthread.h) and
[illumos](https://github.com/illumos/illumos-gate/blob/master/usr/src/head/pthread.h).
Windows third-party pthread libraries are not assigned a native POSIX constant
profile; their different library ABIs must not inherit Linux's values.
Android uses Bionic's signed native thread token for the signal check.
[Bionic does not implement thread cancellation](https://github.com/aosp-mirror/platform_bionic/blob/master/docs/status.md),
so an Android import named `pthread_setcanceltype` does not establish a native
cancellation API or inherit glibc's constants.

## Publication and verification

Findings use the existing native-call transaction, verified physical sources,
bounded work and site arrays. Macro invocation origins, includes, continuation
lines and UTF-16 editor columns use compiler-owned locations. Missing linkage,
arguments, origins or statement ownership refuse the transaction without
publishing earlier staged thread findings. Narrow suppressions use the same
publication path as the other native safety rules.

`test_native_thread_calls.ps1` covers the two independent policies and controls.
The private candidate occupies one `native-thread-134` slot with one
source-only snapshot. FBC and the installed linter remain unchanged.

## Qualified checkpoint

The fixed candidate is ruleset 2026.10.134, SHA-256
`23B478AD22636092D8E4B26B76B0BE4A55C6290F83CACEE2ABAB1399E2432D13`.
It contains 607 registered rules and was compiled from 182 pinned production
inputs totaling 5,022,033 bytes. The current and frozen source pins match.

All 43 thread-policy cases pass: separate selectors, default policies, no
semantic evidence, local and indirect lookalikes, real Linux and Darwin CRT
headers, equivalent C pointer declarations, physical included-file bodies,
suppression controls, six encodings, UTF-16 columns, four dialects, eight
cross-target profiles, three Linux architectures and five atomic refusal
controls. These are compiler frontend and linter tests, not native POSIX API
execution.

All 14 affected suites pass in
`suite-run-97dc88b2382e4831bcd9088366ebefb4/result.json`, including 37
semantic-status cases and 32-bit Windows/Linux production frontend checks.
The proposed-rule suite used its `native_thread` section. The first gate's
sole failure was an incorrect header path in the semantic-status harness:
the pinned compiler copy has no sibling installation. An explicit
`CompilerPrefixPath` repaired exports and controlled compiler linking without
changing the compiler or rebuilding the candidate. The failed gate remains
recorded in `suite-run-50eb92abd8b64d7da1e710dbc800e433/result.json`.

Installed-linter advice covered all 11 changed FreeBASIC inputs with zero
errors and 58 reviewed warnings. Existing SDK, size and formatting advice,
implicit loop-counter use, explanatory security strings and intentional
negative fixtures were left intact. The new thread helper has no advice
findings. The installed image was hash-pinned before and after advice.

The [qualification receipt](UPSTREAM-AUDIT-NATIVE-THREAD-134-QUALIFICATION.json),
[four durable mappings](native-thread-mappings-134.csv) and
[progress ledger](audit-progress.json) identify the completed reviews and the
inventory digest. `test_all.ps1` registers 129 suites; this checkpoint uses
14 affected suites rather than claiming a fresh full aggregate or installation.
Four diagnosed failed scratch runs, 49 generated files totaling 5,410,481
bytes, were removed after their owning processes finished. Failure details
remain in `native-thread-134/owned-cleanup.json`; generated files can be
recreated by the tests.

<!-- end of NATIVE-THREAD-AUDIT-134.md -->
