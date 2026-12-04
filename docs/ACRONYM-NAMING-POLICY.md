<!--
Project: fb-linter declaration policies
File: ACRONYM-NAMING-POLICY.md
Purpose: Describe the explicit acronym convention and its native evidence.
Responsibilities: Configuration, API boundaries, spelling facts and qualification.
This file intentionally does NOT impose Rust conventions on normal FreeBASIC builds.
-->

# Acronym naming policy

FBL-NAME-011 implements the useful declaration-presentation policy from Clippy
[`upper_case_acronyms`](https://rust-lang.github.io/rust-clippy/stable/index.html#upper_case_acronyms).
The [upstream implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/upper_case_acronyms.rs)
was inspected for its item kinds, default/aggressive ASCII-run boundaries,
suggestions and exported-API protection. This is a whole type-family target, not
a conversion of an existing heuristic ID.

Select the rule explicitly, or use the `style` profile. Normal strict and portable
profiles do not impose this convention. By default, only names made entirely of
three or more uppercase ASCII letters are reviewed, for example `HTTP` to `Http`.

`--upper-case-acronyms-aggressive` also reviews names starting with an uppercase
letter after optional leading underscores when they contain a run of at least
three uppercase letters, or end in two uppercase letters. `HTTPResponse` prefers
`HttpResponse`, `SqlIO` prefers `SqlIo`, and `_RPC` prefers `_Rpc`. `ABc`, lowercase
initial names and ordinary mixed-case names remain quiet. Contiguous acronyms
cannot be separated into intended words by this convention. The upstream
lookahead boundary can give unusual suggestions near separators, such as
`ALL_1` to `AlL_1`; advice is deliberately not an automatic rename.

The corresponding configuration is:

```toml
[fblint]
select = ["FBL-NAME-011"]
upper-case-acronyms-aggressive = true
avoid-breaking-exported-api = true
```

`--no-upper-case-acronyms-aggressive` restores the narrow default. The shared
`--no-avoid-breaking-exported-api` explicitly enables review of public API names.
Command-line settings override configuration, and both settings appear in
`--show-settings`.

The domain is actual named type/union, type-alias and enum declarations and
members of named enums. Type methods, fields, variables, routines and ordinary
constants are different naming domains. Anonymous enum constants and foreign
ABI names are exempt. API protection follows compiler visibility and the full
owner chain; declarations inside a routine are local regardless of a fallback
public visibility label. Visibility is not guessed from a source keyword.

FreeBASIC lookup ignores case. The check therefore preserves original accepted
spelling with the optional schema-27 `type-declaration-spellings` extension,
including aliases, identical redeclarations, comma-separated declarations,
physical names after `#Line`, and direct/argument/nested macro names. It never
uses the compiler's uppercase canonical name to make a capitalization claim.
The corresponding compiler contract is documented in
`fbc/docs/type-declaration-spellings.md`.

The bounded contract reader checks native class, ownership, occurrence coverage
and physical/generated source origins. The policy verifies current source
revision digests and directly written case, then stages every finding before
publication. Selected missing, damaged, unavailable or stale evidence fails
analysis with no partial NAME-011 findings. The optional naming policy stays
quiet on an older producer; unrelated style policies retain their own
availability requirements. Generated names are reported at their actual introducing
invocation, not at an invented replacement-text column. More than one generated
declaration at one invocation retains its distinct advice.

There is no fix. `--fix` leaves source bytes unchanged, and suppressions and
selection/ignore controls remain independent. The producer hooks are optional
observations, not grammar, ABI, code-generation or runtime changes.

## Checkpoint .159 qualification

The final source-read-qualified linter image has SHA-256
`265AB990351B50EA5165F5EACAAD3407919295F5E55E6684E4F2DF5FCFA89BD3`.
Its 51 focused cases and 13 independently accepted frontends pass both policy
modes, public API controls, Windows/Linux targets, four dialects, six source
encodings, includes, multiple declarations, macro invocation attribution,
configuration overrides, suppressions, non-writing fixes and atomic refusal of
13 damaged-model cases. Duplicate spelling occurrences are immutable receipts,
not refreshable symbol properties.

The independent compiler gate validates 11 full models across target/backend
and encoding combinations. Each contains 44 original declaration occurrences,
including five generated names. It rejects 88 independently damaged contracts
and proves 11 identical full/off emitted programs. The qualified private compiler
has SHA-256
`B46DA414FE790B8E6D4D6F99C5428BA5F10463161D7F5A13E4CBC5C13F586A12`.
Both products are private candidates, not installed replacements.

The core product CLI passes. Strict lexical review of 13 changed inputs records
zero errors and 172 warnings, with no warnings in the two new policy/provider
modules; this is not a warning-free semantic self-audit. The earlier `.159` image
passes all 69 adjacent original-name cases. Its enum-name suite reaches an
optional unavailable-compiler style test and fails on other enabled policies.
That adjacent result belongs to the earlier image, not a repeated full gate on
the final image. Three of those absent-producer failures also reproduce on frozen
`.147` with NAME-011 absent or disabled; the six newer failing families are not
attributed to that older image. The older-producer naming control explicitly
isolates the concurrently converted preprocessor policies.

`UPSTREAM-AUDIT-ACRONYM-159-QUALIFICATION.json` joins the exact-image receipts and
preserved installed-tool hashes. Focused and native frontend proof is not a
whole-tree release, full compiler-recovery pass, GitHub CI result, or native Linux
execution. Failed early fixture, reference and harness controls remain recorded.
The retired `E:\fblint-audit-active` tree is absent. One 3.3 MB generated temporary
probe and four stale pre-batch generated C files totaling 60 MiB remain because
their guarded deletions were rejected by the tool policy; no alternate deletion
method was attempted.

<!-- end of ACRONYM-NAMING-POLICY.md -->
