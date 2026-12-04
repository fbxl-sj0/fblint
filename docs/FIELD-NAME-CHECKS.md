<!--
    Project: fb-linter upstream audit
    File: FIELD-NAME-CHECKS.md
    Purpose: Describe complete compiler-owned TYPE field-name advice.
    Responsibilities: Words, membership, interface safety and failure boundaries.
    This file intentionally does NOT prescribe renaming or layout changes.
-->
# TYPE field-name repetitions

FBL-DECL-026 is style or explicit-selection advice. Individual fields may
repeat their TYPE name as a whole-word prefix or suffix. Independently, a
complete group may share an unnecessary prefix or suffix. The individual
finding belongs to the field declaration; group advice belongs to the TYPE.
Recognition of a TYPE or field alone does not prove either claim.

## Complete groups and real spelling

Finalized compiler `declared-field-count` receipts must match the actual
source FIELD owners. Explicit `field-array-rank` receipts distinguish scalars
from absent array data. Inherited fields, static variables, methods, hidden
base storage and dynamic-array descriptors do not inflate source membership.
Multi-name declarations, callbacks, fixed/dynamic arrays, fixed strings,
bitfields and promoted anonymous members are supported. Named UNION groups
and foreign ABI interfaces are not reviewed by this TYPE policy.

Fresh FILE revisions and B/LOC bindings supply original declaration words
and physical UTF-16 sites. Normalized uppercase symbol names cannot recover
case boundaries. Includes, nested/procedure-local types, continuations and
logical `#Line` remaps remain attached to their real source files.

Comparisons are case-insensitive. Underscore field spelling retains its words;
native CamelCase fields are adapted to underscore words. TYPE normalization
follows upstream's separate-capital conversion, including acronym letters.
Numeric endings remain attached: `Value1` and `Value2` do not invent a shared
`Value` word. A field repeating its TYPE at both ends receives one combined
diagnostic. Common affixes use complete words and prefer a prefix when both
ends match. There is no namespace-style allowed-prefix setting for this rule.

The policy adapts Clippy's
[item-name checks](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/item_name_repetitions.rs)
and [string helpers](https://github.com/rust-lang/rust-clippy/blob/master/clippy_utils/src/str_utils.rs)
to FreeBASIC grammar and identity. CamelCase adaptation is intentional, not
a claim about Rust field spelling.

## Independent exemptions and settings

All-scalar-Boolean groups exempt common-affix advice only. Individual fields
can still repeat their TYPE name. Boolean pointers and arrays are not scalar
Boolean exemptions. A generated or exported member suppresses common group
advice without exempting independently written private fields. Generated TYPE
groups are excluded entirely.

`struct-field-name-threshold` defaults to `3`; CLI spelling is
`--struct-field-name-threshold`. Values range from 0 through 1,000,000.
Zero includes one-field groups; it does not disable the rule. Group advice
still requires more than one field.

`avoid-breaking-exported-api` defaults to `true` and now applies to both enum
and field naming. `--no-avoid-breaking-exported-api` enables interface review;
`--avoid-breaking-exported-api` restores protection. Actual public/protected
ancestor chains establish interface exposure. Private nested owners and real
procedure/scope ownership establish non-exported declarations. Writing
`Private Type` at module scope does not make its public fields private in
FreeBASIC; use real member visibility or opt into interface review.

Both settings work in `[fblint]` configuration and `--show-settings`. CLI
values override configuration. There is no automatic rename or ABI change.

## Evidence failures and verification

Membership is validated even below the threshold, preventing falsified small
counts from hiding larger groups. Required inconsistent/missing evidence,
stale files and cyclic ancestry fail analysis before this family publishes
findings. An older producer without these optional properties stays quiet for
implicit style analysis, but explicit selection or required semantics fails.
Work is bounded; source verification shares the 4,096-file/64 MiB limits.

`test_field_names.ps1` checks independent sites and affix messages, renaming,
thresholds, public/protected/private controls, generated names, six encodings,
four dialects, Windows/Linux models, configuration, suppression and damaged
genuine exports. Exact qualification belongs to the installation receipt.
Windows execution and cross-target frontend checks are distinct; no native
Linux execution is claimed. Optional compiler properties retain schema 27
and byte-identical ordinary output.

<!-- end of FIELD-NAME-CHECKS.md -->
