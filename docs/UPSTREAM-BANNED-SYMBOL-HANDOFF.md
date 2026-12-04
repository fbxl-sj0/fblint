# Configured banned-symbol policy, 2026-10-16

Ruff TID251 has a privately qualified FreeBASIC named-API analogue,
`FBL-API-031`. It extends the existing configured field/method/type machinery
to actual references to constants, module variables, named types, enum members,
namespaces, procedures and fields. Dedicated integration owns adoption,
combined qualification, installation and inventory credit.

Pylint W0141 remains deferred. No builtin-only diagnostic is claimed here.
The official CSV still has **586 open: 310 deferred and 276 partial**.

## Qualified packet

Work: `C:\fblint\build\banned-symbol-work`.

| Artifact | SHA-256 |
| --- | --- |
| Consumer `fb_linter_banned_symbols.exe` | `52F81ED57D29331FB3A326273012C4251E2677FFAEC4D1CA74E7B1A06F26D107` |
| Policy `fb_linter_banned_symbols.bi` | `A9106FBCFA4B38EC385A9EF21BA86860D1699F2613D302A0900C0448B1824E36` |
| Minimal `banned-symbol-policy.patch` | `1922F67681A0C753A184FB96DF5CE958B95B2DE14D04BDE251F099D8F892A6F3` |
| `BANNED-FREEZE01.json` | `D904D3C20D973F7B81F0A92F092C6C5E4B38714CDC648CF548DD4F34704ECBAF` |
| Existing semantic producer | `4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977` |
| Unchanged installed consumer | `30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867` |

`BANNED-READY01.json` pins this document, 486 BASIC build inputs, actual loaded
independent-reader dependencies, references, models, fixtures and receipts.
Its hash belongs in the top audit ledger. The packet contains one consumer
image, no private producer and no generated C, assembly or objects.

No shared compiler, reader, main, catalogue, contract, build, inventory or
installed image was changed. Existing heuristic-backed IDs were not replaced.

## Reference design and language mapping

