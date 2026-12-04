# Ruleset .322: declaration rule explanations

Ruleset `.322` replaces generic summaries for `FBL-DECL-001`, `003`, `005`,
`012`, `014` and `015` with descriptions of their compiler-owned declaration,
binding, ABI and documentation boundaries. Finding eligibility, rule IDs,
profiles and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL-DECL-001` | One compiler-selected DIM statement has a mix of symbols with compiler-confirmed implicit and explicit types. This rule reviews that mixed declaration as a group; other declaration kinds and initializer/readability policies remain separate. |
| `FBL-DECL-003` | The compiler reports a variable-case-collision: a variable spelling differs only in case from its conflicting native binding. The finding comes from a complete structured compiler diagnostic and its physical location, not a source-text scan. |
| `FBL-DECL-005` | A source variable and a type name are declared in the same compiler-owned scope with the same spelling. Compiler symbol ownership establishes the collision; nested local shadowing is a separate FBL-DECL-022 check. |
| `FBL-DECL-012` | A compiler-resolved external procedure prototype exposes a callback type without an explicit calling convention. Basic/runtime prototypes and explicitly specified callback conventions are excluded; the check does not infer ABI behavior from source spelling. |
| `FBL-DECL-014` | Compiler diagnostics report a rejected procedure declaration whose signature conflicts with its native procedure binding. Complete typed compiler diagnostics and the matching compiler root are required; a code-41 calling-convention mismatch routes to FBL314 when this rule is not selected. |
| `FBL-DECL-015` | A comment @returns claim disagrees with the compiler-selected procedure result or its supported built-in type, pointer depth, BYREF or CONST qualifiers. Tags are matched to the native procedure header using comment boundaries and active lexical options; user-defined type names are not resolved and comments are not rewritten. |

The rules distinguish mixed DIM typing, compiler-reported case collisions,
variable/type name collisions in one scope, implicit callback conventions in
external prototypes, rejected native procedure signatures, and @returns
claims that conflict with compiler-selected result facts. The summaries state
when complete compiler diagnostics or lexical comment boundaries are required
and do not infer user-defined type names from prose.

VS Code uses the CLI explanations in Explain Inspection, hovers and Browse
Inspection Rules. Stable IDs and JSONL remain available to editor and AI
clients; no extension source change is required for these summaries.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_322` has SHA-256
`3013d5a84d428cefae80438e82062065aea1b6bd735930a310dc7cf98ab68ac3` and reports ruleset `2026.12.322` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. All six explanations match the
runtime, generator and rule index. The VS Code-style `--engine all --list-rules`
and `--engine all --explain` calls work; JSONL and check listing are also
available. PowerShell is unavailable, so the generator `-Check` mode was not
run. No behavior fixture, whole-tree suite or release promotion is claimed.
The Linux default remains `.292`, packaged Windows remains `.280`, and
upstream inventory dispositions are unchanged.
