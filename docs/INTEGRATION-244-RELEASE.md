<!--
Project: FreeBASIC linter integration
File: INTEGRATION-244-RELEASE.md
Purpose: Record the qualified installed .244 pair and its coverage limits.
Responsibilities: Exact identities, evidence, rollback and distinct audit counts.
This file intentionally does NOT qualify pending handoffs or application projects.
-->

# Installed .244 checkpoint

Accepted at 2026-10-16T18:10:30.062246+00:00. [Machine-readable record](INTEGRATION-244-RELEASE.json)
contains the complete receipt chain and source-manifest identities.

| Installed tool | SHA-256 |
| --- | --- |
| `C:\fblint\fb_linter.exe` | `30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867` |
| `C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe` | `4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977` |

The compiler pointer remains `C:\fblint\fb_linter.compiler`. Automatic and
required semantic discovery passed without a compiler override. No fb_linter.exe command is on this shell PATH; use the explicit installed path.
The normal compiler and installed SDK were preserved.
Discovery still prefers a project-local compiler. Select the qualified semantic
producer explicitly when a project compiler lacks the required capabilities.

The producer uses the frozen .244 build checkpoint. All 742 exact linter and
producer source inputs are retained in a 3336188 byte compressed
archive, identified in the machine-readable record. Nine later committed compiler
source revisions are listed by frozen provenance07, including the GAS64 PIE-debug
fix and later primitive observer and Amiga work. They remain in the working tree
and are pending the next producer checkpoint. They are absent from this frozen
image. The current compiler corpus includes the later source; every analyzed source still has
to match its recorded revision, with no freshness exceptions. The in-flight
build-source comparison and later process interruption remain recorded
separately. The final corpus validator checks the archived build checkpoint
and each current analyzed source.

The earlier A9/4B11 checkpoint stopped at 180 accepted roots. One array attempt
crossed midnight and correctly refused two changed build-date constants;
its unchanged-tool retry passed. A later semantic-model.bas attempt exposed
mixed source/compiler field traversal in object initialization. Those failed
queue/controller receipts and their operational errors remain historical.

The installed repair traverses closure-validated declared source fields in
indexing, cleanup and constructor reporting, preserves declaration-order
messages and refuses incomplete constructor analysis before publication.
All 32 constructor controls pass. Seven independently validated whole-object
receiver uses explain conservative silence for the dynamic-array constructor;
that guard is unchanged. The corrected regression requires a separate plain
record diagnostic. Failed BUILD05 and initial test-expectation receipts remain
visible. This image first completed 185 native roots in three disjoint queues.
The final guard correctly refused source revisions that changed during the run.
The subsequent current-source acceptance retains 183 exact matching results,
refreshes semantic-model.bas and core/fb.bas, and adds the new Make-selected
objinfo-hunk.bas root. FLAGS, INCLUDES, target, backend and native frontend
arguments match; only the scheduling list UNITS grew. All 186 selected current
roots have exact dependency hashes, with no freshness exceptions. The original
freshness refusal and graph preflight refusal remain preserved. No A9 root result
qualified the repaired image.

The accepted pair completed all 186 current Make-selected compiler roots with
zero failed, unavailable, skipped, excluded or unrecorded roots, and zero
operational errors. Diagnostics remain: 15330 context warnings,
33 context informational findings and
9530 unique findings across
313 source files. This is completed analysis,
not a warning-free corpus. The older 184-root pass and incomplete 157-root
warning-reduction run are historical evidence for different tools.

The focused chain includes ten combined controllers, 30 native macro controls,
22 native layout controls, eight interactions, four primitive-module controls,
two cache suites, 70 SELECT CASE controls, two staged default-discovery controls
and four producer test methods across GCC, Clang and LLVM. The eight-stage
focused gate was rerun after three compiler test modules changed. Thirty-two constructor
controls verify source-field enumeration and existing refusal boundaries.
Twelve target exports
preserve Win64 facts and unaffected assembly while checking the three BSD ABI
target fixes. Eleven installed smoke controls confirm policies, the constructor
repair, jobs1/4 parity, default discovery and the preserved rollback pair. These are separate suites,
not additional compiler roots.

The first installed verification wrapper omitted `--show-semantic` and then
requested an optional summary field. Its failed receipt remains unchanged.
The corrected wrapper requests that reporting field and saves native output
before parsing; all eleven installed controls were rerun against the same pair.

The frozen intake closes four upstream rows:

| Upstream entry | Installed policy and limits |
| --- | --- |
| Clippy `disallowed_types` | `FBL-API-030`: configured native named and primitive type identities; unconfigured policy is quiet. |
| clang-tidy `altera-struct-pack-align` | `FBL-DESIGN-017`: explicit informational padding analysis for proved simple native Types; no automatic packing or reorder. |
| clang analyzer `optin.performance.Padding` | `FBL-DESIGN-018`: explicit informational native-layout estimate, including fixed-array amplification; no ABI or speed guarantee. |
| Clippy `match_str_case_mismatch` | `FBL-STR-026`: explicit warning for impossible constant equality alternatives under a proved folded SELECT; ASCII/Unicode mode and locale limits remain enforced. |

The catalogue contains 696 IDs. The upstream inventory independently contains
3102 rows: 385 mapped, 310 deferred, 276 partial and 2131 not applicable; 586 rows
remain open. Only the four rows above changed, with matching executed durable
generator overrides. Later worker handoffs, including CF-013 recursion, remain
pending this integration boundary.

TurboTrek's 81 production roots and Midisoft are separately unqualified. Private
Midisoft receipts with an operational failure are not whole-application proof.
BSD assembly emission does not establish native BSD runtime behavior.

Rollback retains the previous accepted pair in the fixed slots:

| Rollback tool | SHA-256 |
| --- | --- |
| `C:\fblint\linter.rollback.exe` | `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0` |
| `C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.rollback.exe` | `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8` |

The preserved pair completed an installed smoke together. Restore both images
as one coherent pair through the same guarded staging procedure if rollback
is needed; the adjacent compiler pointer stays unchanged. No repository or SDK
copy was required. Evidence remains under `E:\fblint-integration-20261015\sol-01a140de`.

<!-- end of INTEGRATION-244-RELEASE.md -->
