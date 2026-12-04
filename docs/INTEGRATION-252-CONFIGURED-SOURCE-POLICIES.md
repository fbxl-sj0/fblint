<!--
Project: fb-linter remaining upstream coverage
File: INTEGRATION-252-CONFIGURED-SOURCE-POLICIES.md
Purpose: Record eight configured source policy counterparts and their qualification.
Responsibilities: Rule ownership, source contracts, exact tools and installed acceptance.
This file intentionally does NOT claim whole-language or cross-tool performance parity.
-->

Ruleset 2026.10.252 is installed as all three product entry points with its
matching compiler. Public-command checks and inventory acceptance pass. The full
goal ledger has 56 of the original 586 entries complete, with 530 open.

| Upstream entry | fblint rule | Contract |
| --- | --- | --- |
| Ruff TID251 | FBL-API-043 | Project-configured bans on actual qualified symbol references. |
| Pylint W0141 | FBL-BUILTIN-001 | Configured accepted intrinsics and original runtime-library calls. |
| clang-tidy llvm-header-guard | FBL-INC-020 | LLVM-style guard naming with complete native guard boundaries. |
| Ruff PLC2403 | FBL-FILE-NAME-002 | Non-ASCII names in actual written include requests. |
| Ruff PLC0415 | FBL-INC-022 | Includes inside native procedure, block, Type or Union scopes. |
| Ruff I002 | FBL-INC-021 | Configured direct, active root include spellings. |
| Ruff S104 | FBL-SEC-035 | Original decoded literal/group equal to the IPv4 wildcard address. |
| Ruff S108 | FBL-SEC-036 | Original decoded literal/group beginning with a temporary-directory prefix. |

All eight IDs belong to `fb_lint`. Symbol bans, builtin policy and required
includes have empty configuration defaults. They activate when their policies
are configured. The other five IDs require explicit selection. These checks
review original compiler facts and do not provide automatic rewriting. The two
literal security policies identify possible hazards; they do not establish that
a socket is bound or a file is created.

The prepared banned-symbol packet used API-031, which already belongs to the
installed CF retain check. Integration assigns the new policy API-043 and keeps
the existing API-031 contract. Fixture markers and controller selections retain
their original encodings and positions while using the new identifier.

The shared core is SHA-256
`C43F00CFE5441B302E7282D06A4F4E7DD59920F1E05B98C567C0C45B899CCB29`.
It has 748 IDs and 296 providers, split into 663 lint IDs and 85 analyzer IDs.
The build manifest pins 539 source inputs. The paired compiler is SHA-256
`EC94E3893D0E5FA368858A9CD69D22B17EC7BD23B3CEB12D0739B667C0856AC7`.
Qualification and installation receipts are below
`build/backlog-20261021/stage7-source-policies`.

The compiler now has eight independent optional source groups. Include request
counts and native scopes, accepted builtin uses, original implicit literal joins,
and preprocessor event counts supplement the four existing groups. Capture stays
off until requested; the linter requests only enabled providers' requirements
through the existing launcher and artifact cache. Group selection is part of the
cache key. The maintained compiler test checks every combination of the eight
groups, reduced modes, repeated/reset requests and rejected configuration while
requiring identical generated C. Datatype bit preservation and hint ownership
retain their separate maintained tests.

Windows source paths use the shared UTF-8-first, ANSI-fallback conversion at the
filesystem boundary. Native include canonicalization uses wide Win32 APIs and
returns UTF-8 identities. The independent Python reader retains wire strings and
converts legacy bytes only when opening files. A maintained compiler test covers
both source encodings and rejection of an edited include with an unchanged size.

Qualification passes seven original policy controllers, the original literal
damaged-evidence controller, nine broader regression suites, 468 native reader
cases, 49 datatype ABI controls and four maintained compiler tests. Thirteen
maintained policy cases provide 65 product/default/source-only controls and 11
positive findings, including deliberate quiet cases. Native helper controls
cover 18 JSON cases, seven stream cases, seven canonical-path cases, an oversized
path and 64 repeated calls without increasing the process handle count. The
scoped Win64 SDK smoke builds, links, runs and publishes semantic diagnostics.
Five miniature promotion/restoration scenarios pass before public installation.

One old literal oracle expected column 28 for the argument in
`tempfile.NamedTemporaryFile("/tmp")`. Physical source and all three measured
producer ranges put the quote at column 29; column 28 is the parenthesis. The
original packet is preserved, and `literal-location-controls-v2.json` records
the correction. A maintained case checks the exact column. Other original
expected sites remain unchanged. Harness configuration redirects use the current
combined build and the retained current-source baseline for code-generation
comparisons; the real legacy compiler remains the refusal-test input.

Source review covers 50 BASIC files with zero errors and three reviewed
advisories: an invalid-setting CLI diagnostic and intentional non-ASCII fixture
text. No advisory is hidden or reported as a warning-free scan. The sealed pair
has 22 validations and 4,628 pinned inputs. Canonical compiler source, maintained
tests, changelog and documentation are synchronized; no commit is implied.

The previous compiler/core pair is retained for rollback. Installation promotes
consumers before the producer and restores the producer before older consumers.
Public defaults and automatic compiler discovery reproduce all 11 expected
findings. The eight dispositions have installed acceptance, and the actual
inventory reducer passes fresh, stale and current scenarios for all 57 persisted
entries. The complete starting ledger is preserved. This checkpoint measures
contract and coverage progress; it adds no new project-wide speedup or Clang
performance claim. The full remaining-coverage goal stays active.

<!-- end of INTEGRATION-252-CONFIGURED-SOURCE-POLICIES.md -->
