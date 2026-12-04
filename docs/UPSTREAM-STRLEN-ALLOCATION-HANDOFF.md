# String length allocation semantic completion: integration handoff

Existing selected lint FBL-STR-014 completes the FreeBASIC-applicable policy of
clang-tidy bugprone-misplaced-operator-in-strlen-in-alloc. This private packet
is ready for dedicated integration. The official inventory row remains partial
pending combined acceptance; no installation or inventory credit is claimed.
The global rule migration remains open.

LLVM checker, header, tests, documentation and license are pinned at
`adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The matcher examines any
argument of strlen, strnlen, strnlen_s, wcslen, wcsnlen or wcsnlen_s for a
built-in addition whose right operand is an integer literal one. Grouping
around that literal is allowed. Grouping around the entire pointer sum,
commuted addition, named constants, folded expressions and written casts
retain the original quiet boundaries. An exact root bad-length-call plus
literal-one allocation argument is excluded; the exception does not suppress
a nested descendant. Source expressions survive multiplication by zero.

Malloc/alloca use argument zero; calloc/realloc use argument one. Immutable
function pointers directly initialized to those allocators are included;
mutable pointers, indirect length functions and cast-selected targets are
excluded. Canonical linkage, complete ABI signatures, selected arguments and
source origins distinguish imported APIs from user routines and invalid
signatures. BASIC Allocate/ReAllocate use their selected runtime contracts.
One-argument Callocate retains the existing byte-count advice; two explicit
arguments follow calloc's argument-one policy. Character-buffer LEN adapts
the required dereference grouping. Pointer-size LEN and SIZEOF stay quiet.
Array NEW includes constructed and placement arrays; scalar NEW stays quiet.
No automatic rewrite is offered.

The earlier approximation omitted bounded functions, C allocators, immutable
allocator targets and array NEW counts. It accepted commuted or computed ones
and lacked the exact root-plus-one exception. The replacement uses original
compiler operands and selected contracts throughout.

Compiler gap: allocation byte scaling and constructor lowering do not retain
the original array NEW count as a selected source input. Three compiler BAS
units and one BI contract add source-new-count-inputs. Each module namespace
exports an independent count and dense ordinal entries containing temporary
symbol, scalar/array flag and original numeric count expression. The temporary
owns the NEW operator location and macro origin. Both readers validate closure,
unique identities, module ownership, storage family, numeric input typing and
operator locations. Missing or contradictory packets refuse atomically.
Older models remain readable by other policies; this selected rule requires
the new capability. This is observation metadata only: no codegen or runtime
source was changed, and runtime libraries were not rebuilt.

Qualified identities:

- Consumer BUILD01: `B501E85D9A7CC15EF615EA96BF8EC497F663A68892B59B1CCE7FDC8FF075A57B`.
- Producer PRODUCER01: `2D4AC9D34A262DAE7F74E174DA1CDE3D48961435C51CDCE0843BB8E6BEDBA994`.
- Consumer adoption: `60BB4598438D9F0027017484EDDF1892555F267C140AC3C947989B9DCD3C6637`.
- Compiler observations: `BD945F746CFC342C6BE1919B2963DB4D0B5470F4B131DD1704C3AA18176904CB`.
- Independent reader: `E468F7DC8F410C84AB7C0E05D40260EF1D244B88226A318E8FCDFDB6CB38C5F2`.

Apply strlen-allocation-adoption.patch to fblint and the two listed compiler
directory patches to fbc. The consumer patch contains its native reader wiring
and the narrowly gated symbol/new-expression location domain. Current bounded
application checks pass. Compiler observer hunks compose with earlier Boolean,
enum-operand, value-initializer, wide-FOR and pointer-depth READY patches.
Dedicated integration owns combined source acceptance, build, installation and
official inventory credit. No combined or installed-pair claim is made here.

All 59 focused controls pass. Eight native cases compare 20 exact main
sites and seven shape sites on Win64/Win32/Linux, plus GAS64 and binary packets.
Both readers reject missing closure, observations and capability, foreign
ordinals, missing temporaries/counts, scalar/array disagreement, zero array
counts, missing operator locations and duplicates. Stale/reduced models refuse.
Two additional reader cases cover new shape inputs and additive old-model
compatibility. Selection, engine ownership, no-semantic mode, no-write fix,
includes/suppressions, macro/continuation/colon origins, physical #LINE and BOM
transport are checked. Actual two-root jobs1/4 findings agree. Eleven affected
BASIC files pass installed strict source lint at0 errors/0 warnings/0 info.
The registry remains359 providers and807 public IDs.

The accepted .269 object graph relinks identically after PE metadata
normalization. Six producer comparisons preserve emitted C, structured
diagnostics and console output exactly across two fixtures and three targets.
These checks do not substitute for broad compiler or target runtime acceptance.
The independent reader initially lacked the new symbol location vocabulary;
the product reader needed the corresponding narrow gate. Qualification also
caught the static OFFSET representation of function addresses. The consumer
was rebuilt with that correction before final acceptance.

STRLEN-ALLOC-READY01.json pins the final receipts and bounded artifact manifest.
One private consumer and one private producer are retained. Owned regenerable
C/ASM outputs are removed after terminal checks. Shared compiler/reader/linter
implementation inputs, installed images and peer READY packets were preserved.
No unrelated broad suite was repeated.

<!-- end of UPSTREAM-STRLEN-ALLOCATION-HANDOFF.md -->
