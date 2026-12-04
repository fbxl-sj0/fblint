# Late initialization: FBL-DECL-034

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined/installed acceptance, promotion and inventory credit.
This packet changes no shared build input or installed tool.

Clippy `needless_late_init` is pinned to revision
`3bab72760884584f001c58f05cfe63c27db5158b`. The original checker, UI source,
expected diagnostics and fixed source are retained unchanged under
`build/late-init-work`. `upstream-sources.json` records their URLs and SHA-256
identities. The checker finds the first use of an uninitialized local and
recognizes direct assignment or parallel assignments across complete IF/MATCH
arms. Its optional grouped form constructs a Rust tuple initializer.

## FreeBASIC predicate

`FBL-DECL-034` is an explicit-only `decl` warning. It joins original DIM typing
inputs with compiler-bound source references, exact statement ownership,
accepted access roles, assignment selections, block ancestry and complete
IF-arm inventories. A declaration with no explicit initializer or scalar
`= Any` is eligible. Explicit initializers, inferred VAR declarations, static,
shared, external, parameter, reference, array and function-result storage are
distinct and are excluded.

Ordinary FreeBASIC locals are already zero-initialized. This is initialization
style advice, not an uninitialized-read diagnostic. Every reference in the
first-use statement or selected IF construct must be one of its proven direct
assignment destinations. RHS reads, IF/ELSEIF condition reads, compound first
writes, and incomplete branch coverage prevent the advice. The first use must
stay in the declaration block, or be a complete IF in that block. Explicit
SCOPE wrappers containing only the arm assignment are allowed. Scope symbol
owners are followed to their source procedure; physical line nesting is never
used. Multiple numeric names in one DIM retain independent binding identities.

Eligible values include native scalar/string/pointer storage and UDTs whose
complete field and special-member facts prove trivial value behavior. User or
generated constructors, copy operations, assignment operators, destructors,
virtual state, inheritance, managed aggregate fields and unknown layouts block
aggregate advice. An address escape, ByRef use or unknown source access blocks
the local. Available source access roles can be partial for the compilation
unit; every candidate reference must nevertheless have a usable role. Missing
roles are not guessed from spelling or lexical position.

Managed String declarations retain their cleanup position relative to other
managed/lifetime-bearing declarations in the same block. A prefix index detects
crossed cleanup registrations; nested lifetimes that finish in another block
are separate. Grouped managed declarations are kept when moving one name
would change their registration order. Plain scalar/POD values have no such
cleanup work. All helpers use private scratch and leave shared model indexes
unchanged. Scope headers are indexed once, avoiding an arm-by-block scan.

FreeBASIC has a selecting IIF expression, but no value-valued SELECT CASE,
multi-statement arm expression or Rust tuple initializer. Required staged work
in those native forms is not called needless. Complete single-assignment
IF/ELSEIF/ELSE arms can be reviewed for a value initializer. No automatic
rewrite is offered: different RHS types can change common-type conversion in
IIF. The runtime controls demonstrate loss above 2^53 in a naive mixed
ULongInt/Double join and preservation with destination conversions applied
before selection. Declared types, conversions, scope and lifetime remain part
of the review.

## Control and temporary lifetime

GOTO/GOSUB/computed transfers and assembly make the owning procedure opaque
for this style transformation. Error registration/resumption can change which
initialization runs, so such error control suppresses advice for the accepted
root. The consumer validates primary transfer coverage rather than treating
an absent SOP as proof of structured flow. A value RETURN has complementary
result-write and transfer records; they occupy different semantic roles.

Actual FB_TOKEN identities from the pinned core/fbint.bi remain authoritative
after OPTION NOKEYWORD changes the keyword table. ON ERROR is classified by
the parser through its call/assignment dispatcher. A keyword-shaped method
named On is a different operation: a compiler-bound reference at the exact
opening token proves the named dispatch. Calls in an ON selector do not occupy
that opening token. Unknown generated ON dispatch remains opaque. The
unchanged token reference and IDs are retained in control-token-sources.json.

