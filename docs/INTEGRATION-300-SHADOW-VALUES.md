<!--
    Project: fb-linter source integration
    File: INTEGRATION-300-SHADOW-VALUES.md
    Purpose: Record the compiler-backed shadow-value rule integration.
    Responsibilities: Explain parser ranges, rule boundaries, build identity and editor interfaces.
    Does not contain: Focused behavior qualification or release-promotion claims.
-->

# Shadow value rules: ruleset 2026.12.300

Ruleset `.300` connects `fb_linter_shadow_values.bi` to the shared
`RunBindingScopeChecks` provider. The previous handoff in
`UPSTREAM-SHADOW-VALUES-HANDOFF.md` describes a private Windows candidate and is
retained as historical evidence; the current Linux implementation is built from
the active FBC source tree.

## Compiler observations

`fbSemanticModelDeclarationInitializer` now has a declaration in
`semantic-expressions.bi` and parser call sites in `parser-decl-var.bas`:

- `hEmitVarDecl` records one explicit `DIM` initializer after its bounds and
  before the next declaration. The `BYREF` route records the original root
  before address-based lowering.
- `cAutoVarDecl` records the original `VAR` expression before it adds the new
  symbol and declaration binding. Copy initializers also emit the compiler
  selected source-assignment target used by conditional-initialization rules.
- The writer exports the expression, binding and macro-reference intervals,
  plus independent `K` and `H` receipts. Shadow classification requires
  complete local-initializer coverage before it can publish findings.

`FBL-DECL-022` now follows the actual enclosing `SCOPE` and `FOR` owner chain,
so unrelated sibling blocks do not enter lookup. Parameter bindings without a
statement identity are treated as present at procedure entry. The existing
local/global and type-collision checks retain their independent selection.

## Rule behavior

The new rules are explicit-only:

- `FBL-DECL-036` identifies a source local that hides the nearest earlier
  enclosing variable or parameter while its initializer preserves the same
  storage through grouping or address/dereference changes.
- `FBL-DECL-037` identifies a source local whose initializer uses the hidden
  binding.
- `FBL-DECL-038` identifies a source local with no initializer or an
  initializer that does not use that binding.

The implementation uses compiler-resolved symbols and parser-owned source
intervals. It does not infer aliases from spelling, cross procedure boundaries,
or rename code automatically. All three Clippy mappings remain partial pending
focused behavior qualification.

## VS Code and AI interfaces

The VS Code extension consumes these as standard Diagnostics with the rule ID
as the diagnostic code. Its existing Explain Inspection and Ignore Rule actions
apply; there is no automatic rename quick fix. For agents and other automation,
the candidate exposes `--format jsonl`, `--list-rules`, and `--explain` alongside
the ordinary lint and repair-plan CLI.

The Linux candidate is
`/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_300`, SHA-256
`13AA2EB5A8B085A1FF22146C681858A66E41188463E326D3C3C82B4D85C9067E`.
Select it explicitly in VS Code to review the new rules. The normal Linux
`fb_linter` remains `.292`; the packaged Windows commands remain `.280`.

## Build and current limits

FBC 1.20.6-1 was built in the isolated directory
`/home/jkfirth/fbc/build/fblint-shadow-candidate`; its SHA-256 is
`005C37A933FB55CAB7DC5BBF789D89343250689AD447215B0295A4E00472869B`.
FBC 1.20.6-1 and GCC 15.2.0 built and linked the linter candidate. Its version,
885-rule catalog, explanations for `FBL-DECL-022` and `FBL-DECL-036` through
`FBL-DECL-038`, `--help` options, and VS Code CLI capabilities were checked.
The generated check registry reports 431 providers and the rule catalog reports
885 IDs.

No focused behavior fixture, whole-tree suite, or release promotion is claimed
for `.300`. The upstream inventory now has 3111 entries: 529 mapped, 261
partial, 170 deferred, 2151 not applicable, and zero unreviewed. Focused
qualification remains the next step before these new mappings can move beyond
partial.

<!-- end of INTEGRATION-300-SHADOW-VALUES.md -->
