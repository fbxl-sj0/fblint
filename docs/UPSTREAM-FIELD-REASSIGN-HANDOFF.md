<!-- Project: fb-linter field initialization policy
File: UPSTREAM-FIELD-REASSIGN-HANDOFF.md
Purpose: Transfer the expanded native field initialization rule to integration.
Responsibilities: Original predicate, native differences, qualification and adoption.
This file intentionally does NOT install tools or close inventory rows.
-->

# Immediate field initialization

This medium-worker packet expands existing `FBL-DECL-024`, the FreeBASIC
analogue of Clippy `field_reassign_with_default`. Work is private under
`C:\fblint\build\field-reassign-work`. Dedicated integration owns shared
sources, combined qualification, installation and inventory decisions.
The existing selected/style-profile eligibility, declaration diagnostic site,
warning severity and rule identity are retained.

The original [Clippy checker](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/default.rs)
and UI source/expected output, MIT and Apache licenses are pinned in
`upstream-sources.json`. The checker gathers consecutive direct assignments
after a real `Default::default()` call. It permits partial fields and arbitrary
right-hand sides, rejects a use of the binding in those values, and proposes a
Rust named-field literal with a default remainder. Repeated fields replace
prior values in its suggestion. This packet does not copy that effect-losing
behavior or imply that FreeBASIC DIM invokes a Rust trait.

## Native behavior

The old consumer required every integer field in declaration order, with a
lowered constant right-hand side. The replacement uses the compiler's original
assignment inputs and storage forest, exact local declaration/default state,
ordered aggregate fields, ownership and source binding occurrences.

An ordinary source-local scalar UDT declared without an explicit initializer
qualifies when consecutive assignments initialize its direct fields. Partial
writes, scalar expressions and calls are supported. Native Boolean, enum,
integer, floating and pointer fields qualify. POD aggregate values qualify
recursively; unassigned fixed arrays can retain their default values. Ordinary
methods, static members and nested declarations do not disable a plain record.
Only the last declarator in a multi-declarator DIM can qualify, preserving the
other declarators' initialization order.

FreeBASIC positional initializers impose different constraints from Rust named
fields. Assigned field ordinals must increase when any right-hand side is
nonconstant. Reordering is allowed only when every right-hand side is an
original complete CONST/CONV-only tree. Independent source bindings and complete pre-load VAR occurrences reject
references to the record itself, including native arguments inside opaque calls.
This second stream is required because a macro body may use the local without
a physical source binding. Original field rank also rejects an array element
whose constant zero subscript has folded into the selected field offset.
Repeated fields reject the entire sequence so an earlier effect cannot vanish.
An unrelated statement ends the sequence, leaving a valid partial prefix.

The advisory explicitly requires preceding default values and preserved
expression order. Trailing fields may be omitted. For example, writing only a
third scalar field can be reviewed as `Type<Record>(0, 0, value)`; a preceding
fixed array needs an explicit array initializer. No automatic rewrite is
provided. Constructor/default-field initialization, destructors, assignment or
copy hooks, inheritance, virtual layout, unions, anonymous overlap, bitfields,
managed/fixed strings, inaccessible fields and unproven types stay quiet.
Nested field/indexed/pointer stores are not direct assignments to a record's
immediate field. Static/shared/reference/array variables, parameters, generated
module storage and explicit/ANY initializers stay quiet.

## Existing compiler facts

The installed producer `4B11C854` supplies the necessary facts. No fbc source,
capability, shared reader or installed binary changes are needed. The native
probe records field/default/constructor state. Actual checked SDK and semantic
compiler executions compare default values, scalar and nested call order,
fixed-array defaults and record bytes including host padding.

Every used capability and required declaration/assignment/layout group must be
complete. Source identities are checked before publication. Findings are
planned before any warning is published. Scratch allocation, work and recursive
depth are bounded and local to the current model context. There is no source
text type, binding, value, constructor or control-flow inference.

## Acceptance and adoption

`FIELD-READY01.json` is the final authority for current image, source, patch,
receipts and retained-model hashes. Only terminal BUILD03 is the final image.
BUILD01/02 and earlier failed controls describe measured candidate limits.
The packet does not grant itself inventory or heuristic-migration credit.

The final receipts cover these scoped cases:

- `FIELD-NATIVE02.json`: nine target/transport/ownership controls over 26
  deliberate native cases, plus all 55 existing native cases checked together
  in one jobs4 invocation. Eleven previous quiet cases intentionally qualify.
- `FIELD-MACRO01.json`: four target/transport controls over three hidden
  self-reference refusals and one independent macro-call positive.
- `FIELD-CONTRACTS02.json`: 15 controls for healthy roundtrip, eight missing
  capabilities, missing original assignment/tree/field order, invalid identity,
  reduced model and stale source; every refusal publishes zero findings.
- `FIELD-PROTOCOL03.json`: six controls for explanation, unchanged fix mode,
  actual two-root jobs1/4 parity, no heuristic fallback and documented per-line
  suppression. The earlier whole-file suppression fixture used an unsupported
  directive; only its corrected documented form is accepted.
- `FIELD-RUNTIME02.json`: two checked SDK/semantic native executions of the
  unchanged runtime fixture. This platform evidence remains pinned across the
  consumer guard repair; it is not counted as a new execution.
- `FIELD-SOURCE02.json`: five authored BASIC files, zero strict source errors,
  warnings or information findings. This is source-only lint, separate from
  native model and runtime qualification.
- `FIELD-ADOPTION02.json`: a nonmutating three-file patch acceptance check.

Together these are 93 focused cases. The preserved earlier failures measured
an array index folded into a field offset and a macro-hidden call argument;
the final consumer and focused fixtures cover both. Win32/Linux acceptance is
model qualification, not execution on those targets. Only the host SDK and
semantic compiler runtime subjects were executed.

The minimal `field-adoption.patch` replaces the existing consumer module and
updates its main explanation and RULES entry. It passes nonmutating
`git apply --check`. It adds no dispatch, catalogue ID or version. Integrators
should update the existing inventory rationale after combined acceptance; its
old integer-literal/full-record restrictions are now obsolete. Existing native
regression expectations intentionally become positive for reversed constants,
partial writes, an immediate prefix before an unrelated call/label, scalar
calls/variables, Boolean/float/pointer fields, static members and methods.
All other existing case expectations are preserved.

This is a scoped worker handoff. It does not qualify the combined tool,
install a compiler/linter pair, change the official 586-open count or claim that
another heuristic ID was newly replaced. Prior ready packets remain frozen.

<!-- end of UPSTREAM-FIELD-REASSIGN-HANDOFF.md -->
