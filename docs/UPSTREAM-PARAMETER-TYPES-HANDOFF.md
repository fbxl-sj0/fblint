# ANN001 original parameter typing handoff

Project: fb-linter upstream audit

File: UPSTREAM-PARAMETER-TYPES-HANDOFF.md

Purpose: Complete the useful native scope of Ruff ANN001 through existing
compiler facts. This packet does not install a tool, change inventory or
qualify the combined release.

## Ownership and status

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Work is confined to `build/parameter-types-work` and this handoff. Dedicated
integration owns canonical adoption, shared readers/main/catalogue/version,
the combined build, installed acceptance and inventory disposition.

Proposed disposition: map ANN001 to existing explicit-only warning
`FBL-DECL-023`. The official inventory remains **590 open**. This private
packet grants zero closure credit.

The frozen candidate is `1D5BB99A2EC558E44F8905EDD50742DA686C22FE5B3A93D4BEB9D5B051D6FC2A`.
The consumer module is `284247A5780909C535604015600F72DFD42359B884706883309D46B6E2F5E14F`.
Producer B73 (`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`)
is unchanged. No compiler, reader, runtime or ABI change is required.

## Measured gap and native scope

The installed .242 checker already handles legacy arrays, defaults,
continuations and ordinary parameters in callback-containing definitions.
The historical inventory exclusions are broader than its current behavior.
The retained core fixture proves six existing sites and two missed ordinary
prototype sites. The candidate reports all eight, preserving all six old
coordinates. Prototype and definition occurrences remain separate even when
the compiler merges their procedure symbols and changes parameter names.

This policy reviews written types, not inferred effective types. An accepted
formal with `formal-written-type=implicit` is eligible; written `AS` types and
supported suffixes are quiet. Modern typed methods, constructors, prototypes,
zero-argument routines and generated receivers remain quiet. Original parser
statements, declaration ownership and compiler signature arity establish
complete occurrence membership. There is no signature tokenizer or name-based
type inference.

An embedded Function/Sub type is an annotation, not another named routine
definition. ANN001 does not recursively inspect a Python Callable annotation
either. Native `...` varargs have no annotatable element slot and are outside
this rule. Unnamed `ByVal`/`ByRef` prototype slots without a type are rejected
by the native compiler; the two exact error-59 controls are retained.

## Independent policy settings

Both exemptions default to false and affect only this rule:

| CLI | Config key | Meaning |
| --- | --- | --- |
| `--[no-]parameter-types-suppress-dummy-args` | `parameter-types-suppress-dummy-args` | Exempt original names matching the configured dummy regex. |
| `--[no-]parameter-types-ignore-fully-untyped` | `parameter-types-ignore-fully-untyped` | Exempt an original header with no written parameter or return type. |
| `--parameter-types-dummy-names-rgx` | `parameter-types-dummy-names-rgx` | Case-sensitive PCRE2 search on the original written parameter name. |

The default regex is `^(?:_+|_+[A-Za-z0-9_]*[A-Za-z0-9])$`, the ASCII
identifier counterpart of Ruff's dummy-name default. It distinguishes
`_unused` and `__` from `_trailing_`. Custom matching is an ordinary search,
not an implicit initial match. An explicit `(?i)` enables caseless matching.
This is the native PCRE2 setting, not a claim of Rust-regex syntax compatibility.

The config accepts an empty string. The common native CLI rejects empty
option arguments; `(?:)` is its equivalent match-everywhere spelling. Regex
input is NUL-free and at most 2048 bytes, with bounded nesting, match work and
recursion. Invalid patterns fail before analysis. There is no change to the
common command-line parser or existing override/name policies.

Fully-untyped state belongs to each original header, not the merged symbol.
An explicit return `AS` type, active return suffix or explicit type on another
formal prevents that exemption. The retained prototype/body pair demonstrates
that a typed prototype cannot make an untyped body partially typed.

## Source and completeness contracts

The consumer requires a complete current model and available formal spans,
declaration typing, procedure typing and macro reference origins in every
module. It joins original `ST`/`STE` ownership with `procedure-typing-input`
and formal receipts. Compiler `H canonical-symbol` edges resolve temporary
procedure symbols without erasing the original parameter occurrences.

