<!-- Project: fb-linter configured naming
File: UPSTREAM-IDENTIFIER-STYLE-HANDOFF.md
Purpose: Transfer the private compiler-backed project naming policy.
Responsibilities: Native boundary, explicit configuration and qualified identities.
This file intentionally does NOT install tools or award upstream inventory credit.
-->

# Configured identifier naming

Private-ready proposed explicit analyzer `FBL-NAME-020` implements the native project
policy behind Pylint [C0103](https://pylint.readthedocs.io/en/latest/user_guide/messages/convention/invalid-name.html).
The medium worker owns this packet under `build/identifier-style-work`.
Dedicated integration owns current-source composition, acceptance and promotion.

Pylint v3.3.8's original name checker, LLVM 22.1.7's IdentifierNamingCheck and
their licenses are pinned in `upstream/PIN01.json`. The LLVM source supplies a
related category-policy reference. This packet does not claim the full C++
option surface, Hungarian prefix inference or automatic rename support.

## Explicit project policy

`--identifier-name-patterns "kind=POSIX-ERE;..."` supplies case-sensitive,
whole-identifier patterns. `identifier-name-patterns` is the matching config
key. No pattern or naming convention is enabled by default. Example:

```text
--select FBL-NAME-020 --identifier-name-patterns "type=^[A-Z][A-Za-z0-9]*$;procedure=^[a-z][a-z0-9_]*$;parameter=^[a-z][a-z0-9_]*$"
```

Kinds: all, variable, global, local, static, constant, enum-member, field, enum,
type, type-alias, namespace, macro, procedure, function, sub, method, property,
parameter. An exact kind wins over its family, then all. Global/local/static
fall back to variable; enum and type-alias to type; enum-member to constant;
named callables to procedure. Static means a procedure-local static declaration.
Methods use the method category; accessors use property. Provided prototype and
body parameter names are separate original occurrences, not flattened names.

Existing allowed-names and allowed-name-patterns provide explicit exceptions.
Native foreign-interface owners and actual override relationships preserve
their naming contracts. Generated special procedure names and unnamed slots
are not fabricated identifiers. Constructor parameter names remain ordinary
provided names. BASIC suffixes do not become part of the accepted name stem.
There is no automatic rename, reference rewrite or default-profile change.

Patterns use native TRE POSIX ERE, not Python regex syntax. Duplicate or unknown
kinds, malformed expressions, excessive input/pattern sizes and backreferences
are rejected. Matching and all traversals have finite input/work/scratch limits;
every successfully compiled pattern is freed on failure and success paths.

## Compiler inputs and source ownership

`fb_linter_identifier_style.bi` uses counted native variable, type/alias/enum,
member and procedure spelling families, complete original formal roles and
exact declaration bindings for constants, namespace reopenings and macro
definitions. Parsed declaration occurrences retain original case. Interned
uppercase symbols, names in references and textual declaration guesses do not
establish style. Namespace/type ownership, storage and overrides come from
compiler identities. Native macro records retain generated declaration names;
diagnostics use physical invocation sites when the name has no direct site.

Quiet and exempt occurrences are validated too. Physical bytes and compiler
spelling must agree; all declared sources are digest-verified before proof and
again before publication. An absent macro origin is normalized from the row
reader's -1 sentinel to the site reader's zero sentinel. Missing, duplicate or
contradictory required facts and stale sources refuse the full policy before
any finding publishes. All compiler modules require the complete capability set.

No compiler addition was needed. The producer is the prior namespace packet's
qualified binary, so its existing compiler source-cut boundary remains in force.
This does not qualify a fresh compiler built against changed shared C ABI inputs.

## Exact private evidence

Consumer SHA-256: `C927E585BA335AE5324C895B279F30C6F14760D06718B61287A0BA2BF1051C44`.

Producer SHA-256: `38715FE1837745B2DDB697337D4902B60FC1193B7855768F558E3F6A3974841B`.

READY: `build/identifier-style-work/IDENTIFIER-STYLE-READY01.json`, SHA-256
`6EEE179931FBCCC5E114690A030527AC0C245BBECDBCD0DC86B287957C6C034D`. It pins the real include closure, source graph, native images,
reference sources, scripts, fixtures, models and individual receipts.

The actual final image passes 20 independent configuration/kind
checks and 13 scope/interface cases, including constructor
parameters, properties, foreign interfaces, actual overrides, separate body and
prototype names, namespace reopenings and macro-generated declarations. Additional
gates cover target/transport, source encodings and dialects, CLI/config, option
propagation through workers, measured cold/warm cache and changed-policy isolation,
nonwriting fix/ignore, explicit no-semantic behavior, source freshness, malformed
contracts, real two-module atomicity and exact parent/neighbor output parity.
Installed strict source review covers 23 authored/overlaid BASIC
files; see its pinned summary for the exact diagnostics. Earlier failed attempts
are retained as history, not final acceptance.

Source review reports zero errors and two warnings: one 416-character policy help
string exceeds the configured 400-character line limit; the other flags the
single command-line validation diagnostic as debugging output. That diagnostic
explains an invalid explicit option and exits with status 2. It is not runtime
debug logging. Both advisories remain visible in the receipt.

The build guard detected an integration-owned `fb_linter_semantic_status.bi`
transition from 73D74615 to A8100A66. A small current leaf was frozen privately,
with exact hashes in INHERITED-INPUT-TRANSITION01.json. Shared source and the
sealed parent were not edited or resealed. That inherited status reporter is
excluded from the owned naming adoption delta; preserve the integrator's version.

## Adoption

`identifier-style-consumer.patch` replays against exact effective-parent
preimages and reproduces every owned postimage. The adoption manifest records
that replay. Compose the module, option/config/help/default hooks, explicit
analyzer dispatch, source retention and engine policy into current common source,
then regenerate the five registry outputs. Preserve peer changes rather than
copying historical whole main/catalog/reader files. No fbc patch is required.

The integration owner must qualify the actual combined source before promotion
or inventory disposition. Shared acceptance, installation and credit remain
pending; this private packet grants zero inventory credit. Reservation is
READY/released. No next target is reserved here.

<!-- end of UPSTREAM-IDENTIFIER-STYLE-HANDOFF.md -->
