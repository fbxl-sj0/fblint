<!--
    Project: fb-linter
    File: REDUNDANT-OPTION-CHECKS.md
    Purpose: Explain selected advice for unchanged native default options.
    Responsibilities: Sequential state, physical ownership and proof boundaries.
    This file intentionally does NOT prescribe implicit defaults or automatic edits.
-->

# Redundant default options

FBL-OPT-009 is an explicitly selected convention. It reviews an accepted OPTION
BASE whose entry default and committed value are both zero. Strict and style
defaults stay unchanged. A project may deliberately state its defaults; this
warning is not an array-indexing defect and offers no automatic removal.

```freebasic
#lang "fblite"
Option Base 0  ' Existing default zero, selected advice.
Option Base 1
Option Base 0  ' Necessary restoration, no redundant-default advice.
Option Base 0  ' Existing default is zero again, selected advice.
```

An unchanged BASE 1 is not this default-zero policy. FBL-OPT-004 independently
reviews nonzero defaults and retains its previous behavior.

The counterpart comes from Rubberduck's pinned
[RedundantOption inspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/RedundantOptionInspection.cs).
That inspection considers explicit default BASE and string-comparison options.
FreeBASIC does not acquire VBA OPTION COMPARE syntax from it. Unlike VBA module
options, sequential FreeBASIC BASE changes require the entry-state distinction.

## Native proof and reporting

Accepted ST/STE and complete per-OPTION kind/value receipts establish actual BASE
membership. The statement's entry CTX/OPT default is compared with the committed
CTX/OPT value. This is compiler state, not a local FreeBASIC expression parser.
For example, this compiler commits zero for the numeric token 0.75; rounding its
spelling in a second parser would reach the wrong policy decision.

Includes and active preprocessing retain their actual sequential contexts.
Inactive source and uninvoked macro bodies create no findings. Operand macros
do not move a direct OPTION site, while whole and nested expansions use their
real physical invocation origins rather than macro definitions. Native opening
tokens, FILE digests and decoded raw source retain physical lines and UTF-16
reporting columns through continuations, colons and logical #line remapping.
Root and header suppressions apply at that site.

The shared OPTION consumer now rejects missing or malformed integer receipts
instead of treating a numeric accessor's zero fallback as evidence. Membership,
module/context ownership, duplicates, accepted dialects, committed-value
consistency and source freshness are validated before atomic publication.
Entry-state receipts are required for the selected redundant-default policy.
Existing source, statement, file, lookup and publication bounds remain in force.
Unavailable selected ownership is an analysis failure, not a clean result.
--no-semantic deliberately makes no guesses; --fix and --fix-dry-run do not
rewrite these directives.

The accepted transition model is in docs/redundant-option-094. The prepared
test_redundant_option.ps1 exercises exact sites and damaged genuine exports.
This document describes the implementation, not its qualification. The batch
receipt records the actual gate result once available. Native Linux execution,
semantic self-lint and compiler-source qualification are not claimed.

<!-- end of REDUNDANT-OPTION-CHECKS.md -->
