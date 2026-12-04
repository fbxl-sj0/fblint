<!-- Project: fb-linter upstream audit
File: UPSTREAM-REQUIRED-HEADER-HANDOFF.md
Purpose: Hand off the configured compiler-backed required-header policy.
Responsibilities: Native matching semantics, focused evidence and integration hooks.
This file intentionally does NOT install tools or close inventory rows.
-->

# Configured required headers, 2026-10-15

Ready for dedicated-owner review and combined qualification: Ruff `I002`,
`missing-required-import`, proposed configured-only warning `FBL-INC-017`,
category `inc`. Four qualified authored inputs under
`C:\fblint\build\required-header-work` are frozen in
`REQUIRED-HEADER-READY01.json`. The optional initial probe is not a build input.
The authoritative inventory remains590 open:314 deferred and276 partial.
This private handoff closes no row.

## Original predicate and native policy

The [original Ruff checker](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/isort/rules/add_required_imports.rs)
enforces configured Python imports, matching direct top-level import forms,
module/name/alias and relative levels. It skips semantically empty modules and
has Python-specific stub/future-import handling and insertion fixes.

The FreeBASIC adaptation is deliberately a loaded-dependency policy, not a
literal Python import-syntax port. A requirement is satisfied by its canonical
host path in the compiler's complete opened-file set. Direct, transitive and
command-line preincludes count. Inactive or commented directives do not.
Nested textual includes count if actually opened; this does not establish
global symbol visibility. No include is inserted, reordered or removed.
The integration owner should review this explicit adaptation before inventory
credit. It resolves the current I002 deferral's unspecified matching policy,
without pretending that textual includes behave like Python imports.

The consumer checks source freshness before deciding whether a unit is empty.
Units with no native statements, source definitions, macro definitions or
include events are skipped. A macro-only or constant-only source is not treated
as a comment-only file. Link/configuration-only directives, such as a lone
`#inclib`, do not constitute a source module for this policy. This boundary is
explicitly exercised; it is not a claim that such directives have no effects.

An empty requirement list disables the consumer and its additional fact
retention. Configuring requirements enables it without an additional explicit
selector; normal selection and ignore still apply. No existing default output
is changed when the option is unused.

## Configuration and integration hooks

The private build controller describes and checks every narrow hook:

- Add `LintOptions.RequiredIncludePaths As String`, initialized empty.
- `--required-include <file>` appends a requirement. Repeated identical
  canonical paths are deduplicated. `--clear-required-includes` clears the
  earlier configuration/CLI list, allowing explicit replacement.
- Repeated quoted INI `required-include = "path"` entries append. CLI follows
  config, as in the existing parser. There is no comma/semicolon list syntax;
  these characters remain valid filename characters.
- Relative paths use the process working directory, just like compiler
  include-directory options, not the configuration file's directory.
- Reject empty, missing, directory, NUL or multiline paths and paths exceeding
  32767 bytes. At most64 distinct canonical files can be configured.
- Extend option-value prescan, settings, help, explanation and catalogue.
  Include the consumer after `fb_linter_native_include_rules.bi` and dispatch
  through `FblintRunContextRule` after the existing include family.
- Retain contracts, constants/source observations and opened dependencies
  when this configured rule is enabled. No reader or producer change is needed.

Existing canonical-path helpers follow Windows reparse points or POSIX
`realpath`, before comparing names. The Windows helper is ANSI; Unicode
filename support is not newly claimed. The identity is canonical path, not
basename, content equality or hardlink inode identity. OS handles are closed
by the reused helper. Opened dependencies are canonicalized once per root.
Existing dependency/work/key budgets and atomic publication prevent partial
advice if evidence, freshness or resource checks fail. Advice is attached to
the physical root at line1/column1 and honors its normal suppression policy.

## Focused qualification

All59 final controls pass against21 independently validated native models:

- `REQUIRED-HEADER-QA02.json`:44 controls,19 models. Missing/direct/transitive/
  inactive/once/preinclude cases, semantic-empty/macro/constant/link-only
  boundaries, text/binary transport, Linux and Windows32/64 frontends, all
  four dialects, UTF-16, jobs, live models, selection/ignore, suppression and
  fix-without-edit pass. Same-basename wrong files remain missing; canonical
  relative spellings match. Repeated config/CLI entries, punctuation-bearing
  filenames, clear/replacement, help/settings/explanation and invalid paths
  pass. Four damaged dependency/file/module/completeness contracts refuse
  atomically. The binary case is not counted as an independently read model.
- `REQUIRED-HEADER-EDGES02.json`:15 controls, two models. Exactly64 requirements
  are accepted;65 and empty CLI/config paths fail. Two actual roots retain
  identical finding objects/order at jobs1/4. Configured default selection,
  loaded/configured junction aliases, physical root advice under `#line`, a
  command-line-only preinclude with no source include, selected conditional
  loading and a stale loaded-header atomic refusal pass.
- `REQUIRED-HEADER-QA01-BUILD.json`:the one O0/multithreaded candidate build has
  zero warnings, zero source-read drift and zero later drift. The final freeze
  rechecks530 pins, including all480 canonical compiler inputs to that linter
  build. These are linter build inputs, not a whole compiler-source lint claim.
  Strict source-only lint of the authored consumer has zero errors/warnings/info.

QA01 stops on a test-controller KeyError after passing semantic controls:
source-only summaries omit the semantic operational-error counter. QA02 uses
the same executable and correct optional-counter handling. EDGES01 stops at
Windows error1314 when attempting a privileged file symlink. EDGES02 uses an
owned directory junction without elevation; both ends remain in disposable
scratch. These failed receipts are preserved, not counted as passing gates.

Candidate:
`5C38A7985A761F2949B96C2EE24F090BF3B4585A751A8BBBA4EB3F79F6980E80`.
Consumer:
`91405EB43CE6D86FA898FE9FB9E329FFAA987FC61435C34E59D52019ECF930CE`.
Producer remainsB73CDB58; installed linter remainsBD09C9B7. Full hashes and
final receipt hashes are in the ready manifest. No compiler edit/rebuild,
shared source/catalogue/version/generator/inventory mutation, installation,
subject execution or unrelated broad matrix was performed. Temporary build
and test scratch is removed; only the small authored work directory and one
candidate slot remain.

## Owner action

Review the loaded-dependency adaptation, adopt the narrow hooks from
`qualify-required-headers.py`, qualify the actual combined/installed pair with
both focused controllers, and only then update the exact Ruff/I002 CSV row
and durable generator override. The controllers currently use the pinned
private candidate slot; route their image constant to the owner's combined
candidate in an owner-owned copy. Preserve these frozen originals. Do not
rerun unrelated whole-source tests to qualify this one dependency policy.

<!-- end of UPSTREAM-REQUIRED-HEADER-HANDOFF.md -->
