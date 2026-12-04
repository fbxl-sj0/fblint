# Native cipher policies: FBL-SEC-040 and FBL-SEC-041

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

Two explicit analyze-engine policies share native API and name lookup while
keeping their diagnostics independent:

- `FBL-SEC-040` reviews the DES, Blowfish, IDEA, RC2 and RC4 primitive families
  represented in the pinned Ruff S304 implementation.
- `FBL-SEC-041` reviews explicit ECB-mode selections and operations, the native
  counterpart of Ruff S305.

Selecting both can legitimately produce two findings at one site. Selecting or
ignoring either policy does not implicitly enable or suppress the other. There
is no default-profile change or automatic rewrite.

## Original sources and catalog

The retained [Ruff checker](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_bandit/rules/suspicious_function_call.rs)
and license are pinned under `build/cipher-policy-work/upstream/RUFF-PIN01.json`.
Its S304 branch lists particular cipher families; its S305 branch selects ECB.
In particular, TripleDES is not in that S304 list. This packet preserves that
distinction rather than treating every DES-derived name as the same primitive.

OpenSSL references are pinned at `c10e643222ce5a185f2980d7352d545afacb0fed`
(`openssl-3.0.18`). `CIPHER-CATALOG01.json` records 49 fixed contracts and 70
relevant algorithm names/aliases. The fixed contracts comprise 40 EVP selectors
and nine explicit low-level ECB operations:

| Explicit operation | Primitive finding | ECB finding |
| --- | --- | --- |
| AES_ecb_encrypt | no | yes |
| BF_ecb_encrypt | yes | yes |
| CAST_ecb_encrypt | no | yes |
| Camellia_ecb_encrypt | no | yes |
| DES_ecb_encrypt | yes | yes |
| DES_ecb3_encrypt | no | yes |
| IDEA_ecb_encrypt | yes | yes |
| RC2_ecb_encrypt | yes | yes |
| SEED_ecb_encrypt | no | yes |

The EVP table covers all public fixed selectors in the reference header for
those weak primitive families and for ECB. `EVP_des_ede` and `EVP_des_ede3`
are ECB selectors despite lacking an ECB suffix. Their actual implementations
return the ECB descriptors. `ECB-MACRO-REFERENCE01.json` pins the macro source
that constructs those descriptors with the ECB mode flag. A non-ECB TripleDES
selector such as `EVP_des_ede3_cbc` does not acquire an S304 finding from its
name. Other algorithms such as AES, ARIA, Camellia and SM4 can acquire an ECB
finding without a weak-primitive finding.

Named requests use `EVP_get_cipherbyname` or `EVP_CIPHER_fetch`. Provider names
and legacy object/registration aliases remain separate domains. OIDs and aliases
can select ECB without spelling ECB. Exact source-derived entries establish
that meaning; the linter does not search source text or algorithm substrings.

`CIPHER-POLICY-REFERENCES01.json` independently verifies all 51 C signatures
(49 fixed plus two named) against the original headers, and verifies the
legacy ECB descriptor aliases. Licenses and source hashes are retained.

## Compiler facts and value handling

All required facts already exist. No fbc modification is needed. The provider
requires current contracts, selected procedures, exact external C symbols,
arity, result kind, passing modes and 32-bit C integer operands. Win64 CDECL
and STDCALL use the relevant shared register ABI; Win32 STDCALL is excluded.
Opaque C pointers can use BYVAL pointer or legacy BYREF AS ANY declarations.
There is no operating-system allowlist in the query.

Fixed selectors and explicit operations are checked both as evaluated calls
and as evaluated procedure addresses. The address query is adapted from the
sealed digest query with its exact preimage recorded. Native OFFSET/H/type and
statement identities establish the actual address; its lowered VAR child is
not another use. Grouping, namespace qualification and macro expansion use
accepted physical origins. Unevaluated queries and inactive source remain quiet.

Named requests reuse the qualified native string-value query from
`FBL-SEC-039`: original arguments, immutable literal addresses, compiler-valued
concatenations/constructors, default markers and native pointer conversion widths.
C NUL termination and ASCII case comparison apply. Whitespace is significant.
Runtime strings and unsupported representations remain unknown. Generic named
lookup function addresses have no selected algorithm and do not produce a
cipher finding on their own.

