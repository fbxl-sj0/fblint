# Remaining native cipher operations: FBL-SEC-040

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

Qualification status: all 36 focused checks and strict source lint pass.
The packet is ready for dedicated integration; shared acceptance remains zero.

This extends the [cipher-policy packet](UPSTREAM-CIPHER-POLICY-HANDOFF.md)
with 29 native OpenSSL operations under the existing `FBL-SEC-040` ID. It
adds no rule IDs, changes no default profile and performs no automatic rewrite.
The ECB policy `FBL-SEC-041` remains independent.

## Operation coverage and exclusions

The added contracts cover these public operations:

| Family | Added operations |
| --- | --- |
| DES | CBC, NCBC, CFB, CFB64, OFB, OFB64, PCBC and the two single-DES block transforms |
| Blowfish | Key construction, encrypt/decrypt block transforms, CBC, CFB64 and OFB64 |
| IDEA | Encrypt/decrypt key construction, block transform, CBC, CFB64 and OFB64 |
| RC2 | Key construction, encrypt/decrypt block transforms, CBC, CFB64 and OFB64 |
| RC4 | Key construction and stream operation |

`CIPHER-OPERATIONS-CATALOG01.json` records a disposition for every one of the
59 public function declarations in the five relevant OpenSSL headers. The
reference verifier independently enumerates their declaration annotations so
an unrecognized return type cannot silently disappear from the inventory.
Five declarations were already covered by the parent; 29 are added here and
25 remain quiet for explicit reasons.

DES key generation, scheduling, parity and validation utilities also serve
TripleDES. Their use alone cannot select the single-DES primitive, so this
packet deliberately keeps them quiet. TripleDES and DESX operations are
distinct from the pinned Ruff S304 family list. Options queries do not select
an algorithm. Checksums and DES password-hashing formats remain separate
branches rather than acquiring an encryption warning from a shared prefix.

The original Ruff checker and OpenSSL references are reused from the sealed
parent. The additional `rc4.h` is pinned at the same OpenSSL commit
`c10e643222ce5a185f2980d7352d545afacb0fed`, with its URL, bytes and hash in
`upstream/RC4-PIN01.json`. Original licenses remain retained by the parent.

## Semantic and ABI behavior

The existing semantic query checks actual selected C imports and evaluated
procedure addresses, original call-input inventory, source definitions,
evaluation phase and physical or macro origins. The catalog is generated
from original library headers; the product does not parse user source names
or search for cipher substrings.

The extension checks two additional scalar ABI forms. C `long` follows the
compiler SDK's pinned `crt/long.bi` contract: 32 bits on Windows and 32-bit
targets, 64 bits on other 64-bit targets. RC4's `size_t` follows pointer width.
The accepted target and native type widths come from compiler facts. Signed
and unsigned declarations with the same integer ABI are accepted; floating
values, pointers, BYREF scalars and incompatible widths are excluded.
The existing 32-bit C `int` and opaque-pointer contracts remain unchanged.

All required facts already exist; this packet needs no fbc or reader-format
change. Incomplete facts refuse atomically, including models that could
otherwise produce earlier findings. Visible source implementations of a
matching C alias exclude library assumptions across module boundaries.

## Private source composition

Root: `C:\fblint\build\cipher-operations-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private consumer | `D4C0D4F09AC7D2AAF57D92562DE298F65E377377F38F567B29834F6C492E1D70` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent cipher-policy READY | `DC82ADA6E1F694F4D3E1A2BCB64B9AEA4DA0012CF0918EC23B41003CF9F6E498` |

The build passed in 123.391 seconds with zero diagnostics, no input drift,
790 source entries and 848 actual includes. Three product files change:
the cipher catalog, its semantic ABI query and the existing rule explanation.
No registry, dispatcher or default-profile change is needed.

The parent's three recovered historical inputs are frozen as small private
source files here. Their bytes match the original hashes. Shared peer edits
remain untouched. Unchanged bytes produce no adoption-patch changes. The
packet retains one consumer image and reuses the existing producer, references
and two parent models. It does not copy the large curl SDK model, duplicate a
checkout or retain binary archives.

All 36 focused checks pass on this exact consumer: direct 8, scope 9,
incomplete-fact controls 10, workflow 6 and actual multi-module checks 3.

The direct batch produces 938 exact findings. Six frontend/model exports cover
Win64 text and binary, Win32, Linux, FreeBSD and Darwin. Each tests all 29 new
operations as calls and evaluated addresses, quiet incompatible result/mode/type
declarations, every scalar count's wrong width and BYREF form, all 25 excluded
public declarations, legacy opaque pointers, defaults and calling conventions.
Two reused parent models preserve all 278 original cipher-policy findings each.

Scope checks cover included physical locations despite `#Line`, same-module
source interposition, macro/qualified/grouped addresses, inactive or unevaluated
uses, C++ imports, pointer-variable aliases, three encodings and FB/FBLite/
Deprecated/QB bindings. Controls establish a passing baseline then remove
native size/long types, a size formal, target layout, address facts, original
inputs or source-body inventory; all nine damaged models refuse atomically.
Workflow checks cover independent ignore masks, disabled semantics, suppression
and a fix invocation that leaves bytes unchanged. Real two-module exports
verify both findings, late-module refusal and cross-module C alias interposition.

Installed strict lint reviews all 22 owned BASIC files: zero errors and two
advisories. The section advisory concerns the generated signature matrix, whose
maintained structure lives in the generator and catalog. The other advisory
is the inherited 416-character help line. Neither changes rule behavior.
The three-file adoption patch is replayed against exact sealed-parent preimages.

## Integration boundary

The inherited [private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit. Neither the private build nor frontend exports qualify the
current live compiler or runtime cipher execution on other targets.

A selected symbol and ABI identify an API contract, not the installed provider,
successful operation, security intent or a vulnerability. Raw block operations
can also be components of specified formats; documented exceptions may be
appropriate. Wrappers, indirect targets and other cryptographic bindings need
their own contracts and remain within the outstanding full objective.

Dedicated integration owns current-source composition, combined qualification,
installation and official upstream mapping/credit. This packet claims zero
shared implementation application, shared acceptance, installation or inventory
credit. The full upstream-rule goal remains active.

<!-- end of UPSTREAM-CIPHER-OPERATIONS-HANDOFF.md -->
