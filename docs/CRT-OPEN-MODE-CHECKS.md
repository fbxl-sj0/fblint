<!--
    Project: fb-linter
    File: CRT-OPEN-MODE-CHECKS.md
    Purpose: Explain compiler-bound C stream mode review.
    Responsibilities: API contracts, target flags, constant values and conservative limits.
    This file intentionally does NOT promise that every reported mode fails at runtime.
-->

# CRT stream mode review

Select `FBL-IO-022` to check constant mode arguments to actual external C
`fopen`, `freopen` and `fdopen` calls, their large-file aliases, and Windows
wide or secure variants. The rule is opt-in and offers no automatic fix.
The compiler already checks FreeBASIC's native `Open` keyword grammar.

External linkage and exact formal passing modes/types establish the API.
Compiler-selected formal identity selects the mode argument even when native
arguments arrive in reverse order. User bodies, unrelated signatures and
indirect targets remain quiet. The original argument and decoded constant
units establish the value; source text is never reparsed as a BASIC literal.

The first C NUL terminates the effective mode. Constant folded expressions,
literal addresses and compatible pointer casts are supported. Pointer arithmetic,
runtime variables, mutable pointed-to storage and unknown conversions are not
treated as known strings. Windows `wchar_t` declarations and native WString
literal storage use the actual selected character width.

The check reviews empty modes, misplaced access characters, undocumented flags,
Windows binary/text conflicts, Windows exclusive creation outside write mode,
and malformed target encoding clauses. Standard access starts with lowercase
`r`, `w` or `a`; update and binary suffixes are allowed in either supported order.
Windows commit, inheritance, caching and temporary-file flags are accepted.
GNU cancellation, close-on-exec and mapping flags are accepted on Linux; Android
close-on-exec is accepted. GNU character-set availability depends on installed
conversion modules, so a nonempty character-set name is not rejected by guessing.

GNU libc deliberately ignores some extra characters and repeated flags.
Its exclusive-create flag is also accepted with read/append modes. A documented
contract review therefore does not imply a guaranteed runtime error. Repeated
flags are not copied from Python's invalid-mode policy into C calls.

Source revisions, required capabilities, original arguments and native payloads
must be valid. Missing evidence and exhausted work limits prevent publication.
Reports use verified physical or macro invocation sites and ordinary suppression
handling. No file access or argument text is rewritten.

References:

- [Ruff PLW1501](https://docs.astral.sh/ruff/rules/bad-open-mode/)
- [Pylint W1501](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/bad-open-mode.html)
- [Microsoft fopen and _wfopen contracts](https://learn.microsoft.com/en-us/cpp/c-runtime-library/reference/fopen-wfopen)
- [GNU stream mode parser](https://github.com/bminor/glibc/blob/master/libio/fileops.c)

Checkpoint `.165` records exact qualification results. Runtime strings and
runtime charset availability remain outside the constant-mode rule. Private
Windows-host frontend tests do not establish native Linux runtime execution.
Shared regression failures are recorded independently of these focused tests.

<!-- end of CRT-OPEN-MODE-CHECKS.md -->
