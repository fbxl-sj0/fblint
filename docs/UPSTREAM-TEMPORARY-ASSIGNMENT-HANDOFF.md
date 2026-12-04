# Temporary aggregate assignment: FBL-ASSIGN-014

Medium worker packet, 2026-10-16. Private qualification only. Dedicated
integration owns adoption, combined/installed acceptance and inventory credit.

Clippy `temporary_assignment` is pinned at revision
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16`. The original checker, UI source,
expected diagnostics and licenses are retained unchanged under
`build/temporary-assignment-work`; `upstream-sources.json` records URLs and
hashes. The checker follows field/index access back to a struct/tuple literal
and excludes adjusted receivers. It does not diagnose arbitrary function
results merely because their values are temporary. No Rust differential test
is claimed.

The FreeBASIC counterpart is explicit-only informational advice for a direct
built-in assignment into a field or fixed-array member of a freshly constructed
aggregate value. Both TYPE<UDT> initializer literals and actual constructor
results are covered. Nested members, aliases, grouping, dynamic indices and
macro-generated assignments retain their compiler-owned identity. FreeBASIC
has no corresponding native tuple literal to implement separately.

## Adoption

Copy these two product modules from `build/temporary-assignment-work` into
`src`:

- `fb_linter_temporary_assignment.bi`
- `fb_linter_temporary_assignment_inputs.bi`

Apply `temporary-assignment-adoption.patch` from the fblint root. It records
only the include, per-context runner, explanation, explicit contract-retention
hook and catalogue insertion/count. The private harness paths, reader copies
and object-initialization shadow are build scaffolding.

No compiler extension or new reader schema is needed. The measured original
storage forest already distinguishes TYPEINI and CALLCTOR aggregate roots from
ordinary calls, sequence wrappers, variables and reference returns. Their
opaque children do not erase their known typed value category. This rule does
not claim that those children are pure, or that construction can be deleted.
Existing FBL-DECL-024 and the configured temporary-construction policy remain
unchanged.

## Semantic policy

The consumer indexes complete accepted source-assignment inputs and original
storage trees. It selects plain `copy` assignments with built-in operation
selection, then requires an actual FIELD root and a canonical selected field.
Source text, names beginning with a temporary prefix and final optimized AST
shape do not establish the predicate.

FBC lowers a direct field place to a dereference of the receiver's address plus
field/index byte offsets. The rule follows only complete field/address paths,
pointer-plus-scalar offset construction and identity conversions. A typed
TYPEINI or CALLCTOR root establishes a fresh aggregate receiver. The aggregate
subtype must resolve to a real compiler UDT/class symbol.

A pointer loaded from a field, a getter, arbitrary call, opaque sequence,
named variable, reference-return path or nonidentity conversion cannot establish
that same object storage. Pointer-member assignment itself remains eligible;
dereferencing that member to update another object does not. Reference fields
and overloaded stores are excluded. Compound updates and LET destructuring
are outside the original direct-assignment policy.

The diagnostic requires reviewing the intended destination or initialization
while preserving constructor, RHS, assignment and cleanup effects. In
particular, a destructor may observe the new field value. This is review
advice and supplies no automatic rewrite or dead-store deletion proof.

Required observations, canonical bindings and verified physical source
revisions precede atomic publication. Original destination LOC/MR records
preserve includes, #LINE and physical macro invocation sites. Missing required
facts or exhausted work/scratch/finding bounds refuse atomically. Unknown but
valid receiver categories remain quiet and preserve eligible neighbors. There
is no source-text fallback when semantics are disabled.

## Focused evidence

`TEMP-ASSIGNMENT-READY01.json` pins the final private image, installed producer,
all current inputs, retained models, source lint and reviewable adoption patch.
The linter is E6324FD4 and the producer is the existing installed4B11 image;
no shared source/object, installed compiler or installed linter was changed.

The ten-case native gate checks 11 independently marked sites across Win64,
Win32 and Linux, text/binary transport, jobs1/4, checked compilation, physical
#LINE, includes, live producer invocation and an empty unit. Three target
boundary controls check five further exact sites for nested nonzero offsets,
multidimensional fixed arrays, pointer-member stores and packed union fields.
Quiet controls include named/reference/pointer storage, arbitrary value/ref
returns, pointer-field dereferences, property setters and overloaded LET stores.

Seventeen contract controls cover a healthy wire roundtrip, six unavailable
capabilities, missing original inputs/counts/storage/owners/destination sites/
field symbols and aggregate type, an unknown opaque call base, and reduced
binding models. Fifteen require atomic refusal; the unknown call suppresses
only its ineligible site and preserves ten valid neighbors. Five protocol
controls exercise explanation, actual nonwriting --fix, actual two-root jobs1/4
parity and no source-only fallback.

Two checked programs built with the SDK and installed semantic producer execute
constructor/RHS/destructor counters and verify that destruction observes the
updated temporary field. They also prove observable writes through a reference
return, pointer-containing wrapper and overloaded proxy assignment, while a
value-returning call leaves the original object unchanged. These counterexamples
explain the exclusions and the absence of automatic edits.

Three retained real model/diagnostic pairs replay against the final image.
Fifteen authored BASIC files, including ten bounded grammar probes, pass strict
source lint at0/0/0. The context-free TYPE(...) probe is intentionally rejected
by the compiler and is preserved as grammar evidence, not semantic acceptance;
its source-lint result does not claim successful compilation. The runtime's
single completion marker has a narrow FBL012 suppression. Model subjects are
not executed, and source lint is separate from semantic acceptance.

One linter image is retained, with zero generated C/ASM/objects. The SDK build
has no input drift and the adoption patch passes its dry-run check. No unrelated
broad test, installed promotion, inventory closure or external consumer
qualification is claimed by this packet.

<!-- end of UPSTREAM-TEMPORARY-ASSIGNMENT-HANDOFF.md -->
