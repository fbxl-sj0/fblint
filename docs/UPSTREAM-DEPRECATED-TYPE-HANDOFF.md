# Nominal type deprecation through typedefs

Private READY, 2026-11-06. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`. Dedicated integration owns shared
adoption, official inventory disposition, combined acceptance and installation.

## Distinct semantic policy

Proposed explicit analyzer rule `FBL-API-053` covers Pylint W4904,
`deprecated-class`, and its old W1512 ID for FreeBASIC nominal UDT references.
The existing API-030 policy intentionally forbids selected type spellings and
keeps typedefs independent. Deprecation of a nominal type follows the compiler's
actual typedef destination instead: a friendly alias cannot hide that identity.
Both policies keep their existing owners and can be selected independently.

Example:

```
--select FBL-API-053 --deprecated-types "Legacy.Record|Retired contract|Modern.Record"
```

```toml
[fblint]
deprecated-types = "Legacy.Record|Retired contract|Modern.Record"
```

Entries use `qualified.UDT|reason|replacement`, separated by semicolons. Reason
and replacement are optional advice. The registry determines which types are
deprecated for the project's library version; the linter does not infer an SDK
version or deprecation from spelling. Selectors name nominal UDT declarations.
A visible typedef or enum is rejected as a target; undeclared project types are
allowed because a common registry can cover other compilation roots. Empty
configuration and the existing semicolon-only empty-list convention disable
the policy. CLI settings override configuration. The existing 128-entry,
16384-byte and 1024-byte qualified-name bounds apply.

Uses of accepted aliases, chained aliases and pointer aliases resolve to the
configured UDT. Unrelated same-layout records, derived records and containing
records retain independent identities. An inheritance clause or member
declaration that actually names the deprecated type still reports. Enums,
primitive aliases and callback signatures are distinct; returning a deprecated
UDT does not make a callback typedef an alias of that UDT.

Only compiler-bound written references, including macro references, supply
findings. Declarations of the nominal type itself, comments and strings are not
references. This is source API deprecation review, not value taint through every
expression with that result type. No replacement is claimed equivalent and no
automatic rewrite is supplied.

## Native proof and resources

No new compiler patch is required. The producer retains each typedef's own
canonical identity and its actual subtype. Independent S/T observations must
agree on the nominal destination. The counted selected-type-alias inventory,
its K/H observations and original declaration sites must be complete. Missing
snapshots, contradictory destinations and incomplete closure refuse API-053
publication. Physical binding locations and macro origins are validated against
fresh source bytes before publication.

Resolution is bounded and does not walk UDT fields, compare layouts or follow
base classes. Symbol indexes and retained finding text have an explicit scratch
budget; message lengths also consume traversal work. State belongs to one
accepted root and no identity survives the next model.

## Composition and adoption

Work root: `C:/fblint/build/deprecated-type-work`.
Parent: the sealed API-051/API-052 combined packet at
`build/deprecated-argument-work/DEPRECATED-ARGUMENT-READY01.json`.
The private producer is reused unchanged. The updated consumer has 823 actual
includes, compiler warnings, `-O 0`, `-exx`, `-mt`, and zero build input drift.

During this work the canonical source gained API-051/API-052 and the associated
written-Overload observation. This worker did not edit
those shared build inputs. The current delta and shared-source patches therefore
both contain ten adoption files for API-053. Exact preimages/postimages and
scratch application checks are in `DEPRECATED-TYPE-ADOPTION01.json`; preserve
peer changes and rebase by its hashes if those inputs change.

Use `DEPRECATED-TYPE-READY01.json` as the completion gate. It pins
the tool pair, source closure, postimages, patches and applicable receipts.
Installed tools, official W4904/W1512 dispositions and inventory credit are
unchanged by this worker. Source staging is not combined or installed acceptance.

## Focused evidence

The first probe contains seven exact deprecated references, while API-030 keeps
its three direct-spelling findings. Five target/format/source configurations
produce 90 exact findings across aliases, pointer aliases, inheritance clauses,
fields, formals, result declarations, casts, sizing and construction. Win32 and
Linux64 entries are frontend model analysis, not target application execution.

Further receipts cover macro/include sites, namespace imports, physical
remapping, suppression, nominal identity exclusions, malformed alias evidence,
source freshness, configuration, cache invalidation, worker parity and unchanged
API-030/API-051/API-052 behavior. Eight scope checks, twenty refusal/control
checks, seventeen configuration checks, five cache checks and three project
workflow checks pass. Three exact parent comparisons preserve API-030's three
spelling-based findings, API-051's two findings and API-052's thirteen findings.
The same-layout identity comparison and enum-target refusal also pass. Nine
production BASIC files and thirteen fixtures lint with zero findings. Two
scratch patch applications reproduce the postimages, and seven shared-source
preimages match the parent without removing unrelated integration changes.

## Upstream reference

Pylint v3.3.8 `pylint/checkers/deprecated.py` is pinned through the parent packet.
Its deprecated-class registry identifies classes in modules. This analogue uses
compiler-owned FreeBASIC UDT identities and makes no Python import assumption.

[Pylint W4904 documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/deprecated-class.html)
and [reference implementation](https://github.com/pylint-dev/pylint/blob/v3.3.8/pylint/checkers/deprecated.py).

<!-- end of UPSTREAM-DEPRECATED-TYPE-HANDOFF.md -->
