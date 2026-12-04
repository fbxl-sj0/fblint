# Clippy trivial_regex: FBL-STR-036

Medium implementation worker, 2026-10-24. This private implementation is
qualified for dedicated integration's review and combined acceptance. Shared
implementation sources, official inventory and installed tools are unchanged.
No unrestricted upstream completion or automatic rewrite is claimed.

The packet is `build/trivial-regex-work`. Its ten-file adoption patch is
`trivial-regex-adoption.patch`, SHA256
`DEC4299D16799423EB14CD6869B126D42F4AAD78E54595BA1E871DD17904B018`.
The new module `fb_linter_trivial_regex.bi` is
`9FF491B1B142206BDC31D3DFA3D50722612C5332E712FCF8A8638D226BD907B2`.
Consumer SHA256:
`3BCA5A066828F7F96CC257A55E1DC69EC2B5060BBD7822ED9B0B2221EDFCC76E`.
The existing return-copy producer is reused in place:
`B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137`,
prerequisite READY `716F9EAA164C03A54DA40AB4AF6DADBB509D2C396F0ACA26779D335CB53B02AE`.

## Upstream and semantics

The original Clippy checker and UI tests are retained in the sealed
`build/invalid-regex-work/upstream` reference at revision
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16`. The private
`upstream-sources.json` pins those reused files and licences. The original HIR
classifier recognizes empty/assertion-only expressions, literal text, literal
concatenations, start/end bounded literal text and alternations whose arms are
all empty. These are the FreeBASIC rule's corresponding language categories.

The implementation reuses selected native call identity, exact regex ABI,
constant pattern memory, code-unit widths, explicit PCRE2 lengths and selected
integer flag values from the existing regex policies. Provider-ambiguous
`regcomp`, source implementations, incompatible signatures, indirect targets,
mutable buffers, dynamic values and custom PCRE tables/contexts stay quiet.
Every candidate must compile successfully in its actual native regex engine;
invalid patterns remain owned by FBL-STR-034. A native resource/ABI failure
refuses the root atomically.

The new bounded grammar distinguishes PCRE, TRE extended and TRE basic syntax.
It recognizes actual literal units, escaped metacharacters/control values,
singleton classes, exact zero/one repetitions, noncapturing PCRE groups,
literal quoting, empty alternations and applicable assertions. Captures,
character sets with multiple possibilities, nonliteral repetition, nonempty
alternation, case-folding/extended parsing modes and unsupported extensions
remain unknown. Explicit TRE/PCRE2 literal flags are supported. Known UTF
domains are normalized after native validation so grammar traversal counts
Unicode characters rather than bytes or surrogate halves. Non-UTF domains
retain actual code units.

Quoting is a lexical mode, not a group. In `\Qab\E{0}`, only b is quantified;
the resulting literal is a. In `\Qx\E{0}`, the result is empty. Both cases,
including UTF-8 and supplementary Unicode characters in 8/16/32-bit APIs,
have direct production-fragment runtime evidence. Empty quotes followed by a
quantifier remain unknown because the quantifier can bind a preceding atom.

PCRE dollar anchors can match before a final newline, and match-time options
also affect assertions. The rule preserves those facts in its advice instead
of promising an equality/suffix rewrite. The [PCRE2 pattern
specification](https://pcre.org/current/doc/html/pcre2pattern.html) describes
the anchor behavior; the native runtime checks independently reproduce the
difference with and without DOLLAR_ENDONLY. Advice also requires preserving
match offsets, code-unit domains and capture consumers.

The rule is an explicit-only lint warning in category `string`. Private hooks
register FBL-STR-036, dispatch `RunTrivialRegexChecks`, request existing literal
groups and retain the existing contract projection when selected. Generated
catalogue/input requirements are included in the patch; integration should
regenerate them against its combined policy. There is no compiler fact,
semantic format or native bridge change.

## Evidence and dependencies

All 144 focused controls pass, with four separate adoption checks:

| Receipt | Controls | Scope |
| --- | ---: | --- |
| NATIVE | 6 | Two annotated fixtures on Win64, Win32 and Linux. |
| SHAPES | 74 | Exact production grammar fragment executed by FreeBASIC. |
| RUNTIME | 33 | Real PCRE2 matching in 8/16/32-bit domains, with every handle freed. |
| CONTRACTS | 11 | Unavailable capabilities, missing/duplicate facts, physical sites and stale source refuse atomically. |
| PROTOCOL | 8 | Live compiler, binary transport, disabled semantics, engine isolation, fix refusal, suppression, includes and #Line. |
| NEIGHBORS | 7 | Raw/invalid/repeated regex parity, combined selectors, explanation, catalogue and explicit-default isolation. |
| TRANSPORT | 4 | UTF-8 BOM, UTF-16 and actual two-root jobs 1/4 parity. |
| DEPENDENCIES | 1 | Existing native bridge and exact headers, archives and DLLs verified in place. |

The main probe has 25 reviewed sites. API/source forms have sixteen on Windows
and fifteen on Linux: the existing Windows native validator refuses Linux wide
TRE because wchar_t widths differ. PCRE16/32 are fixed-width and remain covered.
Cross-target results are semantic evidence; native matching runs on Windows.
The production grammar harness prints `TRIVIAL_REGEX_SHAPES_PASS 74` and exits
zero. Source lint covers every changed/generated BASIC source, both fixtures,
both encoded fixtures and the fragment/harness at zero errors, warnings and info.

The existing native archive remains
`build/invalid-regex-work/native/libfblint_regex_validate.a`, SHA256
`5E98DEF220BECED5CD980F2EDC37B1DA390B77E14F54F1849C21C7A3627B3962`.
No dependency was rebuilt or duplicated. The build adds that directory and
`C:/freebasic-js/toolchain/ucrt64/lib` to the SDK's library search path. Runtime
acceptance prepends `C:/freebasic-js/toolchain/ucrt64/bin`, which supplies the
eight regex DLLs. Copying this EXE alone is not installation; integration must
provide the pinned libraries or qualify its static-link alternative.
`TRIVIAL-REGEX-DEPENDENCIES01.json` records matching headers and libraries.

The patch applies exactly to captured preimages and passes a read-only check
against shared sources at handoff preparation. The snapshot is private build
evidence and must not replace current shared sources. The final READY manifest
pins receipts, retained artifacts and this handoff. Storage cleanup is limited
to this worker's generated outputs after its processes are terminal.

## Remaining scope

General regex optimization, arbitrary HIR normalization, nonliteral regex
languages, locale-dependent case folding, user wrappers, mutable patterns and
unknown match consumers remain outside the classifier. A target using different
regex versions needs its own engine qualification. No Rust API, generic regex
set type, arbitrary parser purity or direct text replacement is inferred.

Dedicated integration owns prerequisite composition, conflict-safe adoption,
registry regeneration, combined acceptance, official inventory and installation.
Preserve peer reservations and every sealed READY packet. No unrelated broad
suite was run. The global rule-implementation goal remains open.

<!-- end of UPSTREAM-TRIVIAL-REGEX-HANDOFF.md -->
