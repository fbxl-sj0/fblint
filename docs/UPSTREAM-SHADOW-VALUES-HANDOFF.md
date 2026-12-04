# Native shadow categories: historical pre-integration handoff

> Status update (2026-12-03): the private consumer and producer described
> below have since been integrated into ruleset `.300`. The current source
> uses parser-owned initializer ranges from the active FBC checkout and the
> shared binding-scope provider. This packet's Windows candidate identities,
> pre-integration claims and “nothing has been installed” notes are historical,
> not current build or qualification evidence. See
> [INTEGRATION-300-SHADOW-VALUES.md](INTEGRATION-300-SHADOW-VALUES.md) for the
> current integration state.

This private packet implements Clippy `shadow_same`, `shadow_reuse` and
`shadow_unrelated` as explicit-only FBL-DECL-036/037/038. Existing FBL-DECL-022
now searches the exact nearest enclosing lexical scope, including intermediate
SCOPE and FOR owners. Nothing has been installed or credited in inventory.

Work directory: `C:/fblint/build/shadow-values-work`.

## Accepted identities

| Item | SHA-256 |
| --- | --- |
| Consumer `fb_linter_shadow_candidate.exe` | `03DB1FF4CF9323003BE84AC7CF9FA5336F82602A8D9DA9BD100C940724D0AEB6` |
| Producer `fbc-shadow-initializers.exe` | `386F2BC6BA50648C5C4EA1FDD714F491FF090579B45520F5FD10B8DB956F466F` |
| Consumer adoption `shadow-consumer.patch` | `CE4DBA329970E54A3120A54D63EA755CD33B58F6A5FFB812C7311BCD030BA772` |
| Own compiler adoption `shadow-compiler-own.patch` | `90E5134E5E1061D611E5D26D040761D0D86A6AD6D9350E9951CC26D28BF0FFB6` |
| Combined compiler adoption `shadow-compiler/shadow-initializers.patch` | `696E80A3795FF6D8BF7BC8E1EBCE336F480A933993DF0513547050180E1DEB2B` |

`SHADOW-READY01.json` pins this document, retained sources, models, references,
controllers, patches and receipts. `SHADOW-STORAGE01.json` records the exact
bounded cleanup of regenerable artifacts. Only one consumer and one producer
image remain. Earlier READY packets are unchanged.

## Integration order

Apply `shadow-consumer.patch` to the linter. It changes only the existing
binding-scope policy, adds `fb_linter_shadow_values.bi`, adds three catalogue
IDs/explanations, enables their semantic dispatch and documents them. The
private catalogue contains 699 unique IDs against the shared 696-ID baseline.
Temporary harness paths and copied shared dependency includes are not adopted.

For the compiler, use `shadow-compiler-own.patch` after the frozen conditional
initializer packet's `inferred-initializers.patch`. Alternatively the combined
compiler patch includes that inferred-VAR prerequisite and these new ranges.
Do not apply both. All three adoption contexts passed nonmutating checks.

The producer uses the exact installed 4B11C854 object graph plus the two private
observation units. `SHADOW-COMPILER03.json` records source, SDK, commands and
objects. Its semantic-model object was reused from attempt02 after identical
source/header/tool/command verification; attempt03 compiled the corrected parser.
The frozen B70EF076 primitive header is a build input, not an adoption rollback.
Preserve other workers' shared primitive-header and compiler additions.

Integration owns the combined producer, reader/catalogue reconciliation,
inventory changes, qualification and installation. This packet offers three
upstream mappings; extending existing FBL-DECL-022 is not a fourth mapping.
Official totals remain 385 mapped, 310 deferred, 276 partial and 2131 not
applicable of 3102 rows, with 586 open, until combined acceptance updates them.

## Rule semantics

Nearest earlier enclosing VAR/PARAM bindings in the same real procedure are
selected by actual S owner chains, canonical bindings and declaration order.
Sibling scopes, later outer declarations and unrelated names are quiet. Legacy
suffix compatibility and original formal definition names remain in force.

