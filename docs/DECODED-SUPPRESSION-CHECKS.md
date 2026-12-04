<!--
    Project: fb-linter source-cache policies
    File: DECODED-SUPPRESSION-CHECKS.md
    Purpose: Explain family-independent decoding of suppression comments.
    Responsibilities: Correct encoded source views, cache ownership and limits.
    This file intentionally does NOT change the compiler or rewrite source bytes.
-->
# Suppressions in encoded source

When `--honor-suppressions` is active, UTF-16 and UTF-32 source-cache entries
retain the decoded physical lines independently of which rule is selected.
The existing cache byte and line limits still apply. ASCII and UTF-8 use their
existing views; the original bytes remain available for layout and repair checks.

Previously the decoded view was gated by a list of selected security, naming,
contract and other consumers. Selecting `FBL-STYLE-010` or `FBL-BOOL-007` alone
did not enable one of those families. A semantic diagnostic could have a correct
compiler-owned line and column but still ignore its suppression because the
shared publisher was reading UTF-16 or UTF-32 bytes as ASCII comments.

The fix makes honoring source directives an independent reason to decode the
cached file. It does not add another diagnostic-specific whitelist. Root and
included-file publishers continue to own their suppression records, and used
root directives still participate in `--report-unused-suppressions`. The
`--no-suppressions` control continues to report the otherwise hidden findings.

`test_decoded_suppressions.ps1` selects only the existing `FBL-BOOL-007` check.
Its 24 cases cover six root/header encodings on Windows/Linux models with
honoring both enabled and disabled. The nested-conditional runner independently
checks the same boundary for the new style policy and checks used directives.
Those models are Linux frontend evidence, not Linux native execution.

<!-- end of DECODED-SUPPRESSION-CHECKS.md -->
