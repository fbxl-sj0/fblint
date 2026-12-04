# Byte sizes in pointer element counts: medium-worker handoff

Proposed explicit-only warning `FBL-PTR-053`, Clippy
`size_of_in_element_count`. Owned packet:
`C:\fblint\build\element-count-work`.
Freeze only after `ELEMENT-COUNT-READY01.json` succeeds. Dedicated integration
owns shared adoption, combined/installed qualification, promotion and inventory
credit. Earlier packets stay frozen.

## Behavior and original reference

The exact Clippy checker and four UI input/expected files are retained at
revision `3bab72760884584f001c58f05cfe63c27db5158b`, with URLs and hashes in
`upstream-sources.json`. The checker resolves raw-pointer operations that take
element counts, then looks for a matching sizeof type through multiplication,
division and casts. Its byte-pointer exception avoids an ineffective unit
warning. Rust pointer-copy and slice APIs have no corresponding native
FreeBASIC interface: native memory APIs and C memcpy take bytes and must not
be diagnosed as element-count interfaces.

FreeBASIC typed-pointer addition, subtraction, compound assignment and indexing
scale their offset by the selected pointee's storage size. For a Long Ptr,
`Items + SizeOf(Long)` advances16 bytes, rather than4. This rule reviews an
offset with a matching positive byte-size factor. It uses exact selected types,
including nominal UDT/enum identity, aliases, const pointees, pointer fields,
pointer-producing expressions and nested pointer types. Equally sized Long
and Integer are distinct choices. Pointer subtraction producing a distance,
unrelated same-size types and untyped/one-byte strides stay quiet.

The consumer follows original groups, numeric casts, negation, multiplication,
floating division and integer division. Matching size factors in denominators
subtract from the exponent; explicit byte-to-element conversions and cancelled
factors stay quiet. This improves on the original checker's first-positive-
factor search. It does not rewrite integer divisions or claim that their
rounding permits algebraic rearrangement. FreeBASIC multiplication binds more
tightly than integer division; the compiler's original operation tree owns
that interpretation. Additive offsets, opaque calls and saved numeric constants
are not guessed to have byte-size provenance.

SIZEOF contributes actual byte-size facts. LEN contributes only compiler-folded
non-string storage-size cases, including ordinary numeric/UDT/array queries.
Runtime string lengths, wide-character counts and user-defined LEN operators
remain quiet. Array queries use their complete compiler-selected storage size.
Unevaluated pointer operations inside size queries are excluded. Includes and
physical remapped locations work. Generated count origins stay quiet, while
a physical count applied to a macro-provided pointer can be reviewed.

The warning asks users to review units or convert bytes to elements. It offers
no automatic rewrite because removing a factor or changing a cast can alter
evaluation, rounding, overflow or intended layout policy.

## Compiler and adoption boundary

Existing schema27 B73 facts suffice. No compiler, reader, contract-retention,
shared source or installed image changes are required. The pinned producer is
`bin/fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
Parser, pointer-lowering, size-query, original-index and type-dereference
references are retained with local paths and hashes in
`compiler-references.json`.

Product module: `fb_linter_element_count.bi`. Include after
`fb_linter_assertions.bi`, add the context runner
`FblintRunContextRule(RunElementCountChecks, FilePath)`, register the ID in
category `ptr`, and request complete semantic contracts on explicit selection.
`build_element_candidate.py` records exact hooks and explanation text. Do not
copy private main, catalogue, semantic dispatcher, contracts or object
initializer snapshots over newer shared files.

Original binary EX operands and complete independent pointer-index H/K groups
establish scaled count positions. Parsed native result types exclude overloads
and pointer distances. Size-query groups plus their same-value/type source
observations preserve provenance through parser snapshots and folding. A
whole-statement expression coverage receipt can be partial for indexed stores;
the complete independent index group is sufficient positive evidence for this
rule. No absence-of-use or whole-statement equivalence is inferred.

Missing required capabilities, damaged groups/observations, original operands,
ownership or reporting locations refuse atomically before findings. Per-root
scratch preflight is256MiB, work is64million steps, recursion depth is128 and
findings are limited to100,000. The scratch estimate includes capped geometric
pending capacity and the iterative merge buffer used to restore physical source
order after inside-out parser emission. Source digests are verified before
atomic publication; suppressions
are honored and fix mode preserves source bytes.

## Focused evidence

- `ELEMENT-COUNT-NATIVE04.json`: ten native controls. Thirteen exact marked
  main sites agree across Win64/Win32/Linux, Win64 text/binary and requested
  jobs1/4. Checked input, include ownership, remapping, live acquisition and
  empty-unit behavior pass.
- `ELEMENT-COUNT-EDGES03.json`: sixteen controls. Twenty-one marked boundary
  sites agree across three targets. Exact nominal and pointer types, one-byte
  storage, const pointers, arrays, nested denominators, factor cancellation,
  precedence, casts, string/custom LEN, unevaluated operations and macros are
  covered. A separate four-site nested-expression control verifies restored
  physical source order. Renamed locals, suppression/unsuppression, disabled semantics,
  nonwriting fix mode, FB/FBLite/deprecated input and actual two-root jobs1/4
  equality pass. Checked SDK and B73-generated main objects execute pointer
  offset/index controls in a real fixed array and print
  `ELEMENT_COUNT_RUNTIME_PASS`.
- `ELEMENT-COUNT-CONTRACTS02.json`: twenty-four controls. Healthy wire
  roundtrip and atomic refusals cover eight capabilities, each size-query
  member and the entire group, both original index inputs, the independent
  index observation, original pointer EX, invalid query kind, offset location,
  offset and original-query owners, and reduced mode.
- `ELEMENT-COUNT-READY01.json`: final reduction, three retained actual model/
  diagnostic pairs with exact ordered findings and strict nonsemantic lint of
  one product module and three fixtures at0/0/0. Total focused controls54.

The READY pin set records the exact private native image and is the acceptance
boundary. Earlier failed native/edge receipts exposed an unnecessarily broad
consumer closure requirement, a fixture precedence mistake, incomplete
ownership enforcement and inside-out finding order. Their
corrections are included in final receipts, which supersede those failures.

No native Linux/Win32 execution, whole-tree semantic lint, combined-tool
qualification, installed acceptance, promotion or inventory closure is claimed.

<!-- end of UPSTREAM-ELEMENT-COUNT-HANDOFF.md -->
