# Native password-method policy: FBL-SEC-042

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

Qualification status: all 50 focused checks and strict source lint pass.
The packet is ready for dedicated integration; shared acceptance remains zero.

This implements the native password-method branch of Ruff S324. The prior
named-digest packet covers its named-hash counterpart. The new policy is
explicit-only, changes no default profile and performs no automatic replacement.

## Original policy and native contracts

The retained [original Ruff checker](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_bandit/rules/hashlib_insecure_hash_functions.rs)
checks explicit traditional-crypt, MD5 and Blowfish method constants. This is
a method-selection policy, not a general claim that every listed construction
is insecure. In particular, the pinned libxcrypt catalog marks current bcrypt
as strong. The diagnostic therefore asks for password-policy review without
asserting inadequate cost, a vulnerability or a safe automatic replacement.
It does not recommend replacing password hashing with a raw digest.

`PASSWORD-METHOD-CATALOG01.json` records 15 native C contracts:

- `crypt`, `crypt_r`, `crypt_rn` and `crypt_ra`.
- `crypt_gensalt`, `crypt_gensalt_rn` and `crypt_gensalt_ra`.
- Six source-proven compatibility aliases: `fcrypt`, `xcrypt`, `xcrypt_r`,
  `crypt_gensalt_r`, `xcrypt_gensalt_r` and `xcrypt_gensalt`.
- OpenSSL `DES_crypt` and `DES_fcrypt`, which request DES password hashing
  without needing to infer an algorithm from a setting.

The libxcrypt sources are pinned at release `v4.4.38`, commit
`55ea777e8d567e5e86ffac917c28815ac54cc341`. Headers, dispatch implementation,
algorithm table, manual, licenses and compatibility aliases are retained under
`build/password-method-work/upstream`. OpenSSL headers and the Ruff checker
are reused from sealed ancestors without copying their source trees.

Nine original table entries establish the native DES, MD5 and Blowfish
families, including BSDI DES, SunMD5 and the four bcrypt prefix variants.
Validation-only `crypt_checksalt` and preferred-method queries remain quiet.
Other password-method families are not inferred from arbitrary substrings.

## Semantic behavior

The query requires compiler-selected imports, exact C calling conventions,
arity and native parameter/result types. It distinguishes opaque pointers,
pointer-to-pointer outputs, 32-bit integer outputs and target C `unsigned long`.
Compatible BYREF output forms and legacy BYREF ANY buffers are supported.
Visible source definitions exclude imported-library assumptions across modules.
C++ imports, pointer-variable calls and incompatible contracts remain quiet.

Original constant narrow-string values select the method. Accepted compiler
values include folded constructors/concatenations, literal addresses and copied
defaults. Mutable settings stay unknown. Pointer conversions must preserve
native width. C NUL termination applies; case and whitespace are not normalized.
BOM source forms preserve wide `STRPTR` literals, which do not become narrow
strings by reinterpretation. Normal arguments can be narrowed by the compiler.

The dispatch behavior comes from the retained libxcrypt implementation. A null
gensalt prefix requests the provider default and remains unknown; an empty
prefix explicitly selects DES. Setting strings with disallowed bytes are
rejected before algorithm dispatch. Gensalt dispatches by prefix directly and
can ignore a suffix that would invalidate a full crypt setting. Recognizing a
method request does not prove that its remaining parameters are valid or that
an implementation is available in a particular provider build.

Only evaluated direct calls report, matching S324's call-based behavior.
Procedure addresses alone select no generic method. All report locations use
accepted physical/macro origins. Complete original-input and source-body
inventories are validated before atomic publication. Required facts already
exist; no compiler or reader-format change is needed.

QB imports that erase a C pointer return into LONG are kept unknown. This
packet does not claim a positive QB pointer-returning API binding.

## Private build and qualification

Root: `C:\fblint\build\password-method-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private consumer | `9AF11B58C7505C4A25F0324C7AAF80F3E50A2B67DEBF850B0F24EF0427007950` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent cipher-operations READY | `F862074065B8AAF868FB672F2EDE2A70E115F467BEEC056C62B3EACBF92F5734` |

The qualified build passed in 121.430 seconds with zero diagnostics and no
input drift: 792 source entries and 850 actual includes. Five registry outputs
are regenerated. The adoption delta has nine product files, including the
catalog and query, registration, requirements and explanation.

The first build is explicitly unqualified. Its frontend completed but the
stable-input guard caught a concurrent shared security-module edit. Its receipt
is preserved as `PASSWORD-METHOD-CONSUMER-BUILD01-DRIFT.json`; its executable
was replaced by the fresh build rather than archived. The exact original
security-module bytes were recovered by SHA-256 and frozen in the private
overlay before rebuilding. `RECOVERED-SOURCES01.json` records this provenance.
Shared peer edits and sealed ancestor artifacts remain untouched.

After the successful build, the shared signed-byte module also changed.
`SOURCE-PREIMAGE-RECOVERY01.json` retains its exact compiled bytes by their
original SHA-256 identity. Original compile-path manifests, the successful
build receipt and the tested executable remain unchanged. Sealing resolves
that historical source identity to the retained preimage; it does not qualify
the later peer edit. Current-source composition remains integration's job.

All six direct target/transport checks pass with 130 exact findings each, 780
in total. They cover Win64 text/binary, Win32, Linux, FreeBSD and Darwin exports.
All contracts, method entries, null/empty distinctions, narrow constructors,
defaults, pointer conversions and allocated-output ABI forms are exercised.
These are frontend/model checks, not password operations executed on those
target systems.

All 50 focused checks pass on this image: direct 6, scope 9, controls 24,
workflow 8 and actual multi-module checks 3. Scope checks cover physical
include sites despite `#Line`, source replacement, macro/qualified calls,
unevaluated expressions, three BOM encodings and FB/FBLite/Deprecated plus
the explicit quiet QB boundary. The Unicode cases distinguish actual argument
narrowing from reinterpretation of wide literal addresses.

Controls first establish a passing model, then remove each of 12 capabilities
and 11 required prototype, formal, original-value/input, default, output-type/
layout, target or body inventories. Every damaged model refuses atomically.
Workflow checks cover automatic export, disabled semantics, ignore masks,
non-writing fixes, suppression, configuration selection and parent cipher
parity. Two actual source modules establish complete reporting, late-module
refusal and source C-alias interposition.

Installed strict lint reviews all 27 owned BASIC files with zero errors and
69 advisories. The reviewed advisories are 53 credential-word matches on
identifiers, comments and policy text (`FBL008`/`FBL-SEC-004`), 15 deliberate
fixture `Print` statements that force expression evaluation (`FBL012`), and
the inherited 416-character help line (`FBL002`). There are no real credentials
in these sources. Renaming the password domain or replacing evaluated test
sites to hide these advisories would make the code or evidence less clear.
No broad suppression is added. The exact nine-file adoption patch is replayed
against the sealed-parent preimages before publication.

## Integration ownership and remaining scope

The inherited [private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit. This packet does not qualify the current live compiler,
installed consumer or provider runtime. Runtime settings, arbitrary wrappers,
indirect targets and other cryptographic bindings need separate contracts.

Dedicated integration owns current-source composition, combined qualification,
installation and official upstream mapping/credit. Shared implementation
application, acceptance, installation and inventory credit remain zero.
The full upstream-rule objective remains active.

<!-- end of UPSTREAM-PASSWORD-METHOD-HANDOFF.md -->
