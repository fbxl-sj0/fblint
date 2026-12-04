<!-- Project: fb-linter conditional assignment policy
File: UPSTREAM-CONDITIONAL-ASSIGNMENT-HANDOFF.md
Purpose: Transfer native IF/ELSE assignment advice and required keyword facts.
Responsibilities: Scope, exact qualification and integration boundaries.
This file intentionally does NOT authorize installation or inventory credit.
-->

# Semantic IF/ELSE assignment advice

Private-ready FBL-ASSIGN-015 implements the meaningful FreeBASIC counterpart of
Ruff SIM108. Its pinned Ruff 0.13.0 source and license are under
build/conditional-assignment-work/upstream. It applies to already declared
ordinary local scalars and is distinct from declaration/conditional-initializer
rules FBL-DECL-034/035. Select it explicitly with --select FBL-ASSIGN-015.
Default profiles are unchanged. There is no automatic source rewrite.

Both complete native arms must contain one builtin copy assignment to the same
local scalar. Native IIF common type must equal the full destination type.
Narrowing, changed signedness/common type, fields, arrays, dereferences,
parameters, shared/static storage, overloaded assignment, incomplete branches
and ELSEIF remain quiet. Native IIF evaluates one condition and one selected
arm, so ordinary effectful scalar calls are supported. Condition/arm temporary
destructors, unknown calls and unsafe control flows are guarded. Calls such as
LEN that consume a string temporary internally do not move its cleanup.

Complete compiler MR expression origins exclude macros even when the macro is
inside a binary expression or call argument with physical endpoints. An
unrelated macro does not exclude a subsequent literal expression. Fresh mapped
source is used for the diagnostic and maximum replacement line length, not to
infer branches, bindings, types or effects. Multiline operands are quiet.

Three private compiler units add optional full-model capability
iif-keyword-state-inputs. Every CTX has OPT language-policy
conditional-expression-keyword: canonical 0 (unavailable), 1 (native IIF), or
2 (QB native __IIF). Actual successful keyword installation and removal update
the context cache. No symbol lookup, retained symbol pointer, public BI layout
change or parser/code-generation change is introduced. Missing, duplicate and
invalid snapshots refuse before publishing advice, including quiet paths.
CONTRACT.md in the private packet documents the exact wire and ownership rules.

## Qualification

Consumer SHA-256: `405C3AACBF3571ACACCFAA47D781CB237D88DD71D1B27BF232F05669F5329EDC`.
Producer SHA-256: `1324C7D109C455DF0D928426C077AFC3DAB51ADABE18580A8FF9F147F8D35C57`.
READY SHA-256: `FD5F8C59D9E14CDF7D37011607F3DDD27E48B1F256258B76D4358C9B4D755814`.

Recorded counts: `{"DamagedModels": 25, "DirectCases": 12, "Parent": 1, "Producer": 4, "Runtime": 1, "Workflow": 19}`.
Direct cases cover ordinary and effectful scalars, native type conversions,
destinations, complete arms, managed cleanup, interior macros, keyword removal,
QB spelling, binary transport and Win32/Linux models. Damaged-model controls
require operational refusal with zero partial findings. Workflow gates cover
physical includes/remapping, UTF-8/UTF-16 source decoding, legacy dialects,
line-length selection, no-semantic behavior, advice-only --fix, jobs 1/4,
measured cache isolation/reuse and stale-source refusal. A real linked native
program compares original IF/IIF values and actual condition/selected-arm call
traces. The immediate parent's eight qualification-path findings are identical.
The producer separately verifies full/off generated-C byte identity and actual
normal, removed and QB keyword state.

Installed strict lint reviews 38 owned and overlaid BASIC
inputs. Summary: `{"applied_fixes": 0, "errors": 0, "files": 38, "fixed_files": 0, "info": 0, "planned_files": 0, "planned_fixes": 0, "type": "summary", "warnings": 1}`.
Exact advisories and source hashes are retained in
CONDITIONAL-ASSIGNMENT-LINT01.json. The inherited naming help line exceeds its
400-character style threshold. Intentional malformed-style negative fixtures
and BOM source-encoding fixtures are controls, not production guidance.
This focused evidence is not whole-tree compiler or installed-pair acceptance.

## Adoption

The consumer patch has 8 changed/new source
files over sealed qualified-path READY9F1832CC. The compiler patch has three
units over qualified-path producer9E040E89 and its exact inherited objects and
runtime. Patches independently pass git apply --check, application and exact
postimage hashes using bounded temporary preimages. Build/source/include and
qualification receipt identities are sealed by READY.

The historical native source-cut boundary remains: intervening shared compiler
development is outside this packet's acceptance. Dedicated integration must
compose the compiler observer with current source and regenerate consumer
registry/wiring against its combined tool. Do not replace shared generated
files wholesale or use this private image as an installed replacement.

Source patches:

- build/conditional-assignment-work/conditional-assignment-consumer-adoption.patch
- build/conditional-assignment-work/conditional-assignment-compiler-adoption.patch

Dedicated integration retains combined acceptance, installation, catalog and
upstream-disposition ownership. Shared implementation files and installed
executables were not changed. Inventory credit is zero. Reservation READY and
released; the broader goal remains active.

<!-- end of UPSTREAM-CONDITIONAL-ASSIGNMENT-HANDOFF.md -->
