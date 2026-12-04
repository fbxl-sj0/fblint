# Semantic constructor field-order policy

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

`FBL-CTOR-007` implements an explicit-only FreeBASIC analogue of Clippy's
`inconsistent_struct_constructor`. It compares an initial contiguous group of
independent direct own-field assignments in a constructor against the compiler's
declared field order. A descending ordinal produces one review finding at the
first inversion. There is no default enablement or automatic reorder.

FreeBASIC has no named Rust struct literal syntax. This adaptation therefore
reviews constructor body stores, rather than pretending that positional `Type`
initializers contain named fields. The retained original checker and licenses
are pinned at Clippy commit `cc7cd2775187b6bef8e97737e96eee17432fbb00` under
`C:\fblint\build\constructor-field-order-work\upstream\PIN01.json`.

## Semantic boundary

The rule requires current complete contracts, declared-field membership/order,
finalized nonoverlapping layout, original assignment forests, native value types,
formal passing modes, physical origins, and verified source bytes. It uses the
constructor's compiler-owned receiver variable, not the spelling of `THIS`.
Only scalar constants or direct same-type BYVAL scalar formal variables qualify.
BYREF aliases, field reads, calls, arithmetic, dynamic conversions, managed
fields, arrays, bitfields, macro assignments, other receivers, repeated
destinations and work preceding the assignment group do not qualify. Trailing
work after an independent initial group is permitted.

Namespaces, included constructors and a derived type's own declared fields are
supported. Conditional declarations use the actual compiled declaration order.
Scratch space and traversal work are bounded; findings are planned before
publication. A missing required fact refuses analysis rather than publishing
partial results, including when the missing capability belongs to module two.

No new compiler source change is required. This packet reuses the sealed
assertion-replay producer. Its inherited compiler compatibility boundary remains
documented in [the assertion replay handoff](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md):
the private producer is qualified, while integration must compile and accept
the combined current compiler sources. This packet does not confer that claim.

## Qualified artifacts

Packet root: `C:\fblint\build\constructor-field-order-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private `fb_linter.exe` | `743DC6884B2E251A43730CFC387CCAAA361EAED2F985BF90852D8C4A87A53B3E` |
| Reused `assertion-replay-work\compiler\fbc-procedure-inputs.exe` | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent `ASSERTION-REPLAY-READY01.json` | `F966082191D4C95817811421DCB8155C6F3FE3971EFCDCFEE34B8612F9131F0C` |

`CONSTRUCTOR-ORDER-READY01.json` pins the source closure, original reference,
qualification scripts, raw results, receipts, exact adoption patch and this
handoff. The consumer build records 781 source entries and 839 actual includes.
All build inputs stayed unchanged during qualification.

The focused qualification comprises 36 checks:

| Receipt | Checks | Evidence |
| --- | ---: | --- |
| `DIRECT01` | 4 | Win64 text/binary, Win32 and Linux; 24 exact findings plus quiet boundaries |
| `SCOPE01` | 6 | Namespace, include, inheritance, conditional order both ways and QB quiet control |
| `CONTROLS01` | 11 | Six unavailable capabilities and five incomplete/damaged model controls |
| `RUNTIME01` | 2 | Actual producer objects linked and run in both assignment orders; output `13, 21` |
| `WORKFLOW01` | 11 | Automatic request, no semantics, advice-only fix, suppressions, config, workers, cache and parent-rule parity |
| `MULTI01` | 2 | Real two-module model and atomic refusal for unavailable module-two capability |

`LINT01` separately records installed strict source lint for all 22 owned BASIC
sources and fixtures, with exact file hashes: zero errors and one inherited
416-character help-text line warning (`FBL002`). Native runtime qualification reuses one
object and one executable; no checkout or compiler object-tree copy was made.

## Integration action

Review `constructor-field-order-consumer-adoption.patch` and
`CONSTRUCTOR-ORDER-ADOPTION01.json`. The patch is the exact delta over the sealed
assertion-replay parent. A bounded scratch replay must reproduce every postimage
byte before READY is issued. When composing over newer shared sources, preserve
their changes and regenerate the catalog/dispatcher/model requirements through
the integration owner's normal workflow.

The dedicated integration task owns shared application, current-source builds,
combined acceptance, installation and upstream inventory credit. This private
packet claims none of those. Broad upstream coverage remains incomplete.

<!-- end of UPSTREAM-CONSTRUCTOR-FIELD-ORDER-HANDOFF.md -->
