# Unnecessary minimum/maximum: FBL-NUM-057

Medium implementation worker, 2026-10-24. Qualified private implementation,
pending dedicated integration's composition and combined acceptance. No shared
implementation source, installed tool or official inventory was changed.
No unrestricted upstream completion or automatic rewrite is claimed.

The packet is `build/unnecessary-minmax-work`. Its eight-file adoption patch,
`unnecessary-minmax-adoption.patch`, has SHA256
`60141F18D3A3A8B0B886325CCC0E17DECD3169D5867FB48941C3E8952861A9E3`.
New module `fb_linter_unnecessary_minmax.bi`:
`DA17A3FE23638B33A1E97E9356E093961F030F6513AF85786C7E65AC7D5B8AC1`.
Consumer:
`C8914B11974E331B3742748F91AD067840A28273DB3D9CA70552A803416A510B`.
The existing producer is reused in place:
`build/return-copy-completion-work/fbc-return-copy.exe`, SHA256
`B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137`,
prerequisite READY
`716F9EAA164C03A54DA40AB4AF6DADBB509D2C396F0ACA26779D335CB53B02AE`.

## Original rule and FreeBASIC contract

Clippy `unnecessary_min_or_max` checks resolved Ord min/max methods with two
constant operands or a known type extremum. Seven original checker, UI test,
expected/fixed output and licence files are retained at revision
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16`; `upstream-sources.json`
records exact paths, URLs, sizes and hashes. The nearby `min_max` clamp policy
is retained as a reference and is not claimed by this packet.

FreeBASIC has no generic compiler Min/Max intrinsic. This counterpart handles
actual selected C fmin, fmax, fminf and fmaxf, with exact by-value floating
result/formal widths, direct C linkage and complete selected ARG/formal maps.
User helpers are not recognized by their names. Unknown floating values do not
inherit integer bounds, and C long-double entry points do not acquire a Double
ABI from their spelling.

Both selected finite floating constants establish point ranges. For selected
integral-to-floating conversions, target Y types provide signedness and width.
Exact endpoints are retained when representable in every selected floating
stage. Otherwise an outward binary-power bound includes all directed-rounding
conversions. A Single stage stays significant even if Double receives the
result later. Boolean values use FreeBASIC's actual minus-one/zero domain.
Only proven non-overlapping domains establish an operand choice.

NaN/infinity constants and potentially ambiguous negative-zero ties stay quiet.
The consumer checks IEEE payload classes before host floating comparisons.
Dropping an operand requires a selected constant or stable local/ByVal scalar
read with exact conversions. Calls, shared/reference storage, unsupported
places and potentially inexact conversions are not disposable. An effectful
integral-producing expression can still be the retained operand; its one
evaluation and selected conversion must be preserved. Advice explicitly retains
input evaluation and the floating environment and never offers a source fix.

The [GNU C Library's minimum/maximum
contract](https://www.gnu.org/software/libc/manual/2.41/html_node/Misc-FP-Arithmetic.html)
describes numeric selection and NaN behavior. The packet independently executes
the qualified native library's finite endpoints, unknown NaNs, effects,
inexact conversion and weakened-precision examples.

## Source aliases and default arguments

Different FreeBASIC prototype identities can resolve to the same native alias.
The standalone `local_body.bas` supplies a source body under fmin and returns
99 through a distinct imported prototype. With C builtin folding disabled, the
executable prints `LOCAL_MINMAX_BODY_PASS`. The initial private consumer wrongly
reported that call; `MINMAX-BODY-COUNTEREXAMPLE01.json` records the old consumer
identity and actual output without retaining a second large consumer image.
The final consumer inventories source body aliases before classifying calls.
All three target models now stay quiet for that control.

Selected ARG values also describe a declaration's omitted default. Such an
argument need not have an original source expression E row. The final rule uses
the actual selected argument/formal association rather than requesting an
unused source expression or parsing the declaration. No compiler fact is missing
for either behavior, and no compiler or semantic-format change is needed.

## Qualification

All 66 focused controls/observations pass, with four separate adoption checks:

| Receipt | Count | Evidence |
| --- | ---: | --- |
| NATIVE | 9 | Two positive fixtures and the source-body control on Win64, Win32 and Linux. |
| RUNTIME | 26 | Actual C endpoint, effect, floating flag, precision-chain and NaN observations. |
| CONTRACTS | 11 | Four unavailable capabilities and missing value/argument/offset/formal/type/site facts or stale sources refuse atomically. |
| PROTOCOL | 8 | Live compiler, binary transport, disabled semantics, analyzer exclusion, non-writing fix, suppression, include and #Line. |
| TRANSPORT | 4 | UTF-8 BOM, UTF-16 and actual two-root jobs 1/4 parity. |
| NEIGHBORS | 6 | FBL-NUM-052/017 parity, combined selectors, explanation, catalogue and explicit-default isolation. |
| DEPENDENCIES | 1 | Existing native link dependencies verified without rebuilding or copying them. |
| BODY-COUNTEREXAMPLE | 1 | Executed local alias returns 99 and demonstrates the earlier false assumption. |

The fixtures have 32 exact positive sites per target, and the source-body
control has none. Omitted defaults, macro/continued calls and unevaluated SIZEOF
calls retain their actual semantics. Native runtime output is
`UNNECESSARY_MINMAX_RUNTIME_PASS 26`, exit zero. It proves that an integer
conversion can set FE_INEXACT even when fmax selects a constant and that a later
Double conversion cannot restore bits lost to Single. Windows is executed;
Win32/Linux findings are semantic-model evidence.

All twelve created/modified/generated BASIC inputs lint at zero errors,
warnings and info. All 763 receipt input pins verify, and all 658 shared source
pins still match. The adoption patch applies exactly to captured preimages and
passes read-only `git apply --check` against the shared tree at preparation.
Integration must recheck current sources and regenerate registry artifacts.
The private constants hook retains the existing numeric inputs when this new
explicit rule is selected; other selectors keep their existing predicates.

The pinned producer predates the installed FBL-NUM-003 requirement for
`source-numeric-conversions`. That unrelated rule refused its older packet;
it is outside neighbor acceptance here and no numeric-conversion completeness
claim is made. The new rule uses existing selected native facts and passes its
own live compiler and full-model controls. Combined acceptance must use
integration's final compiler/reader pair.

The shared source snapshot includes the already adopted native regex provider,
so the private link supplies the existing invalid-regex native archive and
`C:/freebasic-js/toolchain/ucrt64/lib`. Its eight DLLs are supplied from the
same toolchain bin directory during acceptance. No regex source or library was
rebuilt or duplicated. Copying the EXE alone is not an installation. The READY
manifest records bounded private cleanup, retained size and exact dependencies.

## Limits and ownership

Generic user-defined min/max functions, non-finite domains, arbitrary floating
range analysis, 128-bit inputs, mutable/opaque alias proofs, C long double and
whole-program linker interposition remain open. Per-root source bodies are
excluded, but a separately supplied or dynamically interposed implementation
requires project/linker context beyond this rule. The diagnostic is a review
of the comparison, not a promise that every evaluation can be removed.

Dedicated integration owns composition, current reader compatibility, registry
regeneration, combined qualification, scoped inventory credit and installation.
Preserve peer reservations and every sealed READY packet. No unrelated broad
suite was run. The global goal remains open.

<!-- end of UPSTREAM-UNNECESSARY-MINMAX-HANDOFF.md -->
