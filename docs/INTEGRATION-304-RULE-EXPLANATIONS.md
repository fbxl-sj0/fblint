<!--
    Project: fb-linter source integration
    File: INTEGRATION-304-RULE-EXPLANATIONS.md
    Purpose: Record rule-specific summaries for existing diagnostics.
    Responsibilities: Describe changed CLI/catalog guidance and editor access.
    This file intentionally does NOT contain: Diagnostic behavior or release qualification.
-->

# Rule explanation updates, ruleset `.304`

Ruleset `.304` replaces family-level placeholder summaries for seven existing
checks: `FBL-CF-001`, `FBL-DOC-TODO-008`, `FBL-IO-018`, and `FBL310` through
`FBL313`. Their runtime `--explain` output and `docs/RULES.md` now describe the
actual compiler-owned evidence and the boundaries recorded by their providers.

`FBL-CF-001` shares the dead-operation analysis with `FBL610`. `FBL310` uses
validated compiler error 42 diagnostics for unresolved names. `FBL311` counts
compiler-resolved reads, addresses, macro references, ByRef uses, and loop
counter execution when reviewing local values. `FBL312` is limited to reads of
explicit `Any` locals before a definite write. `FBL313` covers local bindings
that hide visible shared globals or constants. The TODO attribution and `Dir`
session summaries describe their own selected syntax and flow checks.

No diagnostic eligibility, messages, severity, rule IDs, selectors, profile
membership, fixes, or upstream dispositions changed. The rule catalog still
contains 886 IDs. The generator now keeps the `FBL-CF-001` text in its summary
mapping, rather than in the family lookup where it could not be used.

VS Code displays these summaries through **Explain Inspection** and the rule
browser. The candidate continues to publish findings through standard
Diagnostics with the rule ID as `Diagnostic.code`; JSONL, `--list-rules`, and
`--explain` remain available to editor agents. No extension code change or
VSIX rebuild was needed.

The `.304` Linux candidate is separate from the `.292` default. Packaged
Windows commands remain `.280`. Candidate
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_304` has SHA-256
`3d5f23dd83df53d476703492370fad58f825318475cf40d1190fa42289f96e60`; its
`--version` reports ruleset `2026.12.304` and `--list-rules` reports 886 IDs.
FBC 1.20.6-1 is at
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`.

This summary update does not claim behavior fixtures, whole-tree
qualification, or release promotion.

<!-- end of INTEGRATION-304-RULE-EXPLANATIONS.md -->
