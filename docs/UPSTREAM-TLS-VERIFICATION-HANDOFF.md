# TLS verification requests: FBL-SEC-037

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

`FBL-SEC-037` implements the native libcurl analogue of Ruff S501. Explicit
selection enables it in the analyze engine. It reports compiler-selected
`curl_easy_setopt` calls whose first variadic argument is a known integral
zero and whose option disables certificate or hostname verification. There is
no default-profile change or automatic rewrite.

## Original reference and FreeBASIC policy

The retained [Ruff S501 implementation](https://github.com/astral-sh/ruff/blob/6f86f83bf58cbf80af51536c4b4e9de8697af177/crates/ruff_linter/src/rules/flake8_bandit/rules/request_with_no_cert_validation.rs)
and license are pinned under `build/tls-verification-work/upstream/PIN01.json`.
Ruff matches selected requests/httpx functions with a false verification
argument. The FreeBASIC analogue uses the native library API rather than Python
names or a source-text approximation.

The supported libcurl options and ABI values are:

| Option | Value |
| --- | --- |
| CURLOPT_SSL_VERIFYPEER | 64 |
| CURLOPT_SSL_VERIFYHOST | 81 |
| CURLOPT_PROXY_SSL_VERIFYPEER | 248 |
| CURLOPT_PROXY_SSL_VERIFYHOST | 249 |
| CURLOPT_DOH_SSL_VERIFYPEER | 306 |
| CURLOPT_DOH_SSL_VERIFYHOST | 307 |

`CURL-REFERENCE01.json` pins these values against the original curl 7.85.0 C
header, license and actual installed `C:\FreeBASIC\inc\curl.bi` binding.
[libcurl documents zero as disabling peer verification](https://curl.se/libcurl/c/CURLOPT_SSL_VERIFYPEER.html)
and [hostname verification](https://curl.se/libcurl/c/CURLOPT_SSL_VERIFYHOST.html).
Nonzero values, including the version-sensitive hostname value one, remain
quiet. Dynamic and mutable values are unknown. This policy identifies the
explicit setter request; it does not establish a transfer, effective final
handle configuration or coverage of unrelated TLS libraries.

## Semantic contract

The rule requires the exact external C alias and compatible CDECL variadic
function contract. Both C enum positions use the native 32-bit ABI. An actual
FreeBASIC Enum is pointer-sized on the qualified targets, so a 64-bit enum
prototype is deliberately excluded. Signed and unsigned 32-bit translations
are accepted. The opaque handle is a BYVAL pointer or QB-compatible BYREF AS
ANY; BYREF T PTR is a different contract.

Native ARG edges and formal identities locate the first variadic argument,
including calls with extra trailing arguments. Source commas and identifier
spellings do not determine argument ownership. Accepted integer constants,
builtin conversions, evaluation phases, selected declarations, procedure
linkage and physical/macro origins determine whether and where to report.
Function-pointer calls, incompatible prototypes and source implementations of
the selected alias remain quiet. Procedure roots and statement owners close
the body inventory so a missing body record cannot masquerade as an import.

All module capabilities and source revisions must be complete, including quiet
models. Missing required types, integer constants, declarations, formals,
argument counts or bodies refuse analysis. Pending findings are published
atomically after validation, including for failures in a later module. Work
and finding limits bound scratch use. No fbc source change was needed.

## Reader repair required by the actual binding

The installed curl binding contains an aggregate field named `option`.
Its compiler statement starts with the OPTION token but its accepted grammar
is `aggregate-member`. The inherited option-route reader incorrectly demanded
an OPTION declaration receipt for that field and rejected the whole binding.

The private reader now requires grammar `declaration` when validating real
option routes and when checking route coverage. This uses accepted STE facts,
not keyword spelling or a blanket OPTION exemption. Focused controls retain
valid OPTION Explicit/Base coverage, reject a missing real route, and reject
a forged route attached to the aggregate field. A centralized, runtime-gated
trace also records the rejection reason before schema state is reset.

## Qualified artifacts

Root: `C:\fblint\build\tls-verification-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private consumer | `0F1A32533BC9AC712F470A2111F4313201352231EF22E9210D78BFB27C34E30F` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent declaration-nesting READY | `76145687194A527A7EBA5871A1BC1714F2D8E265EB750A3B75DA92A97B098DD3` |

The build pins 784 source entries and 842 actual includes with no diagnostics
or input drift. All five private registry outputs are regenerated. The exact
ten-file consumer adoption patch is replayed against its sealed parent preimages.

Focused receipts cover direct target/transport cases, incomplete facts,
included physical sites, three encodings, FB/FBLite/Deprecated/QB, explicit
selection, configuration, suppression, engine routing, non-writing fixes,
jobs 1/4, cold/warm caches, parent process-termination parity and real multiple
modules. Exact counts and the actual full SDK acceptance result are recorded
in `TLS-VERIFICATION-READY01.json` and its referenced receipts. The single
retained SDK model is 383,957,026 bytes and contains 3,964,514 rows; it is reused
without copying or regenerating the large binding model for each check.

All 44 focused checks pass: direct 4 (49 exact sites), scope 8,
incomplete-fact controls 11, option-member reader controls 4, workflow 13,
multiple modules 3 and actual SDK 1 (four exact call sites). The full SDK run
returns exit zero, one accepted model, four warnings, zero source errors and
zero operational errors. Native elapsed time is 832.307 seconds; the TLS rule
itself takes 5.361 seconds, with the remaining cost in existing model handling,
other dispatch and finalization. This focused acceptance is not a claim of
acceptable full-binding throughput.

An earlier wrapper ended without returning native status or a receipt. A later
instrumented attempt reached complete schema validation, contract import and
the 69-file source audit, then hit its 600-second harness timeout. Both remain
unaccepted historical evidence in `SDK-INTERRUPTION01.json` and
`SDK-TIMEOUT01.json`/`.txt`. The final SDK-only allowance is 900 seconds; native
output is written directly to disk and `SDK-RUN01.json` records its identity
and terminal state. No acceptance gate or source input was relaxed.

Installed strict source lint covers 29 BASIC files with zero errors and one
inherited 416-character help-line advisory. There was no network execution or
claim of a libcurl runtime transfer test.

## Integration boundary

The inherited private producer compatibility boundary remains as documented in
[the assertion replay handoff](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md): its native
preimage excludes four newer unlinked error-owner hunks, while separate
integration postimages preserve them. This packet does not qualify that live
compiler combination or alter the sealed ancestors.

Dedicated integration owns shared composition, current-source builds,
combined acceptance, installation, upstream mapping and credit. Shared source
applied, shared acceptance, installation and inventory credit are all zero for
this private packet. The complete upstream-rule goal remains open.

<!-- end of UPSTREAM-TLS-VERIFICATION-HANDOFF.md -->
