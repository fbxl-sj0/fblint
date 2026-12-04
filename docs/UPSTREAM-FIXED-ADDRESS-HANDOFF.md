# FBL-PTR-050 fixed-address dereference handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-FIXED-ADDRESS-HANDOFF.md`

Purpose: Freeze the private implementation and focused qualification evidence
for Clang Static Analyzer `optin.core.FixedAddressDereference`.

Responsibilities: Record the upstream behavior, FreeBASIC policy, compiler-fact
boundary, exact private inputs and dedicated integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to LLVM revision
`a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99` and these authoritative inputs:

- [pinned checker implementation](https://github.com/llvm/llvm-project/blob/a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99/clang/lib/StaticAnalyzer/Checkers/DereferenceChecker.cpp)
- [pinned checker test](https://github.com/llvm/llvm-project/blob/a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99/clang/test/Analysis/fixed-address-notes.c)

After null handling, the upstream checker diagnoses a load or store whose
location is a non-null constant. The constant can arrive directly, through a
local value, a call parameter, a returned sentinel or a field access. It does
not diagnose the integer-to-pointer cast by itself. Clang suppresses this
diagnostic when the accessed type is volatile because fixed addresses are
commonly deliberate device mappings.

The proposed FreeBASIC mapping is the explicit-only warning `FBL-PTR-050`,
category `ptr`. FreeBASIC has no source-level volatile type qualifier that can
carry the upstream exemption. The safe language-specific policy is therefore:

- the rule is quiet unless selected explicitly;
- a narrow `fblint` suppression can document an intentional mapping;
- the compiler target controls integer and pointer widths;
- target names alone never invent an MMIO or firmware address map.

The rule has no automatic repair. Replacing an address, introducing a platform
abstraction or documenting intentional mapped I/O requires project knowledge.

## FreeBASIC implementation

`fb_linter_fixed_address.bi` uses accepted schema-27 facts only. It recognizes
exact non-zero integer pointer values and propagates them through local pointer
assignments, addition and subtraction bases, conditional flow, direct and
virtual selected-call arguments, `ByVal` and `ByRef` formals, function results,
field access, pointer indexes and sentinel-return guards. A join warns when a
reachable path can retain a fixed address. Definite overwrite with ordinary
storage or zero removes that state; opaque mutation makes the value unknown.

Publication is limited to an actual source memory access. Parsed `*Pointer`,
`Pointer[Index]`, `Pointer->Field`, `Peek` and the compiler-owned `POKE`
statement token are eligible. Compiler-generated dereferences used to lower a
`ByRef` variable are not source accesses. This distinction prevents assignment
to a `ByRef` pointer formal from being misreported while still finding a real
`*PointerValue` access inside that callee.

The checker intentionally does not report a cast, stored fixed pointer,
comparison, named constant, hexadecimal spelling or argument passage when no
access occurs. It does not guess that a library API dereferences a pointer.
Existing `FBL-PTR-014` remains the separate cast-site review; `FBL-PTR-050`
reports only the later memory access.

Native evaluation receipts preserve expression order. Compiler control-flow
blocks handle branches, loops and terminators. No-return facts remove dead
paths. A fixed-point pass first propagates call arguments and results, then a
publication pass stages exact physical findings. Direct calls that may write a
`ByRef` pointer invalidate caller state after their argument is evaluated.

Opaque flow, embedded assembly, unknown indirect or assembly edges,
subroutine control edges, cross-phase pointer identities, incomplete selected
arguments or result inputs, missing physical source evidence and exhausted
work budgets reject the relevant model atomically. Source order, spelling and
target-name address assumptions are never substituted for missing facts.

Existing compiler B73 supplies every required fact. No compiler source,
reader, runtime or compiler binary change is part of this handoff.

## Frozen private inputs

All implementation work is contained in `build/fixed-address-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_fixed_address.bi` | `29FE3FE5EBE60D6EFE0BE5D33EE2CE4E25C1F597A615A0977410604FA4FBA4AE` |
| `fb_linter_fixed_address_private.bas` | `218BFC2A23D99A9E3E013BC93C981C068D1D006E99D453E3612D6629C10E6964` |
| `fb_linter_fixed_address_candidate.exe` | `F4AA729FF309A512C5A1FCB42A88E21FDA4A5F52B65BFDEFA70153BE0B493F3F` |
| `fixed_address_probe.bas` | `6E7DFE33D9BFEAAFBC317D100436757896B7CCC170A07A47B374D54ABA5F3108` |
| `fixed_address_probe.fbcsem` | `D6641B474BABFC387BC7D071E20D5CA1E988C75820FCC2E69C02B43E0240DEB8` |
| `fixed_address_probe.fbcdia` | `32CC72DCAB20CC6026CBBA84C8931150C3C4CEDBF0503F8CCA993FEA0BE48671` |
| `fixed_address_edges.bas` | `92E1BBB220967F026BC40B7E05F2580478171E4E5E609A0C03EE82C04FF674A5` |
| `fixed_address_edges.fbcsem` | `DE3273761269A8E2E1F30F204951AEE597FB908A0DA2C08DEBA55847B7733FAC` |
| `fixed_address_edges.fbcdia` | `8E5453A8FE54816FC3D2429090DC9FF8E6196FDF46FA5B0F69DC75C02C34A17F` |
| `fixed_address_include.bi` | `4B975EFBE35739BA351A7CA616FFA6E0AE644F45747DD5CFD8C2F73134331A16` |
| `qualify_fixed_address.py` | `FECD92A3C7C1806F9B88EA6854C15CEACA2912334BE35EF4F17D45432C7133D5` |
| `FIXED-ADDRESS-READY01.json` | `7EA79E5129C7B2734AFCDFBAB75389ADB0375891315F2C6DF77194CFA28AD8BA` |

The compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

The upstream checker and test hashes are respectively
`A1CDAF497F8C38EF5C93293CBA131C89761ED9D73E2915A4707F389C5778CC6F`
and `493233E44D8BF3E9DD7CE0249136684FBAC1B2625F6034DAFDA7E1B341DADBB8`.

## Focused qualification

`FIXED-ADDRESS-READY01.json` records 19 exact findings per target:

- eleven core sites covering direct reads and writes, local and reassigned
  pointers, folded arithmetic, indexing, fields, selected call arguments,
  returned pointers, conditional paths, `Peek` and `Poke`;
- seven edge-file sites covering a `ByRef` reader, virtual dispatch, sentinel
  return, pointer copies, overwrite to fixed, a possible-fixed join and a
  macro-expanded access;
- one physical include finding.

Ordinary-storage overwrite, an unknown pointer after escaping `ByRef`
mutation, stored-only values, comparison-only values, calls without an access
and a null address stay quiet. Assignment through the hidden storage of a
`ByRef` pointer parameter is also quiet.

Win32, Win64 and Linux frontend results are identical. Jobs 1 and 4, binary
and text model transport, explicit-only selection, no-semantic quiet behavior,
live suppression and non-writing fix dry-run controls pass. Both retained full
models and diagnostics reproduce byte-for-byte. All five authored FreeBASIC
files have zero strict source-lint findings.

Ten damaged contracts refuse atomically with no findings: completion footer,
duplicate module, source, symbol, type, statement, expression and node facts,
an invalid node parent and a missing control edge. The final healthy runs have
semantic acceptance 1 and operational errors 0. Twenty-three focused commands
completed, and guarded shared hashes were identical before and after.

The private shell reuses catalogue ID `FBL-PTR-046` only as a dispatcher hook.
The module selects `FBL-PTR-050` when that private alias macro is absent.
Dedicated integration must select and expect `FBL-PTR-050` on the combined
image.

No shared compiler, reader, main, catalogue, version, inventory, build input
or installed image changed. Generated C and temporary text-debug exports were
removed. One 454 KiB private Win32 export smoke model is retained because the
environment blocked exact-path binary cleanup; it is not a product input and
is excluded from the frozen receipt. No broad test or inventory credit is
claimed.

## Dedicated integration steps

The dedicated integration task is the sole owner of these actions:

1. Recheck every frozen hash, then copy only
   `fb_linter_fixed_address.bi` to `src/fb_linter_fixed_address.bi`.
2. Include it after semantic, control-flow, no-return and pointer-flow helpers,
   then dispatch `RunFixedAddressChecks` only after an accepted model is active.
   Do not reuse the private array-delete shell.
3. Activate `FBL-PTR-050` in the semantic-contract rule-selection gate.
4. Register `FBL-PTR-050` as an explicit-only `ptr` warning. Explain that it
   reports a real access through a compiler-proved non-null fixed address,
   accepts narrow suppressions for deliberate mappings and has no fix.
5. Map `clang-analyzer-optin.core.FixedAddressDereference` to `FBL-PTR-050` in
   the migration inventory only after combined and installed acceptance.
6. Build one combined candidate without changing compiler B73 or another
   frozen worker handoff.
7. Run a scratch copy of `qualify_fixed_address.py` against the combined
   candidate with its selected finding ID changed from private alias
   `FBL-PTR-046` to proposed ID `FBL-PTR-050`. Keep the frozen controller and
   private candidate unchanged.
8. Add combined controls proving default quiet behavior, explicit activation,
   intentional-mapping suppression and the separation from `FBL-PTR-014`.
9. Run the normal combined and installed acceptance gates. Reconcile the
   authoritative inventory count only after both succeed.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records accepted adoption.

<!-- end of UPSTREAM-FIXED-ADDRESS-HANDOFF.md -->
