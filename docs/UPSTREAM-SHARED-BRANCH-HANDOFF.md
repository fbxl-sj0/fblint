# Common branch statements: FBL-BOOL-040

Medium worker packet, 2026-10-16. Private qualification only. Dedicated
integration owns adoption, combined/installed acceptance and inventory credit.

Clippy `branches_sharing_code` is pinned at revision
`aa80f9e2cf8e01661a1b679f65d3831b05b58c16` in
`build/shared-branch-work/upstream-sources.json`. The original checker,
dispatching caller, complete dedicated UI sources/expected output/fixed file
and licenses are retained unchanged. The checker handles common IF prefixes,
suffixes and both ends, mapped locals and macro boundaries. Its caller requires
a final ELSE and avoids duplicating an enabled whole-arm clone diagnostic.
Its newer match policy also handles shared trailing expressions and ordered
cleanup. These sources are references; no Rust differential execution is claimed.

The FreeBASIC counterpart is explicit-only informational advice for common
leading/trailing statement sequences in complete IF/ELSEIF/ELSE and SELECT
CASE constructs, including inline IF and SELECT CASE AS CONST. It supplies no
automatic rewrite. Existing FBL-BOOL-009 and its frozen branch-clone packet
remain unchanged; that packet compares entire arms and excludes this policy.

## Adoption

Copy these six modules from `build/shared-branch-work` into `src`:

- `fb_linter_shared_branches.bi`
- `fb_linter_shared_branch_inputs.bi`
- `fb_linter_shared_branch_keys.bi`
- `fb_linter_shared_branch_proofs.bi`
- `fb_linter_shared_branch_context.bi`
- `fb_linter_shared_branch_ranges.bi`

Apply `shared-branch-adoption.patch` from the fblint root. Its changes are
the include, per-context runner, explanation, explicit contract-retention hook
and catalogue insertion/count. The selected-tree comparator derives from the
current canonical branch comparator with an explicit local-mapping argument;
`selected-keys-origin.json` and `prepare-shared-keys.py` retain that provenance.
This is an internal include dependency after the existing branch helpers.
Private harness paths, reader copies and the object-initialization shadow are
build scaffolding, not replacements for shared modules.

Apply `cleanup-compiler/variable-cleanup.patch` from the fbc root. This adds
`variable-cleanup-inputs` and a 0/1 `automatic-cleanup` K property on each VAR.
It exports the existing `symbGetVarHasDtor` decision used by compiler scope
cleanup, rather than inferring destruction from a type category. It correctly
distinguishes managed strings, fixed buffers, dynamic/fixed arrays, plain and
destructible aggregates, references, parameters, pointers and static storage.
It does not claim a complete lifetime graph or external call-effect model.

The private producer recompiles two observation objects on the exact qualified
installed4B11 graph, with its frozen primitive header. Do not copy that header
over current compiler sources. The current compiler has later pending source
revisions; integration must build its combined source normally. No shared
object, compiler source, installed producer or installed linter was changed.
Both adoption patches pass their dry-run checks against current shared sources.

## Semantic policy

All arms must exist and close, and IF/SELECT must have an ELSE/CASE ELSE.
IF direct membership uses independent ordinal/count receipts. SELECT accepted
clauses and explicit ST/BLK ownership establish ordered CASE bodies. Nested
statements stay in their own blocks. Selected pre-load AST roots retain
canonical symbols, literal values, argument/default/formal identities,
conversions, offsets and operators; source-text similarity does not establish
shared executable code. Decimal/hex/binary spellings can therefore agree.

Common scalar DIM/VAR declarations can move with their uses when corresponding
names, actual types/subtypes, widths and selected initializer trees agree.
Mappings are transactional and apply only to proven moved declarations. A
rough mapping locates candidate suffixes, then a separate forward pass proves
them using only declarations in the moved prefix/suffix. References to distinct
earlier arm locals do not become equal merely because names or shapes match.
Moved locals must have unescaped primitive numeric/enum/pointer storage.
Managed/aggregate/array declarations are not merged by this scalar mapping.

