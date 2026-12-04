<!--
    Project: fb-linter source integration
    File: SOURCE-MODULE-BOUNDARIES.md
    Purpose: Distinguish compiled product modules from private or retired work.
    Responsibilities: Record why retained source files are outside the main build.
    This file intentionally does NOT advertise rules absent from the catalog.
-->

# Source module boundaries

`generate_rule_catalog.ps1` follows literal includes from `src/fb_linter.bas`.
Only modules in that graph contribute public diagnostic IDs. A file under
`src/` can still be a private integration candidate or a retained historical
implementation; its presence alone does not make a rule available.

## Current retained modules outside the product graph

| Module | Status | Integration boundary |
| --- | --- | --- |
| `fb_linter_arithmetic_rules.bi` | Retired implementation | Its former integer and loop checks are covered by the active numeric and loop providers. `docs/NEXT-MODULO-ONE-AUDIT.md` records retirement of the old NUM-033 path. |

Ruleset `.299` connects `fb_linter_conditional_initialization.bi` to the shared
late-initialization pass as `FBL-DECL-039`. `FBL-DECL-035` remains assigned to
forward-declaration namespace advice. The new rule requires
`inferred-initializer-targets` and is explicitly selected; behavior qualification
and inventory closure remain open. See
`docs/INTEGRATION-299-CONDITIONAL-INITIALIZATION.md`.

Ruleset `.300` integrates `fb_linter_shadow_values.bi` through the binding-scope
provider. FBC now emits parser-owned declaration initializer ranges and inferred
initializer targets for local `VAR` declarations; the consumer validates complete
coverage before classifying shadowed values. `FBL-DECL-036` through
`FBL-DECL-038` are explicit-only and remain partial pending focused behavior
qualification. The existing `FBL-DECL-022` scope search now follows intermediate
`SCOPE` and `FOR` owners. See `docs/INTEGRATION-300-SHADOW-VALUES.md`; the older
handoff is retained as historical qualification evidence.

Ruleset `.301` adds `fb_linter_branch_clone_with.bi` inside the existing
`FBL-BOOL-009` provider. The compiler records the original `WITH` receiver,
selected base, lexical scope and ordered promoted locals. Accepted nested
`WITH` bodies join the existing IF, SELECT, loop and SCOPE comparisons. The
new FBC capability is mandatory for this model-backed check; the mappings stay
partial pending focused behavior qualification. See
`docs/INTEGRATION-301-BRANCH-CLONE-WITH.md`.

The VA-list module was removed from this list when ruleset `2026.12.292`
connected `fb_linter_va_list_rules.bi` to the main include graph, analyzer
registry, model requirements, catalog, and dispatcher. `FBL-VA-001` and
`FBL-VA-002` are opt-in and remain partial until the integrated image receives
current focused qualification.

Ruleset `2026.12.293` also connects `fb_linter_conditional_readability_checks.bi`
as an explicit lint provider. `FBL-BOOL-046` reviews a simple scalar assignment
in each arm of a physical If/Else; `FBL-BOOL-047` reviews a compiler-selected
IIf whose Boolean Not condition can be inverted by swapping its arms. Both
require the accepted compiler model and have no automatic rewrite. The source
now owns a bounded assignment-input and scope map for its late-initialization
helpers. The historical BOOL-043 reservation remains separate, and BOOL-045
continues to identify identical IIf arms. A full source object compile passed;
focused runtime qualification and whole-tree release qualification remain open.
No upstream inventory credit is recorded for these additions.

Do not add an include only to make an orphan disappear. Each candidate needs a
current compiler contract, distinct rule ownership, bounded publication, an
explanation, and an integration record before it becomes a product check.

<!-- end of SOURCE-MODULE-BOUNDARIES.md -->
