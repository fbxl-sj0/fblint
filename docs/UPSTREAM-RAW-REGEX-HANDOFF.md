# RUF039 raw regex literal policy

Ruff `RUF039` is privately qualified as explicit-only warning `FBL-STR-033`,
category `string`. Work is frozen under `build/raw-regex-work`.
`RAW-REGEX-READY01.json` pins the complete packet. This is not installed or
combined-tool acceptance and grants no inventory credit. The current inventory
remains **590 open: 314 deferred and 276 partial**.

## Original policy and native adaptation

The immutable original checker is Git blob
`26595ebceb352103c4afd52b785ff97b2cdc2d57`, retained as
`original-unraw-re-pattern.rs` with its source receipt and upstream license.
It checks original non-raw string/byte literal parts in the first explicit
pattern argument of resolved Python regex APIs, including implicit adjacency.
It does not follow named constants, explicit concatenations or user wrappers.

FreeBASIC's ordinary modern literals already have raw semantics. Therefore the
native rule reports accepted escape-enabled literal parts, including an
effective legacy `Option Escape`, rather than demanding `$` on every pattern.
Escaped literals without backslashes still qualify, matching the original
prefix policy. Explicit `$` and plain escape-disabled literals remain quiet.
There is no automatic prefix edit: the runtime control proves that preserving
the old doubled backslashes while changing `!` to `$` changes regex behavior.

Selected declarations must establish the exact C ABI and external alias for
`regcomp`, `tre_regcomp`, `tre_regwcomp`, `pcre2_regcomp`, `pcre_compile`,
`pcre16_compile`, `pcre32_compile`, their three `compile2` variants, or
`pcre2_compile_8`, `_16`, `_32`. Formal identities select the pattern argument,
not source commas or reverse CDECL load order. Native `Long`/pointer/code-unit
widths are checked independently. A compatible source-defined provider with
the same C alias vetoes the assumed external provider.

Direct ByRef character declarations and ABI-equivalent ByVal character pointers
are supported. Explicit casts, pointer extraction, calls, variables and folded
intrinsics are not original literal arguments and remain outside this policy.
In particular, the shipped PCRE2 binding uses `Const UByte Ptr`, requiring an
explicit pointer conversion in ordinary FB calls; that transformed-argument
control correctly stays quiet. Alternate ABI-correct character declarations
exercise the direct PCRE2 literal cases. This rule does not claim to inspect
every regex wrapper or every third-party regex API.

## Necessary compiler facts

The parent compiler loses the inputs of implicit literal adjacency during
constant folding. Source containment cannot safely recover separate groups
inside the same macro invocation. Private capability126
`string-literal-adjacency-inputs` preserves those inputs before they are freed:

```
K expression ROOT string-literal-adjacency-input LEFT<TAB>RIGHT<TAB>STATEMENT
H expression ROOT expression LEFT string-literal-adjacency-left 0
H expression ROOT expression RIGHT string-literal-adjacency-right 1
K symbol GLOBAL_NAMESPACE string-literal-adjacency-count COUNT
```

Each result is a distinct expression snapshot newer than its children. The
right input is an original parsed token; the left input is a token or an earlier
join. Independent edges, module counts, statement ownership, token closure and
fresh physical provenance are mandatory. The bounded reader does not recreate
groups from names, values, source proximity or expression-ID adjacency. Missing
all group edges while resetting the count to zero still refuses atomically.

The parser retains only input IDs before the existing `astNewBOP`; folding can
free both original ASTs. No input pointer survives. The observer is full-mode
only, skips semantic probes, resets per module and changes no AST/symbol layout.

The private compiler `fbc-literal-adjacency.exe` is
`232C257F8EB87BF3DF8F70DA7EAA49FDB085F9AB64813B07C093ED928060CCBB`.
Its two replacement units are `parser-expr-constant.bas` and
`semantic-model.bas`. It reuses181 pinned shared objects and borrows the two
already-qualified dummy-access/member-receiver objects. Source, headers and the
185-object graph are pinned in `LITERAL-ADJACENCY-COMPILER02.json`.

