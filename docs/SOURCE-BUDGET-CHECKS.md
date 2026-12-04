<!--
    Project: fb-linter physical source checks
    File: SOURCE-BUDGET-CHECKS.md
    Purpose: Define physical source-unit budgets and their native interpretation.
    Responsibilities: Line counts, source boundaries, selection and suppression.
    This file intentionally does NOT measure executable statements or AST size.
-->
# Physical source budgets

FBL-DESIGN-003 reports a supplied `.bas` or `.bi` unit whose physical source
line count exceeds `--max-module-lines`. The default is 1,000; zero disables
the policy. It is enabled by explicit rule selection or the `style` profile.
Blank lines, comments, inactive preprocessor text and invalid BASIC text
still occupy physical lines. A final unterminated line counts once. A final
CR, LF or CRLF terminator does not invent another empty line.

Byte sources, UTF-8 with/without BOM and BOM-declared UTF-16/32 in both byte
orders use their own physical cache view. Encoded zero bytes are not newlines.
Mixed endings do not change the count. Empty and BOM-only files have zero
lines. Runtime string escapes and `#line` logical coordinates do not alter
the physical source unit. Finding text contains the actual count and budget;
its location is physical line one, column one, so suppression consumption has
a real source site rather than a synthetic file-level zero.

Only files supplied to the linter count as separate units. Expanding an
`#include` does not add its header to the root unit's count. Supplying that
header separately checks it independently. Default style review excludes
external include bindings. Explicit selection checks all supplied native
units, including external-looking paths. Configuration discovery, CLI
precedence, ignores and normal suppression controls still apply.

The source reader validates retained cache ranges, wide decoding and the
existing 64 MiB / 250,000-line limits before publishing a module finding.
Malformed or over-limit selected views fail analysis, rather than publishing
a plausible count from an incomplete byte approximation. No compiler AST,
sidecar change, source split or automatic repair is involved.

## Upstream interpretation

Pylint C0302 also counts physical source lines, including comments and blanks.
Its token stream's final synthetic end marker is removed before comparison
with the module budget. The previous inventory rationale incorrectly treated
native physical counting as only a proxy because comments and blanks count.
The useful policy is complete here; `.bas` / `.bi` source units and real native
terminators are the language adaptation. Python module/token objects are not
emulated. See the [Pylint format checker](https://github.com/pylint-dev/pylint/blob/main/pylint/checkers/format.py).

## Verification

test_source_budgets.ps1 passes 123 cases across all six encodings and CR/LF/CRLF thresholds,
actual counts, inactive/blank lines, an unterminated last line, real suppression
consumption and ignored/disabled/default policies. It also covers supplied
headers versus expanded roots, external-looking paths, configuration and CLI
contracts, invalid views, dense sources and unchanged fix/dry-run bytes.
Six native compiler frontend controls independently accept the encoding cases.
Installed image and broader regression evidence are recorded separately in
the audit receipt. Native Linux execution and a fresh full aggregate pass
are not claimed by these focused tests.

<!-- end of SOURCE-BUDGET-CHECKS.md -->
