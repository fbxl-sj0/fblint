<!--
    Project: fb-linter upstream audit
    File: NATIVE-SECURITY-CALLS-AUDIT-125.md
    Purpose: Record the native command processor and BSD API policy batch.
    Responsibilities: State evidence, ABI boundaries and audit accounting.
    This file intentionally does NOT claim installation or full audit completion.
-->

# Native security API calls

Qualification passed. The authoritative inventory has 767 open entries.
This batch started at 774, but a hidden instance receiver counterexample
reopened fourteen close-on-exec mappings. Repairing those mappings is not
fourteen new implementations.

Seven new mappings close: clang-tidy command-processor and CERT ENV33-C,
its three BSD insecure API checks, and Ruff S602/S605. Fourteen repaired
close-on-exec mappings are requalified separately. The pending checkpoint
moves from 788 to 767; the net reduction from this batch's starting 774 is
seven. Not-applicable dispositions have not changed.

## Shared binding contract

The native call query accepts direct, bodyless external procedures whose
compiler-decoded alias, linkage, formal types and return type match the API.
It excludes indirect calls, C++ linkage, incompatible declarations, and
instance methods with a hidden receiver. Win64 CDECL and STDCALL use the
same platform calling convention. Win32 STDCALL is not accepted as CDECL.
The target comes from the model's Q row, not the host or the spelling of a
source name. See [Microsoft's ABI documentation](https://learn.microsoft.com/en-us/cpp/cpp/stdcall?view=msvc-170).

Formal symbol identities bind selected arguments. Reverse CDECL loading
order is not mistaken for source argument order. Native model ownership and
physical source receipts identify expressions, discarded calls and SUB
statements, including continuation lines, macros, inline branches and
colon-separated statements. Decoded source hashes and fixed query budgets
are checked before findings are published.

A call range can inherit the range of a macro-expanded argument even when
the callee itself is not expanded. An unambiguous mapped callee reference
inside the same statement corrects that location. A complete call range is
retained when it already contains the reference, including namespace
qualifiers. Repeated references to the same procedure are not guessed by
serialization order; the original compiler provenance remains the anchor.

## Command processors

FBL-SEC-009 reviews system, _wsystem, popen, _popen and _wpopen bindings.
Compiler-selected null pointer constants passed to system or _wsystem are
availability probes, not commands. This includes folded casts and optional
null defaults. A variable merely named NULL is not exempt.

Constant command text receives intentional-shell and environment advice.
Runtime text receives validation and quoting advice, without claiming that
untrusted input has actually reached the call. Target-wide character units
come from the exported type layout, not the linter host. The useful
proposition maps to [clang-tidy command-processor](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/command-processor.html)
and its CERT ENV33-C alias, and to the FreeBASIC equivalents of
[Ruff S602](https://docs.astral.sh/ruff/rules/subprocess-popen-with-shell-equals-true/)
and [S605](https://docs.astral.sh/ruff/rules/start-process-with-a-shell/).
Python subprocess keyword syntax is not a FreeBASIC requirement.

The FreeBASIC runtime's actual Shell and Open Pipe operations are included
on supported desktop, Unix, Android and DOS targets. This follows the
read-only runtime implementations, which invoke system or popen/_popen.
WinCE direct process launch, Xbox XBE launch, browser/Wii stubs and unknown
targets do not inherit that contract. WinCE was inspected, not cross-built.
FreeBASIC's SYSTEM exit statement is unrelated and remains excluded.

## Obsolete BSD memory APIs

FBL-SEC-013 checks bcmp, bcopy and bzero with target-correct C int, size_t
and pointer ABI shapes. It accepts actual SUB forms for the void APIs and
compiler-decoded escaped aliases. The guidance preserves the important
differences: memcmp carries ordering, memmove takes destination first and
supports overlap, and ordinary memset does not establish secure erasure.
These correspond to the three [Clang analyzer insecure API checks](https://clang.llvm.org/docs/analyzer/checkers.html).

No policy applies an automatic rewrite or infers wrapper targets, callback
targets, arbitrary taint paths, or cross-procedure command values.
Missing required model receipts fail selected/required analysis atomically.
There is no source-name fallback when semantic analysis is disabled.

## Verification and counting

The final image passes all 38 native security product cases, all 33
close-on-exec cases and all twelve selected suites, including eight legacy
API cases. All 1,159 frozen inputs match their originals, and all 171
production inputs are pinned. The snapshot contains 8,858,307 source bytes.
See [the qualification receipt](UPSTREAM-AUDIT-NATIVE-SECURITY-125-QUALIFICATION.json).
This is a focused gate, not a fresh run of all 120 registered suites.

The complete linter build has no FreeBASIC compile errors and retains 25
generated-C GCC advisories. Installed fblint reports no errors on the changed
source and fixtures. The final shared-code scope retains 27 naming,
complexity and include-graph warnings; intentionally unsafe legacy fixtures
retain six warnings. No broad suppressions or unrelated rewrites were added.
Qualification also corrected invalid inherited fixtures: C prototypes must
declare CDECL on Win32, NULL needs a definition, and a ByRef ZString ABI uses
explicit BYVAL pointer arguments rather than a numeric ZString default.
Separate native Win32 and Win64 controls retain the calling-convention test.
FBC and the installed linter have not been edited, rebuilt or replaced.
The private candidate output slot is reused after production changes;
no executable backup chain is created. All new scratch remains on E:.

<!-- end of NATIVE-SECURITY-CALLS-AUDIT-125.md -->
