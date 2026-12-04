<!--
    Project: fb-linter namespace policies
    File: NAMESPACE-IMPORTS.md
    Purpose: Explain broad and header-global namespace-import conventions.
    Responsibilities: Scope, header options, native evidence and safe reporting.
    This file intentionally does NOT prohibit imports in the default profile.
-->

# Namespace import policies

## Broad imports

`FBL-INC-015` advises against explicit `Using` directives when the project's
policy favors qualified names. It is enabled by the style profile or explicit
selection, not by the default strict profile. Imports are valid FreeBASIC;
this is an opt-in convention, not a compiler error.

```text
fb_linter.exe --compiler C:\FreeBASIC\fbc.exe --select FBL-INC-015 project.bas
fb_linter.exe --profile style --require-semantic project.bas
```

## What is checked

Every compiler-accepted explicit import is covered, whether at module scope,
inside a named namespace or inside a procedure. A comma-separated list produces
one finding at its opening `Using`. Qualified references, implicit anonymous
namespace and enum imports, comments, string literals, inactive branches and
`Print Using` are not imports. A legacy `Option NoKeyword Using` variable is
not classified by its spelling.

Imports introduced by macros are reported at the physical outer invocation.
Repeated generated imports sharing that site produce one finding. A macro in
the namespace operand does not replace the written `Using` location. Included
headers retain their physical sites and are deduplicated across supplied roots.
Logical `#Line` coordinates never replace the physical report location.

