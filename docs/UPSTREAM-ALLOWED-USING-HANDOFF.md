<!-- Project: fb-linter resolved namespace policy
File: UPSTREAM-ALLOWED-USING-HANDOFF.md
Purpose: Transfer compiler-backed exceptions for the existing broad USING rule.
Responsibilities: Native proof, exact qualification and minimal adoption delta.
This file intentionally does NOT install tools or award inventory credit.
-->

# Resolved namespace exceptions

Private-ready enhancement of existing FBL-INC-015, corresponding to explicit
namespace exceptions for Clippy wildcard_imports. No new diagnostic ID is added.
The original rust-1.90.0 implementation and both licenses are pinned in
build/allowed-using-work/upstream/PIN01.json. The official reference is
https://clippy.rust-lang.org/stable/index.html#wildcard_imports.
Dedicated integration retains sole ownership of shared composition and acceptance.

## Policy

```text
--select FBL-INC-015 --allowed-using-namespaces "One.Prelude;Two.Prelude"
```

The matching INI key is allowed-using-namespaces. Names are case-insensitive and
may carry an optional leading root dot. Each entry matches the complete native
namespace ancestry. Prelude does not allow One.Prelude, and One does not allow
One.Prelude. A comma statement is exempt only if every resolved operand is
allowed. Relative names, repeated imports and macro invocation sites use their
actual native bindings. Inactive source and comment text do not become imports.

Empty configuration preserves the existing rule's behavior and requirements.
FBL-INC-016's independent global-header policy still reports an allowed namespace
import in a header. There is no guessed Prelude/test convention, selective import
rewrite, automatic fix, default exception or default-profile change. This packet
does not claim every Rust-specific wildcard_imports exception.

Input is bounded to 128 names, 4096 bytes per complete path, 128 bytes per native
identifier component and 32768 total bytes. Malformed paths, wildcard syntax and
duplicates after case/root normalization are configuration errors with exit 2.

## Semantic proof

The existing compiler already exports the necessary native import, recipient,
lookup/application, lifetime and source-policy facts. The helper reuses the
qualified unused-namespace closure rather than resolving names from source text.
Every counted import operand must belong to an accepted USING statement and
resolve through actual namespace ancestry. Exempt operands must also pass native
binding, physical source or outer macro invocation and current digest validation.
Quiet exceptions cannot hide malformed journals or missing lookup relations.
Publication remains atomic across all modules. Work and scratch budgets are
finite and invocation-owned. A source proved to contain no accepted USING needs
no extra namespace proof. No fbc change is necessary for this enhancement.

Producer SHA-256: `38715FE1837745B2DDB697337D4902B60FC1193B7855768F558E3F6A3974841B`.
Consumer SHA-256: `0C1E9D2E955C8769BC45C21694BE981B427B13D06975E5154DE8277E586F073B`.
READY SHA-256: `69F348C1F1D6670EAB075DD6C89400AC6E8A56CC7A99223BB438979F6A35EB96`.

The namespace producer retains its recorded source-cut boundary: the historical
binary does not qualify later edits to shared compiler C ABI inputs. The sealed
parent's frozen integration-owned semantic status reporter is inherited unchanged.
Neither file is owned by this patch.

## Qualification

The final image passes 11 direct policy/selection checks over 11
accepted USING statements; 45 damaged semantic-data refusals;
11 config, automatic export, workers, measured cache and stale
source checks; 14 encoding/target/transport/actual-use/header and
older-producer checks; 12 invalid configuration controls;
and 3 exact parent comparisons. Real two-module acceptance and
late-module capability loss also verify atomic publication. All 8
final gates identify the same consumer and producer. The old producer continues
to work with empty configuration and refuses configured exceptions when its
required facts are unavailable. Five cache transitions are directly measured.

Installed strict source lint reviews 19 authored and
overlaid BASIC files. Its exact summary is `{"applied_fixes": 0, "errors": 0, "files": 19, "fixed_files": 0, "info": 0, "planned_files": 0, "planned_fixes": 0, "type": "summary", "warnings": 2}`.
Advisories and source hashes are pinned in ALLOWED-USING-LINT01.json; this is
focused source review, not a claim of whole-tree semantic acceptance.
The inherited naming help line is 416 characters against the configured 400-character
line limit. The new parser's Print is intentional CLI validation followed by exit
status 2; it is user-facing option feedback rather than debug logging. Both
advisories are reviewed and retained.

## Adoption

ALLOWED-USING-ADOPTION01.json and allowed-using-consumer.patch contain the exact
three-file owned delta against sealed declaration-order parent preimages. Native
git apply --check and bounded scratch replay reproduce every postimage. Compose
the new allowed-namespaces helper, existing import collector/exemption guards,
and main option/config/help/include plumbing into current shared source. Regenerate
the worker/cache registry outputs; do not replace current main with a historical
overlay. The actual compiled source/include closure and all private evidence are
pinned by ALLOWED-USING-READY01.json.

Shared acceptance, installation and inventory disposition remain pending with
dedicated integration. Private inventory credit is zero. Reservation READY/released;
no successor reservation is held here. The global rule implementation goal remains
active.

<!-- end of UPSTREAM-ALLOWED-USING-HANDOFF.md -->
