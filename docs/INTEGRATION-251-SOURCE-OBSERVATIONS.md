<!--
Project: fb-linter remaining upstream coverage
File: INTEGRATION-251-SOURCE-OBSERVATIONS.md
Purpose: Record the eight-counterpart source observation qualification.
Responsibilities: Rule ownership, exact compiler/consumer identities and acceptance.
This file intentionally does NOT claim whole-language or cross-tool parity.
-->

Ruleset 2026.10.251 is installed as all three product entry points with its
matching compiler. Installed checks and the inventory reducer pass. The full
goal ledger has 48 of the original 586 entries complete and 538 open.

| Upstream entry | fblint rule | Contract |
| --- | --- | --- |
| Rubberduck MultipleDeclarations | FBL-DECL-016 | Native declaration lists, fields, formals and applicable ReDim declarations. |
| Rubberduck VariableTypeNotDeclared | FBL-DECL-021 | Original omitted types, with inference and existing-array resizing kept separate. |
| Rubberduck ObsoleteTypeHint | FBL-DECL-002 | Compiler-owned declaration and reference hints, results and macro origins. |
| Ruff E271 | FBL-FMT-040 | Multiple spaces after consumed physical keywords. |
| Ruff E272 | FBL-FMT-041 | Multiple spaces before consumed physical keywords. |
| Ruff E273 | FBL-FMT-042 | Tabs after consumed physical keywords. |
| Ruff E274 | FBL-FMT-043 | Tabs before consumed physical keywords. |
| Ruff RUF052 | FBL-NAME-018 | Actual uses of project-marked dummy locals. |

The five new IDs require explicit selection and belong to `fb_lint`. Dummy-name
advice also requires `--dummy-variable-rgx`; its default is empty and matching is
case-sensitive. Type-hint advice keeps its existing default. The new variable
provider owns DECL-016 and DECL-021; the older provider retains mixed-type,
initialized-group and formal-type checks. Existing precedence remains explicit.

The core is SHA-256
`3D399B516F253527D383E5718091C8130A9A459EBFCA59B32BC9D8B627383130`,
with 740 IDs and 289 providers: 655 lint IDs and 85 analyzer IDs. Its 528 source
inputs are pinned in `stage6-observations/products/build-manifest.json`.
The paired compiler is SHA-256
`BA587C60C4948F835F4C8AFF79DE0B22A2E71A2B2F7ED2989070BD74A99031C3`.
It retains the stable datatype ABI introduced in .250.

The compiler's optional observation groups remain default-off. The linter asks
for each group when its enabled providers need it, through the existing process
launcher and semantic artifact cache. The full request belongs to the cache key.
The launcher recognizes FBC's normal status-1 help output by its exact usage
header and option listing. A six-control live regression distinguishes three
cold requests from their three cache replays.

The producer correction excludes generated unnamed parameters which have no
source range or macro origin from hint inputs. They remain available as ABI
symbols. Real source bindings and macro origins retain their ownership; no
artificial runtime reads are added. Six comparative exports prove unchanged
generated C, default model bytes and binding rows, while orphan hint counts fall
from four to zero in the two reproductions. The normal compiler runner includes
the new ownership fixture alongside request independence and datatype bit tests.

Qualification passes ten original controller groups, nine selected regression
suites, 468 native reader cases with the independent reference reader, 49 ABI
controls and three maintained compiler tests. The maintained source manifest has
eight cases, including two deliberate quiet controls, 78 exact positive sites and
40 product/default/source-only controls. Expectations come from original source
annotations and controllers. Strict source review covers 23 BASIC files with
zero current errors, warnings or informational findings; the initial help-line
advisory and its correction remain recorded.

The type-hint compatibility packet compares five unchanged neighboring rules.
DECL-016 is intentionally expanded in this batch and has separate original and
maintained controls. Its complete finding-object difference is recorded in
`neighbor-delta-controls.json`; it is not presented as unchanged behavior.

The reader harness now captures the independent oracle process's own exit code
and transcript. Two earlier reported disagreements pass on retained direct
replay; the complete 468-case run passes with explicit process status capture.
Those failed attempts remain preserved. The five miniature-tree promotion
controls also pass, including compiler sharing failure and restoration after a
forced post-replacement failure.

Seven bounded fbc source, test and documentation files are synchronized with the
owned compiler checkout, on top of .250's adoption. Native Win64 compile/link/run
passes using the existing SDK runtime path explicitly. Runtime archives are
unchanged. Arithmetic beyond the existing 64-bit receipt contract retains the
documented refusal boundary. This is focused qualification, not a full-tree or
full-platform sweep.

`stage6-observations/rule-qualification.json` seals 19 validation artifacts and
the exact source/tool pins. Public defaults and automatic compiler discovery
reproduce all 78 expected findings. The eight dispositions have installed
acceptance; the actual reducer passes fresh, stale and current scenarios for
all 49 persisted entries. One previous compiler/core pair is retained for
rollback. The full remaining goal stays active with 538 entries open.

<!-- end of INTEGRATION-251-SOURCE-OBSERVATIONS.md -->
