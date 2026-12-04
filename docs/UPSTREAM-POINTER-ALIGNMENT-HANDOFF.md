<!-- Project: fb-linter pointer alignment policy
File: UPSTREAM-POINTER-ALIGNMENT-HANDOFF.md
Purpose: Hand over the original explicit pointer-cast alignment comparison.
Responsibilities: Predicate, target layout, adoption hooks and focused evidence.
This file intentionally does NOT install tools or close inventory.
-->

# Pointer alignment casts, 2026-10-16

Proposed explicit-only warning `FBL-PTR-051`, category `ptr`, adapts Clippy
[`cast_ptr_alignment`](https://rust-lang.github.io/rust-clippy/stable/index.html#cast_ptr_alignment).
The original [checker](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/casts/cast_ptr_alignment.rs)
and dedicated tests are retained under `build/pointer-alignment-work`, with
exact URL/hash pins in `upstream-sources.json`. No Rust executable differential
test is claimed.

## Predicate and language boundary

The compiler's original EX receipt must identify a written cast. Both original
operand and result must be pointer types, in the same accepted module. Compare
the target-selected alignment of their immediate pointees and warn only when
the destination requires greater alignment. CPTR and pointer-valued CAST are
covered. Implicit conversions, scalar conversions and pointer-to-integer or
integer-to-pointer casts do not establish this predicate.

One pointer level is removed for layout comparison. An ultimate Byte base does
not make Byte Ptr Ptr byte-aligned: its immediate pointee is a pointer. Const
qualifiers and typedef spelling do not change alignment. Any, unresolved
forward types and unsized function pointees stay quiet. An intervening Any Ptr
erases the input layout, matching the original void-pointer exemption. Equal
and weaker alignments stay quiet. A typed null/folded address retains its
declared pointee contract; the operation need not execute to be reviewed.

The comparison uses module-specific Y scalar/pointer size and alignment facts.
UDTs require canonical type identity, positive finalized size, the natural and
packing alignment properties and their independent U layout receipt. FIELD=N
can cap alignment but cannot increase a type's natural requirement. Packing
receipts must agree; missing required or contradictory layout refuses the
entire rule before findings are published. Enum alignment comes from the
actual target enum representation. No host sizeof, target-name lookup table,
source type spelling or guessed field offset supplies layout.

The advisory compares type contracts. It does not prove the runtime address
misaligned, prove a dereference, track manual alignment tests or suggest that
changing the cast repairs storage. Deliberately aligned buffers can trigger it.
The original Rust-specific pointer cast methods and diagnostic-identity
unaligned-access intrinsics have no corresponding FreeBASIC language operation.
No user routine receives an exemption by a similar name. FreeBASIC has no
external Rust crate macro classification; accepted include and local macro
expressions use their verified physical or invocation origins.

## Adoption and ownership

`fb_linter_pointer_alignment.bi` reuses original-expression queries,
`ExplicitCastStage`, verified source fingerprints and the shared reporter.
The module owns bounded work, site and pending-message storage. It stages the
whole batch and reserves publication work before reporting. There is no fix.

`build_alignment_candidate.py` records exact private include, dispatch,
catalogue/explanation and complete-contract retention hooks. Its fixed image
is `896D603FE7C4E00F82B1411AAA6013EFA5AF923EFB056B876799306C0BAEB834`.
The private build is warning-clean and records zero drift. Existing B73 supplies
all facts. No compiler, reader or RTL extension/build is required.

Dedicated integration owns shared adoption, combined/installed acceptance,
promotion and inventory/generator credit. Shared compiler, objects, main,
readers, catalogue, version and installed images are unchanged. Earlier medium
packets stay frozen. No broad-test or inventory credit is claimed.

## Focused acceptance

`POINTER-ALIGNMENT-READY01.json` combines34 final controls:
`POINTER-ALIGNMENT-NATIVE02.json` (ten),
`POINTER-ALIGNMENT-CONTRACTS02.json` (thirteen),
`POINTER-ALIGNMENT-EDGES02.json` (eight), and three retained-model/source-lint
controls. Only these final receipts count.

- Eight main sites on Win64/Linux and ten on Win32 cover scalar, enum, UDT,
  aliases, qualifiers, CAST and immediate pointer/function-pointer storage.
  Win32 pointer slots require four-byte alignment while LongInt requires eight;
  Win64/Linux pointer slots already require eight and stay quiet at that cast.
- Seven boundary sites per target cover packed source types, unions, managed
  UDT pointees, namespace/typedef identities, nested casts and folded nulls.
  FIELD=16 on a byte-only UDT does not invent sixteen-byte natural alignment.
  Any Ptr bridges, integer inputs and equal/weaker alignments stay quiet.
- Jobs1/4, binary/text models, Win32/Linux frontends, includes, macros, physical
  remapping, live generation, empty units, renamed identities, source
  suppression, unchanged fix bytes and disabled semantics pass. Stale source
  fingerprints refuse without findings.
- A healthy raw wire rewrite reproduces the original model. Unavailable cast/
  origin/macro capabilities, missing finalized/natural/packing/U layout,
  malformed or missing scalar alignment, contradictory U alignment, missing
  original cast inputs and bindings-only models refuse atomically.
- Both retained real full models pass the independent frozen helper and native
  finding checks. All three authored FreeBASIC files have clean strict source
  lint. No suspect pointer is dereferenced by qualification.

The exploratory NATIVE01 receipt exposed a nonportable pointer-to-ULongInt cast
in the fixture. It was corrected to pointer-sized UInteger before all final
controls. No rule or compiler change was needed for that harness correction.
Accepted private inputs freeze after the ready receipt.

<!-- end of UPSTREAM-POINTER-ALIGNMENT-HANDOFF.md -->
