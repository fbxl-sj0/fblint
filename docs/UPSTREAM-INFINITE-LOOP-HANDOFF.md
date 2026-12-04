# `bugprone-infinite-loop` FreeBASIC handoff

Date: 2026-10-16

Proposed rule: `FBL-LOOP-025`

Status: private hard-rule implementation and product-backed qualification are
complete. Adoption, combined qualification, installation and inventory credit
remain owned by the dedicated integration task.

## Recovered packet disposition

The 2026-10-15 private packet was not safe to integrate. It proposed
`FBL-LOOP-023`, indexed binding records by symbol identity instead of binding
ordinal, did not enable semantic loading for the rule, and qualified a second
predicate rather than the product consumer. `FBL-LOOP-023` was subsequently
reserved elsewhere and `FBL-LOOP-024` is pinned by the leading-loop-guard
packet.

This packet replaces that work with `FBL-LOOP-025`. The stale independent
controllers and receipts were removed so they cannot be mistaken for current
evidence. The retained evidence below runs the actual private product image.

## Pinned upstream behavior

The exact LLVM inputs are pinned at revision
`646d61b27b862c8d5368029620f5312c7edd40a5` in
`build/infinite-loop-work/upstream`; `UPSTREAM-CLANG-TIDY.json` records their
URLs and hashes.

- <https://github.com/llvm/llvm-project/blob/646d61b27b862c8d5368029620f5312c7edd40a5/clang-tools-extra/clang-tidy/bugprone/InfiniteLoopCheck.cpp>
- <https://clang.llvm.org/extra/clang-tidy/checks/bugprone/infinite-loop.html>
- <https://github.com/llvm/llvm-project/blob/646d61b27b862c8d5368029620f5312c7edd40a5/clang-tools-extra/test/clang-tidy/checkers/bugprone/infinite-loop.cpp>

LLVM deliberately finds only obvious infinite loops. Every condition input
must be a non-volatile local integer or parameter, have no pointer or reference
alias, and remain unchanged by the loop. Calls and member expressions make the
condition unsafe. Break, return, goto, throw and selected no-return calls make
the loop quiet. The documentation also lists `continue`, but the pinned
implementation does not treat it as loop-ending. The FreeBASIC rule follows
the executable behavior here because `CONTINUE` begins another iteration and
does not terminate the loop.

## FreeBASIC contract

`FBL-LOOP-025` is an explicit-only warning in category `loop`. It consumes an
accepted schema-27 model and never guesses from procedure or variable names.
It supports physical `WHILE`, `DO WHILE`, `DO UNTIL`, `LOOP WHILE` and
`LOOP UNTIL` conditions. `FOR` stays outside this rule because its selected
counter update is compiler-owned and existing rules cover its range and
mutation contracts.

A finding requires all of the following:

- the condition is physical source, not macro-generated;
- at least one condition input is a scalar local or `ByVal` parameter with an
  integer domain;
- every condition input belongs to the same procedure as the loop;
- binding identities and binding ordinals resolve consistently;
- access roles are present and non-contradictory;
- no condition input is shared, static, external, volatile, a field, a member,
  an array, an aggregate, a pointer, a reference, or floating point;
- no call, member access, overloaded operation or opaque owner occurs in the
  condition;
- no address-taking or `ByRef` access can escape a condition input anywhere in
  the procedure;
- no direct or lowered write can change a condition input inside the loop;
- no accepted descendant `EXIT`, `GOTO`, `RETURN`, program termination,
  embedded assembly, opaque flow or selected no-return call can terminate or
  invalidate analysis of the loop; and
- the condition is not trivially false for a self-comparison such as
  `value < value`, and an `UNTIL` condition is not trivially true such as
  `value = value`.

`CONTINUE` intentionally remains non-terminating. Bare Boolean predicates stay
owned by the narrower `FBL-LOOP-017`. Unknown ownership, malformed records,
missing capabilities and incomplete facts always fail closed without a rule
finding.

The diagnostic is:

> Once this loop repeats, none of its stable local integer condition variables
> can change and no accepted exit can end the repetition. Update a condition
> variable or add an explicit terminating path.

No automatic fix is offered.

## Frozen implementation and evidence

