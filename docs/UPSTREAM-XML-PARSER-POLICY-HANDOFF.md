<!-- Project: fb-linter semantic rule migration
File: UPSTREAM-XML-PARSER-POLICY-HANDOFF.md
Purpose: Hand over the native XML parser option policy.
Responsibilities: Original references, semantic predicate, qualification and adoption.
This file intentionally does NOT install products or grant inventory credit.
-->

# Native XML parser options, 2026-11-07

Private root: `C:\fblint\build\xml-parser-policy-work`.
Parent: `build/key-string-controls-work/KEY-STRING-READY01.json`, SHA256
`96B4200B39D760CA0BC1077BF51B1C33A5C9E754B330E1F3BB70206B83BE0D4F`.
New explicit analyzer rule: `FBL-SEC-045`, category `sec`.

## Meaningful FreeBASIC counterpart

Ruff's active XML parser family (S313 through S319) reviews potentially unsafe
XML parsing. The native FreeBASIC counterpart reviews explicit libxml2 option
requests, rather than declaring every parser invocation unsafe. The old
[S320 rule was removed](https://docs.astral.sh/ruff/rules/suspicious-xmle-tree-usage/)
after safer lxml defaults; this packet does not revive it or claim its closure.

The selected C call must have a pinned alias and compatible prototype, complete
original/default arguments, executable evaluation phase and physical source
origin. Actual selected integer values supply flags. The rule does not scan
application identifiers, comments or text expressions for parser names or
bitwise patterns. Source-defined alias interposition, C++/indirect calls,
incompatible ABIs and unevaluated expressions remain quiet.

Twenty-four original signatures cover the document, file, memory, descriptor
and IO variants of `xmlRead*`, `xmlCtxtRead*`, `xmlReaderFor*` and
`xmlReaderNew*`, plus `xmlCtxtUseOptions`, `xmlCtxtSetOptions`,
`xmlParseInNodeContext` and `xmlTextReaderSetup`. Target C int width, pointer
pass shapes, callback addresses and the node-context two-level output pointer
are checked. Pointer ABI compatibility does not establish object validity or
callback behavior.

Four requests are distinguished:

- `NOENT`, `DTDLOAD`, `DTDATTR` or `DTDVALID` without supplied `NO_XXE` requests
  external DTD/entity loading under the pinned modern API contract.
- `DTDVALID` also requests validation, including when `NO_XXE` is supplied.
- `HUGE` requests relaxed parser safety limits.
- `UNZIP` requests input decompression.

Combined risks produce one finding per call. `NONET` is not treated as an
external-resource barrier: local and custom-loader resources are separate.
`NO_XXE` follows libxml2 2.13+ and `UNZIP` follows 2.14+. No linked-version
inference is made. Quiet calls are not certificates of document safety.

The message asks for configuration review before parsing untrusted XML; it
does not infer input trust, successful operation, effective context settings
or actual resource-loader behavior. Supplied zero/default flags do not create
a blanket warning. Mutable/unknown flags, wrappers, direct context/global
writes, older APIs and other XML libraries remain open. No automatic rewrite.

## Original references and compiler facts

`upstream/PIN01.json` pins original headers, parser/reader implementations and
the libxml2 copyright at commit `febeb5c91fffeca92b84162d57a1832fe5a60b09`.
The [official parser option documentation](https://gnome.pages.gitlab.gnome.org/libxml2/html/parser_8h.html)
describes the separate flag semantics. Original Ruff function/import rules at
`6f86f83bf58cbf80af51536c4b4e9de8697af177` and the reused Ruff license retain
the upstream policy reference. No differential Ruff executable run is claimed.

Consumer SHA256:
`B52367971FF5140AC5E7C44E0B12665BC884E05996AAF88AEFD73C7FFE656751`.
Reused producer SHA256:
`5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC`.
Existing compiler argument, value, linkage, body and source-origin facts suffice.
No compiler fact, schema, lowering or runtime change was necessary. The private
producer boundary in `UPSTREAM-ASSERTION-REPLAY-HANDOFF.md` still applies;
this does not qualify the current shared compiler postimages.

## Evidence and adoption

All 50 focused checks pass: direct 6, source scope 9, incomplete contracts 17,
workflow 8, actual modules 3, native library 1, registry 5 and adoption 1.
Every supported alias has positive and quiet controls on Win64 text/binary,
Win32, Linux, FreeBSD and Darwin. Each direct model has 61 expected sites,
366 total. Signed flags, folded constants, all risk classes and guard
combinations are covered. All 16 damaged/unavailable variants refuse atomically
after a passing baseline. Defaults, macros, mapped includes, three BOM forms,
four dialects and translated output pointers pass. Parent key-string findings
remain byte-identical. CLI/config selection, suppression, automatic export,
non-writing fix flow and default exclusion pass.

Native libxml2 2.15.3 passes 512 setter/getter option round trips, with actual
loaded DLL path/hash and header identities retained. A native counterexample
confirms `UseOptions(..., 0)` can retain earlier `HUGE`; the lint therefore
does not infer effective state from supplied options. Three tiny self-contained
document trees prove that `NO_XXE` does not disable internal entity substitution.
No external resources, files, connections, custom loaders or stress payloads
are used. Other-target native execution is not claimed.

Build: 112.237 seconds, zero diagnostics and tracked source drift, 801 graph
inputs and 859 actual includes. One current consumer and one small native
checker are retained; compiler and native libraries are reused. Strict installed
lint covers 26 BASIC files with zero errors and seven inherited advisories:
the existing 416-character help line and password-policy names/text in main
and generated catalog/dispatch. New XML code and fixtures have no findings.
No suppression or identifier obfuscation was added. An interposition fixture
initially used the reserved definition parameter `encoding`; it now uses
`encodingValue`, and the corrected nine-case scope batch passes.

The exact nine-file patch is `xml-parser-consumer-adoption.patch`.
`XML-PARSER-ADOPTION01.json` records original/postimage hashes and scratch
`git apply --check`, application and byte-for-byte reproduction. Five generated
registry surfaces reproduce exactly. Integration must regenerate the combined
surfaces after composition; do not overwrite unrelated policy entries.

`XML-PARSER-READY01.json` seals exact inputs, receipts and patch. Dedicated
integration owns shared composition, current-source/combined qualification,
installation and official mappings. Shared application, acceptance, installation
and inventory credit are zero. This packet does not close the whole XML family.

<!-- end of UPSTREAM-XML-PARSER-POLICY-HANDOFF.md -->