`F` arity counts caller-supplied slots. The implicit receiver already has
`G` ordinal -1 and is excluded from that count. Do not subtract it again.
Missing or inconsistent formal/header coverage fails before publishing any
finding, even when the complete formal receipt group is removed.

Source bytes are hash-verified. Physical declaration names retain their exact
sites, including continued and remapped source. Generated or mixed macro names
use the compiler's introducing invocation. No declaration coordinate is
fabricated from preprocessed text. Dummy matching and messages use original
case; the shared source-verification helper expects canonical uppercase.
All findings are collected and publication-planned before reporting. No type,
signature, calling convention or automatic ABI rewrite is proposed.

## Focused qualification

`PARAMETER-TYPES-QA05.json` records 38 fresh controls against the final image.
`PARAMETER-TYPES-EDGES01.json` records 18 additional controls. Together these
include 12 expected atomic fact/model refusals, two policy-input refusals and
one compiler grammar rejection. `PARAMETER-TYPES-READY01.json` pins the exact
packet, its two durable model replays and all build dependencies.

Coverage includes Linux/Win32/Win64 exports, binary/text transport, all six
source encodings, jobs 1/4, original prototype/body merging, arrays, defaults,
suffixes, continuations, nested callable annotations, typed methods, hidden
receivers, variadic/anonymous typed prototypes, macros, physical `#Line`, live
compiler selection and included-source ownership. Independent dummy search,
case handling, fully-untyped headers, CLI/config precedence, empty regex,
settings and invalid/oversized patterns are exercised. Four neighboring
declaration IDs preserve their installed quiet responses to this fixture.
Strict default, ignore/no-semantic behavior and absence of fixes are checked.

The actual SDK build uses `-w all -O 0 -exx -mt`, with no frontend output or
backend warnings. The build helper observes the source-read/GCC boundary.
Failed consumer attempts remain in QA01-QA04 and do not qualify the final
image. They exposed a missing canonical merge, shared uppercase verification,
the receiver double subtraction and a harness that combined `--no-config`
with explicit config. QA05 is a fresh final-image run, not reuse of those
earlier candidates. There is one fixed executable slot, no executable archive.

The two source-lint receipts separately identify their exact authored scopes.
They are strict nonsemantic source-lint checks, not full compiler-grade lint of
the linter tree. No unrelated broad suite or compiler rebuild was run.

## Integration instructions

1. Adopt only `fb_linter_parameter_types.bi` and the necessary narrow hooks.
   The private main and declaration module are harness material, not whole-file
   replacements for concurrent canonical work.
2. Use `prepare-parameter-types.py` as the exact seam reference: three Options
   fields, defaults, CLI/config/help/settings handling, value-option retention,
   the existing rule summary, include after formal-name contracts and the new
   context runner. Preserve the rule's explicit-only dispatch.
3. Remove only the old FBL-DECL-023 branch in `RunDeclarationTypeChecks`.
   Its other declaration checks and common reporting stay unchanged.
4. Build the combined tool once under the owner's source hold, run these
   focused controllers against that exact image and qualify interactions and
   ordinary installed selection before promotion. No producer rebuild is
   justified by this packet.
5. Only after owner acceptance, replace ANN001's stale partial rationale in
   the inventory and durable generator override. Update current semantic-model
   documentation without rewriting the historical September audit entry.

## Original reference

The original checker is Ruff's
[flake8-annotations definition rule](https://github.com/astral-sh/ruff/blob/main/crates/ruff_linter/src/rules/flake8_annotations/rules/definition.rs),
Git blob `6194d9cde524b6caf32d0837b68c71d78d71885e`.
`original-checkers.json` pins the checker/settings bytes. The three exact
`annotation_presence`, `ignore_fully_untyped` and `suppress_dummy_args` fixtures
were fetched by their recorded Git blob identities, not a moving branch.
`original-fixture-pins.json` records those hashes and the retained license.
No Python-only keyword/rest-argument syntax or callable annotation recursion
was invented for FreeBASIC.

<!-- end of UPSTREAM-PARAMETER-TYPES-HANDOFF.md -->
