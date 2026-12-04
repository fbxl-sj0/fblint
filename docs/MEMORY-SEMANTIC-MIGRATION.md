# Memory semantic migration

The memory passes use the accepted pre-load compiler AST, symbol ownership,
runtime procedure origin and ABI aliases. Source names and file-wide counts
cannot establish an allocation, release or escape. Allocate/Callocate use
malloc/calloc; Deallocate uses free. Same-named user procedures are excluded.

FBL805 reports a raw allocation initializing one local pointer when the
accepted procedure contains no observed release, ownership escape or later
pointer assignment. Accessing the pointee does not transfer its ownership.
Pointer copies, address-taking, returns and pointer or ByRef arguments to other
calls make ownership unknown. Passing a scalar pointee value ByVal is a read.
Globals, fields, parameters, references and non-initializing
allocations are outside this first proof. A release on one branch prevents this
rule from claiming that no release exists; this is not an all-path leak check.

FBL806 reports an actual second release or pointee access after release in a
straight-line compiler phase. Reassigning pointer storage clears the released
value state. Branching, aliases, external ownership and opaque code prevent
this proof. Merely leaving an unused pointer nonzero after release is quiet.
The rule does not require unnecessary clearing or automatically rewrite code.
FBL-PTR-009 uses the same released-value proof under its existing pointer ID.

FBL802 and FBL-PTR-006 compare exact compiler storage paths for the realloc
destination and its original pointer argument. Canonical field identities and
offsets keep different fields distinct. A zero byte count is excluded because
it requests release rather than allocation whose failure could lose a value.

FBL-PTR-004 compares compiler-valued allocation bytes with one complete pointee
element. CALLOCATE multiplies count by item size with checked unsigned arithmetic.
FBL-PTR-005 inspects both allocation arguments for original pointer LEN/SIZEOF
inputs. Pointer-to-pointer targets and complete array-size queries are excluded.
FBL-PTR-007 and 008 review raw reallocation and allocation of managed types,
including owned String/UString fields, dynamic arrays and lifetime operations.

FBL804, FBL808 and FBL-PTR-024 review compiler-selected raw clearing of managed
storage. FBL808 additionally requires an original LEN input. FBL-PTR-027 uses
the compiler-valued zero byte count, and selected FBL-PTR-028 checks a positive
fill value above 255. Zero-byte operations do not produce managed-storage advice.

FBL-MEM-003 inspects original pointer SIZEOF inputs in byte counts of selected
CLEAR, memset, memcpy or memmove operations. CLEAR has a compiler-owned runtime
identity and memset alias. External C calls require the canonical alias, cdecl,
the actual three-parameter ABI and no BASIC body. Taking the address of pointer
storage explicitly requests its representation and is quiet. Same-named BASIC
procedures and pointer-array SIZEOF queries are also quiet.

Original size inputs are optional schema-27 expression properties because the
compiler can fold the query and delete its operand. The size-query-inputs
capability advertises availability. Readers require all five properties,
consistent module ownership and valid primitive, subtype and expression IDs.
An unavailable capability prevents query-dependent warnings; selected or
required-semantic analysis records the missing observations.

Precedence unwinding and folding preserve contributing size-query origins as
H expression/result expression/original size-query-source 0. These links
describe parser provenance, not equality of values. Consumers can follow a
folded multiplication back to a deleted pointer-size operand. Both readers
require an earlier query identity, its complete input receipt and one module.

FBL-PTR-011 and 012 use accepted local storage ownership and function result
slots. Fields and fixed array elements retain their containing storage owner;
the IDX right child is the array and its left child is only the index. A local
pointer to a caller-owned pointee does not establish local pointee ownership.
ByRef parameters, static storage and same-scope assignments stay quiet. ByVal
parameter copies have local life. Direct assignment to a longer-lived scope or
static destination, and a returned address of local storage, produce warnings.
Arbitrary pointer aliases, heap ownership and externally managed lifetimes are
outside this proof. `test_pointer_semantics.ps1` exercises these boundaries.

The pass requires a successful authoritative full model and complete contract
tables. All traversal and ancestor walks have bounded work. Findings publish
only after the complete analysis succeeds, so an interrupted scan cannot turn
an unseen escape or release into a warning. Statement ownership provides
physical or macro-origin locations; shared decoded suppression handling covers
included sources too. Disabled, failed and standalone-header models stay quiet.

FBL-PTR-001, 002, 003 and FBL800 use the compiler's CB/CE graph and EV load order.
Each local pointer value has separate null, non-null, allocation and prior-unsafe
read alternatives. Guards refine actual branch destinations, joins preserve
alternatives and reassignments reset the value history. Indexed pointers retain
their original address base. IIF false-target and arm receipts account for
short-circuit lowering; an eager And evaluates both operands. Backend pointer
initialization through MEMORY fill or memset is an observed write. ByRef or
address-escaped storage and unresolved execution phases remain unknown.

