<!--
    Project: fb-linter upstream audit
    File: ENUM-NAME-CHECKS.md
    Purpose: Describe compiler-grouped enum-name repetition advice.
    Responsibilities: Membership, words, public APIs, settings and evidence limits.
    This file intentionally does NOT prescribe renumbering or automatic API edits.
-->
# Enum member-name repetitions

FBL-ENUM-006 is style or explicit-selection advice. It reviews members that
repeat their enum's name and complete groups sharing a whole-word prefix or
suffix. A group-level diagnostic belongs to the real enum declaration; an
individual-name diagnostic belongs to its real member declaration.

Recognition of an enum type is not proof of either naming claim. The accepted
compiler T/U facts establish the enum's identity, actual members and declared
element count. Both the member's enum subtype and its enum owner must agree.
An ordinary Const alias or imported name is not an additional member. A missing
retained member count does not prove that a group is below the threshold.

## Words and declaration sites

Fresh FILE digests and compiler-bound B/LOC name ranges preserve original
source spelling. Normalized uppercase T names alone cannot prove word
boundaries. Existing capitals are retained; all-lowercase snake spelling is
converted to word spelling. FreeBASIC comparisons remain case-insensitive.

The common-affix comparison uses complete words, not arbitrary character
substrings. Trailing numeric names such as `Payload1` and `Payload2` do not
invent a common `Payload` word. Individual enum-name prefixes retain the
upstream boundary controls for numeric continuations. Prefix and suffix
repetition at the same member is combined into one review diagnostic.

The implementation adapts Clippy's
[enum_variant_names implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/item_name_repetitions.rs)
and its
[word-boundary helpers](https://github.com/rust-lang/rust-clippy/blob/master/clippy_utils/src/str_utils.rs)
to ASCII FreeBASIC identifiers and case-insensitive identity. Rust payload
variants are not fabricated as FreeBASIC enumerators.

Private enums, private nested enums and actual procedure-local groups are
eligible. Public visibility alone does not make a procedure local an exported
interface. Anonymous enums, foreign ABI groups and generated groups or names
are excluded. Includes and logical-line remapping retain physical filenames
and UTF-16 display columns. A shared affix across unrelated small groups is not
a complete group finding.

## Settings

- `enum-variant-name-threshold` defaults to `3`. The command-line spelling is
  `--enum-variant-name-threshold`. Values are bounded to 0 through 1,000,000 by
  the existing option parser. Zero reviews even a one-member group; it does
  not disable the rule.
- `avoid-breaking-exported-api` defaults to `true`. Use
  `--no-avoid-breaking-exported-api` to review public enum interfaces, or
  `--avoid-breaking-exported-api` to preserve them. This setting currently
  applies to both this enum policy and FBL-DECL-026 field naming.

Both settings work in `[fblint]` configuration and `--show-settings`; explicit
CLI settings override configuration. Namespace conversion-prefix exceptions
belong to FBL-NAME-010 and are not enum-name exceptions.

## Failure, bounds and verification

Source verification uses the shared 4,096-file and 64 MiB bounds. Canonical
ownership, name extraction and comparison share a bounded work budget. Findings
are staged until complete membership and physical evidence succeed. Stale
sources, missing names/layout, inconsistent member counts or cyclic ancestry
fail analysis without publishing a partially checked family. Optional style
analysis stays quiet when no compiler model is available; explicit selection
or required semantic analysis fails clearly.

There is no renumbering, value change or automatic name repair. The focused
runner is `test_enum_names.ps1`; it checks independent sites and independently
annotated affix messages. It covers includes, aliases, private/public/local
groups, thresholds, renaming, six encodings, all dialects, selected Windows/Linux
models, suppression, configuration and damaged genuine exports. Exact passing
counts and source/executable hashes belong to the installation receipt.
Windows native execution and cross-target frontend checks are distinct; there
is no native Linux execution claim.

<!-- end of ENUM-NAME-CHECKS.md -->
