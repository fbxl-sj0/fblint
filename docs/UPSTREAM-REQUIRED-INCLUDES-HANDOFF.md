# Configured required-include policy, 2026-10-16

Ruff I002 has a privately qualified FreeBASIC analogue, `FBL-INC-021`.
This packet builds on the qualified include-name prerequisites rather than
rebuilding the compiler or inventing directive parsing. Dedicated integration
owns adoption, combined acceptance, installation and inventory credit.
Official inventory remains **586 open: 310 deferred and 276 partial**.

## Exact packet

Work: `C:\fblint\build\required-include-work`.

| Artifact | SHA-256 |
| --- | --- |
| Consumer `fb_linter_required_includes.exe` | `7C9248D7749EE66949F7308E80C703EAE5D1D37C92F004E4FE406508E3D1FB95` |
| Reused include-name producer | `9FD143C75F71AE343D53FED9A584EA94FCB7D7BF787644D3964B9783D5A23A94` |
| Policy `fb_linter_required_includes.bi` | `4A664F16A2A05643A3BFBADCCF98229D39586F08D1D6DE09DB5A7CB85A7A5152` |
| Own `required-include-policy.patch` | `713D902BDAD866FE17F2D827EC8987856B999CDF5CF45B9144F6DB76E45BA83A` |
| `required-include-combined.patch` | `EE493C563460E9EE533A7D6F9747FB5D2A599C52A21574C3D9B2D65C997D266D` |
| `REQUIRED-FREEZE01.json` | `31423C8241B9F959CAA7B8959DFF257B7413C7AAFDA179F78C66FBC3DEA58F1B` |

`REQUIRED-READY02.json` pins this document, all 493 BASIC build pins, original
references, models, fixtures, receipts and actual loaded reader dependencies.
Its hash belongs in the top audit ledger. The packet retains one consumer,
no private producer copy and no generated C/ASM/objects. No shared source,
compiler, reader, catalogue, inventory, build input or installed tool changed.
Earlier packets remain frozen; no existing heuristic ID was replaced.

## Reference and explicit FreeBASIC contract

