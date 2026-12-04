<!--
    Project: fb-linter runtime termination advice
    File: RUNTIME-STOP-CHECKS.md
    Purpose: Explain compiler-selected STOP calls and their reporting sites.
    Responsibilities: Target proof, source provenance, limits and verification.
    This file intentionally does NOT prescribe exit handling or rewrite APIs.
-->
# Runtime STOP calls

FBL-CF-012 reports actual calls to the compiler's runtime STOP procedure.
FreeBASIC binds this procedure to fb_End: it terminates the process. It does
not enter a debugger like VBA STOP. Review whether each call belongs in a
release build; the diagnostic does not claim that a call is reachable.

The [upstream Rubberduck inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/StopKeywordInspection.cs)
locates parsed VBA STOP instructions. FreeBASIC uses a procedure, so a name
match is insufficient. A namespaced user procedure named Stop must not hide
an unrelated runtime call, and an address reference is not a call.

## Evidence and scope

Accepted schema-27 N/K call facts must select a runtime-origin procedure
named STOP with alias fb_End. OWN and parsed ST/STE records identify the
statement. The physical callee B/LOC identifies a direct call; a generated
call uses its MR origin and the physical root macro invocation instead.
The parser binds a direct callee before its arguments, so taking its address
inside an argument does not create a second review site.

Included code, inline branches, nested/repeated macros, line remapping,
continued source and normal suppression rules retain physical locations.
Multiple generated calls at one macro invocation produce one review site.
Fresh FILE revisions and source words are checked before any STOP findings
are published. An incomplete wanted site rejects the whole family for that
root; a truncated analysis cannot look like a clean result.

Source procedures, source-owned foreign aliases, strings, comments, inactive
preprocessor branches and address-only references stay quiet. Procedure-pointer
calls are not guessed from an initializer: no points-to analysis is claimed.
This rule does not subsume SYSTEM, END, C exit functions or every termination
API. It has no automatic fix and changes neither ABI nor exit behavior.

Work and source verification use the shared 8-million-operation,
4096-file and 64-MiB limits. Missing compiler data is quiet for an optional
run, but explicit selection or --require-semantic produces an operational
failure. --no-semantic disables this compiler-owned advice.

## Verification

test_stop_calls.ps1 checks exact independently marked physical sites, namespace
and foreign targets, macro origins, address controls, suppressions and atomic
rejection of damaged genuine models. The fixture's termination calls are
inside private routines that the native control never executes.

The Windows and Linux checks are frontend checks. The native safe control
executes on Windows; native Linux execution is not claimed. Tests also cover
six source encodings and the fb, deprecated, fblite and qb dialects.
Existing proposed-rule STOP checks share the same scoped assertions as the
full runner. No compiler source change or rebuild was needed.

<!-- end of RUNTIME-STOP-CHECKS.md -->
