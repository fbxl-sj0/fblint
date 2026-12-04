<!--
    Project: fb-linter array bulk-copy review
    File: BULK-COPY-DYNAMIC-COVERAGE.md
    Purpose: Define the dynamic-array subset accepted by FBL-ARR-017.
    Responsibilities: Bounds, storage ownership, transfer limits and qualification state.
    This file intentionally does NOT promise a source rewrite or complete dynamic-array coverage.
-->

# FBL-ARR-017 dynamic-array coverage

Development ruleset `2026.12.294` first extended the explicit-only native
bulk-copy review to a limited dynamic-array case. Ruleset `.298` accepts a
sequence of fully known resizes when the final descriptor shape is established
before the copy loop. The check still emits advice only. It does not replace a
loop or promise that `memcpy` is appropriate for every copy.

## Accepted dynamic-array shape

The array must be a source-local, one-dimensional dynamic array of a supported
primitive element type. Every selected `ReDim` or `ReDim Preserve` for that
array must belong to the same procedure, precede the copy loop, and have
compiler-proven constant bounds outside conditional and loop bodies. The last
resize in source order supplies the current bounds. An unknown resize, an
`Erase`, a call or unstructured transfer before the final resize, an escaped
descriptor, or a different procedure owner keeps the array out of the warning.

The source and destination regions must each fit their own current bounds.
Element representation, byte count, source exposure, destination/source
identity, copy direction, auxiliary counters and loop body are checked by the
existing bulk-copy analysis. Multidimensional arrays, variable bounds,
conditional resizing, erased storage, and exposed aliases remain quiet. Managed
strings, lifecycle-bearing aggregates, floating-point elements, and unsupported
types are excluded from the raw-byte recommendation.

The rule retains its existing source-only and fixed-array support. Dynamic
bound facts come from the compiler-selected resize arguments and validated
array-descriptor ownership; no source-name or `ReDim` text matching is used.
Scratch for the added per-symbol shape map is included in the existing 256 MiB
admission limit, and all scans share the existing traversal budget.

## AI and editor behavior

`--explain FBL-ARR-017` describes the accepted scope and selection command.
JSONL findings retain the rule ID and source range. VS Code can present the
finding through its standard Diagnostics and inspection interfaces; there is
no Quick Fix or automatic rewrite.

Ruleset `.294` had a successful full-source FBC object compile. The `.298`
Linux candidate is `/home/jkfirth/fb-vscode-linter/.local/bin/fb_linter_298`,
built with FBC 1.20.5-2 and GCC 15.2.0. Its SHA-256 is
`C67DAB715F6AD049F6A77950460825D294512399D962D80A018D90218564B18C`. Its
version, 881 rule IDs and `FBL-ARR-017` explanation were checked. No focused
behavior fixture or whole-tree suite was run for the multiple-resize extension,
so the upstream `manual_memcpy` inventory row remains partial and receives no
new coverage credit.

<!-- end of BULK-COPY-DYNAMIC-COVERAGE.md -->
