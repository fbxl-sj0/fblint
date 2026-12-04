<!--
Project: fb-linter upstream coverage
File: INTEGRATION-262-PROCEDURE-STORAGE.md
Purpose: Record native procedure, storage and configured facade policies.
Responsibilities: Exact predicates, activation, configuration repair and qualification.
This file intentionally does NOT claim all-suite coverage or Clang speed parity.
-->

# Procedure and storage policies, 2026.10.262

The optimized .262 core is installed in all three public products. The semantic
compiler, its discovery pointer and runtime libraries are unchanged. Eight native
counterparts have installed acceptance. The original ledger is 107 complete and
479 open; the full goal remains active.

| Upstream entry | Native rule | Native review |
| --- | --- | --- |
| Rubberduck `MoveFieldCloserToUsage` | FBL-DATA-013 | Module-private storage used by one ordinary procedure |
| clang-tidy `readability-non-const-parameter` | FBL-API-033 | Referenced primitive-pointee pointers that permit Const data |
| Pylint `W0246` | FBL-METH-008 | Exact parent method forwarding with unchanged contracts |
| Rubberduck `ProcedureCanBeWrittenAsFunction` | FBL-API-039 | Sub with one writable ByRef output |
| clang-tidy `bugprone-suspicious-enum-usage` | FBL-ENUM-008 | Overlapping enum domains and optional bitmask-member review |
| Clippy `temporary_assignment` | FBL-ASSIGN-014 | Direct assignment into a fresh aggregate temporary |
| clang-tidy `cppcoreguidelines-pro-type-static-cast-downcast` | FBL-PTR-052 | Original proper base-to-derived pointer casts |
| Ruff `RUF067` | FBL-INC-018 | Own native code in explicitly designated facade files |

All eight belong to lint. Seven require explicit selection. Facade review is
enabled by configured file roles and does not require an additional selector.
DATA-013 and ASSIGN-014 are informational; the others are warnings. Every
recommendation needs manual review and supplies no automatic rewrite. Existing
compiler facts suffice; the compiler, reader schema and runtime libraries are
unchanged in this batch.

## Native scope and architectural boundaries

Storage advice joins the complete physical and macro reference inventory with
independent original expression/use ownership. It identifies one procedure,
not an escape-free or automatic-lifetime object. The message preserves persistent
state, initialization, aliases, lifetime and threading, including a Static option
where persistence matters. External linkage and unrelated source scopes remain
separate.

Pointee advice follows original writes, aliases, selected source argument modes,
returns and native body storage. It distinguishes moving a pointer from mutating
its data. Unknown calls, mutable reference exposure, opacity and overload conflicts
retain the original interface. This does not infer whole-program purity.

Parent forwarding requires one original statement, the immediate parent lookup,
unchanged corresponding formals, forwarded results and matching interface/default/
dispatch contracts. Bypassing a nearer implementation remains meaningful.
Additional copy, assignment and cleanup work prevents advice. The retired Pylint
W0235 alias adds no second diagnostic or inventory credit.

Sub-to-Function review preserves Rubberduck's advisory scope: one writable ByRef
value output, written directly or by one exactly selected immediate callee level.
It does not require purity or prove every path writes the output. Callbacks,
foreign/virtual interfaces and conversion/address temporaries remain protected.

Enum review uses exact original enum identities, value intervals and initializer
forms. The pinned upstream implementation's default distinct-enum matcher is OR;
the strict bitmask review separately covers its supported OR/addition/compound
contexts. Native composite and unnamed enum values remain legal. Strict mode
defaults false and uses `--[no-]suspicious-enum-strict`.

Temporary assignment follows original storage back to an actual TYPE initializer
or constructor result. A pointer loaded from a member, arbitrary value/reference
call or overloaded store is a different object/storage proposition. Runtime
controls show destructors observing updated temporary fields, so the finding is
not permission to delete the store or its construction/RHS/cleanup work.

Hierarchy advice requires complete canonical Extends ancestry and original
one-level UDT pointer casts. `downcast-strict-mode` defaults true; false restricts
review to actual source virtual interfaces. Object's runtime header alone does
not establish a virtual source method. The policy does not prove dynamic object
type or invent a FreeBASIC dynamic_cast operation.

Each provider owns bounded per-context scratch and work, validates required
source/model identities, and stages findings before publication. Missing or
contradictory prerequisites refuse atomically. No policy reconstructs names,
types or ownership from lexical resemblance.

## Explicit facade roles

`--facade-header <file>` assigns a canonical file role; repeated roles deduplicate.
No basename or blanket `.bi` convention selects files. Normal mode permits own
active includes and USING aggregation but reviews own native definitions and
statements. `--strict-facade-headers` also reviews includes/USING. Native
preprocessor guards, definitions and metadata remain allowed in both modes.
This is an explicit FreeBASIC adaptation, not Python package-import semantics or
a purity guarantee. Imported file content and visits from foreign procedure
scopes retain their own ownership. No content is moved or removed automatically.

