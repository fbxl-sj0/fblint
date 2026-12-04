<!--
    Project: fb-linter source integration
    File: INTEGRATION-301-BRANCH-CLONE-WITH.md
    Purpose: Record compiler-backed WITH receiver coverage for branch-clone analysis.
    Responsibilities: Explain the facts, consumer boundary, candidate and editor interface.
    Does not contain: Focused behavior qualification or release-promotion claims.
-->

# Branch-clone WITH receivers: ruleset 2026.12.301

Ruleset `.301` extends existing `FBL-BOOL-009` to compare nested `WITH` bodies.
The compiler observations are parser-owned because FreeBASIC promotes `WITH`
expression temporaries into its implicit lexical scope and clears their TEMP
flag before the body is parsed. A later TEMP scan cannot reliably distinguish
those receiver locals from unrelated generated symbols.

## Compiler observations

`cWithStmtBegin` preserves the original expression identity immediately after
`cExpression`, then records the selected receiver base, pointer form and
implicit scope after `WITH` lowering is complete. The semantic model emits:

- one `with-receiver-input:<BLK>` K row for the original expression, selected
  base, pointer flag, scope and ordered local count;
- dense `with-receiver-local:<BLK>:<ordinal>` rows and H witnesses for each
  scope-owned receiver local;
- separate per-module receiver and local counts; and
- `with-receiver-inputs` only when full semantic and macro-provenance facts are
  available.

No compiler symbol or AST pointers leave the observer. Module counters reset
with each module, and bounded counts reject incomplete exports before a consumer
can publish a finding.

## Consumer boundary

`fb_linter_branch_clone_with.bi` validates exact `BLK` and header-statement
ownership, module counts, lexical scope ancestry, unique scopes, local symbols,
cleanup facts and all receiver H witnesses. It rejects duplicate, missing,
cross-owner or out-of-range receipts. The body key retains the original
receiver expression, selected base, pointer form, ordered local types and
cleanup behavior, selected header operations, and nested body operations.

The comparer handles nested IF, SELECT, WHILE, DO, FOR, SCOPE and WITH blocks.
Missing required compiler facts refuse semantic analysis. Unsupported control
structures do not produce a body match. The rule preserves condition and
receiver evaluation and offers no rewrite or source-text fallback. The Clippy
`if_same_then_else`, clang-tidy `bugprone-branch-clone`, and Ruff SIM114 rows
remain partial until this candidate receives focused behavior qualification.

## VS Code and agent interface

The finding keeps the existing `FBL-BOOL-009` ID, so the extension continues to
publish it through standard VS Code Diagnostics with the rule ID as diagnostic
code. Existing Explain Inspection, ignore-rule and result navigation actions
remain available. The `.301` executable also retains `--format jsonl`,
`--list-rules` and `--explain FBL-BOOL-009` for agent and CI use.

Modules with a `WITH` block require the FBC capability
`with-receiver-inputs`. Modules without `WITH` can still use the existing
branch checks with older full models. For the new path, select the `.301`
linter candidate and matching FBC candidate together in VS Code.

## Candidate and limits

The FBC candidate is
`/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256
`a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`.
The linter candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_301`, SHA-256
`4a59278df27d93ba822897fb258dc80a71f1a6f9f078de974f36c6d33ca247d3`.
Its `--version` reports ruleset `2026.12.301`; `--list-rules` reports 885 IDs;
`--explain FBL-BOOL-009` shows the new WITH scope; and help lists the JSONL,
rule-list and explanation options.
The product Linux default remains `.292`, and the packaged Windows commands
remain `.280`.

No behavior fixture, whole-tree suite, independent-reader qualification or
release promotion is claimed. The official upstream disposition remains
partial and receives no new coverage credit in this source-only integration.

<!-- end of INTEGRATION-301-BRANCH-CLONE-WITH.md -->
