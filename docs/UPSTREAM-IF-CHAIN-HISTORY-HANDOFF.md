# Stable nonadjacent IF conditions: FBL-BOOL-008

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

`FBL-BOOL-008` now checks earlier conditions within an uninterrupted stable
IF/ELSEIF run. Its previous native query compared only adjacent conditions.
No new rule ID, default-profile change or automatic rewrite is introduced.
Shared composition and installed acceptance remain integration-owned.

## Original rule and native proof

The original Clippy checker, UI fixture and licenses are retained under
`build/if-chain-history-work/upstream`, with exact commit/URLs/hashes in
`CLIPPY-PIN01.json`. Clippy groups equal expressions across its condition
sequence and has Rust-specific method/interior-mutability handling. That
method-purity assumption is not transferred to FreeBASIC.

The native query reuses its existing compiler-selected numeric comparison
keys: exact local bindings, selected comparison domains/conversions and
constant values. Named constants, grouping and reversed supported comparisons
do not depend on source spelling. This packet does not broaden those value
domains or claim general Boolean-expression equivalence.

Each compiler-owned chain and stable run has an independent epoch. Unknown,
effectful or unsupported predicates leave epoch zero; the next stable predicate
starts a new run. Thus a call that changes an earlier operand cannot turn a
reachable later condition into a purported duplicate. Reaching an ELSEIF also
means preceding arm bodies did not execute, so their assignments do not require
guessing whether a false-path value changed. Nested and separate chains retain
independent compiler construct owners.

New nonadjacent proofs are disabled in procedures with unstructured transfers,
and conservatively for models with error-handler control. The existing immediate
comparison policy remains available. `statement-control-operations` must be
available when the history rule is active. Existing range coverage and repeated
call policies remain separate, with exact neighbor-regression evidence.

The index uses bounded open addressing over typed keys and run identities.
FNV-1a uses a 64-bit intermediate and an explicit 32-bit result mask, avoiding
signed overflow. Buckets remain below half capacity. Arrays and retained keys
share a 32 MiB additional scratch cap; hashing, probing and key work spend the
existing traversal budget. Exceeded limits refuse atomically.

## Physical reporting correction

The include/#Line fixture exposed an existing reporting defect: the query
ignored a valid compiler `LOC` opening-token record and tried to recover a site
from logical statement coordinates. That produced no reporting source.

Mapped reports now use the compiler-owned physical opening token and verified
source bytes. Source data is loaded lazily only when there is a finding, then
reverified before publication. The established native fallback is retained for
unmapped forms. Physical includes, `#Line` and all three tested BOM encodings
now report their actual source locations. Required facts already exist; no
compiler or reader-format change is needed.

## Private artifacts and qualification

Root: `C:\fblint\build\if-chain-history-work`.

| Artifact | SHA-256 |
| --- | --- |
| Qualified private consumer | `94CE0E86E4104B588FF530423D98A8DE5D9BEB72C2063838CE82613B4A5F6C0E` |
| Reused assertion-replay producer | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent assignment-parameters READY | `E4549A05009466262AA8A5076B61164A34E9CA38A73F35729D225DAB2D0AC1A2` |

The final build passed in 171.701 seconds, with zero diagnostics or input drift,
792 source entries and 850 actual includes. Two product files change: the query
and its explanation. Registry output and compiler facts remain unchanged.

The first image was unqualified because two shared call modules changed during
its build. Exact original bytes were recovered by SHA-256 and frozen privately;
the peer edits remain untouched. Include precedence requires 49 small private
source files to retain that boundary, but unchanged copies produce no adoption
delta. The failed build receipt and the later location-prototype receipt/trace
are preserved without executable archives. Only the image above is qualified.

All 34 focused checks pass: direct 4, scope 10, long-chain 1, controls 7,
workflow 8, actual two-module checks 3 and native runtime 1. Direct Win64
text/binary, Win32 and Linux models produce seven exact findings each, 28 in
total. Cases cover nonadjacent typed equality, named/reversed constants,
immediate repetition, nested ownership, separate chains, unknown/reference
barriers and a fresh stable run after a mutating call.

Scope verifies included physical locations despite `#Line`, three BOM encodings,
FB/FBLite/Deprecated/QB, expanded values and goto/error-handler boundaries.
The long-chain case indexes 64 distinct predicates then finds three earlier
conditions. Six unavailable/damaged capability or construct cases refuse with
zero partial findings after a passing baseline. Workflow checks auto export,
config, suppression, disabled/ignored rules, non-writing fixes and identical
parent findings for adjacent `FBL-BOOL-008`, range `FBL-BOOL-010` and call
`FBL-BOOL-025` examples. Actual modules verify independent histories and atomic
refusal for a late capability or ending-record omission.

The same private producer compiles the runtime object; the SDK driver links it
without reparsing BASIC. Forty-two native comparisons pass. The stable branch
grid never reaches the repeated arm; the mutating-call example reaches it and
remains quiet under this rule. This is native Windows execution, not runtime
qualification on the other exported targets.

Installed strict lint reviews all 69 owned BASIC files: zero errors and four
inherited advisories. One is the 416-character help line; three are password-word
matches on the preceding policy include/explanation. No broad suppression or
production-name obfuscation is added.

## Integration boundary

The exact two-file adoption patch is replayed against parent preimages. The
inherited [private-producer compatibility boundary](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md)
remains explicit. General Boolean equivalence, Rust method purity, shared or
reference storage and arbitrary-call reasoning remain outside this extension.
No whole upstream-row closure is claimed.

Dedicated integration owns current-source composition, combined qualification,
installation and official mapping/credit. Shared application, acceptance,
installation and inventory credit remain zero. The reservation is released
when the READY hash is recorded in the shared audit. The full goal remains active.

<!-- end of UPSTREAM-IF-CHAIN-HISTORY-HANDOFF.md -->
