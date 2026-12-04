# Native binary spacing handoff, 2026-10-15

Integration-owner acceptance, 2026-10-15: installed in qualified .231. The
combined focused controller passes, installed smokes pass, and the corresponding
CSV rows plus durable generator overrides are mapped. See COMBINED-231-COMPLETION01.json.
The private evidence and original worker scope below are historical.

Owner: easy-target worker, thread 01a0bc48-9b9c-71a0-9738-620bf268bba2.
Status: READY for integration-owner acceptance. No shared product source,
compiler, catalog, inventory or installed executable was changed by this batch.
The .230 shared-input hold is respected. Authored inputs stay in
`build/binary-spacing-work` until the owner releases it.

| Upstream target | Proposed opt-in ID | Native operators |
| --- | --- | --- |
| Ruff E226 | FBL-FMT-023 | +, -, *, /, integer divide, power |
| Ruff E227 | FBL-FMT-024 | And, Or, Xor, Eqv, Imp, Shl, Shr |
| Ruff E228 | FBL-FMT-025 | Mod |

Reference: Ruff's
[missing_whitespace_around_operator.rs](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/pycodestyle/rules/logical_lines/missing_whitespace_around_operator.rs).
Use the corresponding FreeBASIC operator families, not Python punctuation.
Consistently tight power spacing is allowed; asymmetric spacing is not.
No automatic edit is offered. E221-E225 remain separate targets.

## Stable inputs and placement

Move each file once after the hold; do not retain duplicate source copies.

- `build/binary-spacing-work/fb_linter_binary_spacing.bi` to
  `src/fb_linter_binary_spacing.bi`:
  `1C2308FA84A2ECF6F12CBACE970828CA3559583B756606EA9680BF3DF3DB42BF`.
- `build/binary-spacing-work/test_binary_spacing.bas` to
  `fixtures/test_binary_spacing.bas`:
  `CC93CEC4B0A3CDE07A9F3FAD1CD67C2A2CAD9DAC54498E449A728EB854992171`.
- `build/binary-spacing-work/qualify-binary-spacing.py` to
  `audit-tools/qualify-binary-spacing.py`:
  `CA5C971306A0F2D6296584C56DD8C3ECD833AC457B1A85FDB7EF1EF440A04C86`.

Include after `fb_linter_operator_spacing_rules.bi`; the private harness uses
the later `fb_linter_default_call_rules.bi` include boundary. Dispatch
`FblintRunContextRule(RunBinarySpacingChecks, FilePath)` in the context pass.
The integration owner owns registration, public summaries, version and paired
CSV/generator overrides. Keep the new rules explicit-selection only.
No legacy expression-loader hook or compiler/reader change is required.

## Facts and compatibility

Require complete native ownership, parsed-expression-origins,
parsed-macro-expressions and source-assignment-inputs. Original binary EX
provides roles even after folding or overload resolution. Exact original
compound-assignment inputs exclude manufactured binary nodes without excluding
independent operators in their RHS. Unary prefixes, dereferences, signatures,
comments, strings and inactive source are not inferred from punctuation.

Check the operator's own LOC, including #Line and macro operands. Wholly
generated operators are skipped: an invocation is not editable expansion
text. This includes macro-generated argument tokens. Runtime-dead parsed
branches are checked; preprocessor-excluded branches are not.

Verify source hashes and token spelling before inspecting immediate ASCII
trivia in the declared encoding. Adjacent block comments, tabs, line endings
and actual underscore continuations separate tokens. An underscore-prefixed
identifier does not. Non-ASCII units cannot equal these ASCII separators.
This small query neither reverse-decodes Unicode nor reparses expressions.
All scratch is root-local. Work is bounded to 32 million steps and findings
to 250,000; publication is preflighted and atomic.

## Pinned evidence

Private image `fb_linter_binary_spacing_candidate.exe`:
`B434BF132A7165FC1F9DFCF11BBBE0327C5B5DAE08206C7DFCAEBF6DDFC65492`.
Successful `BINARY-SPACING-DRAFT-QUALIFICATION02-BUILD.json`:
`0C834510885BC0229A38EEDDC231B9423DAFD084616670F4319F01469F5A42BB`.
The warning-enabled build exited zero without diagnostics or included-source
drift. The compiled main/catalog were immutable generated private files,
not the shared main. This is not current combined-source qualification.

There are 29 distinct passing focused cases across two passing receipts:

- `BINARY-SPACING-DRAFT-QUALIFICATION02.json`, SHA256
  `2DB265AD9B8E46573DB490CC60B1E1105E55E2427280D93E732A3E1785D3C761`:
  23 cases, 15 independently accepted native models, exactly 24 baseline sites
  (15 arithmetic, eight bitwise/shift, one modulo).
- `BINARY-SPACING-DRAFT-EXTRA01.json`, SHA256
  `1110A55FB38782346F45C9BC530A58712D3AE2F015107414FB2688E5A6918E94`:
  ten extra-control cases, nine accepted models. Four cases repeat baseline
  include/no-operator/refusal controls; do not claim 33 unique cases or
  24 distinct models. The receipt explicitly labels its extra-controls scope.

Coverage: per-ID selection; jobs 1/4 exact parity; Linux/Win32/Win64 facts;
UTF-8 BOM and both-endian UTF-16/32; renaming; #Line; suppression; tabs; CRLF;
no automatic fixes; compilerless quiet behavior; included-source ownership;
overloaded operators; compound RHSs; pointer versus unary operations;
scientific literals; concatenation/short-circuit exclusions; field defaults,
array bounds/initializers, enum members, optional defaults and result writes;
QB __Shl; non-BMP characters before a site; stale-source rejection; unavailable
capability and damaged original operand rejection with no partial findings.
These are native facts and actual Windows CLI tests, not Linux runtime proof.

The module and main fixture never changed after the successful build. Only
the controller subsequently added extra tests and corrected an ambiguous '+'
annotation and a string-concatenation identifier-suffix ambiguity. Raw
QUALIFICATION03/04 preserve those test-only failures; neither is called a
passing receipt. BUILD01 preserves the earlier reserved-name compile error.
No unchanged product was rebuilt to correct tests. No compiler was rebuilt.

Final pin check: all 48 EXTRA01 pins match. BASE02's only changed pin is its
test controller; product, main fixture, helpers, producer and independent
reader still match. Both authored BASIC files pass installed-tool static lint
with zero warnings. That compilerless check does not replace native tests.
The current controller defaults run all 29 controls. `--extra-only` allows
focused extra-test repairs without repeating the baseline matrix.

Producer SHA256:
`17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C`.
The final installed-file observation matches the owner's .229 image,
`30D5825DFF80DC899089D588CC8D37F5B151600D5C9E3D45315D36F6DA5F7361`.
E303 is mapped in the live inventory: 624 remain open (351 deferred plus
273 partial). This worker did not perform that promotion or row update.
These three private implementations are not yet counted as mapped.

## Owner next action

After placement/registration, run the controller without --draft or
--extra-only against the actual combined candidate. Default file paths use
src/, fixtures/ and audit-tools/. Then follow the established paired
inventory update, promotion and installed-smoke procedure. Preserve the
private image until acceptance. No broad unrelated matrix is requested.

Formal temporary models/backend files are automatically removed. The three
initial probe files were removed after verification, reclaiming 998,161 bytes;
they are regenerable from the fixture. Only the three authored inputs remain
in the draft directory. No source archive was created.

<!-- end of UPSTREAM-BINARY-SPACING-HANDOFF.md -->
