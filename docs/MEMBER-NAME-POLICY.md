<!--
    Project: fb-linter
    File: MEMBER-NAME-POLICY.md
    Purpose: Document the explicitly selected TYPE/UNION member naming policy.
    Responsibilities: Applicability, native evidence, exceptions and safe usage.
    This file intentionally does NOT recommend automatic API renaming.
-->

# Original member naming policy

`FBL-NAME-017` adapts Ruff N815 to declared FreeBASIC data members. Select it
explicitly when the project wants to discourage mixedCase member names:

```powershell
& C:\fblint\fb_linter_easy_candidate.exe --no-config --require-semantic `
    --compiler C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-audit-member-names.exe `
    --select FBL-NAME-017 --honor-suppressions project.bas
```

Default strict, portable and style profiles do not enable this convention.
Advice and `--fix` do not rename anything. Public member spellings may be used
by consumers not visible to the linter, so a rename still requires an API review.

## Scope and predicate

Native instance fields, STATIC members and explicit CONST members of TYPE or
UNION declarations participate. Arrays, bitfields, procedure-pointer fields,
anonymous/promoted fields, nested aggregates and inherited declarations retain
their actual ownership. A base field is reviewed where declared, not repeated
for every derived type. Static prototypes and out-of-type definitions preserve
their independent accepted spellings. Enum elements, methods, properties,
nested type names, hidden descriptor/base/vtable storage, module variables and
procedure locals do not become data members by matching a source pattern.

The predicate matches the existing original module-name policy: ignore one
leading private underscore, require a lowercase initial ASCII letter, then
report any subsequent uppercase ASCII letter. `fieldCase` and `_fieldCase`
are mixedCase. `lower_case`, `UPPER_CASE`, `ProperCase`, `__fieldCase` and uncased
underscore/digit names stay quiet. The compiler's accepted 128-character
identifier prefix is authoritative; a discarded physical suffix is not a name.

Actual alias/export receipts and foreign owning types exempt ABI names. A STATIC
member prototype normally has native EXTERN storage until its definition; that
storage flag alone is not evidence of a translated external API. Existing exact
`--allowed-names` and initial-match POSIX extended `--allowed-name-patterns`
allowances apply, with CLI/config precedence and invalid-pattern refusal.

## Native evidence

Capability 106, `member-declaration-spellings`, records original field/constant
parser buffers and complete per-module counts. Static member names reuse
capability 102. Each new receipt contains the accepted statement, source
context, field/constant kind and original name, plus its existing LOC/MR origin.
It closes the measured gap where wholly generated fields have canonical
uppercase symbols and macro identities but no original declaration spelling.

The collector checks module ownership, native class, exact declaration binding
coverage, generated declaration origins and complete counts. Constant snapshots
have no storage owner, so their actual S namespace is used; promoted anonymous
fields use the final T owner. Original enum-element inputs distinguish enumerators
from explicitly declared constants, including constants with an enum type.

Quiet, allowed and foreign names still require fresh physical source and case
verification. Generated names use their actual macro invocation as an honest
anchor, not an invented editable field spelling. Multiple different generated
members can report at the same invocation. Missing or damaged selected evidence
refuses atomically, without partial naming findings. Reduced models advertise
the capability unavailable and emit no new spelling/count receipts.

## Qualification boundary

The checkpoint controllers compare exact sites, independent Windows/Linux
GCC/gas64 frontend models, full/off backend output and damaged-model refusal.
Linux frontend models are not native Linux execution. Qualification applies to
the pinned private candidate and producer; installed tools and the combined
shared worktree are not replaced or implicitly qualified.

All source work is in C:\fblint. One easy candidate is reused; bounded GUID
scratch is removed under resolved-path guards after each controller. No second
source tree or generated-code archive is required.

Upstream reference: [Ruff N815](https://docs.astral.sh/ruff/rules/mixed-case-variable-in-class-scope/).
Its implementation was read at Ruff commit
`874539b0b411239b07743a6bac2092e283227f02`. Python named-tuple/TypedDict exceptions
do not identify ordinary FreeBASIC records; actual foreign ABI ownership and
explicit allowances provide the applicable exemption.

<!-- end of MEMBER-NAME-POLICY.md -->
