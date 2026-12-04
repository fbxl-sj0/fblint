<!--
Project: fb-linter documentation policies
File: UPSTREAM-DOC-PARAGRAPH-HANDOFF.md
Purpose: Hand off native documentation punctuation and its Markdown dependency.
Responsibilities: Ownership, grammar, measured qualification and exact adoption.
This file intentionally does NOT install tools or award inventory credit.
-->

# Documentation paragraph punctuation, 2026-11-08

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562.
Private root: C:/fblint/build/doc-paragraph-punctuation-work.
Parent: same-item append READY A8C801EB0979582196048DE29D8C9C458A902DE7A0174E50D41B2ECAD4D2FC3F.

New explicit analyzer FBL-DOC-031 implements the native counterpart of Clippy
doc_paragraphs_missing_punctuation. It checks paragraphs in comments owned by
compiler-selected declarations, including public/private procedures, types,
fields, enums, enumerators, constants and globals. Native declaration and
identifier facts determine the subjects and effective source ownership.
Container statement ranges do not turn their body comments into container
documentation. Local implementation declarations remain outside that API
convention. Standalone documentation uses explicit adjacent apostrophe or
exclamation markers, including namespace and file documentation. Unattached
ordinary comments, addresses and command-looking examples are not inferred
to be documentation.

Accepted line/block comment observations, original declaration identities and
mapped ranges provide the source boundaries. Content is decoded from fresh
source bytes, with native comment margins and block indentation removed.
Doxygen/Sphinx parameter and return descriptions are separate paragraphs;
type/version/author/reference fields are metadata. Native code/verbatim/UML
examples remain literal. Actual Markdown code/HTML/table/footnote regions are
identified before tag normalization, so sample commands stay sample content.
Marked file/page/group documentation can contain prose after its metadata.

A pinned cmark-gfm C library supplies CommonMark structure, GFM tables,
strikethrough and footnotes. The rule excludes headings, lists, code, tables,
footnote definitions and HTML, handles images/linked images and list/code
introductions, and checks Unicode text endings. Period, question mark,
exclamation mark, ellipsis and introductory colon are terminal marks.
Punctuation inside closing quotation marks or parentheses is accepted;
trailing pictographs do not hide a preceding terminal mark. Code and link
endings require sentence punctuation outside their markup. Character entities
are evaluated as rendered text. This intentionally avoids treating closing
Markdown syntax as visible prose. No source repair is offered.

The native C ABI uses two fixed 32-bit coordinates and native size_t lengths.
Inputs are limited to256KiB per group, work to2million native visits/scalars,
and results to4096 per batch. The BASIC provider also bounds scratch/work and
verifies source twice. Physical UTF-16 columns come from compiler-mapped
source cursors, including wide encodings and #Line0. Reports are staged and
publication admitted atomically. Parse, capacity, source and ownership errors
publish no partial result. Parser/tree/iterator allocations are per call and
released; extension descriptors are bounded process-lifetime state. Calls are
serial within each separate linter worker process.

The shared documentation header helper formerly rejected every newer property
under procedure-header-. The compiler now emits written-overload metadata for
another consumer. This packet validates only the three parameter/receiver
record families that belong to that helper, retaining their count, ordinal,
owner, module and duplicate checks. A same-model neighbor test measures the
old operational failure and the restored DOC021 finding; damaged own fields
still refuse. Auto export now requests identifier hints for DOC031 through
the existing fact-request selector. Compiler/wire/reader changes are zero;
the frozen producer already supplies the required information.

Consumer: D353C3E6581DB90A387F224051B6B91D88BBB1ABEE1439D17BBB91773ACE7B39.
Producer: C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF, unchanged.
Build: 109.579s, runtime checks enabled, graph841/includes899,
zero compiler diagnostics and zero source drift. Defaults and existing engine
ownership are preserved; this policy is explicitly selected.

All 77 focused checks pass:

- 42 actual native parser/ABI/boundary checks based on the original upstream
 examples, with checked image output and table/code source ranges.
- Three target checks on Win64/Win32/Linux each match 28 exact physical sites,
 covering declaration families, structured descriptions, markup, Unicode,
 ordinary-comment negatives, inactive declarations and physical remapping.
- 12 unavailable/damaged controls return operational error 2 and zero findings.
- 15 workflow checks cover fresh auto export, workers, ignore, real suppression
 and its unsuppressed control, stale source, BOM encodings, binary/GAS64
 bundles, and shared-header jobs1/2 deduplication. Four CLI operations verify
 registry, explanation and no-semantic/fix usage refusals.
- Four neighbor checks restore the DOC021 header case and preserve all 24
 same-item append findings byte-for-byte.
- Exact adoption replay and strict installed lint cover 22 BASIC
 modules/fixtures: errors0, warnings22, new
 production advice0. Inherited main/catalog warnings are compared with all
 relevant preimages. The15 fixture warnings are14 intentional blank-comment
 margins and one explicit Unicode source test; no production advice is new.

Adopt DOC-PARAGRAPH-ADOPTION-LINT01.json and
doc-paragraph-consumer-adoption.patch for the ten logical BASIC edits in12
physical overlays. NATIVE-ADOPTION01.json separately lists166
native assets with exact target paths and hashes. These include the unchanged
vendor sources/license, the C policy bridge, the SDK build recipe, a rebased
canonical source manifest and the516542-byte static archive. The archive is
referenced by #Inclib fblint_markdown; add the adopted native/ directory to the
link search path. Rebuild with:

    python audit-tools/build_doc_markdown.py C:/fblint

The recipe uses the current Windows SDK, CMake and Ninja paths. Other host
builds must supply an equivalent C/CMake toolchain and build the same portable
sources; no other linter-host platform is claimed by this qualification.
The rule's subjects were qualified on the three named compiler targets.
Only one consumer, one small parser probe image and bounded native build
outputs are retained. SDK archives are reused in place; vendor source is
1541906 bytes,
not a repository history. Generated intermediates are retained compressed,
with unchanged hashes: saved90093677 physical bytes
in the final pass. Exact paths and storage are recorded in
INTERMEDIATE-RETENTION01.json. Source, fixtures and accepted models stay in
C:/fblint; only owned large generated C/object intermediates are on E:.

Original Clippy checker/tests/licenses are pinned at
64329b08d6be3e6b5a56c0676a8b03243227adc3 under upstream/UPSTREAM01.json:
https://github.com/rust-lang/rust-clippy/blob/64329b08d6be3e6b5a56c0676a8b03243227adc3/clippy_lints/src/doc/doc_paragraphs_missing_punctuation.rs
cmark-gfm source/license is pinned at
27d942c8b0a62d192f616e5bf3578f4b6a89e180 in native/CMARK-SOURCE01.json:
https://github.com/github/cmark-gfm/tree/27d942c8b0a62d192f616e5bf3578f4b6a89e180

This is an explicit native documentation convention, not a standalone
documentation renderer. Parser dialect differences do not invent FreeBASIC
code facts. Dedicated integration owns native asset adoption, combined/current
source acceptance, installed acceptance and official inventory credit, all0
here. No unrelated broad test ran. The full implementation goal remains active.

<!-- end of UPSTREAM-DOC-PARAGRAPH-HANDOFF.md -->
