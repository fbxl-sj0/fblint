# Ruleset .316: compiler option rule explanations

Ruleset `.316` gives specific summaries to `FBL-OPT-001` through `FBL-OPT-003`
and `FBL-OPT-005` through `FBL-OPT-008`. The existing `OPTION BASE` summaries
for `FBL-OPT-004` and `FBL-OPT-009` are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-OPT-001` | An accepted `OPTION` follows another parsed non-OPTION statement in the compilation module. Empty separators and preprocessor-only text do not establish prior content. |
| `FBL-OPT-002` | A module contains a second accepted `OPTION`; review repeated or conflicting defaults. The check uses parsed directives and module order. |
| `FBL-OPT-003` | A `DIM` or `REDIM` dimension omits its lower bound and uses the module's `OPTION BASE` default. A zero-upper-bound single-element case is exempt. |
| `FBL-OPT-005` | With `OPTION ESCAPE` active, a parsed string literal contains a backslash and uses escape interpretation. |
| `FBL-OPT-006` | With `OPTION ESCAPE` active, the compiler-decoded string value contains an embedded null code unit. |
| `FBL-OPT-007` | Accepted `OPTION GOSUB` enables the module's legacy subroutine default. |
| `FBL-OPT-008` | A QB-compatibility module defines routines without an accepted `OPTION PRIVATE` default; source `#LANG QB` and command-line QB selection count. |

The summaries make the compiler context and accepted directive facts visible
to the CLI and VS Code rule browser. Existing rule IDs, diagnostic behavior,
JSONL, `--explain` and `--list-rules` interfaces remain unchanged.

The `.316` candidate remains separate from the Linux `.292` default and
packaged Windows `.280` commands. No behavior fixture, whole-tree suite or
release promotion is claimed for this explanation update.
