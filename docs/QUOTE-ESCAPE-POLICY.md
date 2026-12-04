<!--
    Project: fb-linter upstream policies
    File: QUOTE-ESCAPE-POLICY.md
    Purpose: Document native unnecessary apostrophe-escape advice.
    Responsibilities: Adaptation, compiler contract, bounded behavior and evidence.
    This file intentionally does NOT claim whole-tree qualification or installation.
-->
# Unnecessary apostrophe escapes

`FBL-STR-020` adapts [Ruff Q004](https://docs.astral.sh/ruff/rules/unnecessary-escaped-quote/).
Select it explicitly. FreeBASIC's string delimiter is a double quote, so an
apostrophe does not need escaping in `!"bar\'s"` or a plain string under the
compiler's effective `OPTION ESCAPE`. Ordinary plain strings and `$"..."`
retain their backslashes and are not candidates. Required double-quote,
numeric and Unicode escapes are not this policy. Even backslash runs do not
escape the following apostrophe; odd runs can. One literal produces one
finding, even when it contains several redundant escapes.

The upstream reference excludes raw literals and checks the opposite quote
character, using accepted string parts rather than searching arbitrary lines.
FreeBASIC has no Python triple strings, f-strings or docstring expression
category. Its raw preprocessing operands and QB raw DATA are separate grammar
routes, not ordinary string-value inputs. Named constant uses do not repeat
a literal diagnostic. The rule never runs its own approximation of program
parsing or macro expansion.

## Compiler observation

Schema 27's existing individual `string-literal-inputs` preserve accepted
forms, slash flags, effective OPT mode, original expressions and statement
closure counts before adjacency folding. New `string-literal-lexemes` retain
the bounded lexer contents before escape conversion. A lexeme's unit kind,
count, uppercase hexadecimal contents and complete/truncated state are neutral
facts reusable by other literal policies. Doubled quotes have already been
collapsed, but slash parity survives that normalization. These contents are
not raw source text or a second decoded value.

A physical token is independently decoded from its current FILE/SRC/LOC range;
its mode, delimiters, slash receipt and unnecessary-escape result must agree.
Expanded tokens use actual MR ancestry and fresh physical invocation anchors.
Multiple literals from one invocation deduplicate there. Inactive declarations,
macro definitions that are not invoked and comment text do not create inputs.
The full input and lexeme collections are checked before any finding is
published. Missing capabilities, incomplete counts, malformed units, stale
sources and unavailable origins refuse analysis without partial findings.
Even clean tokens and zero-finding roots require current source identity.

The long-token control exposed an important distinction: the old scanner's
slash bit includes discarded text, while the retained content can omit it.
The observation-only FBTOKEN flag preserves that explicit truncation state.
A legitimately truncated literal remains readable by general sidecar consumers,
but this spelling policy refuses it. Tokenization, truncation warnings, escape
conversion and code generation retain their original behavior.

## Qualification

Checkpoint `.156` is qualified on linter image
`D525BAB6758E2DBFBE88489B389B42B5396CB91B18EB97978529F68C10F4B411`
and private producer
`6E057409634DD6FE1CD3F886E27D01EE3A8EF6ADAEE046A431B4058B6ACC99DB`.
All 48 policy cases and 21 independent accepted frontends pass. Eleven full
models cover four backends, Win32/Linux x86-64 and five marked encodings;
the unmarked source is checked separately. Each model retains 16 literal
inputs, two macro inputs and nine sites. Five deliberate contract corruptions
per model are rejected, including byte and wide lexer contents. Six normal
emissions and the accepted long-token emission match full/off/earlier-producer
controls. Two actual Windows executions preserve narrow/wide values, slash
parity and OPTION behavior. The independent reader also accepts legitimately
truncated inputs, while the selected policy refuses them atomically.

The same image passes existing literal-concatenation and core CLI checks.
Two broader failures are not hidden: the non-ASCII suite's optional-default
missing-compiler expectation fails on both this and frozen `.147` images, and
current full CLI error recovery misses `MissingSemanticName` while `.147`
passes with the same producer. The new rule is inactive in both failed cases;
the default quote-ignored control is identical. The diagnostic-recovery owner
must handle that shared path. Core CLI does not claim its optional recovery
branch passed.

The strict installed-linter review covers nine changed source inputs with
`FBL310` explicitly excluded for standalone compiler/include context. It has
zero errors and 62 advisories, none in the new rule module. Shared-source and
SDK advice is retained. Four fixture advisories deliberately exercise a literal
macro and late OPTION ESCAPE, including raw strings; changing them would remove
the behavior being tested. This is lexical advice, not semantic self-qualification
or a warning-free claim. Actual compiler and consumer builds are separate proof.

The canonical tree remains `C:\fblint`; no E: source tree or executable archive
is created. Installed tools and the other worker's candidate stay unchanged.
Four later shared linter source changes are outside the frozen image's proof;
the new hooks and owned module remain present. Whole-tree qualification and
native Linux execution are not claimed. See
`UPSTREAM-AUDIT-QUOTE-ESCAPES-156-QUALIFICATION.json`. All `.156` surfaces are
released. Two exploratory probes totaling 850,953 bytes remain after guarded
deletion was rejected by tool policy before execution; no bypass was attempted.

<!-- end of QUOTE-ESCAPE-POLICY.md -->
