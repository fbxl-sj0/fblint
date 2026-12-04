# Configured used-dummy-local policy, 2026-10-16

Ruff RUF052 has a privately qualified FreeBASIC analogue, `FBL-NAME-018`.
It reports actual uses of locals whose original names match the project's
explicit unused-name pattern. Dedicated integration owns adoption, combined
qualification, installation and inventory credit. Official inventory remains
**586 open: 310 deferred and 276 partial**. One additional row is ready here,
not officially closed.

## Qualified packet

Work: `C:\fblint\build\dummy-use-work`.

| Artifact | SHA-256 |
| --- | --- |
| Consumer `fb_linter_dummy_use.exe` | `411EA8C4DB921B388001C29218D58E1104751D7A40A19AF1A1D0AA7D0B3D0022` |
| Producer `fbc-dummy-uses.exe` | `A4E784324FAD198026C2E2A2DE8E088E664167D17FA4CBD6EBA83456ACB642D6` |
| Policy `fb_linter_dummy_use.bi` | `B595CC84B0D394730084654F983C2F260B2892E38719C5387E23881C76B745BE` |
| Consumer `dummy-use.patch` | `FF974A641767B57319A523D29CEE1404CB347644DBD8AC8753E4F60891C5A723` |
| Compiler `dummy-compiler/macro-source-access.patch` | `8DABACB5D0B36CA9D4E3F7E67F0D15A414951BAE0C21DDB7EEE2F002F50570F7` |
| `DUMMY-FREEZE01.json` | `D951DA7093ED6F8FEA880BDC9E6FF72CD0C0EC72D8D94BFA17922303CAFFC81B` |

`DUMMY-READY01.json` pins this document, build inputs, actual loaded reader
dependencies, original checker/fixtures/license, retained models and receipts.
Its hash belongs in the top audit ledger. No shared compiler, reader, main,
catalogue, inventory, build input or installed image changed. Earlier packets
remain frozen, and no heuristic-backed ID was replaced.

## Reference and language mapping

