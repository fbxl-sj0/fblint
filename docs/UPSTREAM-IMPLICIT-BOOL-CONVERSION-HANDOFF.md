# Implicit Boolean conversion producer handoff

Date: 2026-10-24

Status: ready for dedicated integration. This packet does not modify shared
source, the installed linter, the shared compiler, or an upstream inventory.

## Upstream rule

This packet maps clang-tidy `readability-implicit-bool-conversion` and its
renamed `readability-implicit-bool-cast` alias to explicit-only lint rule
`FBL-BOOL-042`.

The reference implementation, header, tests, and LLVM licence are pinned to
LLVM revision `33bb8249a9edddb8fcbf5002d9a012ffd772dd03`. File URLs and full
SHA-256 values are recorded in
`build/implicit-bool-conversion-work/upstream-sources.json`.

## FreeBASIC behavior

The implementation uses compiler-selected types and compiler-recorded source
contexts. It reports implicit built-in conversions in these contexts:

- numeric values assigned, initialized, passed, or returned as Boolean;
- Boolean values assigned, initialized, passed, or returned as numeric types;
- integer, floating-point, and pointer expressions used as `If`, loop, or
  `IIf` conditions;
- non-Boolean operands used by `AndAlso` or `OrElse`;
- the integer result of `AndAlso` or `OrElse` converted to Boolean.

The check excludes macro expansions, explicit casts, user-defined or enum
conversions, unresolved types, and contexts not proved by the semantic model.
Mixed Boolean/non-Boolean comparison and bitwise expressions remain under the
compiler's existing warning 38 instead of receiving a duplicate lint finding.
FreeBASIC rejects pointer-to-Boolean value conversion outside truth contexts,
so no synthetic pointer assignment diagnostic is added.

No automatic fix is offered. FreeBASIC represents `True` as -1, so clang-tidy's
C++ 0/1 rewrites are not mechanically safe.

Three default-off compatibility options mirror the meaningful upstream policy
choices:

- `implicit-bool-allow-integer-conditions`
- `implicit-bool-allow-pointer-conditions`
- `implicit-bool-allow-logical-results`

## Semantic contract

The rule refuses partial analysis when any required capability is unavailable.
It requires typed source expressions, source assignment inputs, assignment
initializers, selected call argument inputs, function result inputs, original
`If`, loop, and `IIf` conditions, parsed expression origins, and macro reference
origins. Assignment records are accepted only for compiler-classified built-in
`copy` and `initializer` operations with selected left and right expression
types. Physical source mapping and source hashes are preserved.

No FBC change is required. Schema 27 already supplies every semantic fact used
by this check.

## Private qualification

The optimized private candidate is
`build/implicit-bool-conversion-work/fb_linter.exe`, SHA-256
`129364F7BA0C485E73F166BA477681C5FB642667B81164472B3AB7EC8700217D`.
The new module is `src/fb_linter_implicit_bool_conversion.bi`, SHA-256
`FC1C26FE3E60909899E5BB86EB1E5275D8003E0E1A9D2035B765205F94533296`.

The focused receipts all pass:

- `IMPLICIT-BOOL-BUILD02.json`: optimized build from pinned private inputs;
- `IMPLICIT-BOOL-NATIVE01.json`: 11 target/transport/option cases, including
  Win32, Win64, Linux, GAS64, binary, and live semantic transport;
- `IMPLICIT-BOOL-CONTRACTS01.json`: 16 healthy, missing-capability, damaged,
  reduced, and stale-model cases;
- `IMPLICIT-BOOL-PROTOCOL01.json`: 17 explanation, CLI, configuration, engine,
  suppression, include, physical remap, fix, root, and jobs cases;
- `IMPLICIT-BOOL-LINT01.json`: 9 changed or probe FreeBASIC files, with zero
  errors, warnings, or informational diagnostics.

The baseline fixture produces exactly 23 findings. Allowing integer conditions
reduces it to 21, allowing pointer conditions reduces it to 20, allowing
logical results reduces it to 20, and enabling all three exceptions reduces it
to 17. Explicit casts and native Boolean controls remain quiet.

## Dedicated integration

Apply
`build/implicit-bool-conversion-work/implicit-bool-conversion-adoption.patch`,
SHA-256
`8E014328AEA1D1CF53FDC93E0B61178D5B0F7E5AF559932B285AC740DEA29F30`.
`IMPLICIT-BOOL-ADOPTION01.json` records exact shared preimages and postimages;
`git apply --check` passed without modifying the shared tree.

The patch was layered on the current shared files after twelve paths had
advanced beyond the packet's original frozen graph. It therefore preserves
those peer changes. If any recorded preimage has moved again, rebase the small
anchored additions instead of replacing that file.

Dedicated integration owns these remaining actions:

1. Apply or rebase the one new module and its bounded main, contract, catalogue,
   dispatch, policy, and generated-document additions.
2. Regenerate and validate the check registry. The frozen private graph passed
   with 360 checks and 92 analyzer rules; the moving shared graph was not used
   for a competing combined registry qualification.
3. Mark both clang-tidy inventory rows as mapped to `FBL-BOOL-042` with the
   FreeBASIC behavior and refusal boundaries above.
4. Build and qualify the combined tool, then install it only after the complete
   integration gate passes.

<!-- end of UPSTREAM-IMPLICIT-BOOL-CONVERSION-HANDOFF.md -->
