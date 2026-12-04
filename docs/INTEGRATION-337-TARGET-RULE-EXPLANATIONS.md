# Ruleset 2026.12.337: target rule explanations

Ruleset `.337` gives 18 existing target-policy IDs source-specific summaries
and makes their emitted families useful to CLI and editor clients.

- `FBL700`, `FBL701`, `FBL710`, `FBL720`, `FBL730`, `FBL731`, `FBL740`,
  `FBL750`, `FBL754`, `FBL780` and `FBL781` describe target-gated runtime
  availability and lifecycle/input constraints under `target portability`.
- `FBL770` and `FBL771` use `embedded targets` for absolute temporary paths,
  `ScreenRes`, and compiler-declared framebuffer variables or fields.
- `FBL790` and `FBL791` use `retro target compatibility` for command-line
  queries and compiler-valued absolute asset paths.
- `FBL733`, `FBL734` and `FBL737` use `graphics compatibility` for discarded
  `ScreenRes` status, legacy mode 13 and cursor-position requests.

The descriptions state the target gates and selected compiler/runtime facts.
They preserve limits such as the routine-level screen observation cue, the
`SetMouse` omitted-coordinate sentinel, and the framebuffer-name convention.
These are explanation and family changes only; finding eligibility, messages,
IDs, and upstream dispositions are unchanged.

VS Code gets these details through `--engine all --list-rules` and
`--engine all --explain <rule>`. Stable IDs and JSONL diagnostics continue to
serve editor, AI and other machine clients. No separate extension-side rule
descriptions are maintained.

The cumulative Linux candidate is `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_337`.
Its build and interface evidence, including SHA-256, is recorded in the `.337`
static review checkpoint in `fblint_289_static_review.md`.
