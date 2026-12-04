# Dangling handle aggregate-copy completion handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-DANGLING-HANDLE-HANDOFF.md`

Purpose: Freeze the private FreeBASIC completion and qualification evidence for
clang-tidy `bugprone-dangling-handle`.

Responsibilities: Record the upstream predicate, the conservative FreeBASIC
mapping, exact evidence, refusal boundaries and dedicated integration steps.

This file intentionally does not claim shared adoption, installed-tool
acceptance, official inventory credit or completion of the broader audit.

## Upstream rule

The reference is pinned to LLVM revision
`afe76c5beb727e28f07daf2647ce2a26757ce78e`:

- [implementation](https://github.com/llvm/llvm-project/blob/afe76c5beb727e28f07daf2647ce2a26757ce78e/clang-tools-extra/clang-tidy/bugprone/DanglingHandleCheck.cpp)
- [documentation](https://github.com/llvm/llvm-project/blob/afe76c5beb727e28f07daf2647ce2a26757ce78e/clang-tools-extra/docs/clang-tidy/checks/bugprone/dangling-handle.md)
- [LLVM license](https://github.com/llvm/llvm-project/blob/afe76c5beb727e28f07daf2647ce2a26757ce78e/LICENSE.TXT)

`UPSTREAM-LLVM.json`, SHA-256
`3154366D3DFA5BF6CEEAEF26BFD886E4BE04CD1AAA765A82ABED0D58AA503CB4`,
pins the local source, documentation, license and revision record.

The clang-tidy rule diagnoses configured non-owning handle objects whose
lifetime extends beyond the temporary value that supplies their referenced
storage. Its C++ implementation recognizes constructors, assignments,
container insertion and returns for a configured family of handle classes.

FreeBASIC has no standard `std::basic_string_view` equivalent or portable
family of ownership-bearing handle types. Inferring handles from type or field
names would produce project-dependent false positives. This packet therefore
implements the language-wide part that can be proved: a local address or local
string buffer is copied through pointer fields of plain aggregates into storage
that outlives the pointee. It reuses existing `FBL-PTR-011`, `FBL-PTR-012` and
`FBL427` diagnostics. Existing direct scalar and temporary `StrPtr` behavior,
including `FBL-PTR-018`, remains owned by the installed rules.

## FreeBASIC implementation

`fb_linter_dangling_handle_rules.bi` consumes accepted schema-27 compiler facts.
It does not infer ownership or handle semantics from source spelling. The rule:

- indexes source records only after compiler-finalized field order and layout;
- requires plain, non-union records with no base, virtual table, constructor,
  copy operation, destructor, bit field, dynamic array or field array;
- recursively maps pointer leaves at exact byte offsets, including nested
  nonzero-offset records and exact nested subaggregate places;
- follows compiler-proven local addresses and local `StrPtr` buffer origins
  through scalar pointer aliases and pointer fields;
- transfers field state only across compiler `memory-operation move` nodes
  whose source, destination, canonical type and full byte width agree;
- follows compiler control flow, branches, joins, loops, result slots, globals
  and outer-scope destinations;
- reports at the later lifetime-extending aggregate copy, leaving the original
  field initializer to existing direct rules;
- clears affected state on an unsupported destination write and refuses a root
  whose aggregate address escapes through an opaque operation;
- stages all findings until capability, layout, graph, work and memory checks
  have completed successfully.

Every participating source module must advertise `lowered-ast`,
`assignment-storage-trees`, `aggregate-field-order` and
`parsed-pointer-addresses`. Missing facts produce an operational failure and no
partial findings. Per-phase state is capped at 262,144 cells. The test-only
one-cell build proves that a cap failure is also atomic.

No compiler, schema, semantic reader, catalogue or rule-ID change is required.
The existing semantic producer already emits every fact used by this module.

## Focused qualification

`DANGLING-HANDLE-QUALIFICATION01.json`, SHA-256
`D19F659E8A9F815ABD70283A37049E713214D61EB29EBE575E31ED7A94ACD486`,
records 20 passing cases against the threaded optimized candidate SHA-256
`B34760A605B8965C9F1E93F004EF9B1A0A094D4B570727788C4DB2AD2AC94939`.

The main flow fixture emits exactly 14 analyze findings and 15 combined
findings. The one lint-only finding is the existing direct temporary `StrPtr`
diagnostic. Positive aggregate controls cover:

- direct pointer-field copy to global storage;
- a scalar pointer alias before field assignment;
- aggregate copy chains;
- nested records at nonzero offsets;
- exact nested subaggregate copies in both directions;
- a loop-carried copy;
- return-slot chains;
- local string buffers copied to a result or global destination;
- direct field escape retained by the existing rule.

Quiet controls cover overwrite kills, opaque mutable `ByRef`, destructor-bearing
records, unions, field arrays, global string storage and literal `StrPtr`.
The separate regression fixture produces exactly seven existing-plus-completion
findings. The physical-source fixture produces exactly two `FBL-PTR-011`
findings, one in the root `.bas` and one in its included `.bi`.

Exact findings agree under Win64 text analyze jobs 1, Win64 text combined jobs
4, Win32 text combined jobs 4, Linux text analyze jobs 1, Win64 binary combined
jobs 4 and a live Win64 compiler invocation. Engine separation, ignore
behavior and byte-identical `--fix` behavior pass. A deliberately wrong-root
bundle, the one-cell state budget and a missing required capability each fail
atomically with zero findings. The installed linter reports zero source-only
errors, warnings and information findings for the new module and five fixtures.
No unrelated broad suite was run.

## Frozen private inputs

All implementation and test work is under
`build/dangling-handle-completion-work`.

| File | SHA-256 |
| --- | --- |
| `candidate/src/fb_linter_dangling_handle_rules.bi` | `0E3E3F9B8325F50A1B8AC1D168063DD601AF7B9D51B1582A124A1B0811A710E5` |
| `candidate/fb_linter-dangling-handle.exe` | `B34760A605B8965C9F1E93F004EF9B1A0A094D4B570727788C4DB2AD2AC94939` |
| `candidate/fb_linter-dangling-handle-budget.exe` | `11743FA0C6C70C6CF0A410F32857E01CCE60541DE3F69AD4F073ADA5ED934B99` |
| `qualify_dangling_handle.ps1` | `FB96F414E40CD516C87D4782064EBC7EC5F28DDDD4C61C072DC54AB43578CCA4` |
| `DANGLING-HANDLE-QUALIFICATION01.json` | `D19F659E8A9F815ABD70283A37049E713214D61EB29EBE575E31ED7A94ACD486` |
| `UPSTREAM-LLVM.json` | `3154366D3DFA5BF6CEEAEF26BFD886E4BE04CD1AAA765A82ABED0D58AA503CB4` |
| `dangling_handle_flow.bas` | `5A58F3F547EFC63690CB6A2D7EB79208B549924CE6C4B3DE8D20AD639C6FBB7F` |
| `dangling_handle_probe.bas` | `EBE595586C21F3B84614A0B5D7CD7961C30A3D499FBB4FE56E05E0DE32944CCB` |
| `dangling_handle_physical.bas` | `F22E97E35F1F17691A559BD6B7E82968723D00C4CA6DE5A37B17A93BF042AA2E` |
| `dangling_handle_include.bi` | `5C436508F8C913F8E8EEE6FCCCD48213515D3C6787ADCA2EA399535FF0A12A0D` |
| `dangling_handle_budget.bas` | `B247838BC38BA8ED20FF5C31E2E00401FB3CA2ADA8CC3846CE376037E5C1B0D7` |

The receipt pins all seven semantic bundle pairs, including the probe bundle.
The semantic producer is SHA-256
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
The installed linter used only for strict source lint is SHA-256
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.

## Integration sequence

The dedicated integration task should use the READY manifest as its entry point
and make only these changes in its current combined checkpoint:

1. Reverify the READY manifest and current shared-input hashes.
2. Copy `candidate/src/fb_linter_dangling_handle_rules.bi` to
   `src/fb_linter_dangling_handle_rules.bi` unchanged.
3. Include it immediately after `fb_linter_pointer_lifetime_rules.bi`.
4. Dispatch `RunDanglingHandleChecks` in the analyze engine immediately after
   `RunPointerLifetimeChecks`.
5. Do not add rule IDs or change catalogues, selection, severity or engine
   policy. The module deliberately reuses existing diagnostics.
6. Do not copy the private main or dispatch snapshot wholesale because that
   would discard concurrent integration work.
7. Build the combined candidate with thread support and run
   `qualify_dangling_handle.ps1 -LinterPath <combined-candidate>`.
8. Run the combined and installed acceptance owned by the integration task.
9. Update `docs/UPSTREAM-RULE-INVENTORY.csv` only after combined and installed
   acceptance. This private packet claims zero inventory credit.

At final qualification, the shared adoption anchors were:

| Shared input | SHA-256 |
| --- | --- |
| `src/fb_linter.bas` | `280A4320880625055306D929F609322E06098FCAC83797F2527564ABFC1AF197` |
| `src/fb_linter_check_dispatch.bi` | `59E21E603A469C09F5AFB5334737EFD5EDC3C66798502359E0EFB043471F6196` |
| `src/fb_linter_pointer_lifetime_rules.bi` | `64ABBB518D63A74D07585A95C9456FB3B8F0042D778E3E0A235731C4F760A6B1` |

## Known conservative limits

Project-defined handles without a compiler-visible borrowed pointer field are
outside a language-wide rule. The module also remains quiet for managed or
lifecycle-bearing records, base types, virtual dispatch, unions, bit fields,
field and dynamic arrays, noncanonical or partial memory copies, pointer fields
whose origin is not compiler-proven, alias chains outside the existing scalar
contracts, aggregate address escape, opaque mutation and cross-unit effects.
These are false-negative boundaries, not evidence that the lifetime is safe.

Container insertion comparable to the C++ rule is covered only when FreeBASIC
lowers it to an exact accepted aggregate copy. No name-based container or handle
classification is attempted.

## Shared-state disposition

This lane changed no shared linter source, compiler source, reader, catalogue,
engine policy, inventory, build input or installed executable. It changed only
its private packet, this handoff and its coordination entry in
`UPSTREAM-RULE-AUDIT.md`. The dedicated integration task retains exclusive
ownership of promotion and installed acceptance.

<!-- end of UPSTREAM-DANGLING-HANDLE-HANDOFF.md -->
