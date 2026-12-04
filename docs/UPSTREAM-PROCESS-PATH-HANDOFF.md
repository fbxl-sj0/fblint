# Native process executable paths: SEC-002 / Ruff S607

Private READY, 2026-10-30. Parent STYLE-001 READY9AE506D2. The dedicated
integration task owns composition, combined acceptance, installation and official
inventory credit. This packet extends one existing diagnostic, FBL-SEC-002, and
proposes the Ruff S607 mapping. It claims zero official credit. The global goal
remains active.

## Implementation

The new accepted-model provider selects native Exec, Run and Chain calls, and
reviewed imported executable-filename APIs. External functions require the
selected binding, external alias, compatible native prototype and C linkage.
Source bodies with matching aliases do not become library calls. The shared
native alias helper gains an optional Win32 stdcall permission; its default
preserves existing callers' behavior.

Reviewed external contracts include exec vector/list variants, Windows CRT
exec/spawn and wide variants, POSIX posix_spawn/posix_spawnp, CreateProcessA/W,
CreateProcessAsUserA/W, CreateProcessWithTokenW and CreateProcessWithLogonW.
Return width, character parameters, argument order, mode/flag/handle parameters
and calling convention participate. Spawn's mode is not mistaken for its path.
Native formal identities select source arguments independently of lowered
argument-chain order. Omitted defaults use the original default expression.

The actual compiler Q target chooses Windows, POSIX or DOS path rules. Windows
drive-relative and current-drive-rooted paths remain partial; drive-rooted and
UNC/device paths are qualified. POSIX requires a leading slash. Native Unix
Exec/Run/Chain follow the RTL's backslash normalization; foreign POSIX exec
filenames retain their own byte spelling. Shell's existing provider is unchanged.

Known values come from native constant payloads and original primitive string
operations. Literal/named/folded/constructor values, bounded concatenation,
groups and formal defaults participate. Character conversion and the final C
terminator are respected. Locale-dependent conversions remain unknown. Actual
intrinsic addresses preserve original storage; @String addresses a descriptor,
not its contents. Pointer casts preserve bytes rather than transcode characters.
A narrow API reading wide constant storage uses target character width and byte
order, including the source terminator. An unproved widening pointer view stays
unknown because its allocation and alignment are not established.

For CreateProcess, only an actual null application-name value selects the command
line's first module token. An empty application string and an unknown application
variable do not establish that delegation. Quote/whitespace handling interprets
the API's string payload; it does not parse BASIC source or Shell syntax.

Publication uses the native call site, fresh revision-checked physical source,
central suppression handling, explicit work/site bounds and per-root pending
findings. Missing required facts cause refusal before this provider publishes.
There is no source-text fallback and --fix does not rewrite these calls.

## Compiler facts

Two private compiler observation units change: tooling/semantic-expressions.bas
and tooling/semantic-model.bas. No schema version, public AST layout, RTL or
generated-code behavior changes.

The new full-model capability `pointer-address-input-closure` closes the existing
original-address family. `parsed-pointer-address-count:<module>` counts actual
native address-kind emissions, resets with expression state and is emitted at
model commit. Each address has kind, original operand, dtype, subtype and
temporary status. The consumer checks native identities, same-module ownership,
allowed kinds/status, required fields and exact counts. Removing the whole
address family cannot silently turn a missing input into an unknown value.
An older producer lacking the capability refuses the selected check.

## Qualification

- 13 configurations pass with 826 exact diagnostic observations. The principal
  fixture has 67 Win64, 65 Win32 and 24 Linux sites. Six source encodings,
  text/binary models, GCC/Clang/LLVM and FB/FBLite/Deprecated participate.
- 34 independent path-root and CreateProcess prefix policy examples pass.
- 23 damaged-model/report-only controls pass, including missing address fields,
  missing whole families, invalid/dangling/count facts, missing original default
  and argument inputs, unavailable capabilities, ignored rules, --fix, disabled
  semantics and old-producer refusal.
- 11 focused scope cases pass: physical include/#Line sites, Unicode/legacy
  coordinates, UTF-16 suppression, nested macros, source-body alias exclusions,
  wide-storage termination, unchanged Shell results, actual Q target overriding
  contradictory policy target, and two-root jobs1/4 scans.
- Cold/warm cache scans retain 67 findings with observed result-cache hits 0/1.
- Six old/new generated-C/stdout/stderr comparisons match exactly with metadata
  off/on. Process fixtures are compiled/exported and never executed.
- Seven models pass the independent reader with 81 imported inputs pinned.
  No new reader patch is needed; inherited reader changes remain prerequisites.
- Ten changed production BASIC files lint clean. Twenty-one deliberate fixtures
  retain two reviewed installed encoding advisories for coordinate tests.
- The actual 754-include consumer build reports zero input drift and no compiler
  diagnostics. Four exact/whitespace-tolerant adoption patch checks pass.

Only this focused process-path qualification was run. No broad suite, combined
source acceptance or installed promotion is claimed. Unknown runtime strings,
unproved memory reads, overloaded string operations and unreviewed APIs do not
produce path findings. This is a constant executable-path policy, not a taint,
file-existence, unquoted-search or process-safety analysis.

## Adoption

`build/process-path-work/PROCESS-PATH-ADOPTION01.json` records 11 changed consumer
inputs/generated outputs and two compiler units with exact preimages against
the sealed STYLE-001 parent chain. The canonical main is
C:/fblint/src/fb_linter.bas. Compose `process-path-consumer.patch` and
`process-path-compiler.patch`, regenerate reviewed registration and qualify the
combined pair. Unchanged private include ancestors need no promotion when they
already match. Shared BASIC/compiler build inputs and installed tools were not
modified by this packet.

The upstream implementation was read from Ruff commit
16cffe4a80bb37cfb3135fcef3717e41709593e4, shell_injection.rs; exact URL and hash
are in UPSTREAM01.json. Ruff's simple leading-character path predicate is not
copied blindly: the existing FreeBASIC fully-qualified-path policy also reports
explicit relative paths and Windows drive-relative paths. This distinction is
intentional and should be retained when reviewing the proposed S607 mapping.

The sealed PROCESS-PATH-READY01.json records the exact producer/consumer hashes,
qualification receipts, all private inputs and the inherited manifest.

<!-- end of UPSTREAM-PROCESS-PATH-HANDOFF.md -->