Ruff revision `8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb` supplies the
[original checker](https://github.com/astral-sh/ruff/blob/8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb/crates/ruff_linter/src/rules/ruff/rules/used_dummy_variable.rs),
both `RUF052_0.py` and `RUF052_1.py` fixtures and license. All are downloaded
under this packet's `reference` directory with hashes in `reference-pins.json`.
Its central design is a used local binding plus a configurable unused-name
pattern, rather than a guess about spelling alone. Parameters, module/private
API names and underscore/dunder conventions have separate treatment.

The FreeBASIC policy defaults to an empty pattern. There is no universal
underscore ban and no profile silently imposes Python naming conventions:

```text
--dummy-variable-rgx "^(_unused|ignored_)"
```

The INI key is `dummy-variable-rgx`. It uses case-sensitive PCRE2 search on
original compiler-accepted declaration spelling; explicit inline options can
change that behavior. Existing regex validation bounds input to 2048 bytes and
parser nesting to 64. Matching has independent work, match and recursion limits.
CLI overrides, settings, listing, explanation, suppression and ignore controls
are wired normally. An empty policy or `--no-semantic` is quiet.

Only real procedure-local variable declarations qualify, including nested
SCOPE/FOR locals, aggregate locals and local STATIC storage. Native ownership
excludes module/global storage, fields, parameters, hidden descriptors,
temporaries/results and non-variable declarations. `_` and names beginning and
ending with `__` are exempt regardless of the configured pattern. Distinct
same-named symbols retain distinct owners. A nested FreeBASIC local is not a
Python rebinding of the enclosing formal and is judged by its own identity.

Compiler-selected read/read-write, address, ByRef argument and indirect-callee
roles establish source use. A proved plain write-only destination stays quiet.
An address or ByRef role is not a claim about execution, pointee reads, callee
effects or retention. Object receiver use remains separate from a member write.
One verified original declaration is reported per canonical local. Generated
declarations use the checked macro invocation anchor, not a fabricated name
range. No automatic rename or proposed replacement identifier is offered.

## Infrastructure and compatibility

The existing local-name ownership/spelling contract, canonical identities,
physical ACC roles, original-source verification and atomic publication are
reused. The initial probe found that generated MR variable references had no
corresponding access-role stream. Treating every such reference as a read would
incorrectly flag generated write-only destinations.

`MACRO-ACCESS-CONTRACT.md` specifies the additive `macro-source-access-roles`
capability. Exact selected variable/field MR identities own final parser roles,
with a per-module closed count including quiet references. The variable parser
must carry its generated occurrence tag through the existing access setter;
the binding-link exporter keeps these tags out of the separate selected
macro-procedure CALL association domain. Existing reader transports are reused.

Only semantic-model, semantic-access and parser-expr-variable objects were
privately replaced against the pinned installed 4B11C854 object/header ABI.
COMPILER03 recompiles only the changed access observer and reuses the proved
core/parser overlays. One frozen primitive header is a build-only ABI overlay,
not part of the adoption patch. Do not replace current shared sources with
older baseline copies or discard intervening compiler work.

Every relevant physical reference needs an actual access role. Every generated
variable/field MR occurrence needs a unique valid role and module membership,
including quiet names and nonlocal symbols. Counts and global closure owners
must agree. Missing roles, invalid references, duplicate or contradictory
closures, unavailable capabilities and stale sources refuse before findings
are published. Removing a role and repairing its count still refuses through
the independent MR coverage check. Counts and arrays reset between modules.

## Qualification

All **58 focused controls pass** on the exact pair above:

| Receipt | Controls | Scope |
| --- | ---: | --- |
| `DUMMY-QA01.json` | 19 | Six exact local sites on Win64/Win32/Linux; ownership, original-case regex, write-only quiet, default/ignore/fix, eight damaged-model refusals, old/reduced producer and stale-source refusal |
| `DUMMY-PRODUCER-QA01.json` | 20 | Seven exact generated roles, including generated declaration use; Win64/Win32/Linux GCC and Win64 GAS64; off/full text/full binary/bindings/expressions modes; unchanged baseline backend bytes |
| `DUMMY-BOUNDARIES01.json` | 13 | Field-write versus receiver identity, six exact macro sites on three targets, project configuration, CLI override, invalid regex, source-only quiet, binary models, suppression and two live roots at jobs 1/4 |
| `DUMMY-SERIAL01.json` | 1 | One actual two-module process resets count 7 to 0 and preserves baseline backend bytes |
| `DUMMY-ERASURE01.json` | 1 | Quiet macro role erased with count repaired: independent reader accepts transport, consumer refuses atomically |
| `DUMMY-SOURCE01/02.json` | 1 | Nine unique product/template source files lint clean; only the changed policy was refreshed after the regex correction, with eight unchanged source hashes reused |
| `DUMMY-FIXTURES01.json` | 1 | Six new fixtures lint clean; the other two fixtures already passed SOURCE01, for eight unique fixtures and 17 unique source files overall |
| `DUMMY-FREEZE01.json` | 2 | Nonmutating consumer/compiler adoption patch dry-runs |

All strict source summaries have zero errors/warnings/info. Live lane results
have two accepted models, zero operational errors and identical ordered
findings. Cross-target models prove frontend facts, not native Linux/Win32
execution of this Windows-hosted consumer. The catalogue has 697 unique IDs.

Consumer BUILD02 is the accepted silent GCC build with zero source drift.
BUILD01 exposed inherited caseless regex compilation; the policy now restores
ordinary case-sensitive matching without changing other regex users. Producer
COMPILER01/02 development images are excluded: the first lacked variable tag
propagation, and the second rejected variable tags as procedure associations.
All final consumer and producer controls ran on the accepted pair, with no
failed-image result reused. No unrelated broad test or installed replacement
was performed.

## Adoption

Merge the minimal compiler delta with pending observation work, then merge the
consumer delta with pending option/dispatch/catalogue work. Hold shared build
inputs stable during the dedicated owner's combined gate. Reuse focused
receipts only for matching source/image identities. Installation and inventory
credit follow combined acceptance. The current .244/4B11 pair remains unchanged.
Retain one consumer and one producer image. Regenerable private objects and
the lane cache are removed after their identities are recorded; sources,
models and rebuild evidence remain available.

<!-- end of UPSTREAM-DUMMY-USE-HANDOFF.md -->
