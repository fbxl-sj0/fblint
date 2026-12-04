<!--
    Project: fb-linter declaration presentation policies
    File: PARAMETER-NAME-CHECKS.md
    Purpose: Explain compiler-backed prototype parameter naming advice.
    Responsibilities: Scope, intentional exclusions, evidence and configuration.
    This file intentionally does NOT prescribe ABI changes or automatic renames.
-->
# Prototype parameter names

FBL-API-020 reports a written, unnamed prototype parameter when the compiler
also records a definition or an actual overridden base method. Naming the
interface can explain its purpose even when the definition uses a different
local name. Declaration-only foreign APIs are not warnings merely because
FreeBASIC permits their parameters to be anonymous.

The policy is enabled by the `style` profile or explicit selection:

```powershell
C:\fblint\fb_linter.exe --select FBL-API-020 --require-semantic project.bas
C:\fblint\fb_linter.exe --profile style --honor-suppressions project.bas
```

This is a useful FreeBASIC analogue of clang-tidy's
[readability-named-parameter](https://clang.llvm.org/extra/clang-tidy/checks/readability/named-parameter.html),
whose implementation excludes functions lacking a definition unless they are
overrides. It is not a blanket named-argument requirement or a check on every
anonymous callback type. A finding is advisory and proposes no automatic edit.
No procedure type, exported signature or calling convention is changed.

## Evidence, not inferred signatures

The existing schema-27 `formal-parameter-spans` capability supplies an original
`DCL` occurrence and its complete physical `LOC formal` range. The declaration's
original empty name matters; a final canonical parameter can have a body name
without the prototype itself having one. Canonical identities follow the
compiler's `H canonical-symbol` relationships. `P` body membership uses the
actual procedure field because those records are indexed by occurrence, not
procedure ID. `J` is a jump-table record and is not symbol replacement evidence.

A source range is checked against the current file's size and SHA-256 before
the shared source decoder/comment masker inspects it. Its first-token observation
must agree with a nameless formal: `As`, `ByVal`, `ByRef`, or `(` for a
compiler-confirmed descriptor. Emptying a named declaration in a damaged model
does not turn the identifier's range into proof of an anonymous parameter.
Physical paths and UTF-16 columns remain correct for includes, non-BMP text,
wide source encodings and `#Line` remapping.

Source files, cached bytes, relationship traversal and finding publication
share the formal-policy bounds: 4,096 files, 64 MiB and one million work units.
Findings are collected before publication. Required missing evidence, stale
source or exhausted work returns an operational failure without a partial set
of this rule's findings. An older compiler without the optional capability is
quiet in automatic style analysis; explicit selection or required semantic
analysis does not claim the check succeeded.

## Deliberate exclusions

Anonymous callback signatures, variadic sentinels, implicit receivers and
macro-generated formals are not naming findings. An intentional block comment
inside the physical formal excludes it, including nested block comments.
Comment-like characters inside a string default do not count as documentation.
Unlike clang's narrower comment-position exception, this FreeBASIC policy
accepts a block comment anywhere inside the individual formal.

Configured tag types also remain unnamed:

```toml
ignored-unnamed-parameter-types = "Framework.Tag; Framework.UnusedSlot"
```

The equivalent CLI option is `--ignored-unnamed-parameter-types`. Names match
the resolved scalar type's exact source-qualified name, case-insensitively.
There are no built-in C++ tag exemptions. An unqualified `Tag` does not exempt
`Framework.Tag`; a pointer or descriptor array of that type is not a scalar
tag. Lists are bounded to 16,384 characters, each qualified name to 128, with
nonempty identifier components. Commas and semicolons are accepted separators.
CLI settings override configuration; `--show-settings` reports the effective
normalized value. Normal rule-specific suppressions work independently.

The regression runner checks exact sites, renamed interfaces and locals,
no-definition controls, actual and abstract overrides, callbacks, descriptors,
string defaults, jump tables, tag configuration, suppressions, six encodings,
four dialects, Windows/Linux frontend models, native Windows behavior, older
producer compatibility and deliberately damaged transports.

<!-- end of PARAMETER-NAME-CHECKS.md -->
