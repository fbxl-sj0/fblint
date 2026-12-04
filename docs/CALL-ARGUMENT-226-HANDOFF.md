# Common CALL argument contract handoff, .226

Project: fb-linter / fbc semantic reader integration
File: CALL-ARGUMENT-226-HANDOFF.md
Purpose: Record the current qualified pair and completed native argument validation.
Responsibilities: Installed identities, validation evidence and remaining reservations.
This file intentionally does not reserve another family or close the overall goal.

The installed `.226` pair passes all five smoke checks and its source freeze
is closed. The compiler and adjacent compiler pointer remain unchanged.

| Tool | Path | SHA-256 |
| --- | --- | --- |
| Installed linter | `C:\fblint\fb_linter.exe` | `64FAD58F20842489050B9178FA6512F6A73A29786D7DC0141156CA68EE172DE2` |
| Semantic compiler | `C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe` | `E8930592CBA7C9A3B1DA295175A81FBC0D7E32C16C75418130A5DE2CDF15D209` |

The fixed integration candidate matches the installed linter. The one fixed
linter rollback retains `.225`. The compiler rollback slot, ordinary compiler
and preserved `.199` producer were not modified.

Both readers now validate `argument-count` against each CALL's native right-edge
ARG chain. Every ARG belongs to a CALL/ARG right-edge chain. Hidden receivers
and defaults count as ARG nodes. An ARG's left operand may contain a separate
nested call and does not extend the outer list. Validation is linear; the native
reader reuses/reset its existing row scratch, and the independent reader's
local edge index is released after validation. Neither reader infers source
order, formal arity, external effects or machine-level hidden ABI arguments.
The existing compiler already supplies the necessary observations; no new
capability or compiler rebuild is needed. Reduced models without N records
keep their existing behavior.

`CALL-ARGUMENT-226-QUALIFICATION.json` pins:

- Five successful focused compiler methods across GCC, Clang and LLVM, covering
  zero/fixed/variadic calls, defaults, nested calls, 201 arguments, copyback and
  malformed counts or ownership. CONTRACT02 and CONTRACT03 are passing logs;
  CONTRACT01 is historical to a corrected test-harness model-path error.
- 38 affected controller cases: 36 candidate cases and two baseline controls
  proving `.225` accepted damaged counts when NUM-050 was not selected.
- Seven candidate atomic refusals; damaged counts and orphan chain roles reject
  in both readers. Selecting DECL-012 proves rejection is in the shared reader.
- All 42 existing grouping cases, including 29 upstream matrix sites.
- Clean static lint on the changed AST reader; the main file changes only its
  ruleset string, retaining the prior 58 existing static advisories.
- Five installed smokes: version, variadic sites, callbacks, strict branch and
  global count refusal with NUM-050 excluded. Automatic compiler discovery
  works, and refusals publish no findings.
- Zero source drift and 784 matching qualification pins before promotion.

The initial ordered default gate retains all 247 findings but takes 39.243245
seconds, above its historical 30-second ceiling. One bounded comparison on the
same current machine measures `.225` at 40.093306 seconds and `.226` at
37.570821 seconds, with identical ordered output. Both versions exceed the
historical absolute ceiling. AST validation measures 226/243 ms. This release
qualifies output correctness and absence of a material regression against the
contemporaneous installed baseline; it does not claim the absolute ceiling
passed. The failed timing receipt and paired diagnostic are retained. No
unrelated tuning, broad matrix or repeated performance loop was performed.

Native Linux execution is not claimed. No inventory regeneration or audit
closure was performed; 626 upstream entries remain open.

The assigned easy worker's NUM-041 paths remain reserved and untouched.
Consume `macro-numeric-payloads` and `original-float-provenance` as documented
in `NUMERIC-MACRO-224-HANDOFF.md`, update the old generated-prefix uncertainty
guard, then return complete rounding qualification and current pins to the
integration owner. The common compiler prerequisites are already installed.
Keep shared inputs stable throughout the next qualification boundary.

The subsequent inventory-only reconciliation updates the existing NUM-050 and
partial NUM-041 rationales to the installed state and persists both generator
overrides. Six fresh/stale reducer controls pass without catalog collection or
full generator execution. Identities, dispositions and the 626 open count are
unchanged. Current metadata hashes are in `INTEGRATION-STATUS-226-INVENTORY.json`;
older inventory hash receipts remain historical. No compiler/product source,
installed image, reserved worker file or runtime qualification was changed.

<!-- end of CALL-ARGUMENT-226-HANDOFF.md -->