Configuration supports repeated quoted `facade-header` paths and
`strict-facade-headers`. `--clear-facade-headers` clears earlier roles. Relative
paths use process cwd. Existing canonical-path helpers resolve reparse targets;
their Windows ANSI filename limitation is unchanged. Missing/directories/invalid
paths and more than 64 distinct roles are rejected. The packet retains actual
junction, repeated-visit, foreign-caller, Unicode-column and two-root controls.

## Configuration discovery repair

The configuration prescan has its own option-value consumption table. It omitted
the two size-limit options, `--jobs`, `--semantic-cache` and `--engine`. Their values
could become the apparent first input path, causing a project `fblint.toml` to be
missed or a cache directory's configuration to be chosen. Installed .261
reproduces this: a project width of seven becomes the default four for all five
options. `configuration-prescan-baseline.json` retains the exact observations.

The table now consumes those five values and the new facade path before selecting
the input. A source comment explains the ordering constraint. The maintained
`test_configuration_value_options.py` exercises eleven real CLI cases: project
discovery, conflicting header/cache directories, paths with spaces, option order,
CLI override, explicit configuration and disabled discovery. It performs settings
probes only and does not compile or execute fixture code.

## Qualification evidence

Evidence is under `build/backlog-20261021/stage17-procedure-storage`:

- All 25 prepared packets pass on the optimized core, totaling 310 controls.
  Original finding sites, severities, target/binary parity, malformed-contract,
  suppression, source-byte and runtime assertions remain intact. Adapters route
  tools, the qualified independent stable-ABI reader and owned output paths.
  Facade controllers assert individual cases internally before setting overall
  Passed; they do not have the other packets' per-case Passed field.
- The maintained suite has 20 policy/mode cases across 18 BASIC files. Independent
  markers define 114 distinct rule/site pairs and 130 expected finding instances.
  Normal/strict enums, polymorphic-only downcasts and normal/strict facades reuse
  some physical sites. Facade findings belong to the included header, not the
  wrapper root. Eleven configuration-discovery cases accompany that suite.
- Twenty-four cache cases retain twelve whole-result hits and nine compiler
  artifact hits with three compiler launches. Same-path config edits, CLI
  overrides, clearing/removing roles and restoring them cannot replay stale
  findings. Counters establish reuse; no timing parity is inferred.
- Strict review is clean across 35 changed BASIC source/fixture paths.

The candidate has 611 compiled inputs, 789 IDs (700 lint / 89 analyzer) and
341 providers (289 lint / 48 analyzer / four shared). There are 231 registered
suites. These describe implementation and ownership, not a full-suite or speed
claim. Earlier numeric intended-site expectation debt and partial binding/copy
coverage remain outside this batch's acceptance.

Primary references include the official [pointee policy](https://clang.llvm.org/extra/clang-tidy/checks/readability/non-const-parameter.html),
[enum policy](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/suspicious-enum-usage.html),
[downcast policy](https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/pro-type-static-cast-downcast.html),
[parent delegation](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/useless-parent-delegation.html)
and [facade-role source concept](https://docs.astral.sh/ruff/rules/non-empty-init-module/).
The frozen handoffs pin the original Rubberduck and Clippy implementations.
Native predicates and limits above determine the implemented counterparts.

## Installed acceptance

All eight selected maintained suites pass: product CLI, procedure/storage policies,
analysis architecture, parameter modes, receiver policy, type-contract policies,
enum rules and include events. Public executable names reproduce 130 selected
finding instances at 114 distinct authored physical sites across 20 mode cases
and 18 fixture files. Product checks use automatic compiler discovery without
an engine override. Eleven installed configuration-discovery cases also pass.

Twenty-five prepared packets total 310 controls. Strict lint is clean across 35
changed BASIC paths. Twenty-four policy-cache controls observe three compiler
launches, 12 finding-cache hits and nine compiler-artifact hits; same-path config
changes, CLI overrides and clearing/restoring facade roles invalidate findings.
The two promotion/restoration controls pass. The release seals
30 validations and 902 input identities.

All 117 persisted dispositions survive the actual reducer's three scenarios.
Inventory totals are 491 mapped, 257 partial, 222 deferred and 2132 not applicable.
Eight entries close. No new inapplicable judgment is awarded, and the previous
copy/binding gaps remain open. The older numeric intended-site suite still has
unresolved expectation debt and is outside these eight selected suites. This
checkpoint does not qualify all 231 registrations or claim Clang speed parity.

Installed core: `4DD28AEF4599EE907D6CEB7EC47CFCDFC8AB407D872900C84EAF5849D47E1A25`.
Unchanged semantic compiler: `2C3751F75967CD5856583AD011AE80FAA2EBE3E9EA839A91B5FBC0889D5D97CC`.
One .261 core rollback is retained. `installation.json`, `installed-controls.json`,
`inventory-acceptance.json` and `final-audit.json` record exact installed evidence
under `build/backlog-20261021/stage17-procedure-storage`.

<!-- end of INTEGRATION-262-PROCEDURE-STORAGE.md -->
