# Single-output Sub policy: FBL-API-039

Medium implementation worker, 2026-10-16. Dedicated integration owns shared
adoption, combined and installed qualification, promotion and inventory credit.
This packet changes no shared build input or installed tool.

The upstream is Rubberduck `ProcedureCanBeWrittenAsFunctionInspection`, pinned
to revision `fae50adab188126a5e7d2a1cefc3328cc18af482`. The original checker,
including its positive and negative examples, is retained unchanged under
`build/procedure-function-work`; `upstream-sources.json` records its URL and
SHA-256. The pinned recursive upstream tree has no test file named for this
inspection. The local fixtures independently mark expected source sites.

## Predicate and FreeBASIC interpretation

The original inspection considers a Sub with exactly one non-ParamArray ByRef
parameter. It reports a direct assignment, or an immediate argument passed to
a known ByRef callee formal with a direct assignment. It deliberately follows
only one call level. It neither proves purity nor requires assignment on every
path or absence of a prior read. The implementation preserves that advisory
scope rather than treating the finding as permission for an automatic rewrite.

The FreeBASIC rule is an explicit-only warning in category `api`. It considers
an ordinary source Sub with one writable ByRef value parameter. Const ByRef
inputs and implicit THIS do not count as outputs. BYDESC parameters do not
become return values. Bare Any, ZString and WString lack ordinary sized return
values; pointers to those types remain pointer values. Public ordinary Subs
remain eligible, matching the original example. Foreign headers, explicit ABI
conventions, aliases, library/export interfaces, virtual/override/abstract
methods, properties, operators, special procedures and opaque bodies stay quiet.
Taken procedure addresses retain callback contracts, including addresses folded
out of the executable AST.

Compiler-owned accepted modes, canonical formal/body identities and explicit
`direct-source-write` receipts establish direct writes. Fields, indexed array
elements and pointee writes do not imply assignment of their containing value.
The compiler marks mutable ByRef argument access as `byref`, separately from
`write` and `read-write`, so merely passing an argument does not establish a
direct write. Whole aggregate, pointer and String assignments can qualify.

For the one-level case, selected direct CALLs and exact ARG/formal identities
must name a callee whose formal is ByRef and whose body directly writes it.
Original argument type and bound storage must match the caller's output. The
native argument must pass the same body variable address. Original grouping
parentheses preserve storage. Explicit ByVal overrides, address/dereference
expressions, casts and conversion temporaries do not become immediate value
references merely because lowering produces the same address. Parsed expression
predecessors retain these distinctions. `Written` is separate from
`DirectWrites`, so a forwarding wrapper never supplies transitive write proof
for another wrapper. Unknown/indirect/virtual targets provide no write evidence.

Actual PH/NP memberships distinguish executed call observations from detached
expression snapshots. Independent selected argument, body storage and phase
ownership must agree. Missing, contradictory or reduced required contracts
refuse atomically before publication. Findings use fresh physical definition
bindings or validated macro origins, including includes and `#Line` remaps.
There are no name-based semantic guesses or automatic edits.

The diagnostic explicitly requires review of input/output use, side effects,
callers and ABI contracts. Conditional writes, in/out updates and other effects
can still produce advice, as in the original predicate. These are material
reasons why converting a Sub is a manual API-design decision.

## Implementation and adoption

The owned source is `build/procedure-function-work/fb_linter_procedure_function.bi`.
`build_output_candidate.py` records exact private main/catalogue/contract hooks
and all build input hashes. The hooks add the include, call
`RunProcedureFunctionChecks`, describe `FBL-API-039`, register the ID and retain
semantic contracts when it is explicitly selected. Generated private copies of
the main, catalogue, semantic dispatcher and contracts are harness material;
they must not replace newer shared integration inputs wholesale.

All facts are already present in canonical B73, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
No compiler, reader, RTL or code-generation change or compiler build was needed.
Analysis has a 64-million-unit work bound, conservative 256-MiB scratch bound,
bounded provenance/group traversal and 100,000-finding publication bound.

## Focused acceptance

`PROCEDURE-FUNCTION-READY01.json` is the final immutable packet receipt. It pins
the fixed native image, source, five controllers, original checker and manifest,
two retained real full models and diagnostics, SDK/producer and helper identities.
Failed development receipts are not final acceptance evidence.

The final control receipts are `PROCEDURE-FUNCTION-NATIVE03.json`,
`PROCEDURE-FUNCTION-CONTRACTS02.json` and `PROCEDURE-FUNCTION-EDGES02.json`.
Native controls cover exact independently marked sites, jobs1/4, binary/text
transport, Win32/Win64/Linux, macro expressions, includes, physical remaps,
live compiler use and an empty module. Contract controls cover healthy wire
roundtrip, required capabilities, direct-write receipt shape, body ownership,
call phase, original arguments and a reduced bindings model. Boundary controls
cover same-named namespaces, selected overloads, explicit ByVal/address/cast
forms, ordinary and folded callbacks, foreign/virtual contracts, side effects,
SWAP, exact second-ordinal selection, renamed identities, suppression, disabled
semantics, nonwriting fix mode and generated procedure names.

A native executable checks actual produced values, one-level forwarding,
explicit in/out Function adaptation and pointer alias behavior, and prints
`PROCEDURE_FUNCTION_RUNTIME_PASS`. Four authored FreeBASIC files pass strict
source lint with zero errors, warnings or info. The fixed protocol Print marker
has one documented line-specific FBL012 suppression. Source-only lint is
separate from semantic acceptance. No unrelated broad tests were repeated.

The ready receipt determines the final exact control count and hashes. Accepted
packet inputs freeze after it passes. Integration must adopt and qualify this
rule in the combined native tool before promotion or inventory credit.

<!-- end of UPSTREAM-PROCEDURE-FUNCTION-HANDOFF.md -->
