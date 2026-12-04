# clang-tidy and Clippy branch-clone handoff

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

## Result

The private packet extends existing `FBL-BOOL-009` from compiler-selected
single-statement inline `If` arms to compiler-selected statement sequences in
block `If`, `ElseIf` and `Else` arms.

The implementation is a conservative FreeBASIC counterpart to clang-tidy
`bugprone-branch-clone` and Clippy `if_same_then_else`. It compares ordered
semantic statement keys, not source text. It therefore recognizes equal
compiler values such as `10` and `&hA`, equal selected calls, adjacent
`ElseIf` clones and non-adjacent repeated arms in one `If` construct.

The diagnostic remains advice-only. Its message explicitly preserves
condition evaluation when simplifying, and no automatic control-flow edit is
offered.

## Safety proof

The consumer uses the existing schema-27 `if-arm-inputs` contract. The model
already records each arm's construct identity, ordinal, mode, exact direct
statement count, first statement and ordered `if-arm-statement` membership.
No compiler extension is required.

A block arm is comparable only when all of the following hold:

- the arm and enclosing construct have complete, validated closure records
- every direct statement has exactly one ordered membership record
- every retained statement has a complete compiler-selected AST key
- selected names have canonical compiler bindings and compatible owners
- selected constants, operators, conversions, calls and arguments agree
- the arm contains no declaration, label, transfer, nested structural node,
  copyback, temporary identity, opaque node or incomplete source site
- all indexing, tree walks, sequence keys and pending publications stay within
  the existing bounded work and memory limits

Membership is indexed once before comparisons. This keeps long `ElseIf`
chains linear during arm construction. Each later arm receives at most one
diagnostic even if it duplicates several earlier arms.

Any malformed required observation or exhausted budget fails the rule
atomically. Unsupported but valid arm contents remain quiet. Existing inline
behavior is retained at its one-statement, two-arm boundary.

## Qualified behavior

`branch_clone_boundaries.bas` contains nine exact findings at lines 20, 31,
41, 52, 66, 75, 77, 86 and 196. They cover:

- exact two-statement block arms
- compiler-normalized decimal, hexadecimal and binary constants
- equal compiler-selected calls
- adjacent equal `ElseIf` bodies
- a non-adjacent repeated `Else` body
- three equal arms, with one finding on each later arm
- an equal one-statement block pair
- the established single-line inline form

Quiet controls cover different values, statement order, targets, operators,
calls, arguments and arm lengths. Declarations, transfers, nested control flow
and colon-chained inline statements also remain quiet.

`BRANCH-CLONE-QUALIFICATION01.json` records:

- identical ordered findings for Win64, Win32 and Linux text models
- Win64 jobs 1 and 4 parity
- all four findings from the existing inline regression fixture
- line-local suppression and forced-unsuppressed behavior
- zero source-only semantic findings
- atomic refusal when `if-arm-inputs` is unavailable
- one private catalogue occurrence
- native runtime parity ending in `BRANCH_CLONE_RUNTIME_PASS`

Five authored FreeBASIC files pass the installed strict nonsemantic linter at
0 errors, 0 warnings and 0 informational findings.

## Upstream pins

`UPSTREAM-RULES.json` pins LLVM revision
`8decc32fd15a07e95f30c2e7229bc1e549cf0977` and Clippy revision
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16`. It records SHA-256 values for
the clang-tidy checker, header, test and documentation, plus the Clippy
implementation helpers and two UI tests.

The FreeBASIC adaptation retains clang-tidy's comparison against all earlier
arms in one `If` chain. Clippy's adjacent-window behavior is a subset of this
policy. The implementation does not use either project's language-specific
rewriter or textual-normalization machinery.

## Integration inputs

Private work directory: `build/branch-clone-work`

Product module:

- `fb_linter_equivalent_branch_rules.bi`
- SHA-256 `88C65982792CFD8E587FB18B2D46B9820B7504FBA665D4D44BF162846CC50699`

Private candidate:

- `fb_linter_branch_clone_candidate.exe`
- SHA-256 `379E16610ABF4BD7864794C2775A135D5CBA0DE9D5ECC25FC0FF3FCC9F2FFE25`

Primary qualification receipt:

- `BRANCH-CLONE-QUALIFICATION01.json`
- SHA-256 `45A1E26D50144F697F8595DC9223BD3FC3783ABD9F3B8FE2BC87DCF7EAFB10A3`

Installed source-lint receipt:

- `INSTALLED-SOURCE-LINT01.json`
- SHA-256 `DA993B4E58EC6E6FC49EFA7DBE1D077B9A5217F10536B1AF9847628F95B0A58C`

Upstream pin:

- `UPSTREAM-RULES.json`
- SHA-256 `9148EE742E9D6A44887700E8053D16A0589451C4FC24E18431DB6CC03F895189`

Retained real Win64 model and diagnostics:

- `branch-clone-win64.fbcsem` SHA-256
  `4E224C1BAB8A47A72C6E63807A833E8270E28A954003C644D2D98AC997E00AA6`
- `branch-clone-win64.fbcdia` SHA-256
  `A2E96CB8D316E2F77925515DA19FF86F7AD7E3C442E3418468CA27884107DCD4`

The Win32 and Linux models are retained alongside their hashes in the primary
receipt. The private shell, catalogue, semantic reader and contracts are
frozen copies used only to qualify the product-module replacement.

## Shared-input proof

The following shared hashes were unchanged after qualification:

- `src/fb_linter.bas`: `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998`
- `src/fb_linter_semantic.bi`: `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7`
- `src/fb_linter_rule_catalog.bi`: `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514`
- installed `fb_linter.exe`: `BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`
- semantic compiler: `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`

Schema 27 already supplies every required fact. No FBC, semantic producer,
shared reader, main-program, catalogue or installed-image change is justified
by this packet.

## Integration notes and remaining boundary

Dedicated integration should replace only
`src/fb_linter_equivalent_branch_rules.bi` with the product module, then use
its current shared build inputs for combined qualification. The existing
include, dispatcher call, catalogue entry and selected-rule semantic retention
already activate `FBL-BOOL-009`; no new wiring is needed.

Update the existing clang-tidy `bugprone-branch-clone`, Clippy
`if_same_then_else` and Ruff `SIM114` inventory descriptions to credit ordered
block `If` arm sequences while retaining a partial disposition. The historical
inline implementation note and `docs/RULES.md` summary also need current
wording. Do not credit Clippy `branches_sharing_code`; moving common prefixes
or suffixes is a different safety problem.

The remaining boundary includes `Select Case` arms, `IIf` conditional
expressions, nested identical-condition diagnostics, declarations, labels,
transfers, loops, returns, nested control-flow statements, unsupported opaque
AST nodes and automatic fixes. Full clang-tidy coverage therefore remains
partial after adoption.

Dedicated integration owns shared adoption, documentation and inventory edits,
combined and installed acceptance, promotion and inventory credit. No shared
adoption or whole-linter claim is made here.

<!-- end of UPSTREAM-BRANCH-CLONE-HANDOFF.md -->