FBL800 reports an actual unsafe use of a raw allocation result, rather than a
missing comparison on the next source line. Deallocate accepts a null argument,
so a pointer passed only to Deallocate needs no allocation-result warning.
This pass does not prove allocation bounds or infer external API contracts.
It reuses one bounded work queue and per-phase state arrays, computes a fixed
point and publishes findings only after the complete analysis succeeds.

`test_memory_semantics.ps1` verifies exact positive sites, quiet ownership and
control-flow cases, two targets, six encodings, included sources and suppressions.
The fixture procedures containing unsafe operations are never executed.

FBL-PTR-013, 014, 015, 025, 029 and 030 use original typed EX operands. Arithmetic
on Any Ptr is a byte-offset review. Direct offsets of canonical runtime allocation
results are distinct from same-named application calls. Nonzero compiler-valued
integer casts include folded constants and aliases. Pointer representation width
comes from the target's Y records; native Integer is not inherently too narrow.
An accepted chain such as CLng(CInt(p)) can still narrow a native address on a
64-bit target. Procedure pointers retain their selected procedure type.

Selected FBL-PTR-026 compares accepted assignment types and excludes an observed
explicit cast. FBL-PTR-016 and 018 consume original VarPtr/StrPtr input receipts,
including constructed temporary fields. Literal character storage is not a
temporary dynamic buffer. Parsed expression predecessors preserve provenance
through precedence unwinding so unevaluated SizeOf inputs remain quiet.

Other remaining memory and pointer checks are still being migrated.

FBL-PTR-010, 022 and 032 use parsed storage-family properties and canonical
local initializer identities. A stable New owner passed to raw Deallocate,
or raw allocation passed to Delete, produces family advice. Managed New
scalar/array forms must agree with the original Delete form. An observed
explicit destructor suppresses the separate missing-cleanup advice. Proper
Delete lowering contains generated copies, destruction and free calls, which
are recognized as one parsed release rather than ownership escapes.

This proof excludes reassigned, copied or escaped pointer storage and opaque
execution phases. Pointee scalar reads and native PRINT string descriptor
borrowing do not transfer the enclosing allocation. Same-named user routines
remain unknown owners. Placement construction establishes no allocation family.
The pass does not claim that one observed destructor covers every control path.

FBL-PTR-023 also uses the original placement operand. It checks a stable local
result for managed UDT construction with an actual destructor, following exact
address/field storage keys to recognize destruction of the original target.
Automatic scope cleanup of a local target is observed rather than guessed from
its name. Explicit result destruction, ownership escapes, trivial pointees and
unresolved target paths remain quiet. This is an absence-of-observed-cleanup
review, not an all-path lifetime proof.

FBL-PTR-031 uses the original input of a parsed single dereference. A built-in
address of the same typed storage is redundant even when optimization erases
the operation. Fields, indexed elements, pointer variables and ByRef storage
are included. Casts, overloaded addresses, extra dereferences and unevaluated
inputs do not establish this redundancy.

FBL-PTR-033 compares compiler-selected public allocation operator signatures
within their canonical UDT owner. Ordinary scalar and array pairs are independent;
placement signatures and private/protected operators are excluded. Physical
declarations and compiler prototype-statement links locate continued and macro
declarations without inferring ownership from textual nesting or type names.

`test_pointer_observations.ps1` passed 48 exact-site cases, including two targets,
six encodings, includes, selectors, suppression and disabled semantics. Compiler
pointer observation checks passed 38 cases with generated-code byte comparisons.
The native and independent reference schema readers passed 248 shared cases,
including malformed dereference and prototype-statement relationships.

FBL-PTR-017 follows canonical local character-buffer borrows through CB/CE
execution edges and EV evaluation order. Exact native assignment, concatenation,
cleanup and descriptor-swap interfaces can replace a dynamic buffer. In-place
ANSI MID writes and fixed-storage copies do not establish relocation. Unicode
MID and indexed edits can replace UTF-8 storage and invalidate the borrow.
Reacquisition
resets the borrow history, branch joins preserve alternatives and terminating
paths stop propagation. Unknown writable calls, escaped pointer storage and
unresolved phases remain unknown. Array-element owners are outside this scalar
owner proof.

Parsed dereference and pointer-index inputs preserve reads consumed by PRINT
lowering. Unevaluated SizeOf inputs remain quiet. Local StrPtr results also
participate in FBL-PTR-011/012 storage lifetime checks. The string-borrow suite
passed 28 target, encoding, selector, default, include and suppression cases;
the existing recurring-rule suite passed 108 exact findings and safe probes.

