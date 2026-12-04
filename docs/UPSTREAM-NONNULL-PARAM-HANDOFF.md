# FBL-API-034 null ByRef argument handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-NONNULL-PARAM-HANDOFF.md`

Purpose: Freeze the private implementation and focused qualification evidence
for Clang Static Analyzer `core.NonNullParamChecker`.

Responsibilities: Record the upstream semantics, the FreeBASIC reference
mapping, conservative analysis boundary, exact private inputs and dedicated
integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to LLVM revision
`a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99` and these authoritative inputs:

- [pinned checker implementation](https://github.com/llvm/llvm-project/blob/a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99/clang/lib/StaticAnalyzer/Checkers/NonNullParamChecker.cpp)
- [pinned checker tests](https://github.com/llvm/llvm-project/blob/a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99/clang/test/Analysis/nonnull.cpp)
- [pinned crash regression](https://github.com/llvm/llvm-project/blob/a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99/clang/test/Analysis/nonnullparamchecker-crash.cpp)

The upstream checker has two sources of non-null requirements: C++ reference
parameters and Clang `nonnull` attributes. At a call, it reports only when the
argument is proven null. An unknown or possibly-null argument is not reported
by this checker. Reference parameters at the top analysis frame are also
assumed non-null.

The proposed FreeBASIC mapping is the explicit-only warning `FBL-API-034`,
category `api`. It implements the reference-parameter half for exact `ByRef`
formals. FreeBASIC has no general counterpart to Clang's declaration attribute,
so the implementation does not manufacture non-null contracts from function
names, declarations or library lists. It also does not extend the check to
`ByVal` dereferences, which belong to ordinary null-dereference analysis.

The rule has no automatic repair. Replacing the pointer, skipping the call or
changing a public parameter mode requires program-specific intent.

## FreeBASIC implementation

`fb_linter_nonnull_param.bi` uses accepted schema-27 facts only. A candidate
must be an argument of a compiler-selected direct or virtual call. The exact
parameter identity must resolve to an ordinary `ByRef` formal with a visible
ordinal and no descriptor rank. `ByDesc`, hidden arguments, the implicit
virtual receiver and generated internal calls without a source binding are
excluded. An explicit argument to a virtual call remains eligible.

FreeBASIC lowers a `ByRef` actual to the address passed to the callee. This
distinction is central to the rule:

- `NeedInteger *PointerValue` passes the pointer value and can be null;
- `NeedInteger Value` passes the address of ordinary storage and is non-null;
- `NeedPointer PointerValue` passes the address of the pointer variable, not
  the pointer stored in that variable, and is non-null even when its value is
  zero.

The consumer follows those compiler-owned nodes rather than source spelling.
Each written source call must have a selected argument-expression receipt and
physical source binding. Findings are attached to that original expression,
including macro invocation and include locations.

Pointer state is a bounded bit set containing null, non-null or unknown. Exact
zero assignments and complete zero fills establish null. Address-of values and
non-zero integer pointer assignments establish non-null. Calls, unproved
values, incomplete writes and address escape establish unknown. A direct
self-copy preserves state. Guards against zero refine the compiler's actual
conditional and fallthrough edges. Joins combine states, so a null/non-null or
null/unknown join remains quiet. A finding is staged only when null is present
and non-null is absent.

Native evaluation receipts preserve nested and conditional expression order.
The procedure control-flow graph handles branches, fallthrough, loops and
terminators. Compiler no-return facts remove dead calls. Analysis is performed
once without publication to reach a fixed point and then once to stage exact
findings. Findings are published only after all relevant phases complete.

Opaque flow, embedded assembly, unknown indirect or assembly edges,
subroutine control edges, cross-phase pointer identities, incomplete call
arguments, damaged evaluation/control facts and exhausted work or recursion
budgets reject the relevant model atomically. Source order is never used as a
replacement for missing flow.

Existing compiler B73 supplies every required fact: selected call and formal
identities, argument inputs, original expressions, physical bindings, native
evaluation order, assignments, raw memory operations, pointer guards,
procedure flow and no-return reachability. No compiler source or compiler
binary change is part of this handoff.

## Frozen private inputs

All implementation work is contained in `build/nonnull-param-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_nonnull_param.bi` | `8DBDCBA885A0962EA8A5C5E8DCCBA3BCBB2D225A67DC410EB5CB2731783923F0` |
| `fb_linter_nonnull_param_private.bas` | `CC60646F3F79EA48AD8D120F727AF568E097444644225B8DBA8AE0B189F40016` |
| `fb_linter_nonnull_param_candidate.exe` | `258C8FD208BA2BF92E269CB70C2BF96E59C46D99B8F855C45017D269CE7DC4DD` |
| `nonnull_probe.bas` | `52788E7A1A9ACC7DD0F39E3A118C3CDFC865607CD0DA1C8689248AC543D5C27B` |
| `nonnull_probe.fbcsem` | `76956DB84FFCC5BBACE5D49A0A53E83BD163058A08B983D688F62B11CE31869E` |
| `nonnull_probe.fbcdia` | `1979F66649D017314CDCE850ADDA167FA3837D321004779AB4816BA0C23F8744` |
| `nonnull_edges.bas` | `3BD01F2C292FCDD2E461ABF0303CC294AEFA84026717C376F946726B62CBCFC5` |
| `nonnull_edges.fbcsem` | `BA0CB7E11832799C2BB0114AD35E6CA9945D97B3AABD13DDA0FA19F2AD03900E` |
| `nonnull_edges.fbcdia` | `C37EC86D1F236826CA709FBE2002135AC0EF7BDA2C3B439EAA1FA537C1E0FC36` |
| `nonnull_include.bi` | `76B0547638F9B08901D36D57312872BA0E4903451F6113C24A8DE03AAB446D67` |
| `qualify_nonnull_param.py` | `4201E542BE6955B258CB4D9A83427DEB83CA8EAE94E2F91DE9214B79AB590962` |
| `NONNULL-PARAM-READY01.json` | `F259282444387DE2E8CD66A9D428A402E0A84D2892CF4E3F7372959B50E358F8` |

The compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

The upstream checker, main test and crash test hashes are respectively
`3C3AE2EEE943C95EFAE5FEE8459B14343616F58BD1E853A3207AE6439E9EB893`,
`B4EA2898BAD14A2C6DD8D8EB9F365840AC4864B02724980BA978CFD888605DC3`
and `05C3F36EFB4412A752962A302C6219A6355245A3AA71DD4585D8F8459C76D49F`.

## Focused qualification

`NONNULL-PARAM-READY01.json` records 13 exact findings per target:

- three core findings for a literal null address, initialized-null local and
  assigned-null local;
- nine edge-file findings for true-branch and fallthrough refinement, an
  all-null join, overwrite to null, recovery after mutation, exact mixed-formal
  position, virtual dispatch, macro provenance and loop flow;
- one physical include finding.

Guarded non-null flow, an unknown returned pointer, ordinary storage, a null
pointer variable passed to a `ByRef` pointer formal, a `ByVal` dereference, a
null/non-null join, overwrite to non-null, state after an escaping mutation and
dead code after `Exit Sub` stay quiet.

Win32, Win64 and Linux frontend results are identical. Jobs 1 and 4, binary
and text model transport, explicit-only selection, no-semantic quiet behavior,
live suppression and non-writing fix dry-run controls pass. Both retained full
models and diagnostics reproduce byte-for-byte. All five authored FreeBASIC
files have zero strict source-lint findings.

Ten damaged contracts refuse atomically with no findings: completion footer,
missing or duplicate formal, selected argument input, argument expression
property, argument node, evaluation edge, formal mode, argument symbol and
control edge. The final healthy runs have semantic acceptance 1 and operational
errors 0. Twenty-three focused commands completed, and guarded shared hashes
were identical before and after qualification.

The private shell reuses catalogue ID `FBL-PTR-046` only as a dispatcher hook.
The module selects `FBL-API-034` when that private alias macro is absent.
Dedicated integration must select and expect `FBL-API-034` on the combined
image.

No shared compiler, reader, main, catalogue, version, inventory, build input
or installed image changed. Transient generated C and failed reproduction
artifacts were removed. No broad test or inventory credit is claimed.

## Dedicated integration steps

The dedicated integration task is the sole owner of these actions:

1. Recheck every frozen hash, then copy only
   `fb_linter_nonnull_param.bi` to `src/fb_linter_nonnull_param.bi`.
2. Include it after its semantic, control-flow, no-return and pointer-flow
   helpers, then dispatch `RunNonNullParamChecks` only after an accepted model
   is active. Do not reuse the private array-delete shell.
3. Activate `FBL-API-034` in the semantic-contract rule-selection gate.
4. Register `FBL-API-034` as an explicit-only `api` warning. Explain the exact
   `ByRef` requirement, path-proven null address, conservative join behavior
   and absence of an automatic repair.
5. Map `clang-analyzer-core.NonNullParamChecker` partially to `FBL-API-034` in
   the migration inventory. Record that the reference half is implemented and
   the Clang `nonnull` attribute half has no general FreeBASIC counterpart.
6. Build one combined candidate without changing compiler B73 or another
   frozen worker handoff.
7. Run a scratch copy of `qualify_nonnull_param.py` against the combined
   candidate with its selected finding ID changed from private alias
   `FBL-PTR-046` to proposed ID `FBL-API-034`. Keep the frozen controller and
   private candidate unchanged.
8. Add a combined-image control proving `FBL-API-034` is quiet by default and
   active only under explicit selection.
9. Run the normal combined and installed acceptance gates. Reconcile the
   authoritative inventory count only after both succeed.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records accepted adoption.

<!-- end of UPSTREAM-NONNULL-PARAM-HANDOFF.md -->
