# Explicit obsolete TLS requests: FBL-SEC-043

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

New explicit analyze-engine rule `FBL-SEC-043` implements the native counterpart
of Ruff S502 for OpenSSL and libcurl. It reports selected requests for obsolete
protocols. No default-profile change or automatic rewrite is introduced.

## Policy and original references

The original [Ruff S502 checker](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_bandit/rules/ssl_insecure_version.rs)
is retained with exact hashes under `build/tls-version-work/upstream`.
The native catalog pins OpenSSL headers/implementation at commit
`c10e643222ce5a185f2980d7352d545afacb0fed`, historical OpenSSL 1.0.2u SSLv2
declarations, curl 7.85.0 header ABI values and all applicable licenses.

The supported operations are:

* Fifteen nullary method factories: SSLv2, SSLv3, TLSv1.0, TLSv1.1 and DTLSv1.0,
  each in general/client/server forms. The historical SSLv2 declarations do not
  imply that a modern provider still exports them.
* Actual `SSL_CTX_ctrl` and `SSL_ctrl` calls with command 123/124 and a known
  obsolete protocol value. Those are the real C operations behind OpenSSL's
  [minimum/maximum version macros](https://docs.openssl.org/3.0/man3/SSL_CTX_set_min_proto_version/).
  No nonexistent exported setter function is invented.
* `curl_easy_setopt` with CURLOPT_SSLVERSION (32) or its proxy counterpart
  (250), and a known legacy version/range selector. Minimum and maximum fields
  retain their separate meanings. Zero/default and modern selections remain
  quiet. [libcurl documents the range encoding and backend/version differences](https://curl.se/libcurl/c/CURLOPT_SSLVERSION.html).

Ruff's original name list also includes SSLv23_METHOD. Native version-flexible
SSLv23/TLS methods are deliberately not equated with a fixed obsolete protocol;
OpenSSL documents them as [version negotiators](https://docs.openssl.org/3.0/man3/SSL_CTX_new/).
Determining their effective bounds requires separate state evidence. TLSv1.2
method deprecation is likewise not treated as protocol insecurity. The native
DTLSv1.0 policy has independent support in [RFC 8996](https://www.rfc-editor.org/rfc/rfc8996.html).

The message describes the explicit request. It does not establish provider
availability, setter success, effective final configuration or a negotiated
connection. A request can still be reported when a current provider would
reject that obsolete selection. No TLS provider or network connection is run
during this packet's qualification.

## Semantic contract

Exact compiler-selected external aliases, C linkage/calling convention,
function kind, result shape, formal identities and target types are required.
Win64's shared CDECL/STDCALL ABI is accepted; Win32 STDCALL is excluded.
Pointer results/opaque parameters, C int selectors, C long control values and
the C vararg contract are checked independently. C long follows LLP64/LP64,
not the analysis process's INTEGER size. A libcurl vararg must actually have
C long width; an incompatible wider or narrower integral value stays quiet.

Original argument-input closure and selected native values determine requests.
Copied control defaults carry explicit default-origin receipts and a selected
constant tree, without a caller expression. The first prototype incorrectly
required that expression and refused a valid defaulted call; the corrected
query independently handles both origins. Its unqualified build receipt and
trace remain, without an archived executable.

Complete procedure/body inventories exclude source replacements, including
interposition from a second compile unit. Indirect calls, addresses, C++
aliases, incompatible prototypes, unevaluated operations, mutable values and
unknown selectors remain quiet. Physical includes, mapped #Line and expanded
calls use verified compiler origins. Scratch/work/site bounds and source
revalidation precede atomic publication. No compiler fact, format, lowering or
runtime change was required.

## Qualified artifacts and evidence

Root: `C:\fblint\build\tls-version-work`.

| Artifact | SHA-256 |
| --- | --- |
| Qualified consumer | `B0FED40BD7EC4A997E8885B33B6A3902FB45012869E8FFC152F2ACFC0A1F8A8C` |
| Reused assertion-replay compiler | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent interleaved-alternatives READY | `CEBBCB2D416E45CACF22995DD92D352C5F132CF509E8CE89D81E18968D690175` |

Final build: 101.307 seconds, zero diagnostics and input drift, 795 source
entries and 853 actual includes. Nine source/policy files change. Five registry
outputs regenerate identically; actual CLI metadata identifies the analyze
owner and the default strict profile excludes the new rule. The two generated
documentation tables are pinned references. Integration should regenerate all
five outputs from its combined policy rather than overwrite unrelated rows.

All 52 focused checks pass:

* Direct 6: Win64 text/binary, Win32, Linux, FreeBSD and Darwin, 53 exact sites
  each (318 total). Fixed methods, both controls, both curl options, range
  combinations, copied defaults, extra varargs and meaningful quiet cases pass.
* Scope 9: physical includes despite #Line, three BOM encodings,
  FB/FBLite/Deprecated/QB, qualification/macros and source interposition.
* Controls 18: a passing baseline plus six unavailable capabilities and eleven
  independently damaged prototype/type/default/value/input/body/target cases.
  Every damaged case refuses without partial findings.
* Workflow 8: explicit/automatic facts, configuration, suppression, ignored or
  disabled rules, non-writing fixes and exact parent cipher-policy parity.
* Actual modules 3: independent roots, late-module atomic refusal and
  cross-module source interposition.
* ABI/macros 2: real setter-style macros, Win64/Win32 convention differences,
  incompatible C long control declarations and a false fixed-arity curl binding.
* Native 1: 43 observed Windows C ABI cases, with 16 intended advice sites.
  A small independent C test shim consumes real C long varargs, receives both
  control calls and returns pointers/default values. The same private producer
  compiles BASIC; the SDK driver only links the objects. Execution prints
  `NATIVE_TLS_ABI_SHIM_PASS=43` and exits zero. This proves argument delivery,
  not OpenSSL/libcurl provider behavior or other-target execution.
* Registry 5: reproducible generated surfaces, explain/list/check metadata,
  analyze ownership and default-profile exclusion.

Strict installed lint covers all 35 owned/retained BASIC files: zero errors
and seven reviewed advisories. Four are inherited help-line/password-domain
matches; three are inherited password-check names in regenerated catalog and
dispatch files. No credentials are present at those sites, and no broad
suppression or name obfuscation was added. The independent C shim compiles
with `-Wall -Wextra` and no diagnostics.

## Historical input retention and integration boundary

After the stable final build and qualification, a peer changed
`C:\fblint\src\fb_linter_variable_declaration_rules.bi`. Its exact compiled
bytes (`9D786760FD70AD5F6FFC58C79355FA2EB7F3AE61F69587266851CD7E6A06B9AD`)
were recovered by hash from an existing private candidate and retained once
under this packet's preimages directory (17,891 bytes).
`RECOVERED-SOURCES01.json` and the READY aliases preserve that relationship.
Actual compile paths, the build receipt and the qualified image are unchanged.
The peer's newer source remains untouched. This is a historical compiled
snapshot, not current shared-source acceptance; no functional rerun is claimed
for byte-identical retention alone.

Dedicated integration owns source/policy composition, combined qualification,
installation and official mapping/credit. The inherited
[private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit. Other TLS libraries, wrappers, mutable/stateful configuration,
version-flexible defaults and whole-row upstream coverage remain open. No
installed or current shared compiler acceptance is implied.

One current consumer, one small ABI test image and a reused compiler/reference
corpus keep the packet bounded. No duplicate checkout, compiler copy, full curl
SDK model or executable archive was created. Shared application, acceptance,
installation and inventory credit remain zero. The reservation is released
when the READY hash is recorded in the shared audit. The full goal remains active.

<!-- end of UPSTREAM-TLS-VERSION-HANDOFF.md -->