FBL427 reviews character-buffer pointers retained by an actual assignment.
Compiler temporary owners expire with their full expression; ordinary local
and fixed character storage expire with their accepted scope. Result slots,
longer-lived objects, external storage and outer scopes are identified through
compiler symbols. Immediate consumption, same-scope storage, static strings and
caller-owned ByRef strings remain quiet. Constructed temporary fields are
included; arbitrary heap aliases and non-scalar owner paths remain unknown.
The escape suite passed 19 exact-site cases across two targets, six encodings,
default rules, includes, suppression and disabled semantics. The borrow suite
still passed all 28 cases after sharing these owner facts.

The added pointer-index observer expands the compiler observation suite to 56
passing cases, with unchanged generated code. Native and independent reference
schema validation passed 270 shared cases, including numeric and cyclic index
input failures and conflicting property groups.

FBL429 follows selected native memcpy, memmove, memset and Clear byte-count
formals. Original LEN inputs distinguish ANSI bytes and array/type ABI sizes
from wide-character units and UString Unicode scalars. Wide counts scaled by a
compiler-valued multiple of the target's character width remain quiet. A fixed
factor cannot convert a UString scalar count to variable-width UTF-8 bytes.
The byte-count expression retains its complete parsed operation tree through
the new selected call argument receipt, including argument conversion and
optimization. Unknown user calls do not establish a native memory interface.
The dedicated suite passes 21 target, encoding, include, scaling, default,
disabled-semantic and suppression cases. Compiler call argument observations
pass 20 cases with unchanged generated C bytes and unavailable compact coverage.

FBL428 no longer scans SIZEOF text and then resolves a source substring. It reads
the actual compiler query input and bound scalar pointer identity. Type queries,
whole arrays, dereferences, pointer-producing calls and ordinary scalars stay
outside this policy. The focused suite passed 19 cases across two targets, six
encodings, includes, defaults, disabled semantics and suppressions.

FBL422 and FBL910 through 914 use actual compiler field layouts and typed
GET/PUT observations. Inline nested records and bases contribute storage;
pointer fields contribute an address without traversing the pointee. FBL910
reviews native Integer/UInteger widths in portability profiles and accepts
fixed-width Long. FBL422 requires that the record is actually transferred raw.
FBL911/912 report managed storage and pointer addresses at actual transfer inputs;
scalar String transfers write characters through the runtime overload and
remain quiet. An executable call snapshot must match the observation, so
SIZEOF(Put(...)) establishes no raw transfer. Names such as Packet or Header
also establish no transfer. FBL914 is an explicit bound flag/mask declaration
policy with independently proved signed integer storage. FBL913 reviews
LEN(Type) of an actually transferred, target-dependent or managed record;
it does not claim that a static size assertion was absent.
The layout suite passed 19 cases, with exact sites across two targets, six
encodings, defaults, includes, disabled semantics and suppressions. Compiler
file observation checks passed 20 cases with unchanged generated C bytes.
The native and independent reference schema readers passed 326 shared cases,
including incomplete file-input groups, unknown properties, wrong runtime
families, invalid/cyclic operands, shape conflicts and deleted full coverage.

FBL-PTR-019 compares compiler-valued indexes with complete element capacities
of stable local Allocate/Callocate and New storage. Partial trailing bytes do
not establish another element. FBL-PTR-021 recognizes primitive numeric arrays
from allocation ownership and actual indexing, independently of names.
Reassigned or escaped owners and unknown allocation counts stay outside both
proofs. Address-only one-past expressions and unevaluated inputs remain quiet.

FBL-PTR-020 follows pointer slots in those allocations through compiler
execution order and control-flow joins. A read can be reported when a path
from the allocation reaches it without an observed write to that slot.
Callocate and cleared New storage begin written. A variable-index write makes
the slot relation unknown; arbitrary heap aliases remain outside this proof.
The rule does not claim that a stored pointer is valid. Indexed assignment
targets now retain their original typed input and index before lowering, with
the explicit full-model capability `pointer-index-lvalues`. Without that
coverage, the initialization pass cannot mistake an unobserved store for a
missing store. The pointer-array suite passed 38 cases; shared ownership
changes retained all 48 memory cases. The expanded compiler observation suite
passed 56 cases, including assignment and compound-write links, with unchanged
generated C bytes.

FBL-IO-006/007/008 share actual typed file inputs and recursive field layouts.
Pointer transfers expose the address rather than pointed-to data. Inline
records can carry managed state, addresses or native integer widths. Boolean
and wide-character representations require an explicit external encoding.
Fixed-width Long scalars and fields remain quiet. FBL-STR-009 locates actual
fixed-length String fields in raw-transferred records, including inline nested
types; unused types and scalar String runtime overloads remain quiet. It
reviews padding and encoding rather than guessing a compiler-version contract.
The binary I/O suite passed 19 exact-site cases across two targets and six
encodings, plus defaults, includes, disabled semantics and suppressions. The
layout suite retained all 19 passing cases after sharing the richer traits.

<!-- end of MEMORY-SEMANTIC-MIGRATION.md -->
