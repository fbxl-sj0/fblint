<!-- Project: fb-linter upstream audit
File: UPSTREAM-EXTENSION-CASE-HANDOFF.md
Purpose: Hand off compiler-backed extension-like suffix comparison policy.
Responsibilities: Upstream predicate, native domains, Unicode data and acceptance.
This file intentionally does NOT install tools or close inventory rows.
-->

# Case-sensitive extension comparisons, 2026-10-16

Ready for dedicated-owner review and combined qualification: Clippy
`case_sensitive_file_extension_comparisons`, proposed explicit-only warning
`FBL-STR-031`, category `string`. `EXTENSION-CASE-READY01.json` freezes13
authored/data/controller inputs under `C:\fblint\build\extension-case-work`.
The optional original fact probe is not a build input. The authoritative
inventory remains590 open:314 deferred and276 partial. This private handoff
closes no row.

## Original rule and native adaptation

The [original Clippy checker](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/methods/case_sensitive_file_extension_comparisons.rs),
Git blob `228baf6478c65c951a2887013b80e496c1caef0b`, checks builtin str
ends-with calls with a directly written extension-like literal. Its receiver
does not need path provenance. The earlier inventory rationale's missing-path
premise therefore does not justify leaving the rule unimplemented.

The predicate requires2..6 UTF-8 bytes, a leading ASCII dot, and subsequent
characters that are uniformly Unicode uppercase or lowercase, with ASCII
digits also allowed. A digits-only suffix is excluded. Selected case-changing
operations on the immediate receiver are excluded. This is a pedantic,
possibly-incorrect advisory, not proof that any input is a filename or that
case-insensitivity is correct for a filesystem or protocol.

FreeBASIC's native counterpart is builtin Right(input,count) equality or
inequality, in either operand order, where the actual selected count equals
the effective literal's suffix length. String uses byte lengths, WString uses
target wchar units, and UString uses Unicode scalars. A known coerced runtime
count is used, not an unconverted source integer or a parsed spelling. This
preserves folded counts such as Len(literal) and arithmetic while excluding
mismatched, negative, zero and unknown counts. Other relations are different
policies.

Only accepted original literal identities qualify. Parentheses and original
snapshots do not turn named constants, concatenations or explicit WStr
construction into literal syntax. Escapes use compiler-decoded values; the
consumer does not recreate BASIC's escape parser. Wide literals use the
compiler's actual target prefixes, preserving UTF-16 pairs, UTF-32 scalars,
DOS truncation and termination. Non-ASCII locale-dependent conversion and
invalid UTF-8 byte patterns remain unknown, not guessed as text.

The selected runtime identities/signatures for Right are verified, including
their source-value versus ABI pointer return bridge. A user namespace function
called Right does not qualify. The original-source receiver's explicit native
LCase/UCase calls are recognized, including ASCII/default and UString modes;
a fold buried inside concatenation is not treated as folding the whole
receiver. This mirrors the upstream exclusion, not a guarantee that every
native locale/mode normalizes every Unicode suffix. There is no automatic
rewrite, allocation/purity claim, pathname extraction or evaluation reordering.

## Reusable Unicode property table

`fb_linter_unicode_case_properties.bi` supplies locale-independent Unicode17
Uppercase/Lowercase classification through bounded binary searches. It uses
the actual derived properties, including non-letter categories, rather than
ASCII tests, host locale, or the approximation that a character changes under
case conversion. The generated table has660 uppercase and677 lowercase ranges,
covering2006 and2595 codepoints respectively.

