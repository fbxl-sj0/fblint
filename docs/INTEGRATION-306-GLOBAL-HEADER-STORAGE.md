# Ruleset .306: global storage in include files

`FBL-DESIGN-027` now reviews source-owned mutable storage declared directly in
`.bi` and `.inc` files when the compiler binds it as non-`SHARED` global,
static or thread-local storage. Existing `.bas` coverage for global, shared,
static and thread-local storage is unchanged.

The check uses compiler-owned symbol class, storage, attributes, namespace
ownership, declaration binding, physical source location and source revision.
It requires a complete current model and the `source-header-policy-inputs`
capability. Findings remain review advice and do not offer a source rewrite.

## Boundary

- Guarded public-header `SHARED` definitions remain with `FBL-INC-006`.
- Unguarded shared headers are not covered by either rule.
- Procedure-local statics, `EXTERN` declarations, constants, aliases,
  indirect storage and generated or unsupported origins remain quiet.
- The `cppcoreguidelines-avoid-non-const-global-variables` inventory mapping
  continues to name both rules and remains partial pending behavior
  qualification.

## Editor and agent interfaces

The existing diagnostic reports `FBL-DESIGN-027` as its stable rule ID, so
VS Code can show it through Problems and the Inspections view without a new
extension-specific diagnostic path. **Explain Inspection** and **Browse
Inspection Rules** display the updated rule summary from the candidate CLI.
Agents can continue to consume JSONL findings and use `--explain` or
`--list-rules` for structured rule discovery. No extension source or VSIX
change was needed.

The `.306` Linux development candidate remains separate from the `.292` Linux
default and the packaged Windows `.280` commands. This integration has not
received focused behavior or whole-tree qualification.
