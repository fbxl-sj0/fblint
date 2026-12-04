# Ruleset 2026.12.336: array rule explanations

Ruleset `.336` gives the legacy array checks `FBL520` through `FBL523`
specific summaries in the runtime, catalog generator and rule index. Their
family is now `array safety`, matching the newer array policies.

- `FBL520` describes implicit array bounds in accepted compatibility modules
  without an `OPTION BASE` route. Explicit-bound declarations and dialects
  that reject `OPTION BASE` are outside the advice.
- `FBL521` describes an implicit-bound `REDIM` when the module has no accepted
  `LBOUND` or `UBOUND` query. Query presence is module-wide and does not prove
  that the query applies to the resized array or validates accesses.
- `FBL522` describes access to the same local dynamic array after `ERASE`,
  without a known intervening resize on the accepted unique predecessor path.
  Opaque effects, joins and unknown storage do not prove an erased state.
- `FBL523` describes compiler-selected `REDIM PRESERVE` inside a loop when
  bounds are available but no recognized multiplicative or left-shift growth
  term appears. Nested-loop advice remains in `FBL-ARR-008`; upper bounds that
  add one remain in `FBL-LOOP-009`.

These are explanation and family updates only. Rule IDs, activation, findings,
messages and upstream dispositions are unchanged. The catalog remains at 886
IDs.

The VS Code extension requests `--engine all --list-rules` for its rule
browser, `--engine all --explain <rule>` for hovers and Explain Inspection, and
JSONL for stable machine-readable findings. These same CLI contracts let AI
clients retrieve rule details and structured diagnostics without duplicating
the rule definitions.

The candidate is `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_336`.
Its build evidence and SHA-256 are recorded in the `.336` static review
checkpoint in `fblint_289_static_review.md`.
