# Control-transfer checks

Ruleset 2026.10.047 replaces the schema-27 implementations of `FBL-CF-010`
and `FBL-CF-011` with compiler-owned statements, scopes and control targets.
Both rules still require explicit selection. There is no automatic rewrite.

`FBL-CF-010` reports an ELSE or ELSEIF alternative when every preceding arm
has no normal fallthrough. Inline and continued statements, nested branches,
selected preprocessing, macro expansions, resolved labels, loop transfers,
CASE dispatch and program END are included. A loop exit inside a nested loop
does not automatically exit its enclosing IF. An ELSEIF chain with an earlier
fallthrough arm is not flattened on the strength of its final arm alone.

`FBL-CF-011` compares a written RETURN, EXIT or CONTINUE target with natural
fallthrough. Only structural flow and compiler-owned cleanup may intervene.
This covers nested procedure and loop tails, CASE tails, comments and
continuations. Value returns, GOSUB returns, remaining user operations and
loop tests are not mistaken for redundant terminal statements. Native tests
compare explicit and implicit lexical destruction, including scoped objects.

The reader validates the observed CB/CN/CE/CL graph against branch, label and
J table receipts. For GAS, it recognizes the compiler's precise nested
bounds-check/indexed-jump/table sequence using typed identities and EV edges.
The sequence's destinations are the compiler's J/default labels, not the
generic CE fallthrough of its container. CASE entry scopes provide an
additional check against missing paired table records. Other nested, assembly,
indirect and GOSUB transfers remain unknown and cannot prove an unnecessary
alternative. Conditions retain all observed paths; no guessed constant values
or interprocedural no-return inference are used.

Missing required evidence and exhausted budgets fail analysis before either
rule publishes findings. Missing expansion coordinates instead produce
explicitly unlocated findings. Existing selection, ignore and optional
`--honor-suppressions` behavior is retained. Older supported compiler transports
keep their previous narrow checks; compiler-less input does not invent proofs.

Preserve lexical scopes, declarations and destruction order when changing a
branch. A redundant ELSE and redundant RETURN can describe separate valid
changes to the same original code. Reanalyze after either change; applying both
suggestions together without rechecking can change its behavior.

`test_control_transfer_rules.ps1` has source and receipt sections. It checks
six encodings, Windows/Linux preprocessing, replayed win32/win64/Linux graphs,
exact sites, selection, suppression, independent roots, missing receipts and
runtime-checked production-reader bounds. Linux coverage is front-end coverage,
not execution of a native Linux linter. Clippy's broader continue-else inversion
remains a separate, unfinished part of `needless_continue`.

<!-- end of CONTROL-TRANSFER-CHECKS.md -->
