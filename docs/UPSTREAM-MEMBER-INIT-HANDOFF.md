# Hard-rule handoff: constructor member initialization

Date: 2026-10-16

Owner: hard-rule worker

Integration owner: dedicated integration task

Status: private implementation qualified; shared adoption not claimed

## Rule and policy

- Upstream rule: `cppcoreguidelines-pro-type-member-init`
- Proposed FBLint rule: `FBL-INIT-004`
- Category: `init`
- Level: explicit-only
- Automatic fix: none
- Private qualification alias: `FBL-PTR-046`

FreeBASIC normally initializes fields. The useful language-specific hazard is a
field declared with `= Any`, which deliberately suppresses that initialization.
The rule reports a user constructor when a compiler-confirmed scalar or pointer
`= Any` field can remain unset on any normal exit.

The check is stricter than `FBL-INIT-002`. That analyzer-compatible rule reports
only when another field is initialized on the same path. `FBL-INIT-004` enforces
the Type.6 policy even when every vulnerable field is intentionally untouched.
Both rules use the same compiler-owned evaluation, receiver and control-flow
contracts and therefore agree on writes and proof barriers.

## Upstream reference

Pinned LLVM revision:

`a8c7d3e5a1b94e48dfcd3bea4d9bf69afe642c99`

Retained under `build/member-init-work/upstream-llvm-a8c7d3e5`:

| File | SHA-256 |
| --- | --- |
| `ProTypeMemberInitCheck.cpp` | `B2FD92F4B71894276DBCC6570BBCFA428C39123EC00836BF2F9A5D80A6ECB9C3` |
| `ProTypeMemberInitCheck.h` | `1C523DE7CBFA43596635577F4DF976C6CBFFE15D2ED1526CB63659B97ACD4A87` |
| `pro-type-member-init.cpp` | `1D52661D30BCE6F65E91CC757CC25A630B096BA51296D9E5C2F07722AB5CBC5D` |
| `cppcoreguidelines-pro-type-member-init.rst` | `D102D46A3A4FE5CAD967133341ADFB0C7FCC94BAB8285BFD097B0B5BBD4438E1` |

The upstream checker covers C++ builtins, pointers, trivial records, arrays,
bases, unions and automatic variables and offers C++ initializer fixes. This
packet implements the part with an exact FreeBASIC semantic equivalent:
constructor-owned scalar and pointer fields whose explicit `= Any` state can
survive a normal constructor exit. FreeBASIC arrays, unions, inherited storage,
nested aggregates and automatic records have different initialization and
layout contracts and remain outside this rule rather than receiving guessed
C++ behavior.

## Semantic proof

The implementation reuses the accepted `ObjectInitializationContext` engine.
It requires:

- exact source type, constructor, receiver and data-field identities;
- finalized field layout and complete declaration order;
- scalar or pointer storage with compiler `DONTINIT` status;
- physical constructor definition locations;
- native evaluation order and expression-node links;
- compiler control blocks, normal-exit edges and no-return pruning;
- source binding access roles joined to exact receiver field nodes.

Each candidate field starts unset. Direct writes to that field set it. Writes to
another instance do not. Read-write, address and ByRef uses make that field
unknown, while whole-receiver uses, opaque flow, assembly and unsupported
aliases disqualify the constructor. Branches, loops, labels, folded conditions,
early exits and no-return paths are joined over the compiler CFG. Publication is
atomic: incomplete indexing, invalid contracts or exhausted work budgets publish
no findings.

No source name is treated as a semantic identity. No automatic initializer is
offered because choosing a correct value is application policy and because an
`= Any` declaration can be a deliberate performance contract.

## Frozen packet

| Input | SHA-256 |
| --- | --- |
| `fb_linter_member_initialization_rules.bi` | `BA7B0266BF2789307C95FFD99E29B050DF08FBA72C96F74B764C8BACF5890DA5` |
| `fb_linter_member_init_private.bas` | `AAD7F9F6B4B7D63DF68287A793F9600911A95D2721A637CA0A98F8049573580E` |
| `member_init_probe.bas` | `0E4564CBBE79FC36F3FBDFDDE018281DE2424433C1BCDBA78F55D566015A957B` |
| `member_init_probe.fbcsem` | `C31CE98DE17460F3F73DFB4FFC4D79DEABD1337E9AB66F1108883147A5C68B3A` |
| `member_init_probe.fbcdia` | `828DE3C101FC3EA5E399C323E326EA6018497DD41F4883E1F7609E8A7739EB88` |
| `qualify_member_init.py` | `E03EF8EFC4995C27E70E2DFB9C67B29C3B26732132D5481A92DEA632EA967B21` |
| `fb_linter_member_init_candidate.exe` | `BA6754DE9DD576DD96EDD8C58E29DE14875AB183BA4CFBB2465058D5EC5C2346` |
| `MEMBER-INIT-READY01.json` | `9B0D39555BB094D3C260156465EE09B8F2B2A5DFFD88A3749E9B2FC3E38926B0` |

## Focused qualification

`MEMBER-INIT-READY01.json` records 23 successful commands:

- eight exact strict findings on Win32, Win64 and Linux;
- fourteen exact findings on the existing object-initialization boundary
  fixture, including branches, loops, labels, macros, overloads and barriers;
- jobs 1 and 4 exact parity;
- binary and text semantic-model exact parity;
- byte-for-byte reproduction of the frozen full model and diagnostics;
- explicit-only selection and semantic-disabled quiet behavior;
- honored source suppression and a nonwriting fix dry run;
- strict zero-finding source lint for all three authored FreeBASIC files;
- atomic refusal of six damaged structural/control models;
- zero operational errors and unchanged shared inputs.

The B73 semantic compiler already supplies every required fact. No compiler,
semantic reader or contract-reader change is justified by this packet.

## Shared inputs held stable

The receipt pins these unchanged inputs:

- `src/fb_linter.bas`: `85F152F7`
- `src/fb_linter_rule_catalog.bi`: `3B893003`
- `src/fb_linter_semantic.bi`: `7D33F31A`
- `src/fb_linter_semantic_contracts.bi`: `793CA6F7`
- `src/fb_linter_object_initialization_rules.bi`: `86C65FC6`
- `fixtures/test_object_initialization_semantics.bas`: `DF8A84C0`
- installed `fb_linter.exe`: `BD09C9B7`
- B73 `fbc-semantic.exe`: `B73CDB58`

## Integration recipe

The dedicated integration task should:

1. Copy `fb_linter_member_initialization_rules.bi` into `src` unchanged.
2. Include it after `fb_linter_object_initialization_rules.bi`, whose validated
   internal engine it deliberately reuses.
3. Dispatch `RunMemberInitializationChecks` once in the semantic context-rule
   sequence, adjacent to `RunObjectInitializationChecks`.
4. Add `FBL-INIT-004` to the catalogue as explicit-only under category `init`,
   with no fix capability.
5. Add its explanation to `RuleExplanation`, document it in `docs/RULES.md`,
   update the durable inventory generator override, regenerate the inventory,
   and advance the ruleset version under integration ownership.
6. Build the combined qualified tool with thread support, then rerun this
   packet using `FBL-INIT-004` instead of the private alias.
7. Run the existing `FBL-INIT-002` focused suite once against that combined
   image because both rules share the object-flow engine.

Do not integrate the private `FBL-PTR-046` alias or wrapper. Do not claim the
inventory row closed until combined and installed acceptance completes.
