# FBL-API-032 swapped-arguments handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-SWAPPED-ARGUMENTS-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
clang-tidy `bugprone-swapped-arguments`.

Responsibilities: Record upstream semantics, the FreeBASIC boundary, exact
inputs, focused results and the remaining integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to LLVM revision
`14f8ac90350a8a1c5238beb24e4e6286d560a250` and these authoritative inputs:

- [bugprone-swapped-arguments documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/swapped-arguments.html)
- [pinned checker source](https://github.com/llvm/llvm-project/blob/14f8ac90350a8a1c5238beb24e4e6286d560a250/clang-tools-extra/clang-tidy/bugprone/SwappedArgumentsCheck.cpp)
- [pinned checker tests](https://github.com/llvm/llvm-project/blob/14f8ac90350a8a1c5238beb24e4e6286d560a250/clang-tools-extra/test/clang-tidy/checkers/bugprone/swapped-arguments.cpp)

LLVM examines adjacent call arguments only when both arguments undergo a
suspicious implicit conversion. It then asks whether the original argument
types fit the opposite formal slots. Exact type identity is normally required,
but integral types are semi-equal to other integral types and floating types
are semi-equal to other floating types. Equal source types, equal destination
types, integral-only pairs and floating-only pairs stay quiet.

The suspicious conversion families are user-defined conversions, floating to
Boolean or integer, integer to Boolean or floating, pointer to Boolean, and
Boolean to another integer. No-op, lvalue-to-rvalue and inheritance-only casts
are not evidence of a swap.

## FreeBASIC boundary

The proposed explicit-only warning is `FBL-API-032`, category `api`.

`fb_linter_swapped_arguments.bi` uses accepted schema-27 facts. It:

- selects only compiler-resolved direct calls or static interfaces for virtual
  calls;
- maps every compiler ARG to its exact formal slot, excluding the hidden
  receiver, omitted defaults and the variadic tail;
- obtains the original argument type from
  `selected-call-argument-inputs`, not from the lowered value or source text;
- proves both built-in conversion nodes, including their source and result
  types, before applying the LLVM type predicate;
- recognizes FreeBASIC user-defined conversions only through a selected
  `Operator Cast` call or a compiler construction node whose result exactly
  matches the formal UDT;
- treats an explicit cast as the original argument expression, so it does not
  mistake deliberate `CLng`, `CDbl` or related conversions for implicit ones;
- requires consecutive formal ordinals and the exact opposite-slot type
  relationship before staging a finding;
- uses compiler-owned physical call ranges and verifies source files before
  atomic publication;
- applies bounded work to every parameter, relationship, call and pair pass.

The rule does not use argument names, parameter names, source commas or
overload guesses. It does not diagnose one-sided conversions, same-source
types, same-destination types, integral-to-integral pairs,
floating-to-floating pairs, omitted inputs or variadic values. It does not
offer a rewrite because moving arbitrary FreeBASIC argument expressions can
change evaluation behavior, comments and macro expansion.

The consumer requires `lowered-ast`, `selected-call-argument-inputs`,
`source-call-bindings`, `typed-source-expressions` and
`procedure-typing-inputs`. The B73 compiler model already exposes every
required fact. No compiler change is needed.

## Frozen private inputs

The work is contained in `build/swapped-arguments-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_swapped_arguments.bi` | `254D9CFC1886421B0105D37576F5F6E4EACBF57AE727EB40F4DCC94E1C32B988` |
| `compile_swapped_arguments.bas` | `5A420502B1EF78E716F4F6CEEED90465B419FB3B26969BBF61656539EBDC034E` |
| `swapped_arguments_probe.bas` | `7D6E7E9BD6B7A780493B1119D134A23BE7DAF515E2B34C3CC198D5CD5ADA5619` |
| `swapped_arguments_probe.fbcsem` | `772E6C8DF4620D126B2188C5AB50E9A490F019033FE389AC73C71CA7A6257CEB` |
| `swapped_arguments_probe.fbcdia` | `56552AB97380CB608A5C36266B780CC26855632F6AAA466FC1F77D29197F241A` |
| `qualify_swapped_arguments.py` | `795B53D416A057EE92F8322970ADDFB3F559F9174667C90B3CF2241DAC7EED6C` |
| `qualify_swapped_arguments_malformed.py` | `12902AF9794DFA0222CC2884A629552C9FC0E2366BDFF10161D7733CA75A9EBD` |
| `qualify_swapped_arguments_private.py` | `EC324A33C889938763A7272CDE0C92A47ED5103C99B5027B73A2AB72D40F79CF` |
| `qualify_swapped_arguments_live.py` | `A1DEC9C14DCC6C9B1F671461AE3280403D58AC8ADACF3E820DEB7DE76A02068D` |

The focused receipts are also frozen:

| Receipt | SHA-256 |
| --- | --- |
| `SWAPPED-ARGUMENTS-PREDICATE01.json` | `75C49C8D52492E38983BC7083BC20B66739DA5C5F68A69F87365187371B0D9DE` |
| `SWAPPED-ARGUMENTS-MALFORMED01.json` | `50CE4A381028028171666B7D9A4C6B10185C2C5D6531AA67AB152313A87DA8F0` |
| `SWAPPED-ARGUMENTS-PRIVATE01.json` | `ED54CDD76962818E7D1F385A6E05CA96B0D696F6D53346AB05F8D6983F95E4C8` |

The compiler was
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

`SWAPPED-ARGUMENTS-PREDICATE01.json` records six exact findings:

- line 80, a crossed UDT constructor and `Operator Cast` pair;
- line 81, `Double` to `LongInt` followed by `LongInt` to `Double`;
- line 82, `Double` to `Short` followed by `ULongInt` to `Single`;
- line 83, `ULongInt` to `Boolean` followed by `Boolean` to `Short`;
- line 84, `Double` to `Boolean` followed by `Boolean` to `Single`;
- line 85, the integer/floating pair through an instance receiver.

The quiet controls on lines 87 through 94 cover correct order, equal source
families, equal destination types, integral-only conversions, floating-only
conversions, explicit casts, an omitted optional input and a variadic tail.

`SWAPPED-ARGUMENTS-MALFORMED01.json` records ten fail-closed mutations:
missing completion, missing selected-input capability, a missing and a
repeated original argument, a broken built-in conversion node, a missing call
binding, a wrong formal owner, a changed source type, a broken user cast and a
broken user construction.

`SWAPPED-ARGUMENTS-PRIVATE01.json` records a zero-exit narrow consumer compile,
byte-for-byte model and diagnostics reproduction, the independent predicate,
all ten damaged-contract refusals, clean source-only lint of the consumer,
harness and fixture, unchanged shared binaries and removal of temporary
outputs.

Model reproduction must retain the basename `swapped_arguments_probe.c`.
Compiler-generated module identities may depend on that basename, so an
arbitrary output name is not a byte-identical reproduction.

The installed linter currently rejects `FBL-API-032` as unknown. The live gate
therefore remains properly pending on the dedicated integration candidate. No
shared source, compiler source, reader, catalog, version, inventory, build
input or installed image was changed.

## Dedicated integration steps

The integration task is the sole owner of these actions:

1. Recheck the frozen hashes before copying the consumer to
   `src/fb_linter_swapped_arguments.bi`.
2. Include it after `fb_linter_call_argument_rules.bi`, where
   `ParameterApiIndex`, `IndexParameterApis` and `CallApiCallSite` are
   available. Call `RunSwappedArgumentChecks` only after a semantic model is
   accepted.
3. Register `FBL-API-032` as an explicit-only `api` warning. Its explanation
   must name `bugprone-swapped-arguments`, describe both built-in and
   user-defined conversion pairs, and state that no automatic rewrite is
   offered.
4. Map `bugprone-swapped-arguments` to `FBL-API-032` in
   `audit-migration-mappings.csv`.
5. Build the combined candidate without changing the shared compiler or other
   frozen worker handoffs.
6. Run `qualify_swapped_arguments_live.py` against that candidate with B73 and
   `C:\Nextcloud\games\FreeBASIC_packages\fbc\inc`. It checks six exact
   sites, eight quiet controls, jobs 1 and 4 identity, explicit-only
   activation, no-semantic quiet and the upstream identity in the explanation.
7. Reconcile the inventory and authoritative count only after combined and
   installed acceptance pass.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records an accepted result.

<!-- end of UPSTREAM-SWAPPED-ARGUMENTS-HANDOFF.md -->
