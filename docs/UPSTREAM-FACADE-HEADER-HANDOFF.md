<!-- Project: fb-linter upstream audit
File: UPSTREAM-FACADE-HEADER-HANDOFF.md
Purpose: Hand off explicitly configured native facade-header policy.
Responsibilities: Upstream adaptation, file-visit ownership and focused acceptance.
This file intentionally does NOT install tools or close inventory rows.
-->

# Configured facade headers, 2026-10-16

Ready for dedicated-owner review and combined qualification. Eight authored
inputs are frozen in `FACADE-HEADER-READY01.json`; prior handoffs remain frozen.

Target: Ruff `RUF067`, `non-empty-init-module`, proposed configured-only warning
`FBL-INC-018`, category `inc`. Private inputs are under
`C:\fblint\build\facade-header-work`. The authoritative inventory remains590
open:314 deferred and276 partial. No row is closed by private qualification.

## Original rule and explicit native adaptation

The [original Ruff checker](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/ruff/rules/non_empty_init_module.rs)
reviews Python package initializers. Normal mode permits imports, docstrings,
special module accessors, TYPE_CHECKING blocks and dunder assignments; strict
mode permits only docstrings. Ordinary definitions are also prohibited, not
only apparently executable calls. The
[rule documentation](https://docs.astral.sh/ruff/rules/non-empty-init-module/)
describes this package-initializer policy.

FreeBASIC has no implicit Python package initializer. This adaptation assigns
an explicit facade role to configured existing files, without selecting files
by basename or treating all `.bi` files as facades. Normal mode permits their
own active includes and native USING aggregation, but diagnoses their own
native definitions/statements. Strict mode also diagnoses active includes and
USING. Both modes allow comments, inactive branches and preprocessor-only
guards, definitions, link/configuration and other directives. This last point
is a deliberate native allowance, not Python's comments/docstrings-only strict
mode. Neither mode proves purity or absence of include/preprocessor effects.
Python special accessor/dunder names have no assumed FreeBASIC export role.
There are no automatic removals, moves or include reordering.

## Semantic ownership and failure behavior

Canonical configured paths select native FILE identities. Actual SRC visit
identities, ST/STE and BLK/BEND ancestry establish the constructs introduced
by each visit. A selected file's top-level definition/control construct gets
one finding instead of a finding for every descendant. Imported files remain
separate. A facade included inside a foreign procedure still has its own
top-level content; checking only module-level blocks would silently miss it.
Separate visits are analyzed separately, while normal publication deduplicates
identical physical findings. No line parser, filename classification or source
name inference substitutes for native construct ownership.

All loaded source fingerprints are verified before publication. LOC and MR
origins supply physical UTF-16 sites, including macro expansions and logical
line remaps. Strict includes reuse native include outcomes and source-site
projection. Incomplete, stale or damaged evidence refuses atomically, with no
partial findings. Existing bounded work, file and publication limits apply;
the consumer bounds source visits and pending findings at100000.

## Integration hooks

`qualify-facade-headers.py` describes and checks the narrow private hooks:

- Add `LintOptions.FacadeHeaderPaths As String`, initially empty, and
  `StrictFacadeHeaders As Integer`, initially false.
- `--facade-header <file>` and repeated quoted INI `facade-header = "path"`
  append canonical file roles; identical canonical paths deduplicate.
  `--clear-facade-headers` clears prior config/CLI roles.
- `--[no-]strict-facade-headers` overrides INI `strict-facade-headers`.
  Relative paths use process cwd, not the config file's directory.
- Reject missing, directory, empty, NUL/multiline and over32767-byte paths;
  accept at most64 distinct files. Canonical path helpers follow reparse
  points/realpath, not basenames or hardlink inode identity. The existing
  Windows helper is ANSI; no new Unicode filename support is claimed.
- Extend value prescan, settings/help/explanation and catalogue. Include the
  consumer after `fb_linter_native_include_rules.bi`; dispatch through
  `FblintRunContextRule` after the include family.
- Retain contracts, native source/constants and include dependencies only
  when the configured rule is enabled. An empty role list leaves existing
  output and additional retention unchanged. Normal selection/ignore apply.

Existing B73 supplies every fact. No compiler/readers change is needed. The
integration owner retains shared source/catalogue/version/generator/inventory,
combined qualification, installed images and promotion.

## Focused evidence

`FACADE-HEADER-QA02.json` passes18 controls against three independently read
native models: four normal/six strict sites, own/nested/imported definitions,
macro output, active/inactive directives, Linux/Win32/Win64 frontends, live and
supplied models, binary/text parity, jobs, empty/clear/ignore/no-semantic and
unchanged fix bytes. Four damaged SRC/BEND/LOC/dependency contracts refuse
atomically. The binary case is not counted as an independently read model.

`FACADE-HEADER-EDGES03.json` passes28 controls against five independently read
models: foreign caller procedures, repeated visits, strict aggregation,
CPP-only/inactive allowances, physical remapping/UTF-16 coordinates, same-name
wrong files, canonical junction identity, two actual roots at jobs1/4,
config/CLI overrides and clearing, deduplication, live header suppression,
help/settings/explanation, invalid paths and the64/65-role limit. A stale
loaded header refuses atomically. All79 generated files are source-linted;
only the specifically reviewed Unicode-fixture warning remains.

The final total is46 controls, eight independent native models and five atomic
refusals. All491 qualification/current-source pins reverify, including the480
canonical linter build inputs. The five authored FreeBASIC files lint with
zero errors/warnings/info. Compiler B73CDB58 and installed linter BD09C9B7 are
unchanged. Full identities and final receipt hashes are in the ready manifest.

`FACADE-HEADER-QA01-BUILD.json` records the sole private O0/multithreaded build:
zero warnings, zero frontend drift and zero later drift. Its480 canonical
linter source inputs are pinned, not whole-tree linted. Candidate:
`CFA44A85E14FFF59C15E961AB2DFFA41B845D133AD1A15F8D4ABFBBF6D2116E2`.
Consumer:
`2D94B74972668E290FB6EC43B1263AD215E448D02B6F9897679E7524E57C78EA`.

QA01 stopped on an ambiguous independent annotation: the token Namespace
also appeared inside the fixture identifier OwnNamespace. The fixture was
renamed, not the implementation rebuilt. EDGES01 passed its first12 controls
then exposed a controller invocation error: `--no-config` intentionally disables
the explicitly selected config. The final controller removes that flag for
config cases, using the same executable. Failed receipts remain and are not counted as
passing gates.

EDGES02 completes27 controls, then stops because the generated-source lint
gate expected zero warnings. Its supplementary Unicode coordinate fixture
correctly receives FBL004 encoding-portability advice. EDGES03 explicitly
accepts only that one warning on the exact fixture/line; all other findings
still fail the gate. This is intentional UTF-8 test content, not a suppressed
product defect or a claim that encoding portability is irrelevant. The five
persistent authored FreeBASIC files are checked separately with zero findings.

No compiler edit/build, shared source mutation, installation, subject execution
or unrelated broad suite is part of this packet. Owner action after the final
freeze: review the explicit facade policy, adopt narrow hooks, qualify the
actual combined and installed tools, then update the exact Ruff/RUF067 CSV row
and durable generator override. Route owner-owned copies of these focused
controllers to the combined image; preserve frozen originals.

All owned temporary build/model/source directories are removed. The small
authored work directory and one candidate slot remain; there are no generated
C/assembly/object/model/temporary files in that directory.

<!-- end of UPSTREAM-FACADE-HEADER-HANDOFF.md -->