All files are relative to `build/infinite-loop-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_infinite_loop.bi` | `FBF4FFA37EEDC0273098A9016C187D15B0B0005D074AE15DE73E761F74A6B546` |
| `compile_infinite_loop.bas` | `F70CA1FB786CEB153C4324808933DCF561E2A1B41D0DDD4E3AB09A8631593C42` |
| `infinite_loop_probe.bas` | `454872BB0E46D5B14521B56C5018CDCBEADAF10DBFE0CE585C513015F832C84A` |
| `infinite_loop_suppression.bas` | `4D7BB134984E402CA8A8DB98FCEA09114B2FBEECCE54ADB1F5A3E2FFF547AF34` |
| `fb_linter_infinite_loop_candidate.exe` | `2D23598F16476A10348886CB598229C60B5AD2C3C2B200B7DFE4E05FC5849FB4` |
| `qualify_infinite_loop_live.py` | `7804C30B535FCE5F365377952A9C4F36C772482EA6B77327427A6EF83BD3D988` |
| `qualify_infinite_loop_edges.py` | `BD7911FC9EA6C1EF020FE75AE75448075C799CC7AAD3A2C01797AC874C4F26BA` |
| `INFINITE-LOOP-QUALIFICATION02.json` | `67B89D23D54E2A7548E53F4FDDD1BE462CF0675DC1F51FA4C0FC7D5505C22F8A` |
| `INFINITE-LOOP-EDGES01.json` | `9CB17E9F6DB327E42FE48689A17DB812F18409F28212652A9D61713E1730558D` |
| `INFINITE-LOOP-SOURCE-LINT01.jsonl` | `F3FAEBA9B7B08810ADB4E1246752C7275481EA3392AD75C195F2D6091847779C` |
| `retained-infinite-loop-win64.fbcsem` | `8712C45664D50AA1B0920B03C1B7FECC386693FC8EC4BC4563280603137E4E55` |
| `retained-infinite-loop-win64.fbcdia` | `33EBC73D9AAE3D5691F2A8F8DCB69C3422CB56455A0C6870DCCEEED615287BED` |
| `UPSTREAM-CLANG-TIDY.json` | `B997838F3C25F89E0456CEE3FB7EBF938AAD1C04409EB9A52D7022494734C9DA` |

The actual private product image uses these exact unchanged shared snapshots:

| Shared input | SHA-256 |
| --- | --- |
| `src/fb_linter.bas` | `85F152F7BF640B8C8A6C06C3F42F441D494BBF87BA7C60FA156FB8080B6E5998` |
| `src/fb_linter_rule_catalog.bi` | `3B893003C1FA80D045DA24F37A3DB9CDCB4F65823775568AEB8EE1453452F514` |
| `src/fb_linter_semantic.bi` | `7D33F31A8B4479F2D6B900E03546171178DC027B87B080742F9F0BCFD0836305` |
| `src/fb_linter_semantic_contracts.bi` | `793CA6F706241D50121C99766CB7FF3783F2FEBF5E0A434C3C8A8AEE187E04C7` |

The current semantic compiler is
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, producer
`1.20.5`, SHA-256
`4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977`.
It already exports the required schema-27 loop conditions, bindings, access
roles, selected calls, transfers and lowered writes. No fbc source or compiler
image change was needed.

## Qualification result

`INFINITE-LOOP-QUALIFICATION02.json` is a product-backed pass:

- Win64, Win32 and Linux each report exactly seven warnings at lines 21, 29,
  36, 43, 50, 57 and 64;
- jobs 1 and jobs 4 produce identical JSON on all three targets;
- 21 negative controls stay quiet;
- the default profile and `--no-semantic` stay quiet; and
- `--explain FBL-LOOP-025` is registered.

The positive set covers all five supported syntactic forms, a two-variable
condition and a `CONTINUE` body. Controls cover direct and lowered mutation,
one-of-two-variable mutation, each accepted exit, `GOTO`, `RETURN`, `END`,
calls, members, shared/static storage, pointers, floating point, Boolean rule
ownership, `ByRef`, const `ByRef`, address escape, macros, nested conservative
flow and known self-comparison outcomes.

`INFINITE-LOOP-EDGES01.json` adds four product-backed controls:

- line-local suppression removes the warning;
- `--no-suppressions` restores it;
- changing `loop-condition-inputs` from available to unavailable yields exit 2,
  `model-invalid`, `accepted=false` and zero findings; and
- the probe compiles with the installed compiler and prints `23`.

The installed `.244` linter reports `files=4 errors=0 warnings=0 info=0` for
the authored FreeBASIC module, compile harness and two fixtures. No unrelated
broad test was repeated.

## Integration sequence

The dedicated integration task should use `INFINITE-LOOP-READY01.json` as the
entry manifest and perform only these shared changes in its current combined
checkpoint:

1. Reverify the manifest and unchanged shared-input hashes before adoption.
2. Copy `fb_linter_infinite_loop.bi` into `src` unchanged.
3. Include it after `fb_linter_post_test_loop_rules.bi`.
4. Run `RunInfiniteLoopChecks` once per accepted semantic root immediately
   after `RunSingleLoopChecks`.
5. Add `FBL-LOOP-025` to the catalogue as an explicit-only warning in category
   `loop`, incrementing the catalogue count relative to the integration base.
6. Add the explanation from the private product snapshot.
7. Add `FBL-LOOP-025` to `SemanticContractRulesEnabled` under the
   `SelectedRuleCount > 0` gate. This is required so explicit selection loads
   the semantic contract.
8. Do not copy the private main, catalogue, semantic reader or semantic-contract
   snapshots wholesale. They are proof scaffolding against the pinned base and
   will discard concurrent integration work.
9. Rerun the two focused controllers against the combined candidate, then the
   dedicated combined and installed acceptance owned by integration.
10. Update the clang-tidy inventory row only after combined and installed
    acceptance. This private packet claims no closure credit.

## Shared-state disposition

This lane changed no shared linter source, compiler source, reader, catalogue,
inventory, build input or installed image. Only the coordination ledger and
this private packet were updated. The dedicated integration task retains
exclusive ownership of promotion.

<!-- end of UPSTREAM-INFINITE-LOOP-HANDOFF.md -->
