# Original literal hazard policies

Project: fb-linter upstream audit

File: UPSTREAM-LITERAL-SECURITY-HANDOFF.md

Purpose: Hand off native Ruff S104/S108 predicates without conflating literal
patterns with selected socket binding or writable-file effects.
This packet does not install tools or change the inventory.

## Status and ownership

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Private work is in `build/literal-security-work`. The authoritative seal is
`LITERAL-SECURITY-READY02.json`; READY01 retains the original qualification
seal. Dedicated integration owns shared compiler,
reader/main/catalogue inputs, combined qualification, installed acceptance,
promotion and inventory credit. Current586 open remains310 deferred and276
partial. Earlier packets stay frozen; private controls do not close rows.

## Original predicates and distinct native claims

The checker, tests, settings and MIT license are retained at Ruff revision
`c4d0597b5c5b3e532fe8be7a129e307bef70147d`. `original-references.json` and
`original-settings-reference.json` pin exact URLs and SHA-256 hashes.

- Explicit-only FBL-SEC-035 adapts S104: an original decoded literal or implicit
  literal group equals exactly `0.0.0.0`. This is a possible wildcard-address
  hazard, not proof of an actual bind. IPv6 `::` is not added to this predicate.
- Explicit-only FBL-SEC-036 adapts S108: the decoded value starts with a configured
  temporary-directory prefix. Defaults are `/tmp`, `/var/tmp` and `/dev/shm`.
  Matching is case-sensitive and uses literal prefix semantics, including
  `/tmpish`; it does not invent a path-component boundary or normalize a path.
  This is not proof that any file is created, insecure or exploitable.

The existing FBL-SEC-006 selected socket-address initializer check and
FBL-SEC-003 selected writable-OPEN check remain separate and unchanged. They
use stronger sink context and retain their existing default activation. The
new possible-hazard IDs add no warning to an unselected strict/style run. No
taint propagation, dynamic value inference, API rewrite or fix-it is added.

FreeBASIC String and WString are native string values, not Python bytes literals.
Both are covered. Native concatenation provides the appropriate counterpart
to original literal fragments: implicit adjacent tokens form one value, while
explicit operators leave separate literal expressions. Thus an implicit
`"0.0.0.0" "suffix"` stays quiet and `"/t" "mp/file"` warns once at its first
token; explicit folding cannot manufacture a literal-group claim. Named Const
references do not create duplicate literal findings. Macro-derived literals
use verified invocation sites, not replacement-text columns.

The full decoded value retains embedded NUL. This is a source-literal policy,
not the zero-terminated interpretation of a later C API call. Wide surrogate
pairs are decoded to UTF-8; invalid scalar units remain opaque rather than
being dropped. Mixed-width adjacency with no constant result can establish
ASCII prefixes from its original components, but does not guess non-ASCII
locale-dependent widening. There is no native Python `tempfile` module to
whitelist. A source namespace/function named `tempfile.NamedTemporaryFile`
proves no safe-creation contract and is deliberately not exempted.

## Configuration

`--literal-temp-prefix <text>` replaces defaults on its first occurrence and
can be repeated to add more replacement prefixes. `--literal-temp-prefix-extend
<text>` adds extension prefixes and is also repeatable. A first CLI occurrence
overrides that configuration field independently; extension and replacement
order does not discard the other field.

Configuration arrays are `literal-temp-prefixes` and
`literal-temp-prefixes-extend`. An explicit empty replacement array disables
the defaults. An empty string prefix matches every literal, just as upstream's
starts-with predicate does. Commas and backslashes remain prefix data, not
list delimiters. UTF-8 byte and wide literal prefixes have real native controls.
The existing configuration-file string grammar remains unchanged.

Prefixes must be valid UTF-8 without NUL, with a65536-byte list budget including
internal separators. Native options store separate NUL-delimited replacement
and extension lists because filenames can contain ordinary list punctuation.
The effective-settings display JSON-escapes these separators and controls.
No live filesystem check or target-specific default directory is guessed.

## Implementation and frozen prerequisites

The new `fb_linter_literal_security.bi` reuses native parsed-string input and
lexeme validation, fresh physical/macro sites, and the frozen implicit-literal
packet's counted adjacency index and original-expression coverage preflight.
Group parents are explicit compiler edges, not nearby IDs or quote scans;
root lookup uses bounded path compression. Full C expression values supply
decoded bytes/units. All groups, values and source revisions validate before
publication. Missing evidence, cycles/multiple parents, reduced exports, stale
sources and resource exhaustion refuse atomically.

There was no compiler edit or rebuild. Main matrix/contract/prefix controls use
the frozen adjacency compiler `232C257F8EB87BF3DF8F70DA7EAA49FDB085F9AB64813B07C093ED928060CCBB`
at `build/raw-regex-work/fbc-literal-adjacency.exe`, already qualified by the
RUF039/ISC001/ISC002 packets. Their existing capability126,
`string-literal-adjacency-inputs`, is required; public B73 correctly refuses.
The two borrowed provider modules remain unchanged and pinned in build inputs.

