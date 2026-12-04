# Collection size and empty comparisons

Private implementation of clang-tidy `readability-container-size-empty` is ready
as explicit rule **FBL-ARR-021**. Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`.
The packet is `C:\fblint\build\container-size-empty-work`; its seal is
`COLLECTION-EMPTY-READY01.json`. Shared composition, acceptance, inventory credit
and installation belong to the dedicated integration task.

The qualified consumer is `62437E54E3AFBF86F965EA52F1651E78403337ABF90EED85E18F026BC0B6E15B`.
The qualified compiler is `1E236AFE3D037B995757918CD74E93F2825D21ECC01279CF3BBEC1D2C02DF468`.
The compiler build also retains a fixes-only reference image for separating
language repairs from observational metadata changes.

## Implemented behavior

The rule checks bound, receiver-only Size/Length/Len/Count functions and property
getters, including inherited and virtual calls, and FreeBASIC's global
`Operator Len`. It proves when integer comparisons or Boolean consumers ask
only about emptiness. The proof follows actual selected conversions through
128 bits. Narrowing that maps a nonempty count to zero, signed wrap that changes
truth, numeric Not, and predicates that distinguish nonempty sizes stay quiet.
Boolean returns, selected Boolean formals, initializers, conditions, logical
operands and conditional-expression conditions are covered.

The comparison branch checks actual Boolean equality/inequality overloads
against a same-type zero-parameter constructor, an empty string literal, or a
same-type constructor whose selected string argument is an empty literal.
Operand order is preserved. Calls inside the selected emptiness accessor stay
quiet, including accessors implemented with LEN or an empty-object comparison.

FreeBASIC has no universal collection protocol. Three independent, exact
canonical-type policies supply the external library semantics:

* `--size-empty-equivalent-types`: counts are nonnegative, zero iff the selected
  emptiness accessor is true, with equivalent API effects for every runtime
  receiver, including dispatch.
* `--default-empty-equivalent-types`: comparison with the selected default
  construction has equivalent emptiness truth and effects, including
  construction, destruction and conversions.
* `--empty-string-equivalent-types`: the corresponding contract for an empty
  string literal or construction from it.

Each policy also has a configuration-file key with the same name. Names do not
establish a contract. Getters must be actual public CONST instance APIs with no
explicit parameters and a Boolean value result. Reference-valued getters are
outside that API profile; consumed count references are supported. Advice is
informational, explicitly selected, and never performs an automatic rewrite.

C++ dependent expressions and user-defined literal suffixes have no direct
FreeBASIC counterpart. Actual FreeBASIC overloads and empty-string constructors
cover the corresponding concrete operations. Empty aggregate expressions
`Type<T>()` and `T()` without a constructor are rejected by the compiler; no
source-text substitute is used for them.

## Compiler work

Scoped observations use real member lookup, overload selection, property GET,
access checking, original receiver types and CONST compatibility. They do not
construct prospective replacement calls. Global LEN and comparison wrappers
retain the one original call and its selected binding. Query sets have separate
module counts, receiver edges and capability receipts. Consumers independently
require observations for actual eligible call bindings, so deleting a whole set
and adjusting its declared count fails closed.

Qualification found and repaired two compiler defects:

* Same-width signed/unsigned 128-bit casts retagged CALL/VAR nodes. Their ABI or
  storage types still controlled generated C, losing the requested signedness.
  Normal CONV nodes now preserve the interpretation.
* Win32 helper lowering rejected read-only 128-bit operands. Helper destination
  temporaries now remain writable with CONST applied to the returned view;
  address lowering handles qualifier-only views; the binary helper's two input
  parameters match its documented `const void *` ABI. The runtime is unchanged.

These repairs are separately reviewable as `int128-signedness.patch`,
`int128-readonly-inputs.patch` and `int128-address-views.patch` under `compiler`.
They are also included in the full compiler patch; apply each change once.

## Evidence

* 33 target models, 58 rule analyses, 125 exact findings including controls.
* 39 exact generated-C/diagnostic identity checks against the fixes-only base,
  covering 756 new lookup observations and disabled-metadata paths.
* 2,070 independent integer-domain cases at both optimization levels.
* 17,934 native predicate comparisons and six unsafe-case witnesses at O0/O2.
* Compiler regressions reproduce the original native signedness failure and
  Win32 rejection, then pass with fixes alone and the combined compiler.
  Both fixed Win32 C outputs compile to 32-bit objects; Win32 execution was not
  performed.
* 39 control checks, including 31 refusals, late atomic failure, whole-query
  deletion with adjusted counts, binary transport, suppressions and stale input.
* Seven CLI/configuration checks; five generated registry outputs match the
  compiled manifest. Two focused inherited-rule analyses retain 25 findings.
* Installed strict text/style lint is clean on 30 changed BASIC sources.
  Semantic behavior is qualified separately with the private pair.

All relevant receipt pins are checked at sealing. No shared build, compiler
source, executable, configuration or installation was changed.

## Integration

The consumer builds above sealed suspicious-comparison packet
`E25590A3A5E7A5BBD1089349142CA1B3AD960BDFF136C4A1F1929E63811C2C62`.
It uses the inherited typed expression and comparison infrastructure.
`collection-empty-adoption.patch` contains the thin consumer changes, and
`compiler/collection-empty.patch` contains the compiler changes. Both replay
exactly against retained preimages. Build recipes and the compiled source
manifest retain the exact dependencies; they do not copy a whole checkout.

Current-source patch checks accept the read-only parameter and address-view
repairs. The conversion repair and full semantic overlay require reconciliation
with current compiler interfaces. In particular, preserve the current
`fbSemanticModelNumericConversion` hook while replacing the old 128-bit retagging
shortcut. The private baseline predates that hook. Do not replace current files
wholesale with retained snapshot files.

Regenerate the combined registry, qualify the combined source in the integration
build slot, and apply the integration acceptance policy before granting inventory
credit or installing. This packet completes one private upstream implementation;
the global rule campaign remains active.

The `native-sdk` directory contains one junction to the existing SDK runtime for
the non-standalone compiler layout. No SDK tree was copied. Packet manifests and
cleanup exclude that junction and never traverse or delete its target.
