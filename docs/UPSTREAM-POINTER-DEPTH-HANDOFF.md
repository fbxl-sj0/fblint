# Implicit pointer-depth semantic completion: integration handoff

Existing selected lint FBL-PTR-026 completes the FreeBASIC-applicable policy of
clang-tidy bugprone-multi-level-implicit-pointer-conversion. This private packet
is ready for dedicated integration. The original inventory row remains partial
until owner acceptance; no installation or inventory credit is claimed. The
global goal stays open.

The original LLVM checker, header, tests, documentation and license are pinned
at `adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The original matcher
reviews implicit bit-preserving pointer casts with different canonical pointer
depths, excluding explicit pointer-cast parents. It does not require one side to
be void-based. EnableInC has no corresponding FreeBASIC source-language switch.

The prior assignment-tree approximation missed actual arguments and typed-to-
typed conversions and could diagnose explicitly converted RHS values. The new
provider consumes compiler selections directly. Any-to-Any and typed-to-typed
depth changes, declarations, constants, fields and array initializers, ordinary
stores, field/index/dereference stores, selected direct/indirect arguments,
defaults, Return and result-variable assignments are covered. Typedefs, Const,
callback pointers, address/dereference/arithmetic inputs and all eight supported
pointer levels retain their actual types. Written pointer casts, equal-depth
changes and integer/null-to-pointer conversions remain distinct. A written cast
to one pointer type can still undergo a later implicit depth change; that later
selection is reported. No rewrite or pointer lifetime/ownership proof is offered.

Compiler gap: some pointer conversions have CONV nodes, but same-representation
stores and TYPEINI selections need none. Five compiler units and one BI contract
observe the accepted builtin selection before constant mutation, cast merging,
store lowering or static initialization erases it. Explicit casts, semantic probes
and compiler-only unchecked adapters do not acquire inferred source conversions.
The new full-model capability is implicit-pointer-depth-conversions. Each module
namespace exports an independent count and dense ordinal receipts containing
original expression, source dtype/subtype and selected dtype/subtype. Dtypes use
the requested stable/native ABI. Both readers enforce count closure, unique
ordinals, module/source identity, supported type bits, pointer depth and subtype
references. Missing, foreign, duplicated or contradictory evidence refuses
atomically. Old models remain readable by other policies; selecting this rule
requires the new capability. No general assignment spelling or callee-name
inference remains in the executed pointer-depth path.

Physical expression origins cover continued and colon statements, macros,
includes, #LINE and UTF8 BOM. Source fingerprints and all candidate locations
are checked before publication. Replayed observations of the same expression
produce one finding. The other pointer-expression policies are unchanged.
FreeBASIC rejects mixed-depth IIf operands with error24, rather than selecting
the C++ conditional conversion. That boundary is qualified.

During qualification a whole-array selector passed to a scalar ByVal pointer
parameter reached ASTLOADNIDXARRAY and an access violation. The separate compiler
repair rejects NIDXARRAY arguments to scalar ByVal and variadic parameters with
ordinary error58 before backend lowering. Descriptor parameters and explicit
element-storage addresses remain valid. Three regression tests cover fixed and
descriptor-parameter arrays, variadic rejection, descriptor forwarding and direct/
procedure-pointer calls through explicit addresses. All nine frontend cases pass
on Win64/Win32/Linux. The positive native program prints
POINTER_ARRAY_ARGUMENTS_PASS and exits0. Its C is emitted by the final private
producer with an explicit main module, then linked with the accepted producer
runtime and flat SDK CRT paths. This avoids the mixed SDK layout's default CRT
lookup; it does not claim installation or qualification of that driver layout.
No runtime sources or libraries were changed or rebuilt.

Qualified identities:

- Consumer BUILD01: `470F033A6B03A10CA97CAE1D99361B96AA32116FF8C3C293A303089770C7961A`.
- Final producer PRODUCER03: `385914E7B35574E9A112A498DF35B04058594DAE50882DF3B4B1381FE51A568C`.
- Consumer adoption: `78AB63033EF5589C4D63633CE50125ABF704D4EE8E17B02590B422A39077F191`.
- Compiler observations: `75E90332F8CA3412CFDFADD57686A5AE45299F1CB1211144A21E37CBFCE78F5F`.
- Compiler crash repair: `6079E76717184557079CC60CA88D3E581DB15AC7475928D64F6FD80888B5013D`.
- Compiler regressions: `89ACC9B63A72C4A37A3B8AEB52F025DD16B8D1707340C17BDB95FEA75F9B2DC9`.
- Independent reader: `64DAFCFC4ED8255084E6E248D8ED399CBBC71A78590C0F8E4DBCAB71EE0F2A3F`.

Apply pointer-depth-adoption.patch to fblint. Apply the four compiler-directory
patches listed above to fbc. The consumer patch already contains the new native
reader and its wiring. Dedicated integration owns application to current shared
main/catalogue/dispatch inputs, combined acceptance, installation and official
inventory credit. The patches pass current nonmutating applicability checks.
Overlapping model/expression units compose with prior Boolean-literal,
enum-selected-operand, value-initializer and wide-FOR READY packets. These are
bounded patch checks, not a replacement combined build or installed-pair claim.

All 73 focused controls pass:8 native,29 completeness/refusal,2 neighboring
pointer,13 ownership/physical transport/worker/grammar,2 additional independent
reader,10 compiler array-boundary and6 exact producer emission controls, plus
one each for strict source lint, registry and adoption. The main oracle has19
exact sites and the shape oracle16. Win64/Win32/Linux, GAS64 and binary packets
agree. Actual two-root jobs1/4 output agrees. Both readers reject missing counts,
selections and capabilities, foreign ordinals, wrong types/subtypes, impossible
depths and duplicates. Stale/reduced inputs refuse with no partial findings.
Twenty-one affected BASIC files pass installed strict source lint with0/0/0.
The frozen registry retains807 public IDs and adds one private provider, bringing
the candidate to360. Engine ownership, explicit-only selection and version remain
unchanged.

The accepted .269 compiler object graph relinks identically after PE metadata
normalization. PRODUCER02 builds the five observer units; PRODUCER03 adds only
the argument-check unit to that link. Six compiler translation units changed in
total. The final producer preserves C, diagnostics and console output exactly
against the accepted compiler across two fixtures and three targets. These are
focused producer checks, not whole-compiler or cross-target runtime acceptance.
PRODUCER01 is a superseded observation prototype. The consumer was built once;
no consumer source change was required after qualification began.

POINTER-DEPTH-READY01.json pins all final receipts and a bounded artifact manifest.
One private consumer and one private producer are retained; owned regenerable
debug C/ASM/EXE outputs are removed after terminal verification. Shared compiler,
reader and linter implementation inputs, installed images, peer reservations
and prior READY packets were not modified. No unrelated broad suite was repeated.

<!-- end of UPSTREAM-POINTER-DEPTH-HANDOFF.md -->