Ruff revision `8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb` supplies the
[original checker](https://github.com/astral-sh/ruff/blob/8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb/crates/ruff_linter/src/rules/isort/rules/add_required_imports.rs),
all 22 original `isort/required_imports` fixtures and license. They are retained
under `reference` and hashed in `reference-pins.json`. Its configurable
top-level import-presence design transfers as a required-directive policy,
not as proof about Python imports or the visibility of FreeBASIC declarations.

The new CLI/configuration key is `required-includes`. The default is empty:

```text
--required-includes "project_config.bi;crt/stdio.bi"
```

Every analyzed native root must actively request each configured spelling
directly from source in that compiler context. Exact comparison preserves case,
separators, dot segments, filename whitespace and Unicode normalization form.
Windows UTF8/ANSI byte aliases use the compiler's existing native path-character
interpretation. POSIX uses its native byte view. Search paths, resolved files
and filesystem case equivalence are not substituted for requested spelling.

An active macro-expanded path qualifies. Once/pragma-skipped direct requests
also qualify: a required source directive need not reopen the file. Inactive
text, transitive requests and compiler-argument preincludes do not qualify.
An alternate spelling such as `./project_config.bi` is a distinct configured
directive. This is deliberate spelling policy, not a claim that the dependency
is missing or that it resolves to a particular API implementation.

Direct means source-invocation ownership, not lexical declaration visibility.
A directive in the root's procedure or namespace is still a direct preprocessing
request. FreeBASIC includes can establish macros/options as well as declarations;
this policy does not assert where included names are visible. The explicit
per-root contract applies even to empty roots, unlike Ruff's exemption for
semantically empty Python suites. The empty-root behavior is a measured policy
choice, not a missing parser case or a Python compatibility claim.

Missing requirements use the verified root's 1:1 module anchor. No absent token
range or insertion point is fabricated. Header order, `#Lang`, namespace and
preprocessor effects make automatic insertion inappropriate here. `--fix`
therefore changes no source. Normal suppression and ignore controls apply;
an anchor exception belongs at root line 1. `--no-semantic` is quiet.

Lists have at most 128 entries and 16,384 input bytes, with 1..4096 bytes per
entry. Semicolons delimit entries; whitespace is not trimmed. Empty entries,
duplicates and ASCII control characters are rejected. Native UTF8/ANSI aliases
also cannot create duplicate effective keys on Windows. Policy tables/advice,
source count, source bytes and matching work have independent bounds.

## Reused and improved infrastructure

The include-name packet supplies `counted-include-requests`, source/INC origin
properties, mapped literal or macro invocation locations, source verification,
native Windows streams and the corrected independent reader. The new rule
reuses its source index and closure helpers. Every quiet and selected request
participates in closure before any missing requirement is published.

The new consumer additionally checks module-global counter owners, unique root
ownership, successful outcomes and unique request origins. Missing or
contradictory counts, erased quiet skipped requests, invalid/missing origins,
unavailable capabilities and stale included source refuse atomically.

Two measured output-boundary defects were repaired without changing fbc:

- The already qualified native path-to-UTF8 view moved from the JSON helper into
  `fb_linter_native_paths.bi`; JSON retains a forwarding adapter. Configuration
  keys and native requests now share that decoder, so BOM/argument byte aliases
  compare by their native characters and messages remain valid UTF8.
- Semantic-status path rendering now uses that same boundary. The retained
  counterexample records an ANSI byte in an otherwise JSONL status stream even
  though the finding path was already correct. JSONL, text and GitHub status
  controls now pass with a real Unicode root. This does not claim that every
  unrelated diagnostic text field has been normalized.

Semantic identities, source keys, cache keys, path normalization and filesystem
lookup are unchanged. The reused producer was never rebuilt. Its earlier
compiler/reader deltas remain prerequisite adoption work, not new compiler
changes authored by this packet.

## Qualification and adoption

All **58 focused acceptance controls pass** on the exact consumer above:

| Receipt | Controls | Scope |
| --- | ---: | --- |
| `REQUIRED-QA01.json` | 27 | Direct/transitive/once/macro/inactive/alias/empty/preinclude requests; multiple requirements; Win64/Win32/Linux conditions; quiet/ignore/fix; seven damaged contracts; old/reduced producer and stale included-source refusal |
| `REQUIRED-PROTOCOLS01.json` | 25 | Six encodings; Unicode request/config/root; whitespace; binary model; coexisting include-name policy; suppression; default-profile configuration without selection; lexical-scope contract; invalid lists; two actual roots at jobs1/4 |
| `REQUIRED-STATUS01.json` | 2 | Unicode native semantic-status text/GitHub output, with JSONL covered above |
| `REQUIRED-SOURCE01/02.json` | 1 | Thirteen unique product/helper files at 0 errors/0 warnings/0 info; only main/status were refreshed after the status fix, preserving eleven unchanged source hashes |
| `REQUIRED-FIXTURES01.json` | 1 | All 28 retained BASIC fixtures reviewed: 0 errors, 126 header advisories, two encoding advisories and one Include Once advisory on deliberately minimal, empty and encoding-boundary inputs; not a warning-free fixture claim |
| `REQUIRED-FREEZE01.json` | 2 | Combined adoption against current source and own delta after the qualified include-name prerequisite |

The default-profile control reports only the configured missing requirement,
one accepted semantic model and zero operational errors. The two live roots
have identical ordered jobs1/4 findings, two accepted models and zero operational
errors. The combined consumer has 698 unique catalogue IDs, including both
INC-021 and FILE-NAME-002. Cross-target models prove frontend context, not
native Linux execution of this Windows-hosted consumer.

BUILD03 is the accepted silent GCC build with zero source drift. Earlier images
exposed the encoding/status defects and are excluded. Every final functional
suite ran again on BUILD03; no earlier-image success is borrowed. There was no
unrelated broad test, shared-source mutation, promotion or inventory closure.

Apply the qualified include-name prerequisite first, then
`required-include-policy.patch`, or use `required-include-combined.patch` as a
reviewable combined source delta. Both paths passed nonmutating dry-runs. The
original include-name compiler delta and documentation-corrected reader delta
remain separately pinned prerequisites; do not apply a frozen primitive-header
ABI overlay or whole old source copies. Hold shared build inputs stable for
dedicated combined qualification before installation and I002 inventory credit.
The installed .244/4B11 pair remains unchanged.

<!-- end of UPSTREAM-REQUIRED-INCLUDES-HANDOFF.md -->
