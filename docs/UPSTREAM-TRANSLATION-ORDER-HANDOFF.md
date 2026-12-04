# Native translation lookup ordering

Private READY, 2026-10-30. Owner: medium worker
01a11122-c112-7b00-9ebe-3a57f9e92562. Integration owns combined acceptance,
official inventory credit and installation.

## Rules and native evidence

- FBL-STR-040 reports runtime concatenation in a GNU translation message before
  lookup. This is the FreeBASIC counterpart of Ruff INT001's constructed keys.
- FBL-STR-041 reports a selected native Format call before lookup. It is the
  numeric-mask formatter counterpart of Ruff INT002, rather than Python format
  syntax. Narrow, WString and UString runtime overloads have exact contracts.

Both rules are explicit policies. The compiler selects the procedure, argument
ordinal and original typed expression. The consumer recognizes gettext,
dgettext, dcgettext, ngettext, dngettext and dcngettext, with their libintl_
aliases. Exact return, character, category and target C unsigned-long count
contracts exclude incompatible declarations. Plural messages are independent;
domain and count expressions are not message arguments.

Direct external selection and the separate native body inventory exclude BASIC
lookalikes, C++ linkage, indirect targets and source symbol interposition,
including a body with a different BASIC name but the same external alias.
Formatter recognition requires the exact selected fb_StrFormat, fb_TextFormat_w
or fb_UStrFormat ABI, never an identifier named Format.

The existing compiler argument observations are sufficient. Its accepted scalar
WString-to-character argument path converts the value to narrow text before
extracting the address; UString supplies UTF-8 storage. Raw wide pointer views
are not treated as that conversion. No new compiler/schema/reader patch is
included. The original pointer-address closure remains mandatory.

The constant-key proof uses native literal and constructor payloads. String and
UString preserve embedded NUL units, allowing a fixed C-string prefix despite a
runtime suffix. Wide concatenation consumes terminated operands and can append
after an earlier terminator. Native executable carrier checks establish that
distinction; the encoding matrix has an independently specified extra wide
diagnostic. Physical compiler locations, raw-byte validation and source freshness
protect publication. Missing required facts cause atomic refusal.

## Qualification and adoption

- 38 cases across 13 configurations produce 473 exact observations. The five
  wide-source configurations have 37 sites; the other eight have 36. Six source
  encodings, Win64/Win32/Linux64, text/binary and GCC/Clang/LLVM are covered.
- 21 refusal/policy controls, twelve scope checks, two cache checks and
  two adoption patch checks pass. A separate Linux/x86 case proves that actual
  character-pointer carriers distinguish conversion from raw BYVAL overrides.
- Two native executable probes verify four narrow/wide carrier lengths each.
  The unchanged producer emits the objects; the installed Windows driver supplies
  CRT/runtime link paths. These probes never execute gettext or raw overrides.
- All ten changed production BASIC files lint clean. Fixture encoding advice is
  reviewed separately. The 765-include build has zero input drift and diagnostics.
- Thirteen consumer postimages include the call-query repair: logical scalar
  WString results may match the exact native pointer return ABI recorded in F,
  with both normalized source/node types checked. No compiler patch is needed.

Qualification receipts and the bounded adoption patch are in
`C:\fblint\build\translation-order-work`. The parent is sealed DOC-025 READY
71C73B38. The unchanged producer is the sealed DOC-021 compiler AE86DD5B.
The patch is relative to that complete parent chain, not a patch directly
against the concurrently edited canonical source.

Apply exact postimages through the integration composition process, regenerate
the registry from the composed source, and qualify that combined pair before
credit or installation. This worker changes no shared BASIC/compiler build
input and installs no executable.

## Bounds

These are FreeBASIC counterparts of the upstream intent. They do not claim
Python interpolation syntax, custom application translation contracts, or
Ruff INT003's buffer/printf formatting rule. Arbitrary variable provenance is
outside this direct-expression policy. The policies report advice only: moving
evaluation across lookup can alter placeholders, locale/encoding behavior and
side effects, so no automatic rewrite is supplied.

Upstream source is pinned at Ruff commit
16cffe4a80bb37cfb3135fcef3717e41709593e4 in UPSTREAM01.json. The public rule
references are [INT001](https://docs.astral.sh/ruff/rules/f-string-in-get-text-func-call/)
and [INT002](https://docs.astral.sh/ruff/rules/format-in-get-text-func-call/).

End of UPSTREAM-TRANSLATION-ORDER-HANDOFF.md.
