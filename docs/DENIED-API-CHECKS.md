<!--
    Project: fb-linter configured API policies
    File: DENIED-API-CHECKS.md
    Purpose: Describe selected-use checks, policy syntax and evidence boundaries.
    Responsibilities: Configuration, compiler requirements and tested behavior.
    This file intentionally does NOT promise automatic API replacement.
-->
# Configured API policies

Ruleset 2026.10.065 adds FBL-API-021 for fields and FBL-API-022 for procedures.
They are enabled by the style profile or explicit selection. With empty lists
they add no API policy. Strict and portable defaults do not enable them.

```toml
[tool.fblint]
disallowed-fields = "Device.Packet.Raw|Use the accessor.|Device.Packet.Value"
disallowed-methods = "Device.LegacyRead;Device.Packet.Constructor"
```

The corresponding command-line options are `--disallowed-fields` and
`--disallowed-methods`. Command-line values replace configuration-file values.
An empty value, or a literal `;`, clears the list.

Each semicolon-separated entry has this form:

```text
Qualified.Path|optional reason|optional replacement|optional allow-invalid
```

Paths are case-insensitive FreeBASIC identifier components separated by dots.
Reasons and replacement text retain their case. A replacement is review advice,
not an edit. Empty entries, duplicate paths, controls, invalid components and
unknown fourth fields are rejected. Each list allows 128 entries, 16,384
characters in total, and at most 1,024 characters per path.

By default a configured path must be declared in the accepted translation unit.
Use `allow-invalid` when a shared policy deliberately names an API absent from
some roots. This is per-root validation, not whole-project symbol lookup.

## What proves a use

Fields require the actual compiler-selected field identity and complete canonical
owner chain. Reads, writes, field addresses, arrays, WITH, inherited fields and
type aliases are covered. A same-named local or unrelated type is not a match.

Procedures use actual resolved identities, including selected overloads, methods,
property accessors and procedure addresses. All overloads with the same qualified
name form one policy family. An indirect call through a procedure pointer does
not establish its runtime target. A declaration alone is not a use.

Source-requested constructors use the compiler's selected implicit call and its
physical coordinate receipt. `TypeName.Constructor` is the configuration path;
the reported anchor is the written construction range, not an invented callee
token. Cleanup destructors are not treated as source-requested API calls.
Operator punctuation cannot be configured as an identifier component.

Nested macro-generated references and constructions retain their selected symbol
identities. Reports use the nearest verified physical macro invocation name.
Repeated uses at one invocation are deduplicated. They are not editable callee
locations. A physical reference in a macro argument retains its physical site.

## Compiler and source requirements

The standalone schema-27 compiler adds optional `macro-reference-origins` and
`implicit-call-coordinates` capabilities. Full models retain generated reference
and construction MR receipts and per-I coordinate/origin K facts. Compact models
do not claim these full-source capabilities. Existing schema-27 clients and I
columns remain supported.

All source revisions are checked before publishing the staged API family.
Missing capabilities, ownership, required locations, malformed receipts, changed
files or work-limit exhaustion cause an analysis failure without partial API
findings. Input is bounded to 4,096 source files and 64 MiB, with a separate
8,000,000-unit work budget. These are consumer limits, not language limits.
Suppressions are read from the physical source, including encoded includes.

## Regression evidence

`test_denied_api.ps1` has 28 core and 27 boundary cases. Expected sites are marked
independently in the fixtures. Coverage includes Linux and Windows models,
six source encodings, renaming, inheritance, aliases, overloads, addresses,
construction, nested macros, inactive code, suppression, configuration precedence
and bounds, unavailable transport and damaged genuine compiler exports.

The producer's complete contract gate has 110 methods and four Windows platform
skips, with GCC, GAS64 and LLVM checks. The existing .064 linter accepts the
new model, and ordinary emitted C matches the previous compiler byte-for-byte
when both use the same output path. Linux and Win32 linter builds are frontend
checks, not native execution. The installation receipt records the affected
regression gate separately from the older full baseline.

The upstream policies are
[Clippy disallowed_fields](https://rust-lang.github.io/rust-clippy/stable/index.html#disallowed_fields)
and [disallowed_methods](https://rust-lang.github.io/rust-clippy/stable/index.html#disallowed_methods).
Their Rust-specific expression forms are not fabricated in FreeBASIC.

<!-- end of DENIED-API-CHECKS.md -->
