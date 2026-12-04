<!--
    Project: fb-linter upstream audit
    File: NAME-REPETITION-CHECKS.md
    Purpose: Describe the compiler-backed namespace-item naming policy.
    Responsibilities: Evidence, options, exclusions and verification boundaries.
    This file intentionally does NOT prescribe automatic public API renames.
-->
# Namespace item-name repetitions

FBL-NAME-010 reviews a public direct item whose name repeats its containing
public namespace. It is enabled by the style profile or explicit selection.
Strict and portable profiles do not enable this API-design advice by default.
There is no automatic rename.

For example, `Widget.WidgetOpen` repeats a complete namespace word, while
`Mail.Mailbox` does not. Prefix matches require a word boundary in the original
declaration spelling, not a substring of an uppercased symbol name. Suffix
matches allow configured conversion-style names such as `IntoWidget`.

## Evidence and declaration scope

The compiler's canonical T/H identities establish the owner, visibility and
declaration kind. B declarations and their verified physical LOC ranges supply
the original spelling. Current FILE digests must agree with freshly read source
bytes before a diagnostic can be published.

Public routines, ordinary namespace variables and arrays, constants, named
types and unions, aliases, enums and nested namespaces are reviewed. Private
declarations, procedure locals, type members, actual enum elements and foreign
ABI imports are not direct public namespace items. Compiler-confirmed generated
declarations or generated containing namespaces are excluded. Literal text and
inactive code are not declarations.

Prototype/body pairs and reopened namespaces use canonical identities, so they
do not manufacture duplicate findings. Includes and `#Line` retain their real
physical file and UTF-16 display columns. Decoded spelling is not guessed from
logical filenames or normalized compiler names.

## Options

- `allow-exact-name-repetitions` defaults to `true`. The command-line switches
  are `--allow-exact-name-repetitions` and `--no-allow-exact-name-repetitions`.
- `allowed-name-prefixes` defaults to
  `to;as;into;from;try_into;try_from`. Supply a semicolon-separated identifier
  list with `--allowed-name-prefixes`. A list containing only `;` removes all
  these exceptions. Individual names are bounded to 128 characters and the
  complete list to 16,384 characters.

Both settings are accepted in `[fblint]` configuration and shown by
`--show-settings`. Explicit command-line settings override configuration.
Existing capitals preserve word boundaries; entirely lowercase snake spelling
is converted to word spelling before comparison. FreeBASIC identity comparisons
remain case-insensitive.

## Failure and resource behavior

The family shares a bounded work budget, at most 4,096 verified source files and
64 MiB of source bytes. Findings are staged until the whole family succeeds.
Missing ranges, stale revisions, unsupported spelling or cyclic ownership do
not publish a partially checked family. Explicit selection or required semantic
analysis fails when the needed compiler evidence is unavailable. Optional style
advice remains quiet when a compiler model cannot be obtained.

The policy adapts Clippy's
[module_name_repetitions implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/item_name_repetitions.rs)
to actual FreeBASIC declarations. Enum-group and field-group repetitions are
separate policies; this implementation does not claim to complete them.

The focused runner is `test_name_repetitions.ps1`. It covers public kinds,
independent physical markers, includes, logical-line mapping, Unicode columns,
reopenings, renamed declarations, six encodings, three namespace-capable
dialects, Windows/Linux models, suppression, configuration and damaged genuine
compiler exports. Native execution is checked on Windows; Linux and Win32
product checks are frontend-only. Installation receipts record the passing
case counts and exact executable/source hashes.

<!-- end of NAME-REPETITION-CHECKS.md -->
