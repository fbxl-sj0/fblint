<!--
    Project: fb-linter compiler-owned design policies
    File: SEMANTIC-DESIGN-BUDGETS.md
    Purpose: Explain direct member budgets and their evidence requirements.
    Responsibilities: Counting policy, configuration, locations and compatibility.
    This file intentionally does NOT prescribe ABI or public API changes.
-->
# Compiler-owned member budgets

Ruleset 2026.10.055 measures declared members using FBC schema-27 canonical
symbol identities. These are review policies, not compiler errors. They run
under `--profile style` or explicit rule selection; they do not change strict
lint defaults or rewrite source.

| Rule | Count | Default limit | CLI/TOML setting |
| --- | --- | --- | --- |
| `FBL-DESIGN-004` | Direct declared instance fields | 7 | `max-instance-fields` |
| `FBL-DESIGN-010` | Direct public callable members | 20 | `max-public-methods` |

The diagnostic is emitted only when the count exceeds the limit. Zero disables
that budget. Configuration accepts nonnegative integers, and CLI values override
TOML settings. `--show-settings` reports the effective values.

## Public callable members

The compiler determines ownership, visibility and procedure kind. An ordinary
instance or static Sub/Function counts once. Each overload and each property
getter/setter has its own identity and counts separately. A prototype followed
by its body is still one procedure, not two.

Inherited, private and protected members do not contribute to the derived
type's direct public API. Constructors, destructors, operators, compiler-generated
routines and procedure-pointer fields do not contribute to this budget. A name
beginning with an underscore remains public when its actual visibility is public;
Python naming conventions are not FreeBASIC visibility rules.

## Declared instance fields

Each canonical source FIELD owned by the type contributes one declaration.
Array extent, storage size and bitfield width do not change that count. Static
variables, constants, methods, inherited storage and compiler-generated fields
do not count. Union alternatives count as declared fields even though they share
storage. Anonymous promoted fields count under their compiler-defined owner.

The policy includes nested and included declarations. Active macro expansions
also count; inactive preprocessor branches do not. This adapts an instance-
attribute budget to FreeBASIC's declared fields. It does not pretend that
FreeBASIC creates new members through assignments in constructors.

## Source locations and unavailable facts

Validated declaration bindings supply locations, including encoded source and
included headers. A macro-created type with no physical declaration binding is
reported at line/column zero with that limitation stated. Names are never used
to invent ownership or editable locations. Root and included line suppressions
use decoded source, including UTF-16/32; repeated included findings are deduplicated.

`--no-semantic` deliberately disables compiler-owned budgets. Optional style
lint remains usable on fragments and when compiler facts are unavailable.
An explicitly requested public-method budget fails operationally if enabled
semantic analysis cannot provide validated schema-27 ownership, rather than
claiming that unavailable members have a count of zero. `--require-semantic`
provides the common mandatory-facts gate for either budget and cannot be combined
with `--no-semantic`.

Review the type's purpose before changing its API or layout. A threshold finding
is not evidence that an external ABI, callback contract or established interface
can safely be changed. Neither rule offers an automatic fix.

<!-- end of SEMANTIC-DESIGN-BUDGETS.md -->
