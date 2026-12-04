# Pylint duplicate-code handoff

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

## Result

The private packet implements Pylint `R0801 duplicate-code` as explicit-only
`FBL-DESIGN-022` for FreeBASIC projects.

The rule finds maximal runs of compiler-selected statements repeated across
distinct physical files. It uses schema-27 statement order, lowered ASTs,
canonical bindings, selected calls and operators, normalized values and native
types. It does not compare source lines.

The default threshold is four statements, matching Pylint's default of four
meaningful lines. `--min-duplicate-statements` and the matching configuration
key accept a non-negative integer; zero disables collection and matching.

Procedure signatures are intentionally excluded. Comments are not semantic
statements, and macro-generated or unmapped statements form comparison
barriers. Local, formal, receiver and result identities are normalized by
compiler-defined roles while use relationships remain exact. External calls,
fields, variables and types retain stable qualified identities.

## Safety and resource proof

The detector collects one private project index while each accepted model is
current. The main scan stays single-owner even when semantic compiler prefetch
uses multiple jobs.

Every comparable statement requires:

- an accepted current schema-27 model and available `lowered-ast` capability
- a parsed `ST`/`STE` pair and mapped physical opening token
- exact statement, procedure and lowered-node ownership
- complete selected constant, operator, conversion, call and type facts
- stable local roles or stable qualified non-local identities
- no temporary identity, call copyback, macro origin or opaque procedure body

Unsupported but valid statements become barriers, so matching never bridges
an unproved operation. Missing required facts, contradictory copies of one
included procedure, exhausted work, memory, representative or publication
budgets fail the selected rule atomically before any finding is published.

The implementation stores at most 50,000 procedures, 500,000 statements,
100,000 pending findings and 64 MiB of fingerprint text. A hash bucket keeps at
most 500 exact representatives. Two independent bounded hashes only select
candidates; full statement keys decide equality, so collisions cannot create a
finding.

The source scan cache is bypassed only while this project-level rule is active.
Semantic compiler and result caches remain available. This prevents cached
per-file findings from hiding a file from the project collector.

## Qualified behavior

`duplicate_code_alpha.bas` and `duplicate_code_beta.bas` produce exactly three
ordered findings at beta lines 9, 19 and 28:

- six statements with renamed parameter/local/result identities and equal
  decimal, hexadecimal and binary values
- five statements with deliberately different procedure signatures
- five statements containing a structured `For` loop

Same-file duplication, macro-expanded statements, changed literals,
operators, binding relationships and selected callees stay quiet. Findings
name the earlier physical file and line and report the maximal semantic
statement count.

`DUPLICATE-CODE-QUALIFICATION01.json` records:

- identical findings for Win64, Win32 and Linux compiler targets
- Win64 jobs 1 and jobs 4 parity
- threshold 6 reporting only the six-statement clone
- threshold 7 and threshold 0 reporting nothing
- line-local suppression and forced-unsuppressed behavior
- zero findings without semantic analysis
- atomic refusal when `lowered-ast` is unavailable
- one private catalogue entry and a current explanation
- native runtime parity for both primary fixtures, each printing `23`

The installed strict nonsemantic linter reports zero errors, warnings and
informational findings across the product module and three authored FreeBASIC
fixtures. That focused result is recorded in `INSTALLED-SOURCE-LINT01.json`.

## Upstream pin

`UPSTREAM-PYLINT.json` pins Pylint main revision
`2fc059187cdd6e9eb332f7b6747c183f111599c5` and tree
`86344294ad9add6129852e5fbeb1a0a4dbe5153c`.

The pin retains and hashes the checker, unit tests, tool documentation, rule
documentation, good and bad examples, and license. The implementation carries
forward these upstream intentions:

- default minimum of four meaningful lines
- zero disables the check
- comments, imports and signatures do not establish a clone
- successive matches coalesce into a maximal region
- pathological repeated input has an explicit bounded policy
- comparison occurs between files

FreeBASIC semantic statements replace Pylint's stripped Python lines. This is
deliberately stronger than textual normalization and does not reuse Python AST
or reporter code.

## Integration inputs

Private work directory: `build/duplicate-code-work`

Product module:

- `fb_linter_duplicate_code.bi`
- SHA-256 `917DEC016B5E4D5210DBF2C47214E47C8216BA2E68DAC65D9AEEB7F2EAE7DD50`

