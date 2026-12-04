# Whole-binding numeric conversions: FBL-NUM-056

Medium-worker packet, 2026-10-16. Dedicated integration owns adoption,
combined qualification, installed tools and inventory credit. This packet
changes no shared source, producer, schema, reader, installed image or CSV.
The final receipt is `BINDING-CAST-READY01.json`; read `Passed` and verify its
pins before using the candidate. Earlier native/edge/contract/protocol
receipts remain historical and are not final qualification.

Clippy's [original checker](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/casts/needless_type_cast.rs)
collects explicitly typed numeric bindings and checks every use for a common
other cast type. The original checker, normal and unfixable UI cases, fixed
output, expected diagnostics and licenses are retained at the pinned revision
in `build/binding-cast-work/upstream-sources.json`.

`FBL-NUM-056` is explicit-only `num` information. It reports the declaration
of an ordinary initialized local when every compiler-bound source use is an
explicit built-in conversion to the same other native numeric type. Its
advice is to choose that type, convert the initializer once, preserve all
existing initializer conversions and effects, and remove the per-use casts.
There is no automatic rewrite and no claim that a source cast is redundant
in its current declaration. Existing same-type cast policies are unchanged.

## Native proof and boundaries

- The canonical source symbol must be an ordinary scalar local with an
  explicit `AS` declaration and an explicit initializer. Compiler declaration
  kinds 2 and 3 both qualify: kind 3 is the selected scalar 0/1/-1 category,
  not implicit default initialization. Parameters, arrays, references,
  inferred `VAR`, default/`Any`, static/shared/extern storage, result/instance
  variables, pointer, Boolean and nominal types remain quiet.
- Original EX cast children, including actual grouping edges, establish
  conversions. The result and input must have native types, source ownership,
  valid ordering and built-in selection. No source name recognizes a cast.
- Every B reference joins independently to its original variable E through
  source occurrence identity and physical byte range. Original binding facts
  must agree with the canonical variable's full type. Generated initializer
  destinations have no source-expression range and are not identifier reads.
  Missing read/binding/type/origin facts cannot justify changing a declaration.
- Source assignment receipts must establish one initializer and no later
  assignment. Any other read, source write, address escape, different cast
  target, macro reference or unresolved use prevents the recommendation.
  A module with opaque procedure code is conservatively quiet.
- Constants must be exactly representable in both the existing storage and
  proposed type, using original integer values or native floating bits. This
  excludes old-declaration truncation, rounding, fractional integer conversion,
  sign loss and floating precision loss. For an unknown integer initializer,
  its exact native type must already equal the existing local's type; moving
  one integer conversion preserves the original initializer evaluation once.
  Unknown floating initializers remain quiet because conversion may depend on
  the floating environment. No purity assumption is made for an integer call.
- Selected source formal modes establish reference use. A statement containing
  a real `ByRef` argument is excluded, including casts nested below an IIf or
  arithmetic operation. This deliberately conservative boundary also excludes
  an unrelated cast in that same native statement. A transparent group/cast
  walk alone is insufficient: constant IIf folding can forward branch storage.
- Accepted compiler contracts, complete source revisions, work/finding bounds
  and an atomic publication plan precede all findings. `#Line` uses physical
  native locations; logical filenames do not manufacture editable ranges.
  Missing required capabilities refuse analysis. There is no heuristic fallback.

## Delivered source and adoption

The two product modules are private under `build/binding-cast-work`:

- `fb_linter_binding_cast_inputs.bi`: local eligibility and initializer proof.
- `fb_linter_binding_casts.bi`: independent all-use joins, reference-statement
  boundaries and atomic publication.

Copy both modules into `src`, then review and apply
`binding-cast-adoption.patch`. It contains the main include, context-rule hook,
explanation, explicit semantic-contract retention and catalogue registration.
`git apply --check` is part of readiness. Catalogue count, source manifests and
final inventory disposition belong to the combined integration batch.

Final private consumer:
`build/binding-cast-work/fb_linter_binding_cast_candidate.exe`

SHA-256:
`2832B919CBAB940379225D72F836323762D03972A7A43C8BE5D334FAC0FAB41F`

Installed producer used unchanged:
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`

SHA-256:
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`

No new compiler facts are needed. The candidate build records every shared
`.bas`/`.bi` input, private module and SDK identity and requires zero drift.
The private object-initialization include snapshot is a dependency routing
measure, not a product change.

## Focused evidence

Final receipts, all requiring `Passed: true`:

- `BINDING-CAST-NATIVE05.json`: ten controls, twelve independently marked
  declaration sites, actual jobs 1/4 parity, Win64 text/binary and Win32/Linux
  semantic models, checked instrumentation, physical `#Line`, include ownership,
  live acceptance and an empty unit. The historical controller case name
  `whole-binding-integer-uses` includes the later exact floating cases too.
- `BINDING-CAST-EDGES02.json`: four controls, six independently marked sites
  across three targets and an opaque-body control. These cover lexical shadow
  identity, aliases, integer boundaries, signed zero, precision loss, macro and
  nested reference exclusions.
- `BINDING-CAST-CONTRACT02.json`: nineteen controls: healthy wire round-trip,
  nine unavailable capabilities, eight missing required facts and a reduced
  bindings model. All eighteen refusal controls publish no findings.
- `BINDING-CAST-PROTOCOL02.json`: five controls for explanation, real nonwriting
  `--fix`, actual two-root jobs 1/4 equality and no-semantic quiet behavior.
- `build/binding-cast-work/binding-cast-runtime.json`: four checked executions
  compare original and reviewed declarations with the SDK and installed
  producer. Values, overload selection, initializer call count and signed-zero
  bits agree. Direct reference-copy and old-initializer-overflow cases remain
  observable exclusions. Producer code generation uses SDK linking because
  its current driver selects a different linker runtime path.
- `BINDING-CAST-REFERENCES01.json`: final consumer quiet acceptance plus four
  checked executions with both compilers. Original nested-reference output is
  `7, 7`; the retyped form prints `7, 8`. The saved pre-repair reproduction
  documents two inappropriate recommendations from the previous private image.
  The final image suppresses both, including the conservative arithmetic case.

Readiness replays the three already-qualified retained native bundles and
records strict source lint for all ten authored FreeBASIC files, plus strict
product-module lint. The three invalid-reference grammar probes are expected
compiler rejections; source lint is not compilation proof for them. Deliberate
negative fixtures can trigger other semantic policies when run under every
installed rule; they are counterexamples, not product source defects.

There are 50 focused controls including the three retained replays; lint is
reported separately. Win32/Linux evidence is semantic model qualification,
not execution on those systems. No unrelated broad test is queued.

Only one consumer image is retained. SDK build transients are removed by the
compiler. Four stale full-model probe outputs totaling 2,036,573 bytes were
removed using explicit file deletions; the small compiler-rejection sidecars
and original minimal observer remain diagnostic evidence. Readiness records
the final file count, byte count, image list and absence of generated C/ASM/
object files. No copied compiler tree or backup image is retained.
