<!-- Project: fb-linter native namespace qualification
File: UPSTREAM-QUALIFIED-PATH-HANDOFF.md
Purpose: Transfer explicit root-namespace path policy and required compiler facts.
Responsibilities: Original token origins, counted groups and exact adoption evidence.
This file intentionally does NOT install tools or award upstream inventory credit.
-->

# Native root namespace qualification

Private-ready FBL-NAME-021 implements the meaningful FreeBASIC counterpart of
Clippy absolute_paths. The original rust-1.90.0 source and both licenses are
pinned under build/qualified-path-work/upstream. Dedicated integration owns
shared source composition, combined acceptance, installation and disposition.

## Explicit project policy

```text
--select FBL-NAME-021 --qualified-path-max-segments 2
--qualified-path-exempt-namespaces "Project.Generated;Foreign.API"
```

The matching INI keys are qualified-path-max-segments (a numeric value) and
qualified-path-exempt-namespaces (a quoted semicolon-separated string). Maximum
segments must be between 1 and 1025; the opt-in rule defaults to two. All existing
default profiles stay unchanged. Exemptions use resolved native namespace
subtrees, case-insensitive names and an optional leading root dot. Component
boundaries matter: Project.Gen does not exempt Project.Generated.

Only identifier paths whose first native qualifier is a global-root namespace
participate. Written namespace/type qualifiers and their terminal item contribute
segments; a native enum item does not add another segment after its enum. Type
aliases preserve original spelling and the selected nominal qualifier. Relative
namespace paths and instance receiver suffixes retain their actual meaning.
USING requests and declaration-owner prefixes use a separate grammar and are not
misidentified as long item paths. QB dotted variable names are ordinary variables.
Comments, strings and inactive code do not become namespace uses.

Macro paths are exempt when a saved name, dot or leaf token originated in an
actual expansion. A macro following a literal path does not own that path.
There is no automatic USING insertion, aliasing or rewrite: shortening a path can
change name lookup and needs project review. This is project style advice, not
a compiler correctness claim or a Rust crate/trait implementation claim.

## Added compiler facts

Existing bindings did not identify one complete written path. Three private
compiler units now observe the successful cIdentifier grammar without changing
its native chain, decisions or AST. The optional full-model capability is
written-qualification-inputs. Groups retain the live statement/source/compound
context, every original and resolved qualifier identity, saved prefix/dot origins,
the saved leaf origin and spelling, suffix, and counted begin/step/end events.
An independent ordered qualification journal and module counts close the surface.
Its state resets at module boundaries and retains no live symbol pointers.
The exact field order, ownership and location roles are documented in the pinned
docs/WRITTEN-QUALIFICATION-CONTRACT.md alongside the private source.

Each token's saved LEX_LOCATION supplies its origin and source occurrence. The
active macro-loader accessor can refer to lookahead after the current token;
an actual constructor regression proved that using it incorrectly exempted a
literal path before a following argument macro. Loader token counters are retained
as observations, never used to infer path membership. Dot origins have their own
native token locations. Ordinary physical names and dots must decode exactly from
the current source bytes; actual macro tokens may honestly lack physical locations.
Their independent expansion IDs must exist in the same module.

Locations reuse source-context LOC subjects with explicit qualification roles.
No new generic reader domain or schema version is needed. Module-qualified roles
and distinct native source occurrences keep local journal ordinals separate in
real multi-module models. The older namespace import journal is unchanged.

The consumer validates every counted event, native qualifier/subtype, module and
source relation before policy matching or atomic publication. Quiet exemptions and
high limits still require valid physical proof. Missing/reduced capabilities,
incomplete groups and contradictory locations refuse with no partial findings.
Work is bounded to 64 million units plus source accounting, scratch to 128 MiB,
publication to 100000 sites, modules to 4096 and qualifiers to 1024 per path.
Exemption input shares the existing bounded namespace-name parser.

## Exact private qualification

Consumer SHA-256: `46EF017B04E35A1FA4639C4E2D646AD9985EF13E3824BE964880009C5F72BD6E`.
Producer SHA-256: `9E040E89BCD08B55F4E499238C0AC0B46311E9F85EDD1EE6839A0E68F2FE9E75`.
READY SHA-256: `9F1832CC6ED792B4E7E7EDD919435E09FAB53416FF8EFD1C7C999B942E23506D`.

The final pair passes 14 direct marked-site, threshold, exemption,
selection, fix and automatic-request checks; 40 damaged-fact and
quiet-proof controls; 26 target, transport, encoding, native alias,
enum, suffix, continuation, receiver, include, remap, QB, origin and Unicode gates;
13 worker/config/cache/freshness checks; 13
invalid configurations; 3 exact positive parent comparisons; and
real two-module acceptance plus atomic late-module refusal. Seven cache transitions
are measured. All 8 consumer gates identify the same images.
The producer separately passes 4 native journal, exact generated-C
identity and previous namespace-policy comparisons. Saved-origin regression
evidence is pinned separately. Earlier failed attempts remain historical and
do not count as final acceptance.

Installed strict source lint reviews 36 authored, overlaid
and compiler BASIC files. Exact summary: `{"applied_fixes": 0, "errors": 0, "files": 36, "fixed_files": 0, "info": 0, "planned_files": 0, "planned_fixes": 0, "type": "summary", "warnings": 2}`.
The complete advisory list and source hashes are in QUALIFIED-PATH-LINT01.json.
The inherited naming help line is 416 characters against the configured 400.
The UTF-8 fixture deliberately prints an accented character before a path to
verify source columns; its encoding advisory is intentional and reviewed.
Reviewed advisories do not imply whole-tree semantic qualification.

The producer is a three-unit replacement over sealed namespace producer38715FE1
and its exact inherited native objects/runtime. All build inputs and the compiled
consumer source/include closure are pinned. The historical parent's source-cut
boundary remains: this does not qualify intervening shared compiler C ABI work.
The inherited frozen integration-owned semantic status leaf is unchanged and
excluded from the owned delta.

## Adoption

QUALIFIED-PATH-ADOPTION01.json provides separate compiler and consumer patches.
Both pass git apply --check and exact bounded scratch replay of every postimage.
The owned consumer delta has 8 files and the
compiler delta has three. Compose the observer changes after their sealed
namespace prerequisites; merge the new consumer helper, main option/config/help,
explicit registry/model-retention/dispatch plumbing, and regenerate the five
registry outputs. Preserve concurrent shared main, reader and catalog work.
Historical complete overlays must not replace current shared files wholesale.

Shared acceptance, installation and inventory disposition remain pending with
dedicated integration. Private inventory credit is zero. Reservation READY/released;
no successor target is held here. The full global goal remains active.

<!-- end of UPSTREAM-QUALIFIED-PATH-HANDOFF.md -->