The native original-input inventory is closed independently of its K/H edges.
Procedure roots and statement owners close the source-body inventory. Visible
compatible source definitions exclude imported API assumptions across modules.
Ordinary same-named functions, C++ imports, pointer-variable aliases and
incompatible declarations do not become cipher APIs from spelling alone.

All sources and report sites are validated before atomic publication, including
quiet models and later modules. Missing capabilities, interfaces, values,
defaults, address origins/types/phases or body inventory refuse with zero
findings. Work, scratch and publication limits remain bounded.

## Private artifacts and qualification

Root: `C:\fblint\build\cipher-policy-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private consumer | `84DE7B6F8B2AD1ADD1E04005FFAEC83A6BA9C5353D210944B3DEB795F23FD1E0` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent named-digest READY | `E314AA5CC0B129514C7BA5F2EC207A4C98BAAD614A2012A1710D0BFEFF51B14D` |

The build records 790 source entries and 848 actual includes with no diagnostics
or input drift. Five private registry outputs are regenerated. The READY
manifest records final focused counts, strict lint, exact source/reference pins
and adoption-patch replay against the sealed parent bytes.

Three shared inputs changed after this build: `fb_linter_member_const.bi`,
`fb_linter_for_range_copy_rules.bi` and `fb_linter_unnecessary_copy_rules.bi`.
`SOURCE-PREIMAGE-RECOVERY01.json` records exact retained copies of the bytes
used by the build, found by their original SHA-256 hashes. The build receipt,
executable and actual compile-path manifests remain unchanged. Sealing resolves
those historical identities to the retained preimages; it does not qualify
the later peer edits. The adoption patch contains only this packet's changes.
Integration must compose against its current inputs and qualify that result.

All 65 focused checks pass on this executable: direct 6, independent selection
4, overlap suppression 3, advanced origins/identities 1, pointer casts 2,
scope 8, damaged-model controls 25, workflow 13 and actual multiple modules 3.
The advanced case has 14 exact findings. Header/reference verification
separately passes all 51 contracts and the 70-name catalog.
Installed strict source lint covers all 29 owned BASIC files with zero errors
and one inherited advisory for the unchanged 416-character help line.

Direct qualification produces 278 exact findings per case (143 primitive and
135 mode), totaling 1,668 across Win64 text/binary, Win32, Linux, FreeBSD and
Darwin exports. These are frontend/model qualifications analyzed by the native
Windows consumer, not cipher executions on those operating systems. Separate
checks verify single-rule selection/ignore masks, mixed macro/qualified/address
sites, integral pointer-cast widths, includes with physical #Line locations,
three encodings, four dialects, damaged facts, product workflow, parent
named-digest parity and real multiple-module ownership.

The QB fixture uses the actual BF_ecb_encrypt C Sub shape with opaque BYREF AS
ANY parameters and a 32-bit LONG mode operand. No pointer-returning QB function
or cryptographic runtime execution is claimed. The large curl SDK model was
not copied or rerun.

## Limits and integration ownership

The policy identifies API use or an algorithm request. A matching symbol and
ABI do not establish the link/load provider, successful selection, encryption
intent, data exposure or a vulnerability. Some algorithms may be disabled by
build/provider configuration. Specified low-level block operations and legacy
formats can require a documented exception. No automatic replacement is safe
across those contracts.

This packet covers EVP fixed/named selectors and explicit low-level ECB APIs.
Other low-level cipher operations, arbitrary wrappers, indirect targets and
other cryptographic bindings remain part of the outstanding objective. It does
not mark the entire upstream entries or full audit complete.

The inherited [producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit, including four excluded unlinked error-owner hunks and the
separate integration postimages. No current live compiler acceptance follows.

Dedicated integration owns shared composition, current-source builds, combined
acceptance, installation and official mapping/credit. This packet applies no
shared implementation changes and claims zero shared acceptance, installation
or inventory credit. The full upstream-rule goal remains active.

<!-- end of UPSTREAM-CIPHER-POLICY-HANDOFF.md -->
