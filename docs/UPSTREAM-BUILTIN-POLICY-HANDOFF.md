# Configured builtin policy, 2026-10-16

Pylint W0141 `bad-builtin` has a privately qualified FreeBASIC analogue,
`FBL-BUILTIN-001`. It uses actual compiler-selected builtin function forms,
not the general API ban or token-shaped guesses. Dedicated integration owns
adoption, combined qualification, installation and inventory credit.

Official inventory remains **586 open: 310 deferred and 276 partial**. This
packet makes one additional upstream row ready, not officially closed.

## Qualified packet

Work: `C:\fblint\build\builtin-policy-work`.

| Artifact | SHA-256 |
| --- | --- |
| Consumer `fb_linter_builtin_policy.exe` | `FC77B7CB72DEF44194602383DAD88C446AB7C7548BECE7888782C2B6322B77AA` |
| Producer `fbc-builtin-uses.exe` | `12DB82C85FEDEFBBBBCCBC61CD9FD0B990C0820CA716CE7B34AA289669EB3828` |
| Policy `fb_linter_builtin_policy.bi` | `79F21673A5C74DCC9B0C31D32385A6DA5C85B33F05E85B4E3EB1C61896A0CA43` |
| Consumer `builtin-policy.patch` | `64BEF3FF220CFD020AEFF7C2B72B911E692E386C08CFEF46B510883722317E22` |
| Compiler `builtin-compiler/builtin-function-uses.patch` | `C209388F1A3FB7BDBC33980E508D5A6576FFA7D968D70CE0A0266D4995FBA50D` |
| `BUILTIN-FREEZE01.json` | `F582FC6603CF51D5C546958BD673A5F4D4C0B02239E937021FEDF4EAF8D17D76` |

`BUILTIN-READY01.json` pins this document, the build inputs, models, fixtures,
receipts, actual reader dependencies, original checker and license. Its hash
belongs in the top audit ledger. Retain one consumer and one producer image;
the three private objects and ordinary lane cache are regenerable.

No shared compiler, reader, main, catalogue, inventory, build input or installed
image changed. Earlier packets remain frozen. No heuristic-backed ID was
reserved or replaced, and no unrelated broad test was run.

## Reference and behavior

The original Pylint checker at revision
`2fc059187cdd6e9eb332f7b6747c183f111599c5` is retained read-only in
`build/banned-symbol-work/reference/pylint/pylint/extensions/bad_builtin.py`,
with its license and exact hashes in that packet's `reference-pins.json`.
It reports configured builtin calls, excluding local/global definitions.
Python's map/filter defaults have no justified FreeBASIC equivalent.

The new CLI/configuration key is `bad-builtins`. Default empty means quiet:

```text
--bad-builtins "RND|Use the project random source|ProjectRandom;LOG"
```

Keys are case-normalized unqualified native names. Existing API-policy parsing
supplies the 128-entry/16,384-character bounds, duplicate/control-character
validation and optional reason/replacement fields. Its optional fourth
`allow-invalid` field is accepted but has no special effect here. Missing
target-specific names are quiet; dotted user API paths are rejected. CLI
overrides configuration. `--show-settings`, rule listing and explanation are
wired into the ordinary interfaces.

Accepted intrinsic syntax includes folded expressions, IIF, conversions,
anonymous TYPE, named pointer/cast forms, preprocessor expression functions,
and overloaded intrinsic syntax. Runtime uses require an actual selected
procedure carrying compiler RTL identity. Source functions with the same
spelling, declarations, addresses and indirect callees are not builtin calls.
Statements such as WIDTH are not its function form. A bare preprocessor LOG
used as a literal name is not an invocation. Uses in unevaluated expressions
are source uses, not evidence of execution. No alias points-to claim is made.

Reasons and replacement names are review advice, not evidence of replacement
availability, ABI compatibility or equivalent effects. There is no automatic
replacement. Suppression and ignore controls work normally. `--no-semantic`
is quiet; semantic-required analysis refuses missing facts atomically.

## Native infrastructure

`BUILTIN-FACT-CONTRACT.md` specifies the additive schema-27 capability
`counted-builtin-function-uses`. Module-global symbol properties form a dense
stream of `intrinsic/runtime`, actual selected symbol and signed existing B/MR
reference identities, followed by an exact count including all quiet uses.

Only three compiler objects were replaced against the exact installed
4B11C854 producer's pinned object/header ABI: semantic-model, parser-quirk and
parser-expr-unary. One drifted primitive header was privately restored from
the baseline archive. It is a build-only ABI overlay, not an adoption delta.
The minimal compiler patch adds observations; it does not replace the shared
semantic-model source with its older baseline or overwrite intervening work.
Local observer declarations avoid changing shared headers in this prototype.

Existing physical bindings, macro identities and source verification are
reused. Every observation is validated, including unselected names. Unknown
or erased references, duplicate observations, contradictory or missing counts,
unavailable capabilities and stale source refuse before publishing findings.
Reduced modes advertise unavailable and emit no properties. Counts reset
between modules in one actual compiler process. No reader change is required.

## Focused qualification

All **59 focused controls pass** on the exact images above:

| Receipt | Controls | Scope |
| --- | ---: | --- |
| `BUILTIN-QA01.json` | 25 | Exact builtin/macro sites on Win64/Win32/Linux; unary forms, user shadows, overloads and unevaluated uses; configured reasons; quiet/ignore/fix/suppression; nine damaged models; old producer, reduced model and stale-source refusal |
| `BUILTIN-PRODUCER-QA01.json` | 21 | Baseline-identical backend emission across Win64/Win32/Linux GCC and Win64 GAS64, with off/full text/full binary/bindings/expressions modes; actual serial-module nonzero-to-zero reset |
| `BUILTIN-BOUNDARIES01.json` | 10 | Project configuration, CLI override, invalid policy rejection, source-only quiet, changed cache settings, binary transport and two live roots at jobs 1/4 |
| `BUILTIN-SOURCE01.json` | 1 | Installed strict source lint: eight changed source files, zero errors/warnings/info |
| `BUILTIN-FREEZE01.json` | 2 | Nonmutating consumer and compiler adoption dry-runs against current shared trees |

Two-root results have identical ordered findings, two accepted models and zero
operational errors. Cross-target models prove frontend facts, not native
Linux/Win32 execution. The catalogue has 697 unique IDs; explanation includes
the counted-capability requirement.

Consumer BUILD03 is the accepted silent GCC build, with no timeout or source
drift. Producer COMPILER05 is accepted; it reuses two already proved overlay
objects and compiles the newly required unary observer. Earlier development
images and failed test attempts are not acceptance evidence. The signed macro
reference parser was corrected before BUILD03. A duplicate-footer mutation
controller error was then corrected without changing that image; the resumed
receipt preserves the prior controller identity and checks unchanged inputs.

## Adoption order

Merge the minimal compiler observation patch with pending compiler work, then
merge the consumer policy patch with pending linter options/dispatch/catalogue
changes. Keep shared build inputs stable during combined qualification. Reuse
the focused receipts only for matching source/image identities. Install and
update the upstream inventory only after the owner's combined gate accepts
the new pair. The existing .244/4B11 pair remains installed and unchanged.

<!-- end of UPSTREAM-BUILTIN-POLICY-HANDOFF.md -->
