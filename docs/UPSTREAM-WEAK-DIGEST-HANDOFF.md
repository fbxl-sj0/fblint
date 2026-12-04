# Weak native digest APIs: FBL-SEC-038

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

`FBL-SEC-038` is the native OpenSSL counterpart of Ruff S303. Explicit selection
enables this analyze-engine policy. It reports selected calls and evaluated
procedure-address uses of known weak digest primitives, using compiler identities
and contracts. It does not infer security intent from variable names or claim
that an observed API use is an exploitable vulnerability. No default profile or
automatic rewrite changes.

## Original references and supported API contracts

The retained [Ruff implementation](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_bandit/rules/suspicious_function_call.rs)
and license are pinned under `build/weak-digest-work/upstream/RUFF-PIN01.json`.
Its S303 branch matches resolved weak-hash constructors. Ruff preview also
reports references to those constructors. The native counterpart covers actual
procedure-address values as well as calls, without requiring a transfer or
security-sensitive downstream sink that the original policy does not require.

The OpenSSL reference headers and license are pinned by commit under
`build/weak-digest-work/upstream/openssl/PIN01.json`, using tag
`openssl-3.0.18`. `WEAK-DIGEST-REFERENCES01.json` independently verifies all 24
return and parameter shapes against those original C prototypes.

| Family | Fixed C symbols |
| --- | --- |
| MD2 | MD2, MD2_Init, MD2_Update, MD2_Final, EVP_md2 |
| MD4 | MD4, MD4_Init, MD4_Update, MD4_Final, MD4_Transform, EVP_md4 |
| MD5 | MD5, MD5_Init, MD5_Update, MD5_Final, MD5_Transform, EVP_md5 |
| SHA-1 | SHA1, SHA1_Init, SHA1_Update, SHA1_Final, SHA1_Transform, EVP_sha1 |
| Combined | EVP_md5_sha1 |

Pointer, 32-bit C integer and void returns are distinguished, as are exact
arity, parameter passing and target-sized `size_t`. Pointer-sized BASIC
`INTEGER` is not assumed to mean C `int`. Opaque C pointers can be BYVAL pointer
formals or legacy BYREF AS ANY formals; BYREF T PTR is different. Win64 CDECL
and STDCALL share the relevant register ABI; Win32 STDCALL imports remain
outside this C contract. Other C targets use their accepted native layout;
there is no process-policy operating-system allowlist.

OpenSSL can compile out deprecated or optional APIs. A selected import still
expresses an attempted use of the named primitive; this policy does not prove
that linking or runtime loading succeeds. Generic named selectors such as
`EVP_get_digestbyname`, arbitrary wrappers and other cryptographic bindings
require separate models. Ordinary strong selectors and differently aliased
same-named BASIC routines remain quiet. This is an explicit API-use policy,
including legitimate legacy/checksum uses that may need a documented exception.

Catalog identity is the selected external C symbol plus its accepted ABI. The
compiler does not prove which library supplies that symbol at link/load time.
Custom external providers sharing an OpenSSL symbol and compatible contract may
need a narrow documented exception; visible source implementations are excluded.

## Compiler evidence and closure

All required facts already exist. No fbc change is needed. The provider requires
accepted procedure linkage, typed source expressions, selected-call inputs,
parsed expression origins, statement openings and parsed pointer addresses for
every module. Contract retention is explicitly wired for this rule.

The compiler's evaluated native CALL identifies the selected procedure.
Procedure-address uses instead have an OFFSET node, a native phase receipt and
an H edge to the accepted parsed address expression. Its lowered child VAR is
not another use. Symbol, type and statement identities must agree. Nested
observations choose the inner physical range; conflicting origins refuse.
Grouping, namespace qualification and macros do not require source-name parsing.
Unevaluated address queries and inactive source do not produce warnings.

The inherited body-inventory query closes P against native procedure roots and
statement owners, and source aliases exclude implementations across the full
module set. The shared C-int and body-closure helpers retain their earlier TLS
names, but are independent semantic queries. A pointer variable with a matching
alias is not mistaken for a procedure. C++ imports and incompatible declarations
are excluded.

Every source revision is verified, including quiet models. Missing required
contracts, native address origins/types/phases or bodies refuse analysis with
zero findings. Bounded scratch and work limits apply. Publication is planned
only after every module passes, preventing partial findings on a late failure.

## Qualification and adoption

Root: `C:\fblint\build\weak-digest-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private consumer | `A351E9799BD98CD2AA6F2DC52700B00293F28044BA492838F66F45077D225546` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent TLS-verification READY | `A3A206B28C0FC07D0C2988DDB30FCD858611CD1C600C9443E22E5398B382BE51` |

The final build records 785 source entries and 843 actual includes with zero
compiler diagnostics and no input drift. Five registry outputs are regenerated.
The READY manifest records focused case totals, exact source-lint results,
reference pins and successful adoption-patch replay against the parent bytes.

All 45 focused checks pass on this consumer: direct 6, advanced 1, scope 8,
incomplete-fact controls 14, workflow 13 and real multiple-module cases 3.
Installed strict source lint covers 25 BASIC files with zero errors and one
inherited advisory for the unchanged 416-character help line. Original-header
verification separately passes all 24 API contracts.

Direct checks cover all 24 APIs as calls and addresses across Win64 text/binary,
Win32, Linux, FreeBSD and Darwin, with 291 exact findings. These are actual
compiler frontend exports analyzed by the native Windows consumer, not target
runtime executions. Controls distinguish native-width
size_t, Win64 ABI-equivalent STDCALL and incompatible signatures. Advanced
checks cover qualified names, grouped addresses, macro calls/addresses, C++
imports, pointer-variable aliases, strong APIs and unevaluated/inactive source.
Scope checks cover includes with physical #Line sites, three encodings, FB,
FBLite, Deprecated and QB. Workflow and multiple-module receipts cover explicit
selection, config, suppression, non-writing fixes, jobs/cache parity, neighboring
TLS-rule parity, late-module refusal and source interposition.

No OpenSSL BASIC binding is present in the configured SDK include tree. Tests
therefore use direct translations of the pinned C contracts and actual compiler
exports; no full-SDK binding or cryptographic runtime execution is claimed. The
large curl SDK model was not copied or rerun for this independent policy.

## Integration ownership

The inherited [producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit: four newer unlinked error-owner hunks are excluded from its
private native preimage, while separate integration postimages preserve them.
No acceptance of the live compiler combination follows from this packet.

Dedicated integration owns shared composition, current-source builds, combined
acceptance, installation and upstream mapping/credit. This packet applies no
shared implementation changes and claims zero shared acceptance, installation
or official inventory credit. The full upstream-rule goal remains active.

<!-- end of UPSTREAM-WEAK-DIGEST-HANDOFF.md -->