The positive sink fixture also reproduced the documented non-expression member
receiver defect in232C. Its failed freeze01 receipt is retained. The already
qualified initializer-closure compiler
`09ECBC2565E9544FCAE3D37CE87D7032921C723F4CB55FFC10474A5D1417B045`
contains that receiver fix and is used for actual old/new sink compatibility.
It is reused in place, not copied, rebuilt or installed. It carries capability127
too, but these new predicates do not need that capability. Integration should
retain the initializer packet's receiver correction when merging prerequisites.

The adoption patch supplies only the new policy, two IDs/count, semantic-request
gate, dispatcher, options, CLI/configuration/help and explanations. Its private
main/catalogue/contracts copies are build staging, not whole-file replacements.
The catalogue is698 unique IDs:696 shared preimage IDs plus these two, not a
comparison against the older installed .242 catalogue. Replace the new module's
absolute private-provider include with the canonical relative include after
adopting the already qualified implicit-literal packet.

## Focused evidence and honest limits

- `LITERAL-SECURITY-BUILD01.json`: one warning-clean private linter build,
  zero frontend drift and487 BASIC pins. No repeated compiler build was needed.
- `LITERAL-SECURITY-QA02.json`:36 controls/20 independently accepted model
  contexts. Ten exact main sites agree across Linux/Win32/Win64, text/binary
  and jobs1/4. Includes, physical #LINE, five BOM encodings, escapes, NUL,
  implicit versus explicit groups, mixed-width values, inactive source,
  suppression/selection, live invocation and actual nonwriting fix mode pass.
  Eleven prefix configuration controls cover defaults, replacement, extension,
  repeated CLI flags, empty arrays/strings and config/CLI precedence.
  QA01 stopped on one incorrect golden column,28 instead of29. The completion
  controller independently counts it from the retained source, pins the exact
  in-memory adaptation and reuses24 already accepted unchanged-image controls.
  It runs the corrected case and all previously unrun configuration controls;
  the failed receipt and original controller remain untouched.
- `LITERAL-SECURITY-CONTRACTS01.json`:15 controls, including14 atomic refusals.
  Missing capabilities, tokens, counts, lexemes, decoded values and stripped
  adjacency groups/count reset cannot produce a partial success. Bindings-only,
  expressions-only, public B73 and stale sources refuse with zero findings.
- `LITERAL-SECURITY-BOUNDARIES01.json`: five Unicode-byte/wide, comma,
  backslash and512-token mixed-group controls. The3,826,926-byte stress model
  gives one exact finding within the unchanged budget. Its22.357-second total
  includes compilation, independent validation and lint under concurrent work;
  this is bounded acceptance evidence, not a comparative benchmark.
- `LITERAL-SECURITY-PARALLEL02.json`: actual two-root live compiler jobs1/4
  agree on ordered findings and accept both models with a nondefault prefix.
  The first receipt only omitted `--show-semantic` from the controller, so its
  output lacked the requested counters; product behavior did not fail.
- `LITERAL-SECURITY-FREEZE03.json`: retained replay, exact three-finding old
  sink parity and five combined old/new findings,698-ID uniqueness/header/order,
  explanations, source lint, adoption dry-run and artifact accounting pass.
  The three core authored BASIC files are quiet. All eight linted BASIC files
  have0 errors/2 warnings/0 info: FBL004 at Unicode fixture7:9 intentionally
  reviews encoding, and FBL002 at stress fixture7:1 intentionally reviews its
  2061-character line. These exact advisories are retained, not suppressed or
  described as a product failure. Freeze02 preserves the initial overly strict
  zero-warning expectation. Its retained valid model is reused in freeze03.

All63 original focused controls pass, including expected refusals. Three further
controls in `LITERAL-SECURITY-CURRENT01.json` pass against the owner's newly
installed .244 pair: linter30B217D3 and compiler4B11C854. Installed and private
images produce identical three-finding legacy sink results. The current
compiler supplies the receiver correction, but still lacks capability126;
selecting the two new rules correctly refuses that incomplete prerequisite
with zero findings. This expected refusal is not a zero-operational-error lint.
READY02 updates metadata and pins these three checks, for66 total controls;
it does not replace or rerun the original qualification. The owner's four
unrelated closures reduced the official count from590 to586. S104/S108 remain
partial until combined and installed acceptance.

No public tools or shared build inputs were changed by this worker. The owner's
installation is recorded separately, not claimed as this packet's promotion.
Windows-hosted target exports are not native Linux
execution, whole-tree qualification or installed acceptance. No unrelated broad
suite ran. One private linter slot is retained, with no private compiler copy,
object files or generated C/ASM. A failed observer's1.8 KB emitted C was removed;
the source fixture and error receipt reproduce it.

End of UPSTREAM-LITERAL-SECURITY-HANDOFF.md.