The pinned source is the official
[Unicode17 DerivedCoreProperties](https://www.unicode.org/Public/17.0.0/ucd/DerivedCoreProperties.txt),
SHA-256 `24C7FED1195C482FAAEFD5C1E7EB821C5EE1FB6DE07ECDBAA64B56A99DA22C08`.
Its1,134,783-byte source and Unicode License V3 are retained. The generator
does not use Python's host Unicode database. Regeneration into disposable
scratch reproduces the compiled table byte-for-byte. No shared compiler or
runtime table is edited and no new external runtime library is required.

## Integration hooks and failure behavior

Adopt the generated property helper and `fb_linter_extension_case.bi`.
`qualify-extension-case.py` checks the narrow hooks: include/dispatch after the
ASCII comparison family, catalogue ID/explanation, and contract/native source
retention when explicitly selected. With no selection, existing default
behavior and extra retention are unchanged. Common reader, version, inventory,
generator and installed tools remain integration-owner controlled.

The consumer uses accepted original EX operands, exact runtime applications,
formal-selected arguments, independent literal-input closure and fresh source
revisions. Original LOC/MR bindings provide physical sites; comments, inactive
text, source names and apparent filename suffixes do not substitute for facts.
Missing consumed facts, source sites, stale source or exhausted work budgets
refuse atomically rather than publishing partial advice. Existing source,
call-node, literal-unit and publication bounds apply. B73 supplies all facts;
there is no compiler change or compiler rebuild for this packet.

## Focused qualification

All32 final controls pass against15 independently read native models:

- `EXTENSION-CASE-QA01.json`:14 controls/three models, four exact main sites.
  String/WString/UString, reversed inequality, explicit normalization, literal
  provenance and length/case/digit exclusions pass. Linux/Win32/Win64 frontends,
  binary/text, live/supplied models, jobs, ignore/no-semantic and unchanged fix
  bytes pass. Four damaged literal/argument/operand/site contracts refuse
  atomically. Binary is not counted as an independently read text model.
- `EXTENSION-CASE-BOUNDARIES02.json`:12 controls/ten models. Fourteen Unicode
  sites pass in Linux/Win32/Win64; six DOS sites preserve byte-sized WString
  truncation. Greek, Deseret supplementary scalars, Roman numeral and Georgian
  case properties, mixed case, invalid UTF-8, NUL, marks, byte limits and
  different native counts are distinguished. Five source/grouping/count/macro
  sites pass with user Right/named-constant/concatenation exclusions. Live
  suppression, all four dialects and UTF-16LE/UTF-32BE source transport pass.
- `EXTENSION-CASE-FINAL02.json`:six controls/two models. Real Win64 execution
  checks six case-sensitive/case-normalized String/WString/UString assertions
  and prints `EXTENSION_RUNTIME_OK`. A separate executable checks the property
  function across all1,114,112 Unicode codepoint slots, including non-scalar
  surrogates, plus two out-of-range values, agreeing exactly with the published
  property ranges. Actual two-root jobs1/4 publication objects/order, stale
  source refusal, physical remapping and a supplementary-character coordinate
  comment pass. Generated-source lint has only the reviewed FBL004 warning
  on that intentionally Unicode comment; all other findings are rejected.
- `EXTENSION-CASE-QA01-BUILD.json`:the sole private O0/multithreaded build is
  warning-clean with zero frontend/later/current source drift. The freeze
  rechecks497 pins, including all480 canonical linter build inputs. All six
  persistent authored/generated FB files lint with zero errors/warnings/info.
  This is focused proof, not a whole-source or native Unix runtime claim.

Final candidate:
`42A89AD857152CFACE056DDA061F780D9F2BB4766478FDA6B9ADB3EA2F7A9E8D`.
Full source/tool/receipt hashes are in the ready manifest. Public B73CDB58
compiler and BD09C9B7 linter remain unchanged.

BOUNDARIES01 passes its first eight controls, then stops because the QB fixture
used Right rather than its required Right$ spelling. BOUNDARIES02 repairs only
the fixture and adds the explicit DOS boundary, on the same executable.
FINAL01 passes; FINAL02 extends generated-source lint to both temporary copied
roots as well. Earlier receipts are retained, not counted twice. No product
rebuild followed these test changes.

## Owner action and resources

Review the explicit native suffix adaptation and Unicode data/license, adopt
the narrow helper/consumer/hooks, qualify the actual combined and installed
pair with owner-owned copies of these controllers, then update the exact
Clippy row and durable generator override. Do not retain the outdated path-
provenance rationale. The frozen controllers currently select their private
image; preserve them when routing an owner copy to the combined tool.

Temporary compiler/backend/model/runtime directories are removed. Only the
small authored/data work directory and one consumer slot remain. No compiler,
shared source/object/RTL/reader/main/catalogue/version/inventory, installed
image or earlier qualified handoff changed. No unrelated broad tests ran.

<!-- end of UPSTREAM-EXTENSION-CASE-HANDOFF.md -->
