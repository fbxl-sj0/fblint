# Named digest requests: FBL-SEC-039

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

`FBL-SEC-039` implements the named-hash selection branch of Ruff S324 for
OpenSSL. Explicit selection enables the analyze-engine policy. It reviews the
compiler-valued algorithm request, rather than source spelling or variable
names. There is no default-profile change or automatic rewrite.

## Original references and API contracts

The retained [Ruff implementation](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_bandit/rules/hashlib_insecure_hash_functions.rs)
and license are pinned under `build/named-digest-work/upstream/RUFF-PIN01.json`.
Ruff resolves fixed weak constructors and constant algorithm names supplied to
`hashlib.new`. Its separate crypt/password-method branch is not implemented by
this OpenSSL provider. Python's `usedforsecurity=False` has no corresponding
argument in these native APIs; documented nonsecurity uses can be suppressed.

The fixed-constructor counterpart remains the independent `FBL-SEC-038`.
The new rule checks five named interfaces:

| C symbol | Name argument, one-based | Result |
| --- | --- | --- |
| EVP_get_digestbyname | 1 | digest pointer |
| EVP_MD_fetch | 2 | digest pointer |
| EVP_Q_digest | 2 | 32-bit C integer |
| EVP_DigestSignInit_ex | 3 | 32-bit C integer |
| EVP_DigestVerifyInit_ex | 3 | 32-bit C integer |

The original OpenSSL headers, name tables, legacy methods, registration code
and license are pinned at `c10e643222ce5a185f2980d7352d545afacb0fed`
(`openssl-3.0.18`). `NAMED-DIGEST-REFERENCES01.json` verifies all five C
prototypes. `DIGEST-NAMES01.json` records the source evidence for 21 aliases:
12 provider names/OIDs plus nine additional legacy object/signature aliases.
The generated lookup keeps provider and legacy domains separate. It never
matches substrings or trims whitespace. Catalogued families are MD2, MD4, MD5,
SHA-1 and the MD5/SHA-1 combination.

CDECL contracts distinguish exact arity, pointer and integer returns,
EVP_PKEY_CTX pointer outputs, and target-sized size_t. Win64 STDCALL shares the
relevant C register ABI; Win32 STDCALL is different. Character-name formals
must describe narrow bytes, not a wide-string interface. These checks use
native layout facts, with no operating-system allowlist.

## Value and provenance queries

All required compiler facts already exist. No fbc change is needed. Native
formal identities select the actual argument independently of CDECL load order.
The accepted original expression supplies decoded narrow bytes, compiler-folded
constants, builtin concatenations and character constructors. Mutable strings,
user/runtime-call values and unsupported representations remain unknown.

Explicit STRPTR values and copied optional defaults can instead use the native
literal address, its immutable symbol, exact byte offset and accepted payload.
The independent default marker distinguishes omitted arguments from missing
original-input records. Pointer variables do not acquire their initializer's
value. BYREF AS ANY uses the native literal-buffer path, avoiding assumptions
about dynamic string descriptors.

Every conversion in a literal-address path must preserve the target pointer
width and integral representation. A narrowing integer round trip remains
unknown even when an outer cast restores pointer width. This fixes a measured
false positive from blindly removing conversion nodes. Dedicated Win64/Win32
controls distinguish the same source expression at different pointer widths.

Name lookup follows actual C NUL termination and ASCII case comparison. An
embedded NUL can end a weak name before later bytes; trailing spaces are not
removed. A first NUL yields an empty name. Opaque runtime/provider state is not
used to invent an algorithm value.

The original-input count is closed independently of K/H argument edges, even
for unmatched APIs. Source definitions are closed against native procedure
roots and statement owners, and their external aliases exclude interposition
through another module. Missing required capabilities, input families, literal
values, defaults, types or offsets refuse analysis. All source revisions and
publication sites are verified before any findings are published.

## Encoding boundary and observed runtime evidence

Unicode-source STRPTR can preserve a wide literal pointer. Reinterpreting that
pointer as char* does not perform a narrow-string conversion. The encoding
fixture therefore distinguishes the plain literal passed to a narrow formal
from the explicit wide-pointer case.

`NAMED-DIGEST-RUNTIME01.json` records an actual native C strlen probe: output
`narrow=3 wide=1`. The private producer compiled the object, the installed SDK
driver linked it, and the resulting program ran successfully. It loads no
OpenSSL code and performs no cryptographic operation. Wide-memory reinterpretation
and runtime locale conversion are not inferred as narrow algorithm names.

The QB qualification uses Win32 LONG for size_t and BYREF AS ANY for opaque C
pointers. QB does not accept ULONGINT declarations, so this does not claim a
Win64 QB binding for EVP_Q_digest.

## Private artifacts and qualification

Root: `C:\fblint\build\named-digest-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private consumer | `4A31669155AF5E47D8A0C808F81FA6994963EDE2EE3C00F36387FC2DEFEF543A` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent fixed-digest READY | `5906D894D66590F6725A01BD3AE9766E7E95A4311DE8D81A481E1B61DE3D378A` |

The build records 787 source entries and 845 actual includes with zero
diagnostics and no input drift. Five private registry outputs are regenerated.
The READY manifest records final focused counts, strict lint, exact input and
reference hashes, and adoption-patch replay against the sealed parent bytes.

All 56 focused checks pass: direct 6, value probe 1, pointer casts 2, advanced
identity/origin checks 1, scope 8, damaged-model controls 21, workflow 13,
multiple modules 3 and the native encoding probe 1. The direct cases produce
492 exact findings; the advanced case produces six. Header verification
separately confirms five native prototypes and the 21-name catalog.
Installed strict source lint covers all 28 owned BASIC files with zero errors
and one inherited advisory for the unchanged 416-character help line.

Direct qualification covers all five APIs and alias domains with 82 exact
findings in each Win64 text/binary, Win32, Linux, FreeBSD and Darwin export.
These are compiler/frontend and native-consumer checks, not executions on those
target operating systems. Other focused receipts cover defaults, pointer casts,
macros, namespace qualification, physical includes and #Line, three encodings,
four dialects, damaged facts, config, suppression, non-writing fixes, jobs/cache
parity, neighboring fixed-digest parity and actual multiple modules.

## Limits and integration ownership

This is a request policy. A matching symbol and ABI do not prove which library
supplies the symbol at link/load time, whether a provider is available, or
whether selection succeeds. Legacy/optional algorithms can be unavailable in a
particular build. Visible source replacements are excluded. Custom external
providers, runtime names, arbitrary wrappers, other crypto bindings and native
crypt/password formats require separate treatment. No actual vulnerability or
security-sensitive use is claimed.

The inherited [producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit, including its four excluded unlinked error-owner hunks and
separate integration postimages. This packet does not accept the live compiler
combination. The large curl SDK model was not copied or rerun.

Dedicated integration owns shared composition, current-source builds, combined
acceptance, installation and official mapping/credit. This private packet
applies no shared implementation changes and claims zero shared acceptance,
installation or inventory credit. The full upstream-rule goal remains active.

<!-- end of UPSTREAM-NAMED-DIGEST-HANDOFF.md -->
