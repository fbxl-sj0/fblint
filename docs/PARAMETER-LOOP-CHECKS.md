<!--
    Project: fb-linter input policy
    File: PARAMETER-LOOP-CHECKS.md
    Purpose: Describe native loop counters replacing or hiding input arguments.
    Responsibilities: Compiler proof, scope differences and reporting boundaries.
    This file intentionally does NOT import Python binding or exception syntax.
-->
# Parameters used as loop counters

FBL-DATA-009 is an explicitly selected input-use policy. It reports an accepted
FOR counter that uses a definition parameter's actual body variable, or a
distinct counter whose name hides that argument in the same procedure. The
finding is at the loop's counter or its actual macro invocation, not at every
assignment or at an unrelated formal declaration. No autofix or automatic
calling-convention change is offered.

[Ruff PLR1704](https://docs.astral.sh/ruff/rules/redefined-argument-from-local/)
and [Pylint R1704](https://pylint.readthedocs.io/en/latest/user_guide/messages/refactor/redefined-argument-from-local.html)
provide the argument-rebinding idea. FreeBASIC has no corresponding Python
exception/with binding or generator scope. Their dummy-name configuration is
not inferred from an arbitrary native identifier; use the native rule or
source suppression to express intentional loop policy.

## Native distinctions

An existing BYVAL scalar or pointer parameter can be a FOR counter. Its local
copy changes, not the caller's variable. A new FOR AS declaration can instead
hide a BYVAL, BYREF or descriptor argument with distinct scoped storage. The
argument itself stays unchanged in that case. Ordinary assignments alone are
not this rule's trigger; FBL-DATA-004 is the separate assigned-BYVAL policy.

FreeBASIC rejects an existing BYREF variable as a FOR counter. Array descriptor
formals have their own syntax and reject an explicit BYREF modifier. Old and
new compiler controls retain both rejections instead of inventing hypothetical
accepted cases. Methods, constructors, properties, renamed foreign prototypes,
legacy accepted defaults, suffixes and macro-expanded words follow FBC.

## Compiler-owned proof

Optional schema-27 `for-counter-identities` capability supplies one
`K symbol <variable> for-counter:<statement> local|existing` observation per
accepted FOR. Each statement has its own key, so repeated use of one variable
does not erase earlier loops. Counter LOC and MR roles identify the observed
token or expansion; physical statement locations follow STE for existing
streaming readers. Generated tokens do not gain invented editable ranges.

Original formal-mode receipts, canonical G/H signatures, actual P bodies and
real variable owners establish caller-supplied slots. Lexical scope ancestry
separates a new local counter from a global or a different routine's variable.
The receiver synthesized by the compiler has no original written formal and
does not become an argument finding. Callback signatures and prototypes with
no body do not become implementation bodies.

All FOR observations must be unique, internally consistent and tied to actual
accepted ST/STE records. Fresh FILE digests are checked even when no finding
is produced. Physical root/include sites, remapping, continuations, supported
encodings and observed invocations use the existing source-verification and
suppression machinery. Publication is atomic under the shared symbol, work,
source-size and file limits plus a one-million sparse statement-identity limit.
Missing selected evidence fails operationally; compiler-less and unselected
execution do not revive a spelling-based fallback.

Run `test_parameter_loops.ps1` with explicit linter and producer paths. Native
controls check unchanged caller values and grammar rejection. Linux model
coverage is frontend evidence, not native Linux execution. The focused suite
does not imply a complete aggregate run.

<!-- end of PARAMETER-LOOP-CHECKS.md -->