An IF condition destroys its temporaries before branching. IIF can retain
condition temporaries until the enclosing expression completes. This difference
is intentional compiler behavior; changing the compiler would change existing
programs. Native selected destructor and managed cleanup calls, with their
statement ownership and complete procedure metadata, prevent the initializer
advice when a condition header has cleanup. Ordinary numeric condition calls
remain eligible. Missing required cleanup metadata or ownership refuses the
root without partial advice. Four unchanged compiler references are pinned by
condition-lifetime-sources.json.

Independent SDK and B73 runtime controls show the different destructor/event
order for a naive IF-to-IIF join. Precomputing the condition in a separate
statement restores the original order, but that adds necessary staging rather
than making the original declaration unconditionally needless. No destroyed
object is read in the runtime controls.

## Owned files and adoption

Product modules:

* `build/late-init-work/fb_linter_late_initialization.bi`
* `build/late-init-work/fb_linter_late_init_inputs.bi`

`build_late_init_candidate.py` records the exact private hooks and consumed
build input hashes. Include the consumer after declaration, assignment,
condition, arm, expression, contract and site helpers; dispatch
`RunLateInitializationChecks` through the context-rule wrapper. Register and
describe `FBL-DECL-034`, retaining semantic contract tables for explicit
selection. No numeric legacy cache or arithmetic-retention hook is needed.

Generated main, catalogue, semantic dispatcher/contracts copies and the stable
object-initialization snapshot are harness material. Adopt the two authored
modules and explicit hooks into the current combined source; do not replace
newer integration inputs with these snapshots.

Canonical B73 supplies the required facts, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler or reader change/rebuild is needed. Scratch preflight has a
256-MiB ceiling; work is limited to 64 million units, findings to 100,000 and
recursive walks to the shared numeric depth limit. Every root stages findings,
verifies fresh physical source bytes and publishes atomically. Macro-generated
declarations without a written-name binding and generated assignment sites
remain quiet. Includes and #Line retain physical reporting coordinates.

## Focused acceptance

`LATE-INIT-READY01.json` is the final packet receipt when Ready is true.
It pins the private image, two product modules, five controllers, three
fixtures, original upstream and compiler references, three retained real
model/diagnostic pairs and producer/SDK/helper identities. Failed development
receipts, stopped-build products and inspect probes are not final acceptance.

Final suites are `LATE-INIT-NATIVE06.json`, `LATE-INIT-CONTRACTS04.json`
and `LATE-INIT-EDGES04.json`: ten native, 31 contract and twelve boundary/runtime
controls. The READY controller adds three retained-model acceptances and strict
source lint, for 57 focused controls. The native image SHA-256 is
`A316FD6B05EE1F53FAFCBF1024DCFE26E2A0B48AB854049373187359704D8F46`. Six main and fourteen boundary sites agree across
Win32/Win64/Linux. Other controls cover text/binary, jobs1/4, checked models,
live generation, includes, remaps, macros, identifier renaming, source
suppression, nonwriting fix mode and disabled semantics. A 128-variable scoped
IF control exercises the indexed arm path. Keyword-shaped calls and actual
legacy error handlers have separate acceptance/refusal cases.

Contracts cover required capabilities, declaration/assignment/arm/condition
inventories, binding owners, conservative missing access, primary transfers,
keyword removal, legacy error control, condition cleanup and reduced models.
SDK runtime and B73-generated checked main-object controls establish first
writes, selected-arm evaluation, trivial UDT values, managed/fixed strings,
Any storage, conversion boundaries, custom constructor/assignment differences
and temporary destructor order. The SDK links B73 objects using its standalone
runtime layout; the producer installation is unchanged. All five authored
FreeBASIC files must pass strict source lint with zero diagnostics.

No whole-linter, whole-compiler or installed-pair qualification is claimed.
Accepted product inputs stay frozen for dedicated integration.

<!-- end of UPSTREAM-LATE-INIT-HANDOFF.md -->
