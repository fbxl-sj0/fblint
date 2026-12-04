<!-- Project: fb-linter native include ordering
File: UPSTREAM-INCLUDE-ORDER-HANDOFF.md
Purpose: Transfer compiler-backed request ordering and its optional native journal.
Responsibilities: Explicit policy, exact qualification and integration boundaries.
This file intentionally does NOT authorize installation or inventory credit.
-->

# Native include ordering

Private-ready FBL-INC-026 implements the meaningful FreeBASIC counterpart of
[llvm-include-order](https://clang.llvm.org/extra/clang-tidy/checks/llvm/include-order.html).
The original LLVM 21.1.0 checker, header, test and license are pinned under
build/include-order-work/upstream. Dedicated integration owns shared
composition, combined acceptance, installation and upstream disposition.

## Explicit project policy

```text
--select FBL-INC-026
--include-order-groups "project/main.bi;project/;crt/;*"
```

The matching config key is include-order-groups. With no groups, the selected
rule checks exact case-sensitive accepted requested paths. Configured entries
are ordered exact paths or directory prefixes ending in slash/backslash; an
optional final * supplies a fallback. First match wins. Unclassified requests
separate runs. There is no guessed main header or C angle-bracket category.
The parser limits input to 32768 bytes, 128 entries and 4096 bytes per entry,
rejecting empty/duplicate entries, controls and unsupported wildcard forms.
Default profiles remain unchanged.

A run belongs to one actual source occurrence. Requests must be literal,
single-line, physically adjacent, compiler-accepted and in the same native
phase. Blank/intervening comment lines, macro requests, compiler preincludes,
unclassified requests and native statement/preprocessor barriers separate
comparisons. Child-header state is independent. Inactive includes are absent.
One diagnostic identifies the first misplaced request in each disordered block.
Native filename locations supply the report anchor. The rule uses a sorted
original prefix to identify that position without a full sorted copy.

Header order can affect declarations, macros and initialization. Advice asks
for dependency review and never automatically reorders directives. Physical
source decoding validates native anchors; it does not recognize include syntax
or manufacture requested paths or barriers.

## Compiler observations

Four private compiler units add optional full-model capability
include-order-inputs, enabled through the existing includes extra-fact family.
Every source closes its counted request snapshots, coalesced native barriers
and independent ordered event journal. Standard K symbol properties retain
the owning namespace and actual source identity; no new public BI or wire
version is introduced. CONTRACT.md in the packet records exact field order,
ordinals, ownership, macro and closure invariants.

Native statement and directive boundaries use saved LEX_LOCATION source
occurrences. Consecutive barriers are coalesced until another include, keeping
event growth bounded by twice the request count. State resets on source open,
uses bounded existing include-depth tables, consumes no token and retains no
parser/symbol pointer. Parent/full/plain generated C is byte-identical in the
focused probe. The common linter launcher requests includes when this rule is
selected; external pre-exported models alone are not the acceptance claim.

## Exact qualification

Consumer SHA-256: `30E69D6B26D684FA2A5E93C7542AA9696765DF37E6DE9ED99807777327CEA888`.
Producer SHA-256: `4168AE88B134115D26BC5B9AECCF84E3C1B5F2FA2A12CF22BD665CE2EA620F63`.
READY SHA-256: `70E9C51303D29630B1D2BC7359143EC2D9D04B5B8AD0985FF555AFA27F3CFD2E`.
Counts: `{"Configuration": 8, "DamagedModels": 29, "DirectCases": 16, "MultiModule": 2, "Parent": 1, "Producer": 5, "Workflow": 22}`.

Direct cases verify the first mismatch, a later smaller item, duplicates,
physical gaps, native barriers, macros, exact/directory/fallback groups,
unclassified boundaries, binary models and Win32/Linux models. Damaged-model
controls require atomic operational refusal, including quiet groups and late
origins. Workflow controls cover configuration, fblite/deprecated/QB, source
encodings, physical remapping, an actual CRT header closure, include-free
sources, automatic jobs 1/4, measured cache isolation/reuse, no-semantic mode,
advice-only --fix and stale-source refusal. Real two-module capture preserves
separate journals; missing late-module capability publishes no partial findings.
The immediate parent's three assignment findings are identical.

Strict installed source lint covers 52 authored/overlaid
BASIC files. Summary: `{"applied_fixes": 0, "errors": 0, "files": 52, "fixed_files": 0, "info": 0, "planned_files": 0, "planned_fixes": 0, "type": "summary", "warnings": 2}`.
Exact advisories and source identities are in INCLUDE-ORDER-LINT01.json.
The inherited 416-character help line exceeds its 400-character style limit.
The option parser's Print reports a user-facing configuration error using the
existing parser convention; its debugging-output advisory is contextual.

## Adoption

The consumer patch contains 9 changed/new
files over sealed conditional-assignment READY FD5F8C59. The compiler patch
contains four units over the exact inherited producer and native objects.
Patches pass git apply --check, application and exact postimage hashes using
bounded temporary preimages. Original source line endings are preserved.
All build inputs, include closure, scripts and qualification receipts are
pinned by READY. The historical compiler object/source boundary remains;
intervening canonical development requires combined qualification.

```text
build/include-order-work/include-order-consumer-adoption.patch
build/include-order-work/include-order-compiler-adoption.patch
```

Integration must compose the observer and selector request with current source
and regenerate its registry/wiring. Shared generated files should not be
replaced wholesale with a historical private overlay. This packet changes no
shared implementation or installed executable and awards zero inventory credit.
Reservation READY/released; the full global goal remains active.

<!-- end of UPSTREAM-INCLUDE-ORDER-HANDOFF.md -->
