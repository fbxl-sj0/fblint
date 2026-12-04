<!-- Project: fb-linter preferred includes
File: UPSTREAM-PREFERRED-INCLUDE-HANDOFF.md
Purpose: Transfer compiler-backed project include replacement advice.
Responsibilities: Explicit configuration, qualified identities and adoption scope.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Preferred include policy

Private-ready explicit analyzer `FBL-INC-025` implements the meaningful FreeBASIC
counterpart of Pylint [W0407 preferred-module](https://pylint.readthedocs.io/en/latest/user_guide/messages/warning/preferred-module.html).
Original Pylint v3.3.8 imports.py and its license are pinned in upstream/PIN01.json.
The medium worker owns this packet in `build/preferred-include-work`; dedicated
integration owns shared composition, acceptance and promotion.

## Project configuration

```text
--select FBL-INC-025 --preferred-includes "old.bi|modern.bi;legacy/io.bi|project/io.bi"
```

`preferred-includes` is the matching config key. The default is empty. Entries
match the compiler's accepted requested path exactly and case-sensitively,
including directory components and separators. They do not match resolved
basenames, host-normalized paths, prefixes, globs or Python package hierarchies.
This preserves an explicit project's choice even when distinct requests resolve
to one file. Replacement paths are advice; their existence or API compatibility
is not assumed. No file or include is automatically rewritten.

Mappings are semicolon-separated requested-path|replacement-path pairs. Empty
sides, duplicate requests, identical replacements, excessive or malformed entries and control characters are
rejected. The native parser limits maps to 128 entries, paths to 4096 bytes and
the whole option to 32768 bytes. There is no regex or inferred migration map.

## Native evidence and boundaries

The analyzer reuses the counted-include-requests capability and exact per-source
occurrence journal. Every module must supply the capability; every source
occurrence must supply its unique closed request count. Opened, include-once
and pragma-once requests remain real requests, while inactive branches do not
produce requests. Macro-expanded names retain the native invocation location.
Nested headers and procedure/namespace-local includes retain their own origins.

Compiler preincludes have an explicit compiler origin and no source directive,
so they remain quiet. Origin labels cannot override contradictory physical
receipts: source coordinates or a directive/invocation on a claimed compiler
preinclude refuse the full rule. Quiet source requests also require valid
physical byte ranges and coordinates. All declared source files are digest
verified before proof and again before publication. Complete proof precedes
atomic finding publication across modules. Existing exact-claim deduplication
publishes a shared header site once inside a combined multi-module model.

No fbc change was required. Producer38715FE1 is the qualified namespace-packet
binary; its recorded changed-current-tree C ABI source boundary remains in
force. This packet does not qualify a compiler rebuilt against changed shared
inputs. The identifier-style parent's privately frozen integration-owned status
reporter is retained as inherited input and excluded from the owned delta.

## Qualified private pair

Consumer SHA-256: `7C524DF6543B5AE046BBE54599990E4F72E09924D4642F0213F27FA9CD8318C5`.

Producer SHA-256: `38715FE1837745B2DDB697337D4902B60FC1193B7855768F558E3F6A3974841B`.

READY `build/preferred-include-work/PREFERRED-INCLUDE-READY01.json` SHA-256:
`9DFDB4E8718A4EA2E618D46C609943E9234EBCB446689954BFC6675FFC94E013`. It pins the real include closure, compiled source graph, native
images, original reference, scripts, fixtures, models and receipts.

The final image passes 9 direct mapping/selection/nonwriting
checks, 13 origin/encoding/dialect/target gates,
10 invalid option controls, 11 workflow
controls including five measured cache transitions, 17 malformed
model refusals, real two-module acceptance and late-module atomic refusal, and
3 exact native include/configured naming/contiguous PUT parent
comparisons. 8 final gates are pinned to the same native pair.
Strict installed source lint covers 28 authored and
overlaid BASIC files; its summary and any remaining advisories are pinned.
It reports zero errors and three reviewed warnings: the inherited 416-character
naming help string exceeds the 400-character line setting; the explicit invalid
option diagnostic is classified as debugging output; and the nested-macro fixture
deliberately uses ordinary Include to exercise the header's native Pragma Once.
The CLI diagnostic is required user-facing validation, not debug logging. The
fixture's include spelling is intentional. All three warnings remain visible.
The early provenance failure and missing automatic fact-request hook are
retained as historical evidence and do not count as final acceptance.

## Adoption

`preferred-include-consumer.patch` passes git apply --check and exact scratch
replay against every parent preimage; the adoption manifest pins each owned
postimage. Compose the new module and option/config/help/dispatch/retention
hooks, including the optional includes fact-request hook in fb_linter_semantic.bi, into
current shared source and regenerate the five engine-registry
outputs. Preserve integration-owned source instead of copying historic full
catalog/main/reader files. No compiler patch is needed.

Combined-source acceptance, installation and upstream inventory credit remain
pending with dedicated integration. Private credit is zero. Reservation is
READY/released; no successor is reserved here.

<!-- end of UPSTREAM-PREFERRED-INCLUDE-HANDOFF.md -->