036 accepts only original identity references with grouping, address and
dereference wrappers. It follows provenance before accepting a folded leaf;
casts, arithmetic, fields, indexing and IIF remain distinct original syntax.
037 detects the old binding anywhere in the original initializer, including
folded uses, procedure-pointer callees and macro references. 038 covers a
different initializer or no initializer. Source spelling is never used to
infer an identity or value relationship. DIM self-reference binds its new
local and is consequently unrelated to the outer value.

Expanded new declarations stay quiet, matching Clippy's expanded-pattern
exclusion; an ordinary declaration whose initializer uses a macro is supported.
The new family covers native local VAR declarations and outer VAR/PARAMs.
Existing FBL-DECL-022 retains its broader constant policy. Native FreeBASIC
rejects the tested same-name local-constant shadow declarations, so those are
not counted as accepted fixtures. No Rust patterns or closures are invented.
Globals remain the separate FBL313 policy. No rule automatically renames code.

## New compiler contract

`declaration-initializer-ranges` is available only with full semantic export
and macro provenance. Missing reference initializer targets were measured with
the prior producer before adding these parser observations.

`K symbol <id> declaration-initializer` has a ten-field decoded payload:

    copy/reference, statement, source,
    first-expression, last-expression, root-expression,
    first-binding, last-binding, first-detail, last-detail

The wire escapes separators as percent-encoded tabs. Empty intervals are 0/0.
Checkpoints enclose one initializer, excluding DIM bounds and sibling
declarators. Original B bindings and MR reference detail identities preserve
uses that do not survive as typed expression leaves. Reference and VAR roots
are explicit; DIM copies can use the existing unique initializer assignment
root. Independent `H symbol <module-global> symbol <id>
declaration-initializer 0` markers and original declaration-typing initializer
kinds prove complete coverage even for non-shadowing declarations.

The consumer validates subjects, modes, statements, source/module ownership,
interval limits, expression/binding existence and independent markers before
publishing warnings. A 256 MiB scratch admission bound includes sparse symbol
IDs, row indexes and copied names. Traversals have explicit work/depth limits.
The compiler adds no executable reads, AST roots, mutable reset counters or
code-generation changes.

## Focused evidence

All 60 focused controls pass:

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| SHADOW-NATIVE01 | 6 | 35 independent source procedures; 33 exact diagnostic sites across win64/win32/Linux, plus individual selection of all three rules |
| SHADOW-CONTRACTS01 | 21 | Healthy model; missing/duplicate K/H, both erased, invalid modes/owners/ranges, unavailable capabilities, reduced exports, old producer and stale source all refuse atomically |
| SHADOW-PRODUCER01 | 13 | Installed-codegen parity for GCC win64/win32/Linux and GAS64 in off/full/bindings modes; real two-module state reset |
| SHADOW-PROTOCOL01 | 13 | Explanations, no rewrite, two actual roots with jobs1/4 ordered parity, no heuristic fallback, suppression, binary transport, includes/remapping and the frozen conditional-initializer consumer |
| SHADOW-ANCESTRY01 | 3 | Existing022's 34 exact sites work with installed/new producers; explicit simultaneous selection yields 67 distinct policy findings |
| SHADOW-LINT01 | 1 | All 13 private BASIC inputs: strict installed source lint, zero errors/warnings/info |
| SHADOW-ADOPTION01 | 3 | Consumer/current, combined-compiler/current and own-compiler/after-prerequisite dry checks |

SHADOW-BUILD02 and SHADOW-COMPILER03 are the accepted builds. Earlier producer
attempts01/02 and consumer01 are historical, not accepted qualification images.
Initial probes exposed consumer mistakes involving parameter alias precedence,
folded IIF provenance, direct dereference operators and macro-generated names;
the final native matrix covers all four corrections.

Upstream checker, fixtures, expected output and Apache/MIT licenses are pinned
in `upstream-sources.json` at Clippy revision
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16`. Native fixtures adapt those predicates
to legal FreeBASIC bindings. Target exports are not native Unix execution,
whole-compiler semantic acceptance or installed-pair qualification. Shared
source, catalogue, inventory and installed images remain unchanged.

<!-- end of UPSTREAM-SHADOW-VALUES-HANDOFF.md -->