A prefix crosses branch selection, so every original IF predicate or SELECT
selector/CASE alternative must be a quiet built-in integer/pointer expression
over stable unescaped locals and constants. Calls, indirect/field/global/
static/reference reads, floating operations and possible traps do not prove
that ordering. Actual address and OFFSET observations and ByRef/ByDesc inputs
mark escape. ARG's written `default` mode is resolved through its selected G
formal, including generated runtime calls; it is not assumed to mean ByRef.
Writing a condition local stops prefix extraction. Unknown callee effects are
not assumed harmless to escaped condition storage.

A suffix moves after the arm boundary. The compiler's exact variable-cleanup
fact therefore excludes an arm with automatic destruction. Independent tails
after fixed buffers, fixed numeric arrays, plain aggregates or static strings
remain eligible. Managed strings, dynamic arrays and destructible aggregates
preserve their original cleanup ordering. Missing or invalid cleanup facts
refuse atomically.

Actual pre-load EXIT targets and SELECT closing labels identify transfers that
would newly reach an extracted SELECT tail. That target SELECT's tail is
excluded. Nested local exits leave an outer IF tail eligible; a qualified exit
to an outer SELECT still skips a tail retained inside that outer SELECT.
Missing targets or closing owners are errors, not evidence of harmless flow.
Procedures with source labels, assembly or legacy handler/jump operations stay
quiet because moving code can expose additional entry and exit paths.

Macro expansion ancestry bounds candidate regions. Shared statements cannot
split one physical invocation; complete macro prefixes/tails remain eligible.
Whole generated constructs do not establish independently editable arm pieces.
The message requires preserving selection, bindings, scope and cleanup and
renaming moved locals when necessary. This is conditional review advice, not
a universal equivalence, performance or automatic-edit claim. Independently
selected whole-arm clone advice may coexist for a completely shared arm.

Work, scratch storage, key sizes and finding counts are bounded. Required
contracts and physical source revisions are checked before atomic publication.
There is no source-only fallback. Normal rule selections do not activate this
explicit policy or its additional indexing.

## Focused evidence

`SHARED-BRANCH-READY01.json` combines only final receipts, exact input/image
pins, three retained native model replays, strict source lint and storage size.

The ten-case native gate checks 12 independent main sites and exact shared
lengths across Win64/Win32/Linux, text/binary, jobs1/4, checked compilation,
physical #LINE, includes, live invocation and an empty unit. Three target
boundary controls check 16 further sites and quiet counterexamples for aliasing,
condition writes/calls, shadowed locals, different local types, nested control,
managed/custom cleanup, fixed/dynamic arrays, static storage and macro regions.
They include nested and qualified SELECT exits and validate shared lengths.

Thirty healthy/damaged contract controls include 29 atomic refusals for
unavailable prerequisites, missing membership/predicates/owners/phases,
arguments/formals, declaration/cleanup/sequence/location facts, CASE clauses,
reduced models and damaged EXIT/SELECT facts. Five protocol controls check
explanation, actual nonwriting --fix, real two-root jobs1/4 parity and no
semantic fallback.

Twenty producer controls independently verify 15 named variable decisions,
full/reduced/text/binary exports and mode availability. GCC output agrees
across modes and the installed baseline on three targets; Win64 GAS64 full/off
also agrees. Two checked programs built with the SDK and repaired producer
execute original/extracted IF, SELECT and mapped-local variants. They also
demonstrate observable condition-write, destructor-order and EXIT SELECT
counterexamples. These executions are separate from the nonexecuted model
subjects.

Thirteen authored/modified BASIC files, including both compiler modules, pass
strict source lint at0/0/0. The runtime's single success marker has a narrow
FBL012 suppression because it is test completion output. Source lint is separate
from semantic acceptance. Earlier baseline misses, the fixture's rejected
STATIC string initializer and its interrupted controllers remain historical;
they are not final acceptance evidence.

Only one linter and one necessary producer image are retained. Generated C/ASM
and two rebuildable private observation objects are removed before READY. No
unrelated broad test, installed promotion, inventory closure or external
consumer qualification is claimed here.

<!-- end of UPSTREAM-SHARED-BRANCH-HANDOFF.md -->
