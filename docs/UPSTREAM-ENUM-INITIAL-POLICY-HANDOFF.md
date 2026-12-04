# Native enum initializer policy handoff: ENUM-001

Private READY, 2026-10-30. Parent: STR-019 READY0192835A. Dedicated integration
owns composition, combined qualification, installation and official credit.
This packet claims zero credit and leaves the full global goal active.

## Implementation

Existing FBL-ENUM-001 already consumed native enum declaration/member inputs.
The old inventory's source-scanning description was stale. This change closes
its three missing configured initializer policies using the current compiler
identities and integer values:

- `--enum-allow-zero-first <true|false>` defaults true. False advises against
  initializing only the first member to integer zero. Original integer constant
  expressions participate; floating source expressions do not become integer
  initializers merely because FBC converts their value to zero.
- `--enum-allow-sequential <true|false>` defaults true. False reviews fully
  explicit sequential integer values, preserving the upstream possible-flag
  exclusion for subsequent powers of two. Exact target-produced member values
  decide order. In the signed-boundary fixture Win32 declares -1,0 while Win64
  declares maximum/minimum LongInt; their different results are intentional.
  Maximum signed value is guarded before increment, with no wrap assumption.
- `--enum-allow-references <true|false>` defaults false. True removes direct
  earlier-member references within the same actual enum from consistency and
  sequence review. Native grouping/parser snapshots preserve an atom. Unary
  operations, casts, arithmetic, conditional expressions, ordinary constants
  and members of other enums remain distinct even when values happen to agree.

The same names without `--` are config keys. Effective settings show all three;
CLI values override config. Invalid/missing values fail before analysis. Cached
finding identity includes CLI arguments and config bytes: a same-path config
change changes results, then the new result warms independently.

Default none/first-only/all behavior is preserved. No enum value is renumbered,
no initializer is automatically removed and no source fallback is introduced.
The upstream implementation and tests were read, not just their short names.
FreeBASIC grouping around a direct alias is transparently accepted.

## Native facts and physical reporting

The reference policy needs absence of parsed constant atoms to be meaningful.
Two compiler units add `parsed-constant-atom-closure` and a global namespace K
property `parsed-constant-atom-count:<module>`. Each actual named/builtin
constant parser event increments the module count; reset owns its lifetime.
The independent count closes complete removal of the existing
`constant-atom-kind` / `constant-symbol` families. Native validation requires
paired, unique, same-module expressions/symbols and exact totals before advice.
The extra capability is required when reference exemption is enabled. Existing
default policy remains usable with the older producer.

No AST layout, schema version, public ABI or runtime change is involved.
Original initializer H/EX relations distinguish atom snapshots from operations;
member group/ordinal indexes prove same-enum earlier binding without name tests.

Scope testing also repaired existing enum reporting under #Line. Native binding
LOC ranges select member sites and statement opening-token LOC selects headers.
Their physical FILE occurrence replaces logical B coordinates. Included remapped
members, continued initializers and Unicode inline declarations now have exact
sites. Existing generated-location fallback remains explicit, without invented
physical edits. ENUM-003's regular findings are byte-for-byte preserved.

## Qualification

- 28 semantic enum groups; all eight policy combinations and 20 configurations
  pass 303 exact diagnostic observations. Win64/Win32/Linux exports,
  GCC/Clang/LLVM, binary/text models, six source encodings and FB/FBLite/
  Deprecated contexts participate. Legacy fixtures use a supported unqualified
  imported foreign member while preserving the same enum-binding proposition.
- 30 controls pass: incomplete/duplicated atom families and counters refuse
  atomically; configuration, precedence, selection, --fix source preservation,
  jobs, disabled semantics and old-producer capability boundaries are checked.
- Eight scope cases pass: included #Line member coordinates, nested macro
  aliases, continued integer expressions, supplementary-character UTF-16 columns,
  physical suppression, exact ENUM-003 preservation and actual two-root jobs1/4.
- Four cache checks prove cold/warm results and same-path config invalidation.
- Eight old/new generated-C/stdout/stderr comparisons are identical, with
  metadata off/on, for ordinary enums, macros, inline and continued declarations.
  These exports do not claim native target execution or a broad compiler suite.
- Seven models pass the independent reader; 81 imported inputs are pinned.
  Four changed production BASIC files lint clean. Seventeen deliberate fixtures
  retain one reviewed installed FBL004 encoding advisory for inline Unicode.
- Actual consumer build reads 750 includes with zero input drift and no
  frontend/backend diagnostics. Four exact/whitespace-tolerant patch checks pass.

## Adoption

`build/enum-initial-policy-work/ENUM-POLICY-ADOPTION01.json` records two consumer
changes and two compiler units with exact preimages. No reader patch is needed;
the parent's reader bridge remains inherited. Apply after STR-019's parent chain.
The canonical main file is `C:/fblint/src/fb_linter.bas`; use recorded preimages
to adapt older parent patch placement. Private unchanged ancestors witness actual
include placement. Shared sources and installed binaries remain unchanged.
Fresh combined-source acceptance and upstream inventory credit are integration-owned.

Producer SHA256: `04D89AA135C333CC6791F29A4717110846DCA2E206E44328969195DA5035FEE2`.

Consumer SHA256: `B47B86CA319C89A08788B0CB39C5A8C6FA340578DA47B144A761E2484982AC6D`.

LLVM `EnumInitialValueCheck.cpp`, header, original tests and Apache 2.0 license
with LLVM exceptions are pinned at commit
`79ab4054e9d463741777e10c92a8ec279c1f1216` in UPSTREAM01.json/upstream.

<!-- end of UPSTREAM-ENUM-INITIAL-POLICY-HANDOFF.md -->
