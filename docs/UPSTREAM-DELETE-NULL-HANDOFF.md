<!-- Project: fb-linter semantic rule implementation
File: UPSTREAM-DELETE-NULL-HANDOFF.md
Purpose: Hand compiler-owned guarded deletion advice to dedicated integration.
Responsibilities: Exact predicate, null behavior, focused evidence and adoption hooks.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Guarded null deletion, 2026-10-15

Private implementation of clang-tidy `readability-delete-null-pointer`,
proposed explicit-only informational rule `FBL-PTR-047`. Its ready receipt
records qualification and exact hashes. Shared compiler, readers, main,
catalogue, version, inventory, combined acceptance and installation belong to
the dedicated integration task.

The [original checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/DeleteNullPointerCheck.cpp)
is retained unchanged in `build/delete-null-work/DeleteNullPointerCheck.cpp`.
It matches a pointer or member tested by an IF whose sole THEN statement
deletes that declaration. The FreeBASIC implementation uses native identities
and corrects two unsafe assumptions in that predicate: matching a field
declaration alone does not identify its receiver, and a null-only branch
cannot safely become an unconditional deletion.

## Exact semantic predicate

Validated IF-condition and IF-arm receipts supply original predicates and
complete inline/block arm membership. An eligible THEN or ELSEIF arm contains
exactly one direct parsed Delete statement. ELSE arms, larger bodies, other
condition operators, unrelated tested/deleted storage and effectful pointer
producers are excluded. Scalar and array deletion have the same null behavior.
An existing ELSE arm is preserved in the advisory; there is no automatic fix.

The pointer test is a scalar pointer truth test or a built-in equality or
inequality against compiler-proven zero, in either operand order. Transparent
grouping and typed null casts are accepted in either operand order; a pointer-
typed zero is distinguished from the tested pointer storage before choosing
the storage identity. The selected deletion must reference exactly the same
native storage path, including member identities, dereference offsets and
receiver variables. Native keys refuse calls and unsupported effectful paths.
Two objects selecting the same field declaration remain distinct.

Complete original `memory-release-kind` observations are required for every
parsed Delete statement in an IF-bearing context. Each is owned by the native
DELETE keyword statement and has accepted native phase evidence. Missing
operands, duplicate/cross-statement ownership and unaccepted phases refuse
before any findings are published. Independent IF closure and member/count
checks prevent missing body statements becoming a false sole-statement match.

Nested member parsing can mutate its selected FIELD tree while retaining the
intermediate aggregate dtype in a parser predecessor. The consumer retains
the completed source expression for type classification, while the common
native storage projection proves identity. This repairs a real missing
nested-member diagnostic found by the first independent site fixture. Common
compiler and reader files were not changed or weakened.

The two messages have different meanings:

- For pointer truth or `<> 0`, Delete already handles null. Review the explicit
  guard while preserving ELSE arms and pointer evaluation.
- For `= 0`, the sole Delete has no deletion effect. Review the condition;
  making deletion unconditional would change behavior.

The original C++ matcher accepts arbitrary binary operators against zero.
This implementation only diagnoses predicates whose null meaning is proven;
for example, a pointer ordering comparison remains quiet. Raw Deallocate/free
calls are outside the upstream Delete-expression rule.

## Compiler behavior and source ownership

Current `astBuildDeleteOp` emits a null branch before destructor calls and the
selected `rtlMemDeleteOp`, including custom Operator Delete/Delete[]. A native
runtime probe built with the existing semantic compiler independently checks
that null deletion calls neither destructor nor custom deallocator. Scalar
and two-element non-null controls produce three destructor calls and two
deallocator calls. A null-producing function is evaluated exactly once.
No new compiler facts or compiler rebuild are required.

IF arm locations and compiler macro references supply physical sites. All
sources are fingerprinted and reporting uses the common suppression and atomic
publication helpers. The rule requires existing `if-arm-inputs`,
`if-condition-inputs`, `parsed-storage-families`, `parsed-expression-origins`,
`pointer-access-origins` and `lowered-ast` capabilities. Bindings-only evidence
cannot qualify it. An accepted unit with no IF arms needs no pointer graph.

## Private inputs and focused controllers

Directory: `C:\fblint\build\delete-null-work`.

- `fb_linter_delete_null.bi`: closure, storage identity, condition interpretation
  and atomic informational reporting.
- `delete_null.bas`:21 independent sites, including inline/block guards,
  reversed comparisons, nested members, ELSE/ELSEIF, scalar/array Delete,
  direct/nested macros, typed nulls in either order and quiet distinct/effectful/larger-body controls.
- `delete_runtime.bas`: three additional custom-deallocator sites and the
  deliberately executed runtime behavior probe.
- `delete_null.fbcsem` / `.fbcdia`: one retained real current Win64 full model.
- `build_delete_candidate.py`: structured private include, dispatch,
  explanation, contract retention and catalogue hooks. Generated routing
  snapshots must not replace current shared files.
- Four `qualify_delete_*.py` controllers accept image/compiler/receipt overrides.

Existing producer `bin/fbc-semantic.exe` has SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
`DELETE-NULL-READY01.json` pins the exact private candidate and all final inputs.
The final candidate image has SHA-256
`A10D8265E236106D7BA08792A7E05C5EC6314B224F9AC56369880DA8163ACCDD`.
The private build uses O0/-exx/-mt, one fixed image slot and the frozen POSIX
validator helper pool. The runtime probe uses the compiler checkout prefix
for its matching library layout; export-only tests use the existing SDK prefix.

The acceptance reducer requires all25 controls:

- `DELETE-NULL-NATIVE02.json`: ten controls. Exact21-site baseline, three
  selected destructor/custom-operator sites, exact jobs1/4 parity, binary
  transport, Win32/Win64/Linux, remapped and included physical sites, live
  generation without `--require-semantic`, and an empty unit.
- `DELETE-NULL-CONTRACTS02.json`: ten controls. Healthy raw-wire roundtrip
  preserves all21 sites. Missing deletion input, condition, arm membership,
  closure, location or macro origin, unavailable storage facts, unaccepted
  native deletion phase and bindings-only evidence all refuse atomically.
- `DELETE-NULL-POLICY02.json`: three live controls without bundles or
  `--require-semantic`. Unhonored suppressions retain21 findings; honored
  physical/nested-macro lines yield the exact19-site set. Selecting another
  rule produces no policy finding.
- `DELETE-NULL-SOURCE03.json`: two controls. Current compiler runtime behavior
  passes; installed strict source lint covers all three authored FB files with
  zero findings.

Earlier baseline/source and the first full focused receipts precede the final
nested-member and typed-null controls and are not final acceptance. No unrelated broad tests were repeated.

## Integration gates

Adopt the authored module, fixtures and focused controllers. Apply the exact
private builder hooks to the current shared files. Include after the assertion
helper surface, dispatch through
`FblintRunContextRule(RunDeleteNullChecks, FilePath)`, retain native contracts
for explicit `FBL-PTR-047`/`ptr`, and add the ID through the catalogue generator.

Qualify the actual combined candidate and installed tool/compiler pair before
updating the upstream inventory row and durable generator override. The ready
receipt grants no installed closure, whole-source or capacity credit. Accepted
private inputs are frozen for adoption; there is no shared-source hold.

<!-- end of UPSTREAM-DELETE-NULL-HANDOFF.md -->