**Merge the incremental hook, not the entire private parent.** The retained
`literal-compiler/literal-adjacency.patch` is against the frozen receiver/dummy
parent. Its capability120-123 placeholders must not replace the integration
owner's actual peer features. Preserve all real120-125 additions. Place the two
new compiler includes under the owner's canonical tooling layout and replace
the private absolute include paths during adoption.

## Consumer integration

The sole private linter build is warning-clean, with zero source-read and later
drift. Candidate `fb_linter_raw_regex_candidate.exe` is
`8F831B5FD397047D823B417F0CF14CE4F60A7C893A71AEAC30B8F072BE611638`.

Adopt `fb_linter_literal_adjacency_inputs.bi` and `fb_linter_raw_regex.bi` after
the native-call, parsed-literal and quote-escape helpers. The private builder
places the include/dispatch after ASCII comparison. Add the explicit rule to
both contract and constant retention, the catalogue and `RuleSummaryText`.
The mechanical hook changes are in `qualify-raw-regex.py`; no shared main,
catalogue, reader, compiler source, version or installed image was edited.

## Accepted focused evidence

There are77 accepted controls and43 independently read native full models,
including two retained full models with diagnostic streams. This is focused
qualification, not a whole-source scan or native Linux execution.

- `RAW-REGEX-QA02.json`:19 main controls;18 exact primary sites per target,
  live/bundle, Linux/Win32/Win64, jobs4, native binary transport, unchanged fix
  bytes, ignore/no-semantic and legacy-producer refusal.
- `RAW-REGEX-CONTRACTS02.json`:16 healthy/damaged/reduced controls, including
  cycles, wrong statement ownership, independent edge disagreement, omitted
  versus explicit arguments and complete group stripping with a zero count.
- `RAW-REGEX-BOUNDARIES04.json`:32 controls,29 independent full models; all four
  dialects, three legacy `Option Escape` modes, separate macro argument groups,
  explicit expressions, actual binding headers, ABI/source-provider lookalikes,
  pointer mode, include/remap, UTF-16/UTF-32, suppression, real two-root jobs1/4
  finding-object equality, stale-source refusal and actual PCRE2 runtime.
- `RAW-REGEX-SUPPLEMENT01.json`:four controls/four models; mixed-width runtime
  lowering on Linux and Win64 and identical existing public FBL-STR-020 findings
  with the parent and extended producers.
- `LITERAL-ADJACENCY-PRODUCER01.json`:six controls/four models; full/off/parent
  generated bytes agree for Linux GCC, Win32 GCC and Win64 GAS64, reduced modes
  omit the new payload and two modules retain counts8/0 without state leakage.
- `RAW-REGEX-QA01-BUILD.json` and `LITERAL-ADJACENCY-COMPILER02.json`: actual
  consumer/producer build provenance. Earlier numbered failed controllers are
  historical harness errors, not accepted substitutes for these final gates.

Twenty-five expected atomic refusal controls publish no rule findings. Healthy
controls have no operational errors. Native PCRE2 executes four assertions and
reports `RAW_REGEX_RUNTIME_PASS`, with matched allocation/deallocation paths.
Ten authored/overlay FB files have zero lint errors and three reviewed
FBL-PP-001 warnings. Those three deliberately unparenthesized literal macros
exercise original adjacency grammar; parenthesizing them would change the
fixture shape. Generated boundary sources lint cleanly.502 current qualification
pins, including480 canonical consumer build inputs, are reverified at freeze.

Both installed images are unchanged: linter `BD09C9B7` and compiler `B73CDB58`.
Only small retained models/diagnostics, the two images, source/patches and two
incremental objects remain. Disposable C, assembly, scratch roots and the
standalone runtime probe executable were removed by their owning controllers.

## Owner's next action

Review and merge the incremental producer facts and both consumers, qualify
the actual combined pair, and then perform installed acceptance. Only after
that should the exact Ruff RUF039 inventory row and durable generator override
receive credit. Other packets, installed tools and peer reservations remain
frozen and untouched.

<!-- end of UPSTREAM-RAW-REGEX-HANDOFF.md -->
