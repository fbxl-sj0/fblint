<!--
    Project: fb-linter upstream audit
    File: BOOLEAN-API-AUDIT-128.md
    Purpose: Document independent Boolean API policies and their evidence limits.
    Responsibilities: Explain source ownership, original inputs and honest counting.
    This file intentionally does NOT claim installed or macro-literal coverage.
-->

# Boolean API policies

The fixed private image passes 31 product cases and all ten selected surrounding
regression suites. Ruff FBT001 closes, reducing the verified backlog from 752
to 751: 421 deferred and 330 partial, with 227 mapped and 2,124 not applicable
out of 3,102. FBT002 and FBT003 retain their reproduced macro-literal binding
gaps. No compiler change or installation is part of this batch.

## Three independent claims

FBL-API-009 checks an original scalar Boolean formal type. It does not require
a default or a call. This is the useful FreeBASIC counterpart of
[Ruff FBT001](https://docs.astral.sh/ruff/rules/boolean-type-hint-positional-argument/).
All FreeBASIC call parameters are positional. The advice is to consider an
enum or a separate operation, not to invent Python's keyword-only syntax.

FBL-API-010 checks an original built-in Boolean literal default, independently
of the formal type. A Long formal with `= False` is therefore a candidate.
A named Boolean constant or a compound constant expression is not a literal
default. This distinction follows
[Ruff FBT002](https://docs.astral.sh/ruff/rules/boolean-default-value-positional-argument/).

FBL-API-008 checks an original built-in Boolean literal positional argument,
independently of the selected formal type. It includes a literal passed to
a Long formal or a variadic slot. Omitted defaults are not supplied arguments.
Named constants, runtime variables and computed expressions are not literal
arguments. This follows the independent proposition in
[Ruff FBT003](https://docs.astral.sh/ruff/rules/boolean-positional-value-in-call/).

Recognizing a procedure or finding one Boolean parameter proves none of the
other two propositions. The former physical-line implementations have been
removed rather than retained as fallback diagnoses.

## Declaration and call ownership

Original formal receipts cover declarations and bodies, included headers,
foreign declarations, constructors and generated signatures. Canonical
procedure identities resolve prototype/body merging without discarding the
original parameter occurrence. Default trees remain attached to their original
parameter even when merging replaces that symbol. An unwritten inherited
default is not diagnosed again in the body.

Actual override relationships exempt overrides. Merely declaring a base method
virtual does not make it an override. Operators, property setters and nested
procedure-pointer type signatures are deliberate exemptions. Boolean pointers
and array descriptors are not scalar Boolean formals. Variadic ANY sentinel
parameters do not have a scalar type receipt and are not treated as missing facts.

Calls use actual selected argument chains and original expression receipts.
Foreign declarations, callbacks, constructors, ordinary members, grouping,
continuations and calls without parentheses are covered. Operators and property
setters remain exempt. The first argument of a multi-argument call can carry
a parser observation starting at the call delimiter. Its predecessor is accepted
only when type, class, value and range endings agree, and the verified source
prefix contains one opening delimiter plus lexical trivia. General folding
provenance is not equality or proof of a literal argument.

Built-in binding identities distinguish True/False and QB __TRUE/__FALSE from
source constants with equivalent values or spellings. Default ownership comes
from an explicit projection of occurrence-keyed H relationships, not a lookup
that assumes those records are keyed by their subject. All physical or macro
invocation anchors are checked against current source digests and decoded bytes.
Required fact failures refuse the family before publishing partial findings.

## Configuration and remaining gap

All three policies remain opt-in. `--boolean-allowed-calls` and the
`boolean-allowed-calls` configuration key accept semicolon-separated exact,
case-insensitive compiler-qualified call names. There are no substring or
fixture-name matches. The bounded list allows at most 128 entries and 16,384
characters. It exempts FBL-API-008 calls only, not formal types or defaults.
There is no automatic signature or call rewrite.

The pinned schema-27 compiler does not supply built-in binding receipts for
the tested macro-expanded Boolean literals. Typed CONST results alone cannot
distinguish a literal from a source constant with the same folded value.
The linter does not guess. Both a macro-expanded default and a literal passed
through a call wrapper are reproduced in
[the unresolved counterexample](../boolean-api-128/macro-gap.bas).
FBT002 and FBT003 therefore stay partial despite their expanded physical coverage.

## Evidence and resource boundaries

The image is built with the existing link compiler in one private output slot.
The source-only snapshot contains 174 production inputs, totaling 4,944,761
bytes. FBC is not rebuilt, and `C:\fblint` and `C:\FreeBASIC` are not changed.

The 31 product cases check exact independent sites, legacy fixtures, narrow
suppression consumption, allowed calls, UTF-16/32 encodings, Linux and Win32
frontend models, missing capabilities, stale source and malformed models.
Frontend evidence is not native Linux or Win32 execution. Installed fblint
checks ten changed production/fixture files with zero errors and 54 reviewed
include, isolated-scope and complexity advisories. The standalone macro-gap
fixture separately has zero errors and zero warnings. No broad suppression or
dummy read is added to silence advice.

The complete production build succeeds with 22 generated-C advisories.
The ten-suite gate is not a fresh run of all 123 registered suites. Cleanup
removes ten owned regenerable files in six failed-test directories and four
probe outputs, totaling 1,898,155 bytes. Source, the fixed image, frozen build
inputs and qualification evidence remain. Earlier denied cleanup targets are
not retried.

See [the fixed-image qualification](UPSTREAM-AUDIT-BOOLEAN-API-128-QUALIFICATION.json),
[individual mapping decisions](boolean-api-mappings-128.csv) and the
[authoritative progress ledger](audit-progress.json). Expanded partial rules,
parser-observation repairs and additional test sites are not whole-entry closures.

<!-- end of BOOLEAN-API-AUDIT-128.md -->
