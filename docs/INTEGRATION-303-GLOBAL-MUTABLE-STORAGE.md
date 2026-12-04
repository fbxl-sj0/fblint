<!--
    Project: fb-linter source integration
    File: INTEGRATION-303-GLOBAL-MUTABLE-STORAGE.md
    Purpose: Record compiler-backed review of mutable module-level variables.
    Responsibilities: Define the subset, input contract and editor interface.
    Does not contain: Focused behavior qualification or release-promotion claims.
-->

# Mutable module globals, ruleset `.303`

Ruleset `.303` adds explicit-only `FBL-DESIGN-027` for mutable module-level
variables defined in supplied `.bas` files. It uses accepted compiler facts to
require a source variable, namespace owner, global/shared/static/thread-local
storage, a non-Const object and a current binding site. `EXTERN` declarations,
procedure-local storage, constants, guarded include storage and indirect
aliases are excluded. The finding is advice only and offers no automatic edit.

The rule complements `FBL-INC-006`, which covers mutable `DIM SHARED` and
`COMMON SHARED` definitions in guarded public `.bi` and `.inc` files. Together
they provide two direct-storage portions of the
`cppcoreguidelines-avoid-non-const-global-variables` policy. The upstream row
remains partial because aliases and other storage modes are not covered.

The rule requires a complete current model and `source-header-policy-inputs`
for every module. B declaration ownership, symbol class/storage/qualifier,
namespace owner and binding origins must agree. Fresh source revisions are
checked before atomic publication. The rule is explicitly selected and is not
added to the default profile.

VS Code receives `FBL-DESIGN-027` through standard Diagnostics with the rule ID
as its diagnostic code. Explain Inspection and Browse Inspection Rules show
the rule summary; agents can query it with `--explain` and process findings as
JSONL. No extension-side diagnostic adapter or Quick Fix is needed.

The Linux candidate and build identity are recorded in the current static
review checkpoint. It retains the `.301` nested-WITH compiler capability and
adds the new rule without changing FBC. No behavior fixture, whole-tree suite
or release promotion is claimed.

<!-- end of INTEGRATION-303-GLOBAL-MUTABLE-STORAGE.md -->
