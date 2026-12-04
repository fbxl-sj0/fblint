# Ruleset .333: compiler declaration diagnostic explanations

Ruleset `.333` gives `FBL314` and `FBL321` specific summaries of their
structured compiler diagnostics and correct family labels. Finding eligibility,
rule IDs and upstream dispositions are unchanged.

| Rule | Existing policy clarified |
| --- | --- |
| `FBL314` | A structured compiler diagnostic rejects a definition whose explicit calling convention differs from the selected procedure declaration. FBL-DECL-014 owns the broader signature mismatch when enabled; FBL314 is the narrower code-41 fallback and requires complete diagnostics for the matching compiler root. |
| `FBL321` | The compiler rejects a declaration that combines a variable type suffix with an AS clause. The finding uses the structured compiler diagnostic and physical site; it is not inferred from source text. Specify the type once. |

`FBL314` is the calling-convention-only fallback when the broader
`FBL-DECL-014` signature diagnostic is not selected. `FBL321` is a separate
compiler-rejected declaration where a variable type suffix conflicts with an
`AS` clause. Neither rule reconstructs these failures from source text.

The candidate catalogue and `--explain` interface expose these distinctions to
VS Code's rule browser, hover and Explain Inspection. Stable IDs and JSONL
remain available to editor and AI clients; no extension source change is needed.

The Linux candidate `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_333` has SHA-256
`10288ac4ef89833c8d7a0a0fed6c212ba60970119ce77342e96279f3d782c871` and reports ruleset `2026.12.333` with 886 unique rule IDs. FBC
1.20.6-1 at `/home/jkfirth/fbc/build/fblint-branch-clone-with/bin/fbc`, SHA-256 `a5b9e41f4bafa00eea065899d142169b62a4af21942eaa8cf867943127b1bdae`, and GCC 15.2.0
completed the full-source build and link. Both explanations match runtime,
generator and index; `--list-rules` shows the bindings/ABI and type-safety
families. The VS Code-style `--engine all --list-rules` and
`--engine all --explain` calls work; JSONL and check listing are available.
PowerShell is unavailable, so the generator `-Check` mode was not run. No
behavior fixture, whole-tree suite or release promotion is claimed. The Linux
default remains `.292`, packaged Windows remains `.280`, and upstream inventory
dispositions are unchanged.