Private shell and reader inputs:

- `fb_linter_duplicate_code_product.bas`
  `13137594E3E57C921C76681B19940A88EAE4AF8F3CEF1F907108AE6A2A2DBA97`
- `fb_linter_rule_catalog.bi`
  `D7AEB94ED50542D0A56FFCE59E8450F13DE1FA1AB44EC9A7782C57D108A25E67`
- `fb_linter_semantic.bi`
  `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `fb_linter_semantic_contracts.bi`
  `AAB8915E846DFEAE1DC73F0C776D68F8A85EF9824F878657E4EF71800C1B04E3`

Private candidate:

- `fb_linter_duplicate_code_candidate.exe`
- SHA-256 `4B69EB61938CD6A1FDCBB3BA19A0A052EA3CCFD614A7D905F1887A647688D3F2`

Receipts and pin:

- `DUPLICATE-CODE-QUALIFICATION01.json`
  `E26B8E8D0ED623F64B760B6FABC7C39E04C2BDE5EBFEE0D4658DB4B05B2054CD`
- `INSTALLED-SOURCE-LINT01.json`
  `7BFC07649CAC01A497C7A6EF38326EBC16CC356D592E7E765DE3BB9C2BAC763C`
- `UPSTREAM-PYLINT.json`
  `DDE863E188F9CA3F3FF29EAD75FF22E0EB8290B5449489DBACF93B7E7A98899D`

Six real target models and diagnostics are retained in the work directory.
Their individual hashes are recorded in the primary qualification receipt.

## Shared-input proof

The qualification controller verified these shared hashes both before and
after the matrix:

- `src/fb_linter.bas`:
  `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- `src/fb_linter_rule_catalog.bi`:
  `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- `src/fb_linter_semantic.bi`:
  `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `src/fb_linter_semantic_contracts.bi`:
  `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`

Tool identities during qualification:

- installed linter:
  `30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867`
- installed compiler:
  `4BCCE8096FB99F75AAEA6C9EF732DB50B70AB990ABB86E912F55533CF2FF5D19`
- semantic compiler:
  `4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`

No fbc, semantic producer, installed image or shared linter file changed. The
measured schema-27 contract already supplies every required semantic fact.

## Integration instructions

Dedicated integration owns all shared adoption and combined qualification.

Adopt the product module as `src/fb_linter_duplicate_code.bi`. Reproduce the
private shell delta in the current shared `src/fb_linter.bas`:

- add `DEFAULT_MIN_DUPLICATE_STATEMENTS = 4`
- add `Options.DuplicateCodeMinStatements`
- support `min-duplicate-statements` in config, settings, help and CLI
- include the module after `fb_linter_formal_spans.bi`
- call `DuplicateCodeCollectRoot` after each FreeBASIC context pass
- call `DuplicateCodeBeginRun` after scan-cache initialization
- bypass scan-cache loads while the rule is active
- call `DuplicateCodeFinishRun` after the source loop and before final context
  publication
- add the `FBL-DESIGN-022` explanation

Add `FBL-DESIGN-022` to the generated catalogue and increment its count. Add
the selected rule to `SemanticContractRulesEnabled` so contract and lowered
AST retention activate when it is the only selected rule.

Update the Pylint `R0801 duplicate-code` inventory row from deferred to
implemented with the semantic and explicit-only boundary. Add the rule to the
public rule documentation and example configuration before regenerating any
derived catalogue or inventory outputs.

Run combined build, installed acceptance, current-tool qualification and the
normal catalogue/inventory consistency checks using the integration task's
current shared inputs. Do not replace current shared files wholesale with the
private shell or reader copies.

## Remaining boundary

The first implementation intentionally does not compare clones within one
physical file, macro expansions, generated/unmapped statements, opaque
procedure bodies, copyback calls, compiler temporaries or statements whose
lowered trees cannot be proved stable. Procedure signatures are ignored by
design. No automatic extraction is offered because a mechanically created
procedure can change evaluation order, visibility, lifetime or error flow.

Dedicated integration owns promotion, public inventory credit and combined
acceptance. This packet makes no installed or whole-linter completion claim.

<!-- end of UPSTREAM-DUPLICATE-CODE-HANDOFF.md -->
