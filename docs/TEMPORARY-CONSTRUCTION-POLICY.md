<!--
    Project: fb-linter upstream audit
    File: TEMPORARY-CONSTRUCTION-POLICY.md
    Purpose: Record explicit temporary-construction policy and compiler handoff.
    Responsibilities: Exact scope, native contract, qualification and limits.
    This file intentionally does NOT claim inferred lifetimes or an installed release.
-->
# Explicit temporary construction

Checkpoint `.152` implements `FBL-UDT-001`, the useful FreeBASIC counterpart of
LLVM's [fuchsia-temporary-objects](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/temporary-objects.html).
The [upstream matcher](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/fuchsia/TemporaryObjectsCheck.cpp)
selects exact configured record types in explicit temporary or functional
construction. It does not propagate a restriction to derived types or treat
every constructor call as temporary construction.

## Policy

Use an exact qualified-name list, empty by default:

```text
fb_linter_easy_candidate.exe --select FBL-UDT-001 --disallowed-temporary-types "Guard;Nested.Lease" project.bas
```

The configuration key is `disallowed-temporary-types`. Names use FreeBASIC dots
and case-insensitive identity. The existing bounded qualified-name validator is
reused; empty components, wildcards, metadata fields and overlong names are not
accepted. Alias expressions resolve to the underlying record. Listing an alias
alone does not prohibit its target. Listing a base does not prohibit a derived
record.

The check covers compiler-selected constructors in written `Guard(...)`,
`Alias(...)`, `TYPE<Guard>(...)` and context-inferred `TYPE(...)` expressions.
It includes initializers, inferred `VAR`, arguments, returns, array elements,
WITH, includes, macros and unevaluated SIZEOF/TYPEOF queries. A syntactic
construction still counts when later lowering elides the temporary into named
storage. This is a project syntax policy, not a claim that an allocation or
runtime construction happens on every path.

Named default construction, named argument-list construction, implicit
conversions/copies, returned factory values, BASE initialization and NEW/NEW[]
do not trigger it. Constructor-free records do not acquire a fictitious
constructor. These are distinct native grammar paths, not exclusions based on
variable names or source substrings.

Findings use fresh decoded physical type/TYPE tokens, or the outermost physical
macro invocation when the opening itself is expanded. An argument-value macro
does not move a written type token. Logical LINE names do not replace physical
identity. Existing ignore, suppression consumption, include deduplication and
atomic publication apply. `--fix` does not rewrite construction or lifetime.

## Native facts and handoff

The compiler previously consumed CALLCTOR temporaries during declaration and
argument lowering. Later AST presence or absence could not prove the original
explicit construction. The following small changes retain that original fact:

- `parser/parser.bi`: optional source-site argument to the internal cCtorCall.
- `parser/expressions/parser-expr-function.bas`: publish the selected constructor
  before CALLCTOR storage can be redirected or elided. Omitted source sites
  preserve the existing NEW and BASE behavior.
- `parser/expressions/parser-expr-atom.bas`: pass the actual written UDT or alias
  token from the two explicit type-expression paths.
- `parser/intrinsics/parser-quirk-casting.bas`: pass the TYPE token for explicit
  and context-inferred anonymous type expressions.
- `tooling/semantic-expressions.bi`: declare the neutral observation hook.
- `tooling/semantic-model.bas`: bounded per-module observations, independent
  physical/macro receipts, completion count and additive capability.

Schema 27 remains unchanged. Full models advertise
`temporary-construction-inputs=available`; bindings-only and expression-only
exports explicitly advertise it as unavailable and emit no observations or
completion claim.

Each selection is a K property on the actual underlying type:

```text
K symbol <type-id> temporary-construction:<module-ordinal> <payload>
payload = selected-constructor TAB statement-id TAB source-context-id TAB opening-macro-id
```

The ordinal is local to a module and begins at one. A LOC on its source context
uses the same property role and retains the original opening token. Expanded
openings also have an MR on the type with that role. A module's global namespace
owns `temporary-construction-count:<module-id>`. Consumers require contiguous
observations, the exact count, matching constructor/type ownership and matching
statement/source/macro identity. Independent opening receipts reject a removed
selection even if its advertised count was reduced too. Growth follows bounded
observed input, never an untrusted advertised count.

These facts are useful to other compiler consumers. They describe original
source grammar and selected symbols, not linter policy, materialized storage,
escape analysis, lifetime duration or unconditional execution. A language
service may use them without adopting the denylist.

The independent reader is `tests/semantic-sidecar/semantic_temporary_construction.py`,
called from `sidecar.py`. The committed native regression is
`test_original_temporary_construction_before_elision` in `test_sidecar.py`.
These compiler files and tests are the handoff set for another compiler checkout.
Do not copy private producer executables as source integration.

The linter changes are isolated in `src/fb_linter_temporary_construction_rules.bi`
with minimal options, config, retention, dispatcher and catalog hooks. The
fixture and tests are `fixtures/test_temporary_construction_semantics.bas`,
`test_temporary_construction_semantics.ps1` and
`audit-tools/test-temporary-construction-facts.py`. Inventory regeneration must
retain the `.152` reviewed override.

## Verification and limits

`UPSTREAM-AUDIT-TEMPORARY-CONSTRUCTION-152-QUALIFICATION.json` is the scoped
receipt. It joins one drift-free source-read candidate, one drift-free native
compiler build, 53 focused policy cases, 22 independent fact cases, three native
compiler tests across four backends, and adjacent naming/default-call/global
construction plus product CLI gates. All qualified results use the same pinned
candidate and producer.

Generated program bytes match full export, disabled export and the preceding
compiler across GCC, GAS64, LLVM and Clang representations for Windows and
Linux x86-64. Reduced models retain byte parity without claiming these facts.
This is frontend/emission proof, not native Linux execution.

Earlier failed harness runs and a candidate overlapping a taint-file edit are
not qualified. The final build has no source-read drift. Later shared source
changes are listed separately; they are not whole-tree or combined release
proof. The installed linter, installed SDK and other workers' pinned producers
are unchanged.

One adjacent run exposed an audit-controller assumption: it passed the current
link SDK as `OldCompilerPath`, expecting it to lack naming facts. The installed
baseline also accepts that SDK's model. The controller now passes an older
image only when explicitly supplied. Its initial failure remains recorded; the
affected suite is rerun separately and its schema/capability refusal controls
remain intact. Optional legacy-image cases are explicitly skipped without a
verified older image, not reported as passes.

Installed-linter source review covered eight changed FreeBASIC inputs with
zero errors and 19 warnings, using strict lexical checks without semantic
self-compilation. This is not a warning-free semantic review of the compiler.
All test scratch is bounded and removed after native completion. Existing
policy-blocked cleanup items from `.151` are unchanged; no new source trees or
executable archives are created.

<!-- end of TEMPORARY-CONSTRUCTION-POLICY.md -->
