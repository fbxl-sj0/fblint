# Hard-rule handoff: derived-to-base value slicing

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

Status: private implementation qualified; shared adoption not claimed

## Rule and policy

- Upstream rule: `cppcoreguidelines-slicing`
- Proposed FBLint rule: `FBL-UDT-002`
- Category: `udt`
- Level: explicit-only
- Automatic fix: none
- Private qualification alias: `FBL-PTR-046`

The rule reports a compiler-confirmed derived-to-base value conversion when the
copy discards derived instance bytes or an override of an inherited virtual
method. It covers initializer, assignment, direct ByVal argument and function
return boundaries. A conversion that loses neither state nor inherited virtual
behavior remains quiet.

Pointers and ByRef values preserve object identity and are not slicing. Same-
type and unrelated copies, constructor calls, generated copies and conversions
whose selected operation cannot be proved also remain quiet. No automatic fix
is offered because choosing pointer, ByRef or a redesigned value type changes
storage, lifetime or API semantics.

## Upstream reference

Pinned LLVM revision:

`a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99`

Retained under `build/slicing-work/upstream-llvm-a8c7d3e5`:

| File | SHA-256 |
| --- | --- |
| `SlicingCheck.cpp` | `C4A9E97E69D9A52E734FB3D1B0536747D754B81556E20CAC3C2C72871E1CF4D0` |
| `SlicingCheck.h` | `48208AB802A715668DDB0F8CAF8B72225D6AD64827CF4376A357F37CB045FDAB` |
| `cppcoreguidelines-slicing.cpp` | `ECA8DEC3B85CC8106D45E2BECB0007EA135E84706974B00789366229C86307FF` |
| `cppcoreguidelines-slicing.md` | `0C9B2FB360C5834E15710D22315134C3E1333356137E38F17BCD14C6E22CB804` |

The upstream checker warns for C++ copy construction and assignment when a
derived object is copied into a base object. It separately describes discarded
state and overridden methods. This packet preserves that distinction while
using FreeBASIC's own type ancestry, selected calls and value-transfer facts.
It deliberately improves one upstream edge: a virtual method introduced only
on the discarded derived path is not described as an overridden base method.

## Semantic proof

The implementation requires:

- canonical source and destination UDT identities;
- finalized compiler layout and exact instance byte sizes;
- complete, acyclic `Extends` ancestry;
- compiler-owned override identities and overridden method owners;
- source assignments with exact source and destination expression types;
- selected direct-call arguments with exact formal modes and types;
- function-result inputs with exact declared result types;
- physical expression origins for every published diagnostic.

The analyzer first proves that the destination is an actual base ancestor of
the source. Discarded state is the positive difference between finalized
derived and base instance sizes. Discarded behavior includes only overrides
declared on the removed ancestry path whose overridden owner is the destination
base or one of its ancestors. This excludes new virtual methods that were never
part of the base interface.

Only direct, source-defined procedures with exact formals participate in the
argument check. ByRef, descriptor and variadic formals are excluded. Constructor
operations and compiler-generated bodies are excluded from every boundary.
Incomplete layout, ancestry, call selection, expression links or source origin
causes atomic refusal rather than a partial or name-derived result. Work budgets
and cycle checks bound hostile models. Findings are deduplicated by physical
expression and destination base type.

## Frozen packet

| Input | SHA-256 |
| --- | --- |
| `fb_linter_slicing_rules.bi` | `AD9A8089CF3A7497E9823BE43C1AC460EA59578360941259685B9A9D4C0E16D4` |
| `fb_linter_slicing_private.bas` | `6CCE28A35FEC0F02881710F46C2CF41E4B802EEFBC50990B60ADF71CBD0EB402` |
| `slicing_probe.bas` | `A60309E7A84216F40086737A1E026DCAF54AF814AEF5A203C392D2781434CC6A` |
| `slicing_probe.fbcsem` | `3929AC082DC081F38E78F10041FEA1AF48413ED500BB1F006562FA5806A6DEB7` |
| `slicing_probe.fbcdia` | `DAECE25FE69D3B8FC3B4F6F240A0CCDA1744DD1C2559D28492119421C379150E` |
| `slicing_fact_probe.bas` | `0847F33A9D8470339E674C754772262D7D8F7391CA1841666412BA8225C5B6E0` |
| `slicing_fact_probe.fbcsem` | `685AE7646842A1927B52158DEC9EE4466B2E5D7A30911CC920ABD6F5AA67F280` |
| `slicing_fact_probe.fbcdia` | `6B003D68C3D935EDFA1B39AE23A0316D6BD00314BB365D1C6D3A3090CCD6741E` |
| `slicing_runtime.bas` | `944CCDE1B4C6BED4556684A1455C17D301E75EC473B9FFF8E7D54CE514FE3396` |
| `qualify_slicing.py` | `B591CE6AC9D0A7361E2F51167C72DF9336D0F952E6FEA16AE91C48CB81855731` |
| `fb_linter_slicing_candidate.exe` | `6F6C54A363751B55598ACE7B4F1A9340DF35617E6A08A0A611E6DA9D8862BD3D` |
| `SLICING-READY01.json` | `B12E220C90882BF57119B244E06C71AC5EB325046CCE2E59855F97AB779C2E08` |

## Focused qualification

`SLICING-READY01.json` records 28 successful commands:

- seven exact findings on Win32, Win64 and Linux, covering initializer,
  assignment, ByVal argument, call result, function return, discarded bytes
  and discarded overrides;
- five exact findings in the smaller semantic-fact boundary fixture;
- jobs 1 and 4 exact parity;
- binary and text semantic-model exact parity;
- byte-for-byte reproduction of both frozen full models and diagnostics;
- explicit-only selection and semantic-disabled quiet behavior;
- honored source suppression and a nonwriting fix dry run;
- a native executable reporting `SLICING_RUNTIME_PASS`, with base state
  preserved and derived state and dispatch absent after a real value slice;
- strict zero-finding source lint for all five authored FreeBASIC files;
- atomic refusal of six damaged structural models;
- zero operational errors and unchanged shared inputs.

The B73 semantic compiler already supplies every required fact. No compiler,
semantic reader or contract-reader change is justified by this packet.

## Shared inputs held stable

The receipt pins these unchanged inputs:

- `src/fb_linter.bas`: `85F152F7`
- `src/fb_linter_rule_catalog.bi`: `3B893003`
- `src/fb_linter_semantic.bi`: `7D33F31A`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F7`
- installed `fb_linter.exe`: `BD09C9B7`
- B73 `fbc-semantic.exe`: `B73CDB58`

## Integration recipe

The dedicated integration task should:

1. Copy `fb_linter_slicing_rules.bi` into `src` unchanged.
2. Include it after the semantic expression and model readers it consumes.
3. Dispatch `RunSlicingChecks` once in the semantic context-rule sequence.
4. Add `FBL-UDT-002` to the catalogue as explicit-only under category `udt`,
   with no fix capability.
5. Add its explanation to `RuleExplanation`, document it in `docs/RULES.md`,
   update the durable inventory generator override, regenerate the inventory,
   and advance the ruleset version under integration ownership.
6. Build the combined qualified tool with thread support, then rerun this
   packet using `FBL-UDT-002` instead of the private alias.
7. Retain all exact quiet controls for pointer, ByRef, same-type, unrelated,
   no-loss and newly introduced virtual-method cases.

Do not integrate the private `FBL-PTR-046` alias or wrapper. Do not claim the
inventory row closed until combined and installed acceptance completes.
