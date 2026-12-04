<!-- Project: fb-linter semantic rule implementation
File: UPSTREAM-CONST-RETURN-HANDOFF.md
Purpose: Hand native top-level result qualifier advice to dedicated integration.
Responsibilities: Semantic predicate, language behavior, options and exact acceptance.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Top-level Const on value results, 2026-10-15

Private implementation of clang-tidy `readability-const-return-type`, proposed
explicit-only informational rule `FBL-RET-011`. Shared compiler, readers, main,
catalogue, version, inventory, combined qualification and installation belong
to the dedicated integration task.

The [original checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/readability/ConstReturnTypeCheck.cpp)
and its header are retained unchanged in `build/const-return-work`. The
[upstream description](https://clang.llvm.org/extra/clang-tidy/checks/readability/const-return-type.html)
reviews top-level Const on value results. This implementation preserves the
definition/abstract-prototype and override boundaries, but explains FreeBASIC's
own observable result restrictions instead of claiming Const is ineffective.

## Semantic predicate

The consumer indexes complete original named procedure/ABI headers and native
procedure constructs. It diagnoses definitions and abstract prototypes of
functions, property getters and returning operators whose source result has
top-level Const. Visible prototypes preceding a definition do not produce
duplicate diagnostics. Inherited overriding definitions, all ByRef results,
body-free ordinary declarations, callback signatures, unqualified results,
pointee-only Const and Const receivers remain quiet.

S/T complete source dtype, normalized NT pointer depth and qualifier levels
must agree. The outer qualifier is distinct from each pointed-to level,
including two-level pointers and type aliases. F supplies ByRef and resolved
override identity. Its ABI result is deliberately not used as the source
result: UDT lowering can discard top-level Const there, and ByRef lowering
can add a hidden indirection.

Each definition has a unique native body owner and BEND closure. Each pure
prototype has its original declaration. Missing source signature, header,
typing, selected prototype, body closure or required reporting origin refuses
atomically. A disagreement between normalized and complete source qualifiers
does not become a quiet non-Const classification.

Physical declaration bindings provide procedure-name sites. Legacy BLK/BEND
physical flags can be false under #LINE; exact opening-token LOC evidence and
macro origins establish the actual definition boundaries instead. Operators have no
identifier spelling and therefore no named ABI-header range; their compiler-
owned opening token supplies an exact site. Expanded operators and named
definitions use real macro invocation origins. Includes, nested macros and
physical #LINE remapping preserve their actual source locations. Source
fingerprints and common suppression/publication helpers are required.

## Actual Const behavior and macro policy

The native runtime fixture calls mutable methods on a mutable value result
and Const methods on Const value/reference results. All succeed with the
expected values. Two separately selected negative calls to mutable methods
on Const value/reference results both fail with compiler error276. Therefore
the advisory explicitly says removing Const can change permitted member
calls. There is no automatic signature edit or prototype rewrite.

The original `IgnoreMacros` option defaults true. The private public hooks
expose `const-return-ignore-macros=true`,
`--const-return-ignore-macros` and `--no-const-return-ignore-macros` through
the normal options/defaults/config/settings/help/CLI surfaces. CLI overrides
explicit configuration. Native procedure start/end origins identify expanded
definition boundaries, including a physical opening with a macro-generated
END FUNCTION. For an abstract prototype, its declaration boundaries apply.
An expanded result-type token within an otherwise physical definition does
not make the whole definition a macro. Missing macro-end evidence refuses
even when the default policy would otherwise ignore that definition.

## Private inputs and producer

Directory: `C:\fblint\build\const-return-work`.

- `fb_linter_const_return.bi`: source qualifier agreement, header/body identity,
  macro policy, exact sites and atomic informational reporting.
- `const_return.bas`:13 independently marked default sites and four additional
  expanded-definition sites. Prototypes, overrides, ByRef, receiver/pointee
  Const and callback controls remain quiet.
- `const_result_runtime.bas`: a further eligible Const value-result definition,
  native positive calls, and two intentionally rejected mutable calls.
- `const_return.fbcsem` / `.fbcdia`: one retained real current Win64 full model.
- `build_const_candidate.py`: structured include/dispatch/explanation,
  retention/catalogue and six public option hooks. Generated routing
  snapshots must not replace shared files.
- Four `qualify_const_*.py` controllers with image/compiler/receipt overrides.
- `ConstReturnTypeCheck.cpp` / `.h`: unchanged licensed upstream reference.

Existing producer `bin/fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`,
already supplies every required semantic fact. No compiler source change or
compiler rebuild was required. Bindings-only evidence cannot qualify the rule.

Private candidate `fb_linter_const_return_candidate.exe`, SHA-256
`B37598F994059B4E5C1CCED88E129CAC138C9CCA35D4A14D8237B4A34BB5A28D`,
was built O0/-exx/-mt with zero diagnostics and zero input drift. One fixed
private image slot and the shared frozen POSIX helper pool are retained.

## Focused acceptance

The ready reducer requires all31 final controls on unchanged pinned inputs:

- `CONST-RETURN-NATIVE02.json`:15 controls. Exact13-site default and17-site
  macro-inclusive sets, exact jobs1/4 parity for both modes, configuration and
  CLI precedence, the additional observable UDT result, binary transport,
  Win32/Win64/Linux, physical remapping/includes, live generation, two
  independent live roots with macro options at jobs4, and an empty unit.
- `CONST-RETURN-CONTRACTS02.json`: ten controls. Healthy raw-wire rewriting
  preserves the exact13-site set. Missing normalized source result, original
  header, procedure typing, selected prototype, body closure, macro ending or
  physical declaration location, inconsistent outer Const and bindings-only
  evidence all refuse without findings.
- `CONST-RETURN-POLICY02.json`: three live controls without supplied bundles
  or `--require-semantic`. Unhonored suppressions retain17 sites; honored
  physical/nested-macro lines yield the exact15-site set. Selecting another
  rule produces zero policy findings.
- `CONST-RETURN-SOURCE02.json`: three controls. Native runtime calls pass;
  both forbidden mutable calls are rejected; installed strict source lint
  covers all three authored FB files with zero findings.

Earlier baseline and focused receipts precede the operator-site or physical
boundary repairs and are not final qualification. No unrelated broad test was repeated.

## Integration gates

Adopt the authored consumer, fixtures and focused controllers. Apply the
structured private builder hooks to the current shared main, contract
retention and catalogue generator. Include after the assertion/helper surface
and dispatch through `FblintRunContextRule(RunConstReturnChecks, FilePath)`.
Retain explicit `FBL-RET-011`/`ret` contracts and all option surfaces, including
configuration precedence and parallel propagation.

Qualify the actual combined candidate and installed tool/compiler pair before
updating the upstream row and durable generator override. The ready receipt
grants zero installed closures and no whole-source or capacity proof. Accepted
private inputs are frozen for adoption; there is no shared-source hold.

<!-- end of UPSTREAM-CONST-RETURN-HANDOFF.md -->
