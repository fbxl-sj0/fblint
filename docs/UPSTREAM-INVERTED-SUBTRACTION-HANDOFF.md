# Inverted guarded unsigned subtraction

Owner: medium implementation worker `01a11122-c112-7b00-9ebe-3a57f9e92562`.
Private root: `C:\fblint\build\inverted-saturating-sub-work`.
The dedicated integration task owns shared composition, acceptance and install.

Explicit lint rule `FBL-NUM-060` implements the meaningful FreeBASIC counterpart
of Clippy `inverted_saturating_sub`. A typed integer test chooses subtraction
of the greater value from the smaller value into an unsigned result, while the
other result is zero. The comparison and operand order come from compiler
operators and selected arm ownership, not source text. No rewrite is supplied;
FreeBASIC has no universal saturating-subtraction API to recommend.

## Semantic behavior

Support block/inline If, ElseIf, assignment and Return pairs, an immediate
fallthrough Return, and original IIf operands. Either arm can be the zero arm.
All four ordered relations are normalized with their actual branch direction.
Compiler-selected compound subtraction supplies the same proof as `a = a - b`.
An arbitrary subtraction without the corresponding zero arm is outside this
specific policy, as are equality tests and the correctly ordered subtraction.

Values are joined by accepted symbol/storage identities, exact constants,
original operand graphs and value-preserving conversions. Source captures can
wrap an earlier expression, including a cast or IIf. Checked predecessor edges
retain that expression and carry an observed result destination through the
transparent captures; enclosing arithmetic is a separate boundary.

This distinction matters in FB: unsigned Byte/Short arithmetic can promote to
signed INTEGER. A valid negative signed result stays quiet. The selected
unsigned destination is required, including after promotion. Actual conversion
types and representable constants prevent signed/unsigned reinterpretation or
lossy casts from acquiring an incorrect value identity. Native INTEGER widths
come from the analyzed target; supported integer storage extends through 128
bits. A signed constant is admitted only when its selected conversion preserves
the actual value and at least one comparison operand is unsigned.

Stable local/ByVal values, selected reference parameters, direct fields,
fixed/dynamic/descriptor array elements and pure integral expression trees are
supported. Native field identities retain their receivers; array identities
retain the selected owner, index, byte offset and stride. Descriptor bounds
reads are traced through the compiler's selected parameter address and pointer
view. Arbitrary external pointees, shared/static storage, calls/getters and
effectful destination evaluation do not gain stability from matching spelling.
One executable result statement per arm and pure repeated operands prevent
intervening calls or writes from invalidating the relation.

The scalar source, selected numeric operand, assignment, original IIf,
declaration, procedure, symbol and original-expression capabilities are required.
Missing required observations fail before findings are published. The bounded
storage/provenance projection belongs to one immutable model epoch and the
synchronous root analysis process. Model replacement discards its indexes.

## Composition and original sources

No new producer facts or compiler code changes were needed. The sealed producer
is reused by reference, SHA256
`1E236AFE3D037B995757918CD74E93F2825D21ECC01279CF3BBEC1D2C02DF468`.
The sealed raw-memory parent is `RAW-MEMORY-READY01.json`, SHA256
`AD03C423E8F61604A4F54B75FC62FA742732A2033970C6ED3E8A9A2E630B6DBB`.

There are 678 pinned BASIC source inputs and thirteen thin overlays. Two new
modules own the arithmetic proof and branch result pairing. Existing Boolean
frame code supplies ownership, replay, reporting and atomic publication.
General-expression assignment indexing is opt-in for this collector; existing
Boolean constant-result checks retain their original default indexing behavior.

The existing Boolean provider receives an explicit accepted-model input contract
covering its complete reviewed rule-reference union, including FBL-NUM-060.
Five generated registry/policy outputs reproduce exactly. The new rule is
explicit-only and belongs to the lint engine. Shared entry-point, Boolean-family
and retention edits must be reconciled by the integration owner against current
sources. `inverted-subtraction-adoption.patch` checks and applies to its sealed
preimages; it has not been applied to shared implementation inputs.

`UPSTREAM-CLIPPY.json` pins implementation, two original arithmetic fixtures and
both upstream licenses at revision `aa80f9e2cf8e01661a1b679f65d3831b05b58c16`.
The reference implementation is
[implicit_saturating_sub.rs](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/implicit_saturating_sub.rs).

## Evidence and adoption boundary

- `INVERTED-SUBTRACTION-RULE01.json`: fifteen models/analyses on win64, win32 and
  linux-x86_64, matching all ninety physical diagnostic sites and controls.
- `INVERTED-SUBTRACTION-CONTROLS01.json`: eighteen checks, including eleven
  independently unavailable capabilities, removed selected operands, atomic
  refusal, binary transport, ignored/fix/no-semantic modes and stale source.
- `INVERTED-SUBTRACTION-RUNTIME01.json`: 6,144 native comparisons across O0/O2,
  including assignment, return, compound stores, signed promotion and 128-bit
  arithmetic. Native expectations use complementary bits or wider arithmetic.
- `INVERTED-SUBTRACTION-LINT01.json`: twenty-one changed BASIC inputs pass the
  installed strict text/style review, separate from semantic qualification.
- `INVERTED-SUBTRACTION-NEIGHBORS01.json`: three analyses retain eight exact
  Boolean-result and raw-memory sites.
- `INVERTED-SUBTRACTION-ADOPTION01.json`: two patch replay steps and exact
  regeneration of all five outputs.

Cross-target models are not native Win32/Linux execution claims. No unrelated
broad suite was run. Use `INVERTED-SUBTRACTION-READY01.json` as the final packet
manifest. Shared acceptance is false, installation is false and inventory credit
is zero until integration adopts and qualifies the packet. The global campaign
remains incomplete.

<!-- end of UPSTREAM-INVERTED-SUBTRACTION-HANDOFF.md -->
