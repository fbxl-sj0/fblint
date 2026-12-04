<!-- Project: fb-linter SDK include restrictions
File: UPSTREAM-RESTRICTED-INCLUDE-HANDOFF.md
Purpose: Transfer native SDK-root allowlist policy with its exact qualification.
Responsibilities: Scope, file identity, project settings and adoption limits.
This file intentionally does NOT authorize installation or inventory credit.
-->

# Native SDK header restrictions

Private-ready FBL-INC-027 implements the meaningful FreeBASIC counterpart of
[portability-restrict-system-includes](https://clang.llvm.org/extra/clang-tidy/checks/portability/restrict-system-includes.html).
LLVM 21.1.0 source, header, four focused tests and license are pinned under
build/restricted-include-work/upstream. Dedicated integration retains shared
composition, combined acceptance, installation and upstream disposition.

## Explicit project policy

```text
--select FBL-INC-027
--restricted-include-roots "C:/FreeBASIC/inc"
--allowed-sdk-includes "crt/*;!crt/process.bi;fbgfx.bi"
```

The matching config keys are restricted-include-roots and allowed-sdk-includes.
Roots are existing absolute host directories, not guessed system locations.
Empty roots disable the policy. An empty allowlist denies headers in configured
roots. Allowed patterns match the canonical root-relative path using * and ?;
leading ! excludes, and the last match wins. The most specific overlapping root
determines the relative name. Matching follows the host's existing path policy,
independent of code-generation target. Configuration has finite count/length
bounds and rejects malformed entries and duplicate physical root aliases.

FreeBASIC has no C system-header classification. The rule uses the compiler's
real resolved target and explicit roots rather than quotes, requested basenames
or a hardcoded installation directory. It resolves directory junctions and real
target paths, so a request alias does not disguise a scoped SDK header. A sibling
directory with a common name prefix is outside scope. Hard links retain their
opened canonical pathname's directory scope; this is not a global file-ID policy.

Direct and transitive source requests, macro filenames and include-once outcomes
are covered. Inactive requests are absent. Native compiler preincludes are quiet.
Physical source origins, actual target files and counted source closures remain
mandatory even when an allowlist would suppress advice. Target and root identity
and all source digests are rechecked before atomic publication. No automatic
header removal is offered because include contents can affect program behavior.
CONTRACT.md in the private packet documents exact policy and resource invariants.

## Implementation and proof

Consumer SHA-256: `91094A283B3D5D26601118C26E7465BF8B2D4157F6505D34A329F775A2952E11`.
Unchanged producer SHA-256: `4168AE88B134115D26BC5B9AECCF84E3C1B5F2FA2A12CF22BD665CE2EA620F63`.
READY SHA-256: `1364467682D0C21387F5C1249DF94220B37454017B42EA591DC5A13CF022E82F`.
Focused counts: `{"CONFIGURATION": 16, "CONTROLS": 16, "DIRECT": 17, "MULTI": 2, "PARENT": 2, "WORKFLOW": 25}`.

No compiler or reader-format change is required. Existing native include facts
already provide the selected paths, request origins and source closure. The
common launcher requests includes only when configured roots enable this rule.
The host file resolver adds an optional directory mode; Windows uses checked
metadata-only directory handles and POSIX uses realpath plus a directory check.
Existing regular-file behavior is preserved by default and compared against the
exact parent on a positive duplicate-include case.

Direct cases cover allow/deny precedence, full-pattern matching, repeated and
transitive requests, sibling boundaries, nested roots, preincludes, root spelling,
text/binary models and Win32/Linux models. Workflow gates cover TOML-style
configuration, fblite/deprecated/QB, source encodings, physical remaps, actual CRT
headers, root and target junctions, jobs 1/4, six measured cache transitions,
stale sources, empty policy and advice-only --fix. Shared header sites are
deduplicated across roots. Real two-module export retains source ownership;
missing late-module capability produces no partial diagnostics. Sixteen damaged
fact cases also cover quiet allowlists and unavailable target files. Sixteen
invalid policies fail before compiler invocation.

Strict installed lint covers 51 authored and overlaid
BASIC files. Summary: `{"applied_fixes": 0, "errors": 0, "files": 51, "fixed_files": 0, "info": 0, "planned_files": 0, "planned_fixes": 0, "type": "summary", "warnings": 3}`.
The exact advisory list and file hashes are retained in
RESTRICTED-INCLUDE-LINT01.json. The inherited help line has 416 characters
against its 400-character limit. Configuration-error Print statements follow
the existing command-line parser convention and are user-facing diagnostics;
their debugging-output advice is contextual.

## Adoption boundary

The bounded consumer patch changes 10 source
files over sealed include-order READY70E9C513. It passes git apply --check,
application and exact postimage hashes using temporary preimages inside this
packet. Build/include inputs, scripts and qualification receipts are pinned.
The unchanged producer retains its historical native object/source boundary;
intervening compiler development requires combined integration qualification.

```text
build/restricted-include-work/restricted-include-consumer-adoption.patch
```

Integration must merge the directory resolver extension, source-family request,
policy and CLI changes with current source and regenerate registry/wiring.
Shared generated files should not be replaced wholesale by historical overlays.
This packet changes no shared implementation or installed executable and grants
zero inventory credit. Reservation READY/released; the full goal remains active.

<!-- end of UPSTREAM-RESTRICTED-INCLUDE-HANDOFF.md -->