Ruff revision `8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb` supplies the
[original checker](https://github.com/astral-sh/ruff/blob/8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb/crates/ruff_linter/src/rules/flake8_tidy_imports/rules/banned_api.rs),
`flake8_tidy_imports/TID251.py` fixture and license. All are retained with
SHA-256 values in `reference-pins.json`.

The checker bans configured, semantically qualified module/member identities
and accepts a reason for each ban. The fixture includes imports, module
descendants, attributes, calls and aliased imports. FreeBASIC does not have
Python runtime imports: `#Include` inserts source, while namespaces, `Using`,
type aliases and actual bound references establish the relevant API identities.
This policy does not mistake an include filename for a module or use source
spelling to guess an API owner.

The implementation reuses `DeniedApiEntry`, configuration validation,
canonical-symbol relations, source verification, macro projection and physical
name validation. Its ownership walk additionally handles enum-owned constants
and rejects procedure-local storage as an externally qualified API. A local
`Value`, a same-named member in another type and `ApiX` do not acquire the
identity of `Api.Value`, `Api.Item.Value` or `Api`.

## Configuration and behavior

After adoption, the ordinary CLI/configuration options are:

```text
--banned-api "OldApi.Parse|Use the new parser|NewApi.Parse;OldApi.State"
--extend-banned-api "OldApi.Parse|Project override|Project.Parse"
```

INI keys are `banned-api` and `extend-banned-api`. `--show-settings` exposes
both normalized inputs. CLI overrides and project configuration work normally;
changing a policy does not reuse a previous policy's cached findings.

- Keys follow the existing API policy's case-normalized ASCII dotted-name
  syntax. Each input is limited to 16,384 characters and 128 entries; the
  effective merged map is also bounded to 128 entries.
- The extension adds keys or overrides the same exact key's reason/replacement.
- A declared namespace ban includes its descendants, with a dot boundary.
  A more-specific key wins. Other symbol keys match exactly.
- Optional/target-specific APIs absent from a translation unit are quiet.
  The existing parser's optional `allow-invalid` field is accepted but is not
  needed for this normal absence behavior.
- Native source references cover calls, procedure addresses, fields, constants,
  module variables, named types, enum members and `Using`. Compiler-selected
  constructors use their existing independent coordinate/origin receipts.
- A declaration is not itself a use. A type referred to by a typedef definition
  is a real reference; later uses retain the typedef's own declared identity.
  Overloads sharing one qualified API name share the configured ban.
- Narrow suppressions are honored with `--honor-suppressions` in strict runs.
  No configuration means no new diagnostics; ignoring the rule disables it.
  `--no-semantic` performs no API analysis. Quality gates should require the
  semantic model with `--require-semantic`.

Reason and replacement text are advice. The rule does not assert that a
replacement exists, preserves an ABI or has equivalent effects, and `--fix`
does not change the program. Foreign link aliases are not source API paths.
Indirect call targets are not inferred from pointer names or call signatures.
Grammar-only intrinsics and automatic destructor/operator dispatch are not
pretended to be explicit named API references.

Complete native ownership, fresh source bytes and the macro-reference
capability are required before publication. Missing constructor coordinates,
missing physical bindings, reduced models and stale source refuse analysis
atomically rather than manufacture a location or silently omit a selected use.

## Qualification

All **48 focused controls pass** with the exact 52F81ED5/4B11C854 pair:

| Receipt | Controls | Scope |
| --- | ---: | --- |
| `BANNED-QA01.json` | 28 | All named API kinds on Win64/Win32/Linux; typedef and shadow identity; missing optional APIs; namespace boundaries and specificity; extension overrides; macros and physical `#Line` remaps; suppressions; capability/freshness refusal; nonwriting fix; empty/ignored/source-only policy; invalid configuration; settings/catalogue/explanation |
| `BANNED-BOUNDARIES01.json` | 8 | Changed settings/cache identity; project configuration and CLI overrides; selected methods/fields; implicit constructor; two actual roots at jobs 1/4 |
| `BANNED-PROTOCOLS01.json` | 10 | Binary/reduced models; missing constructor capability and physical binding; UTF-16BE/UTF-32LE source; supplementary UTF-8 prefix columns; included/root sites; inactive code; combined policy bound |
| `BANNED-SOURCE01.json` | 1 | Installed strict source lint: 5 files, 0 errors, 0 warnings, 0 info |
| `BANNED-FREEZE01.json` adoption dry-run | 1 | Minimal patch applies to the unchanged shared C:\fblint source |

The lane controls actually export/analyze two roots and have identical ordered
findings, two accepted models and zero operational errors. Mixed direct/macro
site comparisons use sets because existing binding/macro visitation order is
not a promised global physical sort. Three-target models prove frontend facts,
not native Linux/Win32 execution of the Windows-hosted consumer.

`BANNED-BUILD04.json` is the accepted silent GCC build, with no timeout and zero
drift at the BASIC-to-GCC boundary. Earlier images were development builds.
Build03 failed linking because a mistakenly started qualifier still held the
previous image open. `BANNED-QA-UNQUALIFIED01.json` is explicitly excluded from
acceptance. The controller now requires a completed successful build receipt.
All accepted controls were rerun on the final image and verify its unchanged
hash; no failed-image result is reused. Temporary backend outputs were removed
by the compiler, not archived. The compiled catalogue has 697 unique IDs.

## W0141: explicit remaining work

Pylint revision `2fc059187cdd6e9eb332f7b6747c183f111599c5` supplies the retained
[bad-builtin checker](https://github.com/pylint-dev/pylint/blob/2fc059187cdd6e9eb332f7b6747c183f111599c5/pylint/extensions/bad_builtin.py)
and license. Its configurable `bad-functions` policy checks builtin calls,
excluding locally/globally defined names; Python's default map/filter blacklist
must not be copied into FreeBASIC.

`BANNED-PROBE01.json` records a genuine runtime `RND` procedure with a source
reference and `runtime` origin. LOG and STR are compiler grammar keywords and
do not supply the same B reference records in the measured program. Existing
expression/operator facts may help implement those cases, but this packet does
not contain that builtin-only adapter or prove its completeness. General API
bans also intentionally do not distinguish runtime versus user-defined APIs
having the same configured declaration path. Therefore W0141 remains open;
reporting a token-shaped LOG/STR call or simply aliasing W0141 to API-031 would
not complete it. The review reservation is released for the next worker.

## Integration

Adopt the minimal patch, not the private routed include copies. It adds one
module, two string settings and their normal CLI/configuration/help/settings
hooks, one main callback, one explanation, one catalogue entry/count increment
and a semantic-core gate. No compiler or reader change is required.

Dedicated integration should merge these small hunks with its other packets,
rebuild the combined image, run the focused controls on that exact pair and
complete installed acceptance before mapping Ruff TID251. Do not credit W0141
or decrement the official open count from this private receipt alone.

<!-- end of UPSTREAM-BANNED-SYMBOL-HANDOFF.md -->