The useful upstream convention is
[google-build-using-namespace](https://clang.llvm.org/extra/clang-tidy/checks/google/build-using-namespace.html).
Its check includes procedure-local imports as well as global ones. FreeBASIC
does not have C++ selective using-declarations or user-defined literal namespace
semantics. Qualified names are the applicable alternative; calling a FreeBASIC
namespace `std.literals` does not grant the unrelated C++ exemption.

## Pylint wildcard-import review

Pylint `W0401` warns on an explicit broad import, rather than proving that
an imported name is unused or a collision already exists. Its official
[wildcard-import reference](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/wildcard-import.html)
and [imports checker at revision 86808dc60f5a2e4aeb44bc215af99be0de0d9a3e](https://github.com/pylint-dev/pylint/blob/86808dc60f5a2e4aeb44bc215af99be0de0d9a3e/pylint/checkers/imports.py)
establish that occurrence policy. The Python-specific optional `__all__`
exception has no FreeBASIC declaration equivalent.

FreeBASIC `Using` adds all accessible namespace members to unqualified name
lookup. It is not a Python module loader and does not copy declarations;
those differences do not remove the useful broad-visibility convention.
`FBL-INC-015` implements that convention across every accepted explicit
scope. Qualified names remain quiet. Empty namespaces still count as broad
imports because future members also participate in lookup; an existing name
collision or use is not required. No duplicate diagnostic ID is added merely
because another upstream catalog describes the same proposition.

Checkpoint `.166` requalifies all 60 broad-import cases on the same candidate
as the new non-counted-loop policy, with the current schema-27 producer and
no broad-profile exclusions. The tests include real members, comma lists,
local/namespace/module scopes, linkage aliases, implicit import exclusions,
legacy removed keywords, `Print Using`, inactive code, macro expansion,
six encodings, included/shared headers, configuration and suppressions.
Damaged operation/receipt counts, keyword-based coordinated omission and
stale source models refuse without publishing findings. The exact-image
receipt is `UPSTREAM-AUDIT-MANUAL-LOOP-166-IMPORTS.json`; this requalification
does not assert native Linux execution or installation.

## Global imports in headers

`FBL-INC-016` is the independent header policy. It reports a written `Using`
directly at module scope in an included file. Imports inside a named namespace,
procedure, `Scope` or `Extern` block are not global imports. A main `.bas` file
is not a header by default, even if `#Line` supplies a logical `.bi` filename.

Every physically included file qualifies, regardless of its extension. Include
guards, `#pragma once` and a private-implementation comment do not change that
policy. For main-source files, `--global-import-header-extensions` selects
case-insensitive suffixes; the default is `bi;inc`. Entries are semicolon-separated
suffixes, not paths or wildcard patterns. An optional leading dot is normalized;
an empty entry represents an extensionless file. The same setting is available
as `global-import-header-extensions` in project configuration. CLI settings take
precedence over configuration.

```text
fb_linter.exe --select FBL-INC-016 project.bas
fb_linter.exe --select FBL-INC-016 --global-import-header-extensions "bi;inc;bas" project.bas
```

Unlike the broad policy, an import whose opening keyword comes from a macro is
exempt. A macro in the namespace operand does not exempt a physically written
`Using`. Implicit anonymous-namespace and enum imports are also quiet. Included
files keep their physical locations, including when their filenames are selected
through a macro. Logical filename remapping cannot create or conceal a header.

The upstream reference is
[google-global-names-in-headers](https://clang.llvm.org/extra/clang-tidy/checks/google/global-names-in-headers.html).
Its C++ selective using-declaration branch has no FreeBASIC equivalent. The
useful namespace-directive behavior is covered by native FreeBASIC imports.

Both policies are opt-in through explicit selection or the style profile. A
global header import can therefore produce one finding for each independent
policy. Ignoring or suppressing one ID does not silently disable the other.

## Compiler evidence and refusal

Native `SOP` facts select accepted namespace-import operations. The semantic
reader stores these records in append order, so their record numbers are not
statement IDs. The policy follows each explicit statement reference into the
bounded native statement table. Compiler keyword identities independently
check that no accepted `Using` statement lost its import operation.

Source-header receipts bind each import to its source and receiving namespace.
These properties are keyed by the module's global namespace even for a local
import. Per-source closure counts and the producer capability are validated
before collection. Fresh source revisions and decoded opening or invocation
locations are checked before any finding is published. Missing, contradictory
or stale facts produce an operational refusal, not a clean result or partially
published advice.

Header-global classification additionally uses native statement and compound
parents and the receiving namespace identity. Importing the global namespace
from inside a procedure is not proof of global scope. A parentless global
statement with a contradictory receiving namespace is refused. Only positive
macro identities represent an expanded opening; a missing macro record uses
the reader's negative sentinel. Source freshness is checked even when there
are no candidate findings, so a stale no-import model cannot hide a new import.

No automatic fix is offered. Removing an import can change name lookup and
would require qualifying all affected references. `--fix` leaves source bytes
unchanged. Existing per-site suppressions and `--ignore FBL-INC-015` apply.
The same non-writing and suppression behavior applies independently to
`FBL-INC-016`.

## Qualified checkpoint and release limits

`UPSTREAM-AUDIT-NAMESPACE-IMPORTS-147-QUALIFICATION.json` pins the candidate
and unchanged namespace compiler. All 60 focused cases pass, including native
Windows/Linux frontend profiles, supported namespace dialects, macro openings,
headers, source encodings, suppressions and coordinated missing-fact refusal.
The same image passes 94 namespace-comment cases, 50 anonymous-header cases,
29 post-tested-loop cases, two committed lexical-mode frontend controls and the
product CLI suite. Linux frontend checks are not native Linux execution.

Broad-profile controls explicitly ignore `FBL-RET-007` in this scoped run because
the frozen namespace compiler lacks the newly required `procedure-exit-inputs`.
This is an opt-in test parameter recorded in each receipt; normal test defaults
are unchanged. The initial unisolated failure is retained. Two broader suites
still refuse missing `function-result-inputs` or `procedure-exit-inputs`:
default-argument calls and namespace inception. They are not reported as passes.
Combined release and whole-tree qualification remain false.

The build had no source drift while FBC read BASIC. Six other/shared source
files changed later and are recorded separately. Neither FBC nor the installed
`.099` linter was rebuilt or replaced. Installed lexical review found zero
errors, with integration advice and standalone-include references retained;
no warning-free claim or broad suppression is made.

Reproduce the focused, isolated gate with:

```powershell
.\test_namespace_imports.ps1 `
    -LinterPath .\fb_linter_easy_candidate.exe `
    -CompilerPath C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-namespace.exe `
    -ProfileIgnore FBL-RET-007
```

Omit `-ProfileIgnore` for the normal complete-profile gate once a producer with
the new facts is available. All source, tests and receipts remain in `C:\fblint`.

### Header-global checkpoint .148

`UPSTREAM-AUDIT-GLOBAL-HEADER-IMPORTS-148-QUALIFICATION.json` pins candidate
`4E1B88963ADFB3F19BC28E661E5048F562B4E8915155623CF456D7E4CFCDD53B`.
All 78 header-global cases, 60 broad-import cases, 50 anonymous-header cases and
product CLI pass on those bytes. The shared suffix helper preserves the existing
anonymous-header policy, including its option validation. Six source encodings,
Windows/Linux frontend profiles, supported per-dialect syntax, include scopes,
macro exceptions, configuration precedence and atomic damaged-model refusal
are covered. A stale no-import model cannot silently accept a newly added import.

The first header check incorrectly treated missing macro metadata as zero rather
than the reader's negative sentinel. That real defect was fixed before final
qualification. Native probing also established that `Scope` is illegal in
`fblite`; the dialect fixture now selects its language in the root module and
uses only valid controls for that dialect. Early failures remain recorded.

The scoped broad-profile runs explicitly ignore `FBL-RET-007`, `FBL-OPT-001`,
`FBL-OPT-002`, `FBL-OPT-003`, `FBL-OPT-005`, `FBL-OPT-006`, `FBL-OPT-007` and
`FBL-OPT-008` because this frozen producer lacks their newer inputs. This is
test isolation, not a relaxation of the normal quality gate. Three later
shared-source changes are outside the frozen image's qualification. Installed
lexical review has zero errors and 76 reviewed advice warnings across eight
inputs. Neither compiler nor installed linter was replaced; combined release,
whole-tree qualification and native Linux execution remain unclaimed.

<!-- end of NAMESPACE-IMPORTS.md -->
