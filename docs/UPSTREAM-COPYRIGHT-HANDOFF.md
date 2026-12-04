# CPY001 decoded source-notice handoff

Project: fb-linter upstream audit
File: UPSTREAM-COPYRIGHT-HANDOFF.md
Purpose: Complete native configurable copyright-notice analysis.
Responsibilities: Original policy, encoding/configuration semantics and bounded acceptance.
This file intentionally does not infer licensing or authorize installation.

## Completed behavior

Retain explicitly selected `FBL-DOC-COPY-001`, category `documentation` and
warning severity. This is a source-text repository policy, not a compiler
semantic proposition or a claim that a project has a particular license.
It does not need a compiler, sidecar or executable-program test.

The original checker, settings and inline tests are pinned in
`build/copyright-work/original-checkers.json`. The native implementation now
uses the same core propositions: minimum decoded UTF-8 byte size; the first
4096 decoded bytes, floored to a complete scalar; the first matching notice;
and a case-sensitive author prefix immediately after Unicode whitespace.
It does not search later notices to excuse the wrong author on the first one.
The policy remains raw text, not comment-only or active-code-only recognition.

The old implementation skipped UTF-16/UTF-32, truncated raw bytes, used
locale-dependent ASCII approximations for default Unicode classes, treated an
explicit empty regex as the unconfigured default, and failed to match custom
empty-subject anchors. These gaps are fixed. UTF-8 BOM, UTF-16 LE/BE and UTF-32
LE/BE metadata is excluded from the decoded view. Malformed declared encodings
fail analysis rather than being treated as absent or satisfied notices.
Undeclared legacy bytes retain the existing opaque-byte behavior; no code page
is guessed.

The default notice grammar is implemented exactly, with existing bounded UTF-8,
Unicode White_Space and Unicode Nd helpers. This includes the original greedy
year/range behavior and exactly one whitespace scalar after a comma. Existing
native custom patterns continue to use TRE POSIX ERE and the leading `(?i)`
convention, not Rust-regex syntax or Ruff configuration discovery. A configured
empty regex is distinguished from no configured regex by an explicit presence
flag. Invalid/NUL/oversized or unsupported patterns fail configuration, and
matching failures are operational errors rather than clean lint. Pattern input
has a 65536-byte ceiling; the existing TRE engine can impose tighter syntax or
complexity limits. Common bounded regex matching is reused.

`--show-settings` now includes the effective pattern/default distinction,
author and minimum size. Strict/style profiles do not silently require this
policy. Ignore, line suppression, stdin and no-rewrite behavior are qualified.
The shared repair framework still refuses wide-source `--fix`; the copyright
diagnostic remains correct and the bytes remain unchanged. That existing repair
limit is not hidden or altered by this packet.

## Original implementation and Unicode boundary

An independently built Rust reference executes the pinned original default
regex, byte-window floor, minimum size and author predicate. It uses cached
regex1.12.3 with regex-syntax0.8.11 and Unicode16 tables; it is not a full Ruff
build. Native helpers deliberately use current Unicode17 tables. The tested
U+11DE0/U+11DE9 endpoints of the new decimal block differ for that stated data
version reason. They are not counted as original-engine parity. All 38 ordinary
default-policy parity cases agree with the actual Rust reference.

The independent official Unicode17 decimal-property receipt retains URL,
original SHA-256, ranges and original line numbers. A 320-subject range-boundary
and whitespace matrix agrees with those properties under jobs1/4, with exact
finding-object parity. The reference binary, Cargo manifest/lock, source and
dependency MIT notices are retained. Its 35,143,292-byte cargo scratch directory
was removed after the one offline build; no Ruff tree or cargo target archive
was copied into the project.

## Integration

Private module `fb_linter_copyright_policy.bi`:
`E36DFA77E0795B23AAED94CC5766D08EEC2B9FCA37F56AA6A395D092A6767AC4`.

Private candidate `fb_linter_copyright_candidate.exe`:
`66572A9059F5EFEEFF78FE1024636EA3FA1B999ED8726D5FA09A732EB94D48F9`.

`prepare-copyright.py` is the exact mechanical staging recipe:

- Replace the old main-file `CheckCopyrightNotice` body with the module after
  the existing Unicode/Todo/source-line helpers are defined.
- Add configured-pattern presence to options and reset it explicitly. Set it
  when that configuration key is supplied, including an empty value.
- Add decoded copyright byte length/error fields to the private source-cache
  record and prepare the bounded window when this selected policy needs it.
- Preserve native custom-regex validation while accepting valid empty patterns,
  rejecting NUL/oversized input and exposing effective copyright settings.

There is no new rule, compiler fact, compiler/reader/schema change or FBC build.
Adjust the module's private include path during canonical adoption and update
the existing rule explanation/rationale. Do not claim Rust configuration
drop-in compatibility. No notice insertion or source rewriting is offered.

## Accepted evidence and baseline scope

`COPYRIGHT-READY01.json` indexes 82 passing focused controls, 38 actual Rust
parity cases, the 320-subject two-worker property matrix, eight expected
configuration/analysis refusals and four separately recorded inherited wide
repair refusals. QA03 covers 43 controls, EDGES03 covers31, CLI03 covers6,
and the final freeze adds two retained-source controls. All three authored
FreeBASIC inputs lint with zero errors, warnings and information findings.
Two small source/config/diagnostic triples retain a present UTF-8 notice and
a missing UTF-32 BE notice. There are no semantic-model receipts because this
policy does not require semantic facts.

The sole warning-clean consumer build has zero source-read and post-build
drift. Final freeze rechecks492 unchanged pins. The build consumed480 canonical
inputs;479 still match the working tree. One unrelated object-initialization
module changed afterward as part of the integration owner's documented .244
compiler-gate repair. READY records its compiled and observed newer hashes and
the owning thread. Every copyright control is `--no-semantic`, and that pass
exits with semantic analysis disabled. The private copyright image remains
immutable and qualified; this is explicitly not current combined-source
qualification. The owner's newer module was neither reverted nor overwritten,
and an unrelated semantic change did not trigger another linter/FBC build.

Earlier failed receipts retain oracle-fixture CRLF translation, unsupported
file-wide suppression syntax, inherited wide repair behavior, exact error-text
and TRE-limit harness corrections. None is counted as final acceptance. The
only authored source advisory was resolved by declaring the present fixture's
UTF-8 encoding with a BOM. No fixture warning was broadly suppressed.

All accepted `build/copyright-work` inputs are frozen. No shared source or
installed executable was changed by this worker. Temporary C/ASM and cargo
artifacts were removed; only the fixed consumer/reference images and small
retained policy inputs remain. No unrelated broad scan, current whole-source
acceptance or native Unix execution is claimed.

The authoritative inventory remains590 open:314 deferred and276 partial.
The dedicated integration owner must merge the minimal policy seams and qualify
the actual combined/installed tool before the exact CPY001 inventory/generator
credit. This packet receives zero closure credit until that acceptance.

<!-- end of UPSTREAM-COPYRIGHT-HANDOFF.md -->
