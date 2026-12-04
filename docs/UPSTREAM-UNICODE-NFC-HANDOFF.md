<!-- Project: fb-linter upstream audit
File: UPSTREAM-UNICODE-NFC-HANDOFF.md
Purpose: Hand off native literal-source NFC policy and reusable normalization support.
Responsibilities: Original predicate, versioned Unicode data and focused acceptance.
This file intentionally does NOT install tools or close inventory rows.
-->

# Unicode literal source normalization, 2026-10-16

Ready for dedicated-owner review and combined qualification: Clippy
`unicode_not_nfc`, proposed explicit-only warning
`FBL-STR-032`, category `string`. The work is under
`C:\fblint\build\unicode-nfc-work`. `UNICODE-NFC-READY01.json` is the final
freeze marker; no private result changes an inventory disposition. Dedicated
integration owns shared adoption, combined/installed acceptance and promotion.
The authoritative inventory remains590 open:314 deferred and276 partial.
All39 final focused controls pass across22 independently read native models.
The ready marker freezes18 private inputs and candidate2EB37BDC;499 pinned
inputs, including480 canonical linter sources, reverify with zero drift.

## Original rule and native interpretation

The retained original `unicode.rs`, Clippy Git blob
`84ddef3298a6cc21755dd9c258ab13f93d1d0eb5`, is available through the
[immutable Git blob endpoint](https://api.github.com/repos/rust-lang/rust-clippy/git/blobs/84ddef3298a6cc21755dd9c258ab13f93d1d0eb5).
Its `check_str` examines the local literal's source snippet, not the cooked
runtime value. ASCII-only spellings exit before normalization. The original
NFC diagnostic is suppressed when the separate non-ASCII literal policy is
enabled. These details are deliberate parts of this adaptation.

For example, a visibly decomposed e plus combining acute inside a written
literal is reviewed. FreeBASIC `!"e\u0301"` is ASCII spelling and is not
diagnosed, even if its cooked value is decomposed Unicode. Compatibility
characters such as the fi ligature are not folded by NFC. Named-constant uses,
comments, inactive text and computed strings are not invented literal inputs.
The actual defining literal of a named constant can qualify.

The consumer uses counted `ParsedLiteralInput` identities, complete native
lexer receipts and fresh compiler-owned physical source ranges. It does not
scan all quotes or normalize a constant pool. Plain, escaped and no-escape
tokens, doubled quotes, adjacency, String/WString/UString contexts and original
literal inputs preserved through folding are covered. Raw QB DATA operands
are not ordinary parsed literal expressions and are not claimed as such.

Existing quote-policy helpers validate ownership, token form and physical
sites. The source snippet is decoded from the actual file encoding before
normalization. UTF-8, UTF-16LE/BE and UTF-32LE/BE produce the same policy result;
physical columns remain UTF-16 positions. `#line` cannot move the diagnostic to
a fictitious logical file.

For a local macro, the native MI invocation range supplies the source snippet;
its name supplies the reporting anchor. Visible decomposed arguments qualify,
and repeated generated literals deduplicate at that invocation. An ASCII-only
invocation of a hidden Unicode replacement stays quiet. The consumer never
extends a name range by searching for parentheses or substitutes expansion
text for the original invocation. Missing invocation spans refuse atomically.

An opaque legacy byte with no verified Unicode source range is not a successful
NFC check. The qualified native fixture produces an atomic operational refusal,
with no partial diagnostics. Where an otherwise verified slice contains an
opaque byte, the decoder also avoids inventing a codepage or partially
normalizing that slice. This is a versioned Unicode source-spelling policy,
not a claim that every byte string, target conversion or external input is NFC.

Selecting `FBL-STR-019` together with this rule preserves the upstream
non-ASCII-policy precedence. No automatic rewrite is offered: normalization can
intentionally change binary comparison, protocol, test-vector or file data.

## Reusable pure FreeBASIC NFC engine

`fb_linter_unicode_nfc.bi` takes distinct zero-based Unicode-scalar input and
output arrays plus an explicit remaining-work budget. It performs full
canonical decomposition, stable canonical combining-class ordering and blocked
canonical composition, including algorithmic Hangul. It excludes compatibility
decompositions and all full-composition exclusions. Output is scratch until the
function succeeds; a caller must not consume partial output on failure.

The generated immutable table has2081 fully expanded canonical mappings,
403 combining-class ranges and961 allowed composition pairs. Recursive
decomposition is expanded and cycle-checked by the generator, with maximum
expansion4 verified from the pinned data. Runtime lookup is bounded binary
search. Pathological combining runs spend the caller's finite work budget;
allocation sizes, array counts, scalar range and surrogate exclusions are
checked. One call owns all mutable scratch; there is no locale, OS service,
host Python Unicode database, lazy shared state or new runtime dependency.

The engine is intentionally separate from literal policy and can support
other source or semantic consumers. Callers still own encoding/domain policy,
failure publication and whether normalization is appropriate at all. It does
not alter FreeBASIC's compiler or String/WString/UString behavior.

Official pinned Unicode17 sources and their license are retained:

- [UnicodeData.txt](https://www.unicode.org/Public/17.0.0/ucd/UnicodeData.txt)
- [DerivedNormalizationProps.txt](https://www.unicode.org/Public/17.0.0/ucd/DerivedNormalizationProps.txt)
- [NormalizationTest.txt](https://www.unicode.org/Public/17.0.0/ucd/NormalizationTest.txt)

`reference-inputs.json` records exact URLs, sizes and SHA-256 identities.
`UNICODE-LICENSE.txt` covers Unicode data; `CLIPPY-LICENSE-MIT.txt` accompanies
the retained original checker. The generator's disposable regeneration is
byte-identical to the compiled tables. Unicode17 is explicit, not a claim of
support for unpinned future Unicode versions.

## Focused qualification

The final receipts, not earlier attempts, supply acceptance:

- `UNICODE-NFC-ENGINE01`: actual native execution of all20,034 conformance rows
  and100,170 NFC identities; every1,112,064 valid Unicode scalar checked against
  the independently read official NFC quick-check property;1120 non-NFC
  singleton cases;2054 invalid-input and boundary assertions. Table regeneration
  reproduces bytes without a host normalization oracle.
- `UNICODE-NFC-QA03`: fourteen final controls and three independently read full
  native models. Twelve exact source sites match on Linux/Win32/Win64, live and
  bundled input, binary transport and jobs4. Ignoring the rule, disabled
  semantics and unchanged `--fix` bytes pass. Healthy raw-wire roundtrip and
  four missing/damaged native-input refusals pass.
- `UNICODE-NFC-BOUNDARIES03`: local macro spelling/deduplication, missing macro
  invocation refusal, adjacency/doubled quotes/leading marks, includes, empty
  active-literal coverage, remapped physical Unicode columns, four dialects,
  DOS source handling, five Unicode source encodings, opaque-byte refusal,
  narrow suppression, ASCII-policy precedence, actual two-root jobs1/jobs4
  finding-object/order parity, stale source refusal and executed native
  normalization-sensitive comparison assertions.

Five persistent authored/generated FreeBASIC inputs are source-linted. The
main spelling fixture intentionally retains one `FBL004` encoding warning;
the four other files are clean. Boundary fixtures permit only reviewed
`FBL004` warnings for deliberate unmarked Unicode/legacy-byte spellings.

There were two bounded private linter builds in one fixed image slot. The first
passed the main controls but its macro range selected only the name; the second
uses the already available complete invocation range. No compiler build was
needed. QA01 stopped before building on an incorrect annotation-count assertion.
BOUNDARIES01 exposed the real macro-range bug; BOUNDARIES02 correctly refused
the opaque-byte fixture instead of the controller's original expected clean
result. BOUNDARIES03 records that native fact boundary explicitly. Earlier
passes are not double-counted as final controls.

## Adoption and bounded storage

Adopt the immutable table, normalization engine and rule module.
`qualify-unicode-nfc.py` supplies narrow include/dispatch, catalogue/explanation
and explicit semantic-retention hooks. Existing source readers and compiler
facts suffice. Default unselected behavior, compiler/RTL behavior and installed
images are unchanged. Keep the original licenses with retained data/reference
source, and qualify the actual combined and installed pair before updating the
exact inventory row and generator override.

The final ready receipt pins the candidate, private inputs, accepted receipts,
current shared sources and public tools. All generated C/assembly/objects,
models and test executables belong to disposable scratch; only one private
linter candidate is retained. No archives, new audit tree or broad source scan
is required. This packet is not whole-source, native Unix runtime, installed
tool or inventory-closure proof.

<!-- end of UPSTREAM-UNICODE-NFC-HANDOFF.md -->
