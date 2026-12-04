<!-- Project: fb-linter declaration ordering
File: UPSTREAM-DECLARATION-ORDER-HANDOFF.md
Purpose: Transfer native module declaration ordering policy.
Responsibilities: Explicit grouping, complete source journal and adoption evidence.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Native declaration ordering

Private-ready explicit analyzer `FBL-ORDER-001` implements configurable module declaration
ordering, corresponding to the module-declaration portion of Clippy
[arbitrary_source_item_ordering](https://clippy.rust-lang.org/stable/index.html#arbitrary_source_item_ordering).
Original Rust Clippy rust-1.90.0 source and both licenses are pinned in
upstream/PIN01.json. This packet lives in `build/declaration-order-work`.
Dedicated integration owns shared composition, acceptance and installation.

## Explicit policy

```text
--select FBL-ORDER-001 --declaration-order "namespace;constant:alpha;enum+type+type-alias;variable;prototype;procedure+constructor+destructor+operator"
```

The matching config key is declaration-order. There is no default order.
Semicolons separate groups in the required order; + joins kinds with equal rank.
A group's :alpha suffix additionally orders its named declarations using BASIC's
case-insensitive name identity. Unlisted kinds remain quiet. Malformed or duplicate
kinds, empty group members and excessive input are rejected.

Kinds: namespace, constant, enum, type, type-alias, variable, prototype, procedure,
constructor, destructor and operator. Type covers native UDT declarations including
UNION. Procedure covers ordinary functions/subs and property accessors; prototypes
retain their own original native occurrences. Special lifetime/operator routines
have category order but do not acquire fabricated alphabetical names.

Each physical source occurrence and lexical namespace/extern container has its
own ordering run. Reopened namespace blocks remain distinct. Procedure-local
scopes, formal slots and layout-bearing type/union/enum interiors are excluded.
In particular, field order, enum values and vtable declaration layout are not
reordered or diagnosed as module declaration names. Source macro definitions and
include/Using directives are outside this declaration-category surface. Generated
declarations form proved macro barriers, so ordinary declarations are not compared
across their unorderable expansion sites.

This is explicit style advice, not proof that moving code is safe. Declaration
visibility, initialization effects, dependencies and interface obligations must
be reviewed. There is no automatic reorder, rename or default-profile change.
The packet does not claim Rust trait/impl rules or an upstream-wide disposition.

## Native proof

The existing compiler already exports accepted-source-declaration-order and
accepted-macro-declaration-order. Every module requires both capabilities, macro
origins and native procedure ABI inputs. The analyzer closes every counted accepted
event against its actual binding, original declaration or numeric macro expansion
receipt. It independently checks all native declaration bindings, DCL occurrences
and numeric macro declaration origins. Quiet locals/formals are included in the
closure, so deleting a journal row and adjusting its count still refuses analysis.

The event records acceptance timing, not a lexical position: a type may be accepted
after its body, under a later counter/configuration. OWN and ORIG establish exact
receipt relationships; native ST/BLK containers establish scope. Fresh mapped byte
ranges establish physical order without parsing declaration text. Numeric macro
roles are distinct from declaration-type-input metadata. Full source digests are
verified before proof and again before atomic publication.

Receipt, record and finding buffers have separate finite memory ceilings. Record
and finding accounting includes copied path/name/message bytes and array growth.
Sorting is iterative, lexical walks are bounded and all scratch is invocation-owned.
No compiler change was required. Producer38715FE1 retains the namespace packet's
recorded compiler source-cut boundary; changed shared C ABI source is not qualified
by this historical producer. The parent's frozen integration-owned status reporter
is inherited unchanged and is excluded from the owned adoption delta.

## Exact private qualification

Consumer SHA-256: `DD598591CA3D68DC5E6B17D5F6449BA2ED786164F3C6AB470D26CC8493717AB9`.

Producer SHA-256: `38715FE1837745B2DDB697337D4902B60FC1193B7855768F558E3F6A3974841B`.

READY `build/declaration-order-work/DECLARATION-ORDER-READY01.json` SHA-256:
`1064452EC2D35E4168FD8AD38EDE9782C1A9CC9706E16ACADE6D58C286312736`. It pins the real source/include closure, images, original upstream
reference, scripts, fixtures, native models and exact receipts.

The final image passes 8 direct grouping/alpha/selection checks over
11 independent containers; 14 scope/encoding/target/header gates;
8 invalid configuration controls; 11 CLI,
worker and cache controls; 26 malformed journal refusals; real
two-module acceptance plus late-module atomic refusal; and 3 exact
preferred-include/configured-naming/contiguous-PUT parent comparisons. Five cache
transitions are measured. All 8 final gates use the same image.
An additional 3 interface checks prove ordinary Function,
property getter/setter and operator category behavior on that same image.
The real CRT header export contains 186989 rows; its explicit SDK include path
is C:/FreeBASIC/inc. It is qualified as a native model, not inferred from header text.

Installed strict source lint reviews 27 authored and
overlaid BASIC files. Its complete summary and any remaining advisories are pinned;
it reports zero errors and two reviewed warnings. The inherited naming-policy help
string is 416 characters against the configured 400-character line setting. The
new parser's invalid-option message is user-facing CLI validation followed by
exit status 2, rather than debugging output; its FBL012 advice is retained.
See the source-review receipt for exact scope. Failed frontend and early native
attempts are retained as history and do not count as final acceptance.

## Adoption

The owned patch reproduces every postimage by git apply --check plus exact bounded
scratch replay against the sealed parent's preimages. Compose the two modules,
option/config/help, explicit dispatch and model-retention hooks into current shared
source and regenerate the five registry outputs. Preserve integration-owned main,
reader and catalog changes rather than copying complete historical overlays.
No fbc patch is needed.

Combined acceptance, installation and upstream inventory disposition remain pending
with dedicated integration. Private inventory credit is zero. Reservation is
READY/released. No successor is reserved here; the full global goal remains active.

<!-- end of UPSTREAM-DECLARATION-ORDER-HANDOFF.md -->
