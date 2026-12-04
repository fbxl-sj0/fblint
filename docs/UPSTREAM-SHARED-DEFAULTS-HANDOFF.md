# Shared optional defaults: FBL-API-040

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined and installed qualification, promotion and inventory credit.
This packet changes no shared build input or installed tool.

The upstream is Pylint W0102 `dangerous-default-value`, pinned to revision
`8c7809729ade859eec77b75356ebb9ab95ca9c83`. The original `basic_checker.py`
and functional test `dangerous_default_value.py` are retained unchanged under
`build/shared-default-work`; `upstream-sources.json` records URLs and SHA-256.
The local fixtures independently mark expected physical source sites.

## Predicate and FreeBASIC interpretation

Pylint infers each default's type and reports known mutable types or their
subclasses. Its Python predicate does not require a write in the body. Python
allocates these default objects when defining the function. FreeBASIC instead
clones and evaluates default expressions at each call. Applying Python's
allocation assumption would incorrectly report fresh literals and factory
results in FreeBASIC.

The native policy is an explicit-only warning in category `api`. It reports an
original accepted default that demonstrably aliases persistent source storage
and is written through its parameter, a selected direct source callee, or a
recognized writable compiler intrinsic. This is a FreeBASIC adaptation of the
shared-mutable-default hazard, not a claim that FreeBASIC has Python defaults.
The diagnostic explains the per-call semantics and calls for manual API review.
There is no automatic rewrite.

Accepted native initializer trees establish the persistent root. The policy
tracks canonical variables, fields, fixed-array elements, address/dereference
composition and stable ByRef aliases. Static reference initializers and local
executable reference initializers have different compiler representations;
both are traced through their exact assignments. A static local reference that
may capture an earlier invocation is not assumed to alias the current formal.

Accepted G relations connect procedure, formal, passing mode and body variable,
including implicit THIS. Original `direct-source-write` receipts and original
assignment-storage trees establish writes without treating mere ByRef passing
as mutation. Source access observations retain physical intrinsic writes. The
effect graph composes exact native ARG addresses with selected formals and
iterates to a fixed point, so helper chains and recursive call cycles retain
proven mutations. Actual PH/NP memberships distinguish executable observations
from detached expression snapshots. Native call argument passing-mode strings
alone are not used as proof of source aliasing.

ByVal pointer effects propagate only through dereferences. ByVal value copies,
including copied aggregate values, do not become writes to the caller's value.
A separate first pass finds possible rebinding of ByVal pointer parameters,
including rebinding through a helper; their subsequent pointee writes are not
assumed to address the incoming default. Const storage copied to a writable
temporary stays quiet. Independently observed omitted native arguments must
select the same persistent address as the formal's default initializer.

MID assignment has compiler-registered RTL contracts. The rule verifies runtime
origin, RTL status, exact alias, procedure shape, arity and every formal's mode
and native type for `fb_StrAssignMid` and `fb_WstrAssignMid`. Only the destination
is seeded as writable. This covers physical and macro-expanded narrow/wide MID
without inferring mutation from source spelling. A user or foreign procedure
with the same name and alias does not acquire that contract. The exact compiler
registration and both runtime implementations are retained as reference text;
`runtime-contract-sources.json` pins their identities. No runtime source changed.

Fresh literals, fresh factory results, read-only and unused defaults, ByVal
scalar copies and pointer-local rebinding remain quiet. Unknown return aliases,
unknown raw pointer-value defaults, indirect or virtual calls and opaque bodies
provide no mutation proof. Escaping a writable alias without a proven write is
outside this predicate. These are conservative boundaries, not purity claims.

Missing, reduced or contradictory required contracts refuse atomically before
publication. Findings use fresh physical default-expression sites, validated
macro invocation origins, includes and physical locations under `#Line` remaps.
The analysis has a 64-million-unit work limit, conservative 256-MiB scratch
limit, bounded address traversal, sixteen effect-depth bits and a 100,000-site
publication limit. It does not infer heap ownership or unknown targets.

## Implementation and adoption

The owned product files are:

* `build/shared-default-work/fb_linter_shared_defaults.bi`
* `build/shared-default-work/fb_linter_shared_default_inputs.bi`

`build_defaults_candidate.py` records exact private main/catalogue/contract hooks
and all build input hashes. The hooks include the policy, call
`RunSharedDefaultsChecks`, describe and register `FBL-API-040`, and retain semantic
contracts when the ID is explicitly selected. Generated private copies of the
main, catalogue, semantic dispatcher and contracts are harness material. They
must not replace newer shared integration inputs wholesale.

The builder also captures a stable private copy of the concurrently maintained
`fb_linter_object_initialization_rules.bi` and directs its main include there.
`PrivateDependencySnapshot` identifies the exact consumed copy. This is solely a
private harness dependency snapshot, not a proposed object-initialization change
or an adoption input. Integration must use its current combined implementation.

All required compiler facts are already in canonical B73, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler, reader, RTL or code-generation modification or compiler build was
needed for this packet.

## Focused acceptance

`SHARED-DEFAULTS-READY01.json` is the final packet receipt. It pins the fixed
native image, two product modules, five controllers, three fixtures, original
checker/test, reference runtime contracts, two retained real models and
diagnostics, producer/SDK and helper identities. Failed development receipts
remain development evidence, not acceptance.

The final controller receipts are `SHARED-DEFAULTS-NATIVE05.json`,
`SHARED-DEFAULTS-CONTRACTS01.json` and `SHARED-DEFAULTS-EDGES03.json`. Native checks
cover eighteen independently marked defaults, jobs1/4, binary/text transport,
Win32/Win64/Linux, macros, includes, physical remaps, live compiler use and an
empty module. Boundary checks cover seven independently marked defaults,
same-named namespaces, global reference aliases, prototypes, macro defaults,
recursive effects, helper pointer mutation/rebinding, foreign RTL lookalikes,
fresh values, suppression, disabled semantics and nonwriting fix mode.

Contract checks cover healthy wire roundtrip, eight required capabilities,
original and native default presence/ownership, direct-write shape, body storage
ownership, call phase, RTL signature/identity and a reduced bindings model.
The native runtime fixture asserts persistent scalar/String mutation, literal
and factory freshness, ByVal copying, pointer writes and local rebinding. It
prints `SHARED_DEFAULTS_RUNTIME_PASS` only after its assertions pass. The fixed
protocol Print marker has one documented line-specific FBL012 suppression.

The final ready receipt determines the exact passed control count and hashes.
Five authored FreeBASIC files must pass strict source lint with zero errors,
warnings or info. Source-only lint is separate from semantic acceptance. No
unrelated broad tests are part of this packet. Accepted inputs freeze after
the ready receipt passes. Integration must adopt and qualify the rule in the
combined native tool before promotion or inventory credit.

<!-- end of UPSTREAM-SHARED-DEFAULTS-HANDOFF.md -->
