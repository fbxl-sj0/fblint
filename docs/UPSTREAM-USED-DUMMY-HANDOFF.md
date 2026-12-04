<!-- Project: fb-linter upstream audit
File: UPSTREAM-USED-DUMMY-HANDOFF.md
Purpose: Hand off compiler-backed used dummy local diagnostics and macro access facts.
Responsibilities: Native policy, three-unit producer patch and focused qualification.
This file intentionally does NOT install tools or close inventory rows.
-->

# Used dummy local variables, 2026-10-15

Ready for dedicated-owner adoption and combined qualification: Ruff `RUF052`,
`used-dummy-variable`, proposed explicit-only warning `FBL-NAME-018`, category
`naming`. `USED-DUMMY-READY01.json` freezes14 authored/overlay inputs, three
private replacement objects and the exact compiler/consumer images. The
supplemental `USED-DUMMY-CALL-COMPAT02.json` qualifies the affected existing
CALL-link contract without changing those frozen inputs. Current inventory
remains590 open; this handoff closes no row.

## Original rule and native policy

The [original checker](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_linter/src/rules/ruff/rules/used_dummy_variable.rs)
reports accessed local bindings whose names match the configured dummy regex.
It excludes `_`, dunder names, arguments and bindings shadowing arguments,
as well as globals/nonlocals and non-function scopes. Its optional rename is
unsafe and contingent on shadowing analysis. The
[dunder helper](https://raw.githubusercontent.com/astral-sh/ruff/main/crates/ruff_python_ast/src/helpers.rs)
checks the double-underscore prefix and suffix, without a minimum-length rule.

The native consumer uses original declaration spellings, compiler-selected
variable identities and actual owner chains. It excludes formals, hidden
receivers/results/descriptors, module/namespace storage, fields and compiler
temporaries. It covers real procedure locals, including static locals, arrays,
callback variables and nested lexical scopes. Local constants are a separate
FreeBASIC declaration kind, not variable storage in this naming policy.
Parameter-shadow comparison uses the accepted definition's actual body-variable
identity/name, including FreeBASIC's case-insensitive binding semantics, rather
than guessing from a prototype or source header.

Physical B/ACC observations and new macro access observations establish uses.
Reads, compound read/write operations, addresses, ByRef escapes and indirect
callee uses count. Pure scalar/string writes do not. Element writes use the
array itself and count as accesses. Native OWN binding statements and parsed
NEXT keyword identities exclude matching counter bookkeeping. A dummy loop
counter read by the body still qualifies. Generated writes must not be treated
as reads simply because a macro reference exists.

Every relevant physical reference needs its native role and statement owner.
Complete native declaration spellings, macro observation closure and source
fingerprints are checked before atomic publication. Physical and generated
declarations report at verified declaration tokens or introducing invocations;
logical `#line` names are not invented edit locations. No source-body token
approximation, fixture-name predicate or automatic rename is used.

This is a syntactic binding/access check, not
path-sensitive liveness or proof that a reference executes at runtime.

## Required compiler fact

Private capability124, `macro-source-access-roles`, covers compiler-selected
macro-generated **variable** references. It does not advertise field-only
access classification. The patch is
`build/used-dummy-work/dummy-compiler/macro-source-access.patch` and changes
only these compilation units:

- `parser/expressions/parser-expr-variable.bas`: retain the selected binding's
  return tag instead of discarding a generated reference when B count does
  not increase. Positive tags remain physical B ordinals; negative tags name
  exact existing MR references.
- `tooling/semantic-model.bas`: capture variable MR identities and source
  statement IDs, provide the variable-expression binding wrapper and advertise
  the capability only for full models with macro provenance.
- `tooling/semantic-access.bas`: retain parser-selected access roles in a
  bounded per-module sorted vector. Transparent wrappers preserve the tag.
  Export K role/statement payloads, separate H identity observations and one
  independently checked per-module count. Reset releases the vector between
  modules. Variable tags do not masquerade as capability118 CALL links or
  editable B locations.

Only immutable IDs/roles are retained. No AST/symbol layout, existing public
parser signature, overload selection, runtime ABI or code generation changes.
The link uses the185-object Make-selected graph with three private replacements
and182 shared objects. All185 shared objects remain unchanged. No copied source
tree, shared compiler rebuild, RTL build or installed image replacement occurs.

**Merge warning:** preserve the owner's real capability120 recursion callbacks,
121/122 signed-byte/alias facts and123 type-alias declaration sites. This private
producer advertises unavailable placeholders for those slots; do not replace
their real implementations with the placeholders. The private metadata change
must be merged into the owner's actual current producer and qualified there.

## Linter integration surface

`qualify-used-dummy.py` specifies checked private hooks for a
`DummyVariableRegex` option, defaulting to Ruff's underscore convention:

```text
^(_+|(_+[a-zA-Z0-9_]*[a-zA-Z0-9]+?))$
```

`--dummy-variable-rgx` and quoted INI `dummy-variable-rgx` use case-sensitive
PCRE2 search against the original accepted spelling. This is FBLint's native
regex engine, not a claim of Rust-regex syntax compatibility. CLI overrides
config normally; an empty configured expression is valid and matches all
otherwise eligible names. Invalid expressions are rejected. Compilation,
nesting, match work, total work and source/finding storage are bounded.

The private main adds help/settings/explanation, option-value prescan,
catalogue registration, contract/constant retention and context dispatch.
The consumer is included after the native include module, where the existing
local spelling, declaration-site and regex support is available. Explicit
selection is required even when a regex is configured. The installed B73
producer cannot provide the new fact: selection refuses with a clear analysis
failure, rather than publishing guessed or partial results.

## Final qualification

The ready manifest records46 focused controls and13 independent full models:

- `USED-DUMMY-QA01.json`:20 controls/five independently read models, ten exact
  baseline sites. Physical scalar/string writes, unused counters, parameters,
  parameter shadows, globals and dunder names remain quiet. Array stores,
  static locals, escapes, callbacks, compound accesses and macro reads qualify.
  Linux/Windows32/64, text/binary, UTF-16, jobs, live generation, selection/
  ignore, suppression, fix-without-edit and case-sensitive regex search pass.
  Six missing capability/count/role/H/access/owner controls refuse atomically.
- `USED-DUMMY-EDGES02.json`:19 controls/three models, eight exact macro boundary
  sites. All six advertised access roles, nested expansions, mixed generated
  reads/writes, string writes, macro NEXT bookkeeping, generated declarations
  and parameter shadows pass. Included and remapped sites, actual two-root
  jobs1/4 object/order parity, group/default behavior, configured non-underscore
  names, empty regex, CLI override, all four dialects and public option surfaces
  pass. EDGES01's QB initializer was an invalid fixture; split declaration and
  assignment in EDGES02 uses the same images.
- `USED-DUMMY-PRODUCER02.json`:five producer contexts/four models. Linux/Win32 C
  and Win64 GAS64 output is byte-identical with full export on and off. Bindings
  mode advertises the fact unavailable with no payload. Two source units have
  independent counts `[1,1]`, proving per-module reset. PRODUCER01 used the
  capability's enumeration slot where the wire actually carries module identity;
  PRODUCER02 corrects that test oracle, without rebuilding the producer.
- `USED-DUMMY-SOURCE01.json`:strict lint is clean for all six changed FB files.
  The public legacy producer produces an accepted model but the selected rule
  refuses specifically for absent macro access roles. A separate native
  SIZEOF/LEN/LBOUND/UBOUND macro query model validates four read observations,
  including folded/unevaluated query contexts. These are not runtime executions.

`USED-DUMMY-CALL-COMPAT02.json` adds two focused comparisons/four independent
models, bringing the supplementary total to48 controls/17 models. Existing
macro CALL-link selected names and multiplicities match the frozen85C5BED2
object-graph baseline: zero links in the core fixture and one real link in the
macro boundary fixture. Public B73 predates that contract; COMPAT01's attempted
comparison against it is preserved as a wrong-baseline failure, not a compiler
regression. No broad recursion suite was repeated.

The actual private consumer build is warning-free, with zero source-read and
later drift. Final freeze rechecks947 pins, including480 canonical linter
build inputs and the compiler graph/source/runtime pins. Source lint has zero
errors, warnings or info across the consumer, two fixtures and three overlays.
There are seven final atomic refusals including the legacy producer.

Consumer:
`B25D4B693C6508071F0776E979D16B92C37D6F2F5A327252342656781D57C0BE`.
Private producer:
`2F3F11BCD9818349CE955B6E6BF5B4C7A2518CC6E4817ACD351607C1DBD41A60`.
Installed linterBD09C9B7 and public producerB73CDB58 remain untouched. The first
private producer's broader field capture was narrowed to the actual variable
parser boundary before qualification; its one image slot was reused, not
archived. Temporary build/probe/qualification scratch is removed. Retained
objects are the three needed private replacements, not generated assembly.

## Owner action

Adopt the three-unit fact patch while retaining real peer capabilities, apply
the narrow consumer/options/catalogue/retention hooks and qualify the actual
combined pair with the focused controllers. Route their private image constants
in owner-owned copies; preserve these frozen worker inputs. Recheck the affected
CALL-link contract, perform installed acceptance, then reconcile only the exact
Ruff/RUF052 CSV row and durable generator override. No installed closure,
whole-source lint, cross-root liveness or native Unix execution is claimed here.

<!-- end of UPSTREAM-USED-DUMMY-HANDOFF.md -->
