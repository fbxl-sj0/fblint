# Leading loop-guard handoff

2026-10-15. Easy-worker packet is privately qualified and frozen for the
combined-tool integration owner. It is not installed and closes no inventory
row yet. Current inventory remains 590 open: 314 deferred and 276 partial.

## Policy

Pylint R3501, `consider-refactoring-into-while-condition`, becomes proposed
explicit-only informational `FBL-LOOP-024`.

The upstream extension reviews a constant-truthy WHILE whose leading IF begins
with BREAK. It also inspects leading IF chains and ELSEIF arms. This consumer
reports once per matching native loop, without constructing replacement text.

References reviewed:

- https://pylint.readthedocs.io/en/latest/user_guide/messages/refactor/consider-refactoring-into-while-condition.html
- https://github.com/pylint-dev/pylint/blob/main/pylint/extensions/consider_refactoring_into_while_condition.py

The current original checker was fetched directly from the project's raw
GitHub source when the browser's source view returned no code. No upstream
Python code was copied into the FreeBASIC consumer.

## Native proof

The consumer combines three independent facts:

1. Original loop receipts prove an unconditional DO, or a compiler-constant
   true WHILE/DO WHILE or false DO UNTIL. Both ends of a DO loop must agree;
   a terminating or unknown closing condition does not qualify. Numeric,
   floating and pointer constants use their actual native value facts.
2. Accepted ST/BLK/BEND ownership proves that the first source action is IF
   and its first THEN-arm action is EXIT. Labels, declarations, explicit
   SCOPEs and preceding work are not skipped. ELSE-only exits do not qualify.
3. The accepted native branch and resolved label prove that EXIT targets the
   closing statement of this exact loop. EXIT SUB, EXIT WHILE from an inner
   DO, and multi-level EXIT DO transfers to an outer loop stay quiet.

CONTINUE is not EXIT, even when both destination labels belong to a loop's
closing statement. The compiler's keyword identity is required explicitly;
dropping its EXIT entry must not turn a missing proof into an empty result.

Calls in guard conditions, inline/block IF, ELSE/ELSEIF bodies, multiple leading
guards, constant-false guards and unreachable statements after an EXIT are
handled as source structure, not interpreted as evidence of pure predicates.
The diagnostic asks for review of a loop-entry condition while preserving
other branch bodies, scopes, labels and cleanup. There is no automatic rewrite,
condition inversion, eager Boolean combination or claim of termination.

Facts and physical sources validate before publication. Missing consumed
evidence refuses the context atomically. Per-pass scratch is local to the
synchronous context dispatcher; no new shared cache or background work exists.
This does not replace the separate infinite-loop policy or its proof obligations.

## Frozen files and images

Paths are relative to `C:\fblint\build\leading-loop-guard-work`.
`LEADING-LOOP-GUARD-READY01.json` records the full SHA-256 hashes.

| File | SHA-256 prefix |
| --- | --- |
| `fb_linter_leading_loop_guard.bi` | `B82CDD846B05EF79` |
| `test_leading_loop_guard.bas` | `5C905100AD08CBBB` |
| `test_leading_loop_guard_edges.bas` | `2DDD0C39CEB6D22C` |
| `qualify-leading-loop-guard.py` | `3E0F41966AF36301` |
| `qualify-leading-loop-guard-edges.py` | `E315655AF5B987E7` |

Private image: `C:\fblint\fb_linter_leading_loop_guard_candidate.exe`

    3DA5DFC53C82AAF39E00C6C232DCE1C7EE79E73CCE84F8208B1F2E07775EA9DE

Unchanged producer: `fbc\bin\fbc-semantic.exe`

    B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8

B73 already supplies every required fact. No compiler source was edited and
fbc was not rebuilt. The installed pair and the previous STR-028 handoff were
preserved.

## Qualification

- `LEADING-LOOP-GUARD-QA02.json`: all 28 controls pass, 14 independently
  validated native models and eight exact baseline sites.
- `LEADING-LOOP-GUARD-EDGES01.json`: all 12 controls pass, four independently
  validated native models and six exact call/type/macro sites.
- `LEADING-LOOP-GUARD-QA02-BUILD.json`: warning-enabled O0/-exx/-mt build,
  no output/warnings, one emitted C and zero frontend/later input drift.
- `LEADING-LOOP-GUARD-READY01.json`: all 56 qualified inputs rechecked;
  zero current compiled-source/public-image drift; prior STR-028 pins unchanged;
  all three authored BASIC files pass strict installed source-only lint with
  zero errors, warnings or information findings.

The 40 CLI controls cover Linux/Win64/Win32 frontend targets, text/binary
transport, jobs 1/4, six source encodings, all four dialects, renamed variables,
physical remapping, included sites, macro expansion, default/explicit policy
and live honored/unhonored suppressions. Optional live semantic generation
works without `--require-semantic`.

Eleven damaged-evidence controls refuse atomically: loop/IF capabilities,
original loop/IF inputs, block/ending ownership, native transfer, physical
location, EXIT keyword identity, constant value and constant type. A healthy
wire rewrite validates the mutation harness before these controls.

QA01 records the initial successful 28-control snapshot before the explicit
EXIT-identity requirement and corrected loop-category retention hook. QA02 and
EDGES01 are the final-image acceptance receipts. No subject loop was executed,
no native Linux linter execution or whole-source/capacity gate is claimed, and
no unrelated broad test was run. Temporary models/backend files were cleaned
by their controllers; the private build reuses one image slot without archives.

## Owner integration gates

The builder stages exact hooks without changing canonical inputs:

1. Copy the consumer into `src/` and preserve both fixtures/controllers.
2. Include it after `fb_linter_terminating_continue_rules.bi`, where the shared
   control-flow, condition, keyword and reporting interfaces are available.
3. Dispatch `RunLeadingLoopGuardChecks` through `FblintRunContextRule` alongside
   `RunTerminatingContinueChecks`.
4. Register LOOP-024 and its explanation. Keep informational severity and the
   explicit-selection gate; do not treat this as an infinite-loop warning.
5. Add explicit LOOP-024 selection with category `loop` to both
   `SemanticContractRulesEnabled()` and `SemanticConstantRulesEnabled()`.
6. Reuse both controllers with `--image`, `--compiler` and fresh `--receipt`
   arguments against the combined and intended installed pair, without
   `--build`. Complete the normal combined/installed acceptance gates.
7. Only then adopt Pylint R3501's inventory and generator rows for LOOP-024.
   This packet grants no credit to infinite-loop or unrelated exit policies.

No shared compiler, reader, main, catalogue, version, inventory, generator or
installed image was changed by this worker. Keep these five inputs stable
through owner qualification. STR-028 remains frozen and the older MmapWriteExec
prerequisite remains parked and incomplete.

<!-- end of UPSTREAM-LEADING-LOOP-GUARD-HANDOFF.md -->
