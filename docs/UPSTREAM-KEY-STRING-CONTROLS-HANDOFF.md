<!-- Project: fb-linter semantic rule migration
File: UPSTREAM-KEY-STRING-CONTROLS-HANDOFF.md
Purpose: Hand over the private S505 string-control extension.
Responsibilities: Exact scope, semantic inputs, qualification and adoption boundary.
This file intentionally does NOT install products or grant inventory credit.
-->

# OpenSSL key string controls, 2026-11-07

Private root: `C:\fblint\build\key-string-controls-work`.
Parent: `build/weak-key-work/WEAK-KEY-READY01.json`, SHA256
`F031EC8E5AFF0C7B2915DE0989B609F94BB262296DDA8A1CEF3FE22D6C0FC1F7`.
This extends existing explicit-only `FBL-SEC-044`; it adds no rule ID.

## Implemented predicate

An actual compiler-selected external C call to `EVP_PKEY_CTX_ctrl_str` must
have its compatible three-pointer/int-return ABI, complete original/default
arguments, executable evaluation phase and physical source origin. Source
bodies with the same external alias exclude the request, including another
module in the same actual compiler export. Indirect calls, C++ declarations,
incompatible signatures and unevaluated expressions do not qualify.

The exact options are `rsa_keygen_bits`, `dsa_paramgen_bits` and
`ec_paramgen_curve`. Original compiler string facts supply bytes, including
concatenations, macros, literal-address offsets, translated reference arguments
and copied defaults. C's first NUL terminates names and values. No application
identifier, source-text constant evaluator or curve-name digit heuristic is used.

Legacy and provider parsing differ. The numeric subset is nonempty ASCII
decimal, bounded before every arithmetic step to signed C int. Leading zeros
are retained as decimal. Whitespace, signs, suffixes, hex and overflow remain
unknown. Names are case-sensitive in this common subset. The original policy
minima remain RSA/DSA2048 and EC field degree224. Zero is a below-minimum
request, not evidence that a library accepts it.

The generated table maps85 exact OpenSSL short/long object names to the parent
packet's independently derived curve identities and field degrees;44 names
are below the EC minimum. It does not derive strength from their spelling.
Additional NIST/OID/provider aliases, dynamic strings and other control options
remain open. A request does not establish context state, provider support,
successful generation or effective key strength. No automatic rewrite.

## Original references and compiler boundary

`upstream/PIN01.json` retains small original OpenSSL files at commit
`c10e643222ce5a185f2980d7352d545afacb0fed`, with URLs and hashes. In particular,
[legacy RSA](https://github.com/openssl/openssl/blob/c10e643222ce5a185f2980d7352d545afacb0fed/crypto/rsa/rsa_pmeth.c),
[legacy DSA](https://github.com/openssl/openssl/blob/c10e643222ce5a185f2980d7352d545afacb0fed/crypto/dsa/dsa_pmeth.c),
[legacy EC](https://github.com/openssl/openssl/blob/c10e643222ce5a185f2980d7352d545afacb0fed/crypto/ec/ec_pmeth.c)
and [provider translation](https://github.com/openssl/openssl/blob/c10e643222ce5a185f2980d7352d545afacb0fed/crypto/evp/ctrl_params_translate.c)
define the admitted common subset. Exact object names come from the already
pinned `obj_mac.h` in the cipher-policy packet. The original Ruff S505 source,
policy and both project licenses are reused from the parent chain.

Consumer SHA256:
`24028E1072D635FA2A878F779A0E7954993F9B40F3E7C98E06A3E58483689551`.
Reused producer SHA256:
`5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC`.
Existing compiler string/argument facts suffice. No compiler fact, schema,
runtime or registry changes were made. The inherited private-producer boundary
in `UPSTREAM-ASSERTION-REPLAY-HANDOFF.md` still applies; this is not acceptance
of the current shared compiler postimages.

## Qualification and adoption

All49 focused checks pass: direct6, source scope9, incomplete contracts20,
workflow7, actual multi-module3, native library1 and adoption3. Each direct
model has59 expected sites,354 total: Win64 text/binary, Win32, Linux,
FreeBSD and Darwin. The19 damaged/unavailable variants refuse atomically.
Mapped includes, three BOM forms, four dialects, defaults, macros and offsets
pass. Existing numeric findings match the parent exactly. Explicit selection,
suppression, automatic export and no-write fix flow pass.

Native OpenSSL3.6.5 resolves all85 names to the expected NIDs and degrees and
accepts all85 observed curve setters plus both size setters. The actual loaded
DLL path/hash is retained. These checks initialize, set and free contexts;
they generate no keys or parameters and open no connections. Other-target
runtime behavior is not claimed.

Build:153.858seconds, diagnostics0, drift0,799 graph inputs and857 actual
includes. One current consumer and one small native checker are retained;
compiler/library/reference inputs are reused without another tree copy.
Strict installed source lint:20 BASIC files, errors0, warnings5. Four warnings
are inherited main-file help length/password-policy text; the fifth is an
unparenthesized literal-concatenation macro in the focused original-expression
fixture. Its use as a complete argument has no caller-precedence ambiguity.
No warning suppression or identifier obfuscation was added.

`key-string-consumer-adoption.patch` has exactly four source changes:
`fb_linter.bas`, `fb_linter_weak_key.bi`, `fb_linter_key_string.bi` and
`fb_linter_key_string_names.bi`. Exact preimage replay and output-byte checks
pass, preserving the generated table's actual line endings. The first replay
check detected newline normalization in the harness; the harness now preserves
raw source bytes. No product rebuild or functional retest was required for
that harness correction. Registration and generated policy surfaces are unchanged.

`KEY-STRING-READY01.json` seals receipts, exact inputs and the reviewable patch.
Dedicated integration owns composition, current-source/combined acceptance,
installation and official mapping. Shared application0, acceptance0, installed0,
inventory credit0. This extension does not close the whole upstream row.

<!-- end of UPSTREAM-KEY-STRING-CONTROLS-HANDOFF.md -->
