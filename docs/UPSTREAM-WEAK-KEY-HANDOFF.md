# Native key-size and curve requests: FBL-SEC-044

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

New explicit analyze rule `FBL-SEC-044` implements the OpenSSL counterpart of
Ruff S505. It reviews selected RSA/DSA size requests below 2048 bits and named
EC field degrees below 224. These are the original policy minima, not a
guarantee that larger keys or a particular algorithm are suitable. Defaults
remain unchanged and no automatic rewrite is offered.

## Original policy and native metadata

The original [Ruff S505 checker](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_bandit/rules/weak_cryptographic_key.rs)
and original OpenSSL headers/curve data are pinned under
`C:\fblint\build\weak-key-work\upstream`. OpenSSL commit
`c10e643222ce5a185f2980d7352d545afacb0fed` supplies the C contracts and field
parameters; its existing EVP/object headers and licenses are reused without
another copy. The catalog records exact sources, API arguments and selectors.

Twelve direct contracts cover legacy RSA generation, multi-prime RSA generation,
DSA parameter generation, modern RSA/DSA/EC numeric setters and both forms of
EC_GROUP/EC_KEY named-curve construction. The thirteenth contract is actual
EVP_PKEY_CTX_ctrl. Its algorithm identity, operation mask and command must
independently establish the RSA/DSA size or EC curve request. Unrelated controls
and operation masks remain quiet. Fixed C int, C long, return and pointer pass
shapes are checked against the target ABI.

The curve catalog contains 82 NIDs, with 42 below the EC policy minimum. It is
derived from original field bytes, not names or comments. For prime fields the
degree is the modulus bit length; for characteristic-two fields it is the
polynomial bit length minus one. Seed bytes, parameter lengths, array sizes,
field kinds, NID aliases and duplicate table entries are checked. The catalog
retains the underlying field bytes and its derivation for review. This extends
the original Python check's three named small curves to the native finite table.

## Semantic and reporting boundaries

The query consumes compiler-selected external aliases, compatible calling ABI,
formal identities, original input closure and selected integer values. It does
not search BASIC identifier text for size or algorithm names. Selected C-int
conversions determine the value delivered to the API. Explicit default-origin
receipts admit copied defaults without inventing a caller expression.

Pointer formals accept compatible single-address translations, including ByRef
scalars/aggregates. This checks argument delivery; it does not establish
pointed-to object validity or callback behavior. A ByRef pointer adds another
indirection and is excluded. Win64's common CDECL/STDCALL ABI is supported;
the accepted compiler convention governs the other targets.

Source implementations/interposition, indirect calls, addresses, unevaluated
operations, incompatible prototypes, negative or mutable sizes, unknown NIDs
and unrelated control commands remain quiet. Source/body inventories,
capabilities, constant/default receipts and physical/macro origins must be
complete. Bounded work and findings, source revalidation and planned publication
prevent partial results on failure.

The message identifies a request below the explicit policy minimum. It does
not establish provider availability, setter success, actual key generation,
effective context state or resulting key strength. An invalid zero-bit request
can be diagnosed without claiming that a zero-bit key was created. Generic
string controls, wrappers and other libraries remain outside this packet.
No compiler fact, format, lowering or runtime change was required.

## Qualified artifacts

Root: `C:\fblint\build\weak-key-work`.

| Artifact | SHA-256 |
| --- | --- |
| Qualified consumer | `17913CB6722EE9BD5E8AB264BC194D831C2B8818D57F0F8A54B80AFE7628800D` |
| Reused assertion-replay compiler | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent TLS-version READY | `7178CAB2DF8A84EB84362C730312A91088D15B16078F1E7D512F694EA4D5788E` |

The stable final build takes 118.300 seconds, with zero diagnostics or drift,
797 source entries and 855 actual includes. Nine source/policy files change.
Five registry outputs regenerate identically; CLI metadata identifies the
analyze owner and the default profile excludes the new rule. Two generated
documentation tables are pinned references for combined regeneration.

All 53 focused checks pass:

* Direct 6: Win64 text/binary, Win32, Linux, FreeBSD and Darwin. Each has 334
  exact findings, 2004 total. All 82 curves pass through every supported direct
  curve operation and the relevant generic controls; threshold boundaries,
  runtime/unknown values, copied defaults, wildcard masks and wrong commands
  provide independent positive and quiet cases.
* Scope 9: physical includes despite #Line, three BOM encodings, four dialects,
  namespace/whole-macro calls and source interposition.
* Controls 18: a passing baseline, six unavailable capabilities and eleven
  independently damaged prototype/type/default/value/input/body/target cases.
  Every damaged case refuses without partial findings.
* Workflow 8: selection, automatic export, configuration, suppression,
  ignored/disabled rules, non-writing fixes and exact parent TLS policy parity.
* Actual modules 3: separate units, late-module atomic refusal and cross-module
  source interposition.
* ABI/macros 3: translated ByRef DSA pointers, C long widths, convention
  differences, actual EVP setter-style macros and a wrong pointer indirection.
* Registry 5: reproducible generated surfaces, real CLI metadata, engine
  ownership and default-profile exclusion.
* Native curves 1: an independent C program checks all 82 degrees against the
  installed OpenSSL 3.6.5 library. All match, with zero unavailable NIDs.
  GetModuleFileNameA verifies the actual loaded DLL path; its bytes, import
  library, header and compiler are pinned. RSA/DSA/EC context initialization and
  numeric setter requests return success in this observed provider. No generate
  operation, private key creation or connection is performed. The program prints
  `NATIVE_CURVE_DEGREES_PASS=82:0` and exits zero. This is native Windows evidence,
  not execution on the other exported targets.

Strict installed lint reviews all 37 owned/retained BASIC files with zero
errors and 13 advisories. Six section-banner suggestions concern the generated
single-procedure API/curve matrices. Seven are inherited help-line and
password-domain names/text, including generated catalog/dispatch names. The
matrices remain deliberately straight-line test data, and no broad suppression
or production-name obfuscation is added. The independent C check compiles with
Wall/Wextra and no diagnostics.

## Source retention and integration

The first image is unqualified: shared inferred-constant rules changed during
its build. The failed receipt remains. Exact original bytes
`D38AF39A669327700F084360330F63DD618B8898B7A9D9956EA419DFDB5394F8`
were recovered by hash, frozen privately, and used in the successful rebuild.
`RECOVERED-SOURCES01.json` records the source. The parent's separately retained
variable-declaration bytes are also frozen before this build. Unchanged copied
files produce no adoption delta. Actual build/include paths and receipts remain
explicit; the peer edits and sealed ancestors are untouched. No historical
image is presented as a build of the current shared tree.

Dedicated integration owns composition, combined/current-source qualification,
installation and official mapping/credit. The inherited
[private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit. No whole upstream-row closure, installed result, or current
shared compiler acceptance is claimed.

One current consumer, one small native degree-check image and reused libraries/
compiler references keep the packet bounded. No duplicate checkout, compiler
copy or old executable archive was created. Shared application, acceptance,
installation and inventory credit remain zero. The reservation is released
when the READY hash is recorded in the shared audit. The full goal remains active.

<!-- end of UPSTREAM-WEAK-KEY-HANDOFF.md -->
