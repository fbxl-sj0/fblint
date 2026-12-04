# Native magic comparison handoff: FBL-NUM-009

Private READY, 2026-10-30. Parent is PP-001 READY56E05DB2, followed by this
packet. Dedicated integration owns shared composition, combined qualification,
installation and official upstream credit. This worker takes no row credit.
The global goal remains active. The clang-tidy arbitrary-expression magic-number
scope remains open.

## Result and policy

Existing FBL-NUM-009 now covers meaningful FreeBASIC Ruff PLR2004/Pylint R2004
comparison policy. Original EX operands, parser literal identities, selected
built-in operations, exact C values and counted string inputs replace the old
integer-above-four policy. The diagnostic points to the original literal token.

By default, integer/floating -1, 0 and 1 and empty strings are allowed; byte and
wide string types are exempt. Consequently a direct comparison with 2, 3 or 4
now advises naming the value. No new rule ID or automatic rewrite is introduced.

Settings accept bounded JSON arrays:

- `--allow-magic-value-types`: replace exempt types; default `["str","bytes"]`.
  Native choices are int/integer, float, str/string, bytes and wstring. str
  covers both byte and wide strings. An empty array enables string review.
- `--allow-magic-values`: replace allowed numbers/strings; default
  `[-1,0,1,-1.0,0.0,1.0,""]`.
- `--extend-allow-magic-values`: append exemptions; default `[]`.

Configuration uses the same key names with the JSON array encoded as a quoted
configuration string. Command-line options, displayed settings and actual jobs
1/2/4 processing preserve these values. Lists are bounded at 16KiB and 256
combined values. Integer settings preserve exact native 128-bit domains.
Integer and floating settings are distinct. Single settings use native binary32
precision with a finite-range guard. String settings decode JSON escapes to
UTF-8 for byte comparison and normalized wide-unit comparison.

Two direct literal operands, named constants/enumerators, explicit casts,
computed arithmetic/call results, pointer comparisons, overloaded operators and
unevaluated contexts remain outside this policy. Native grouping and unary
plus/negation/Not use compiler values. Native Not and target float precision are
language adaptations; Python complex values, version guards and Python chained
comparison behavior do not transfer. The Python-specific `__main__` exemption
is not a FreeBASIC default.

## Compiler contract

Full models advertise `numeric-literal-closure` and close original numeric
parser events with:

```text
K symbol <global-namespace-id> number-literal-count:<module-id> <count>
```

Requested `literal-groups` full models additionally advertise
`literal-token-source-origins` and emit:

```text
K expression <literal-id> literal-token-source-kind source|argument|definition|unavailable
LOC expression <literal-id> literal-token-source <standard coordinate fields>
```

The native transport retains the original token class, physical argument versus
definition role and opened-revision coordinates. Decimal/radix numbers, quoted
strings, escaped prefixes, nested arguments and original adjacent tokens retain
their identities. A definition's include can close before use, so its byte
coordinates are captured while the compiler handle is open. There is no pathname
reopen or source-pattern inference. The managed coordinate table is module-local
in lifetime and bounded by the existing 65,536-payload limit; metadata-disabled
and unrelated extra-fact requests do not capture these receipts.

Named scalar macros remain named values. Written argument literals are reviewed;
a predicate body's literal is reported at its definition. Pasted/stringified or
otherwise generated tokens without an original literal remain outside this
scope. Closure joins all counted numeric and string input identities to source
receipts before publication. Older producers are refused for selected NUM-009;
matching version strings are insufficient. `--no-semantic` has no text fallback.

The inherited independent reader needs one capability-scoped bridge for this
new LOC role: its physical literal can belong to a different include occurrence
from the generated expression. Parser token identity, module, source kind and
macro supplier are checked. Ordinary LOC ownership remains unchanged. Preserve
the parent's UDT/128-bit and original-float reader prerequisites.

## Qualification

- 29 rule cases pass 166 diagnostic observations: GCC/Clang/LLVM,
  Win32/Win64/Linux exports, binary sidecars, UTF-16 source, configurable types
  and values, exact 64/128-bit integers, Single precision and Unicode16/32.
- Macro cases cover radix and nested arguments, escaped strings, grouped
  arguments, joined tokens, predicate definitions, named values and paste
  controls. Repeated predicate use produces one definition diagnostic.
- Three physical include/#Line sites, configuration-file use, genuine two-root
  jobs1/2/4 option forwarding and two unchanged neighboring NUM-029 sites pass.
- Twelve damaged fact families refuse atomically with zero findings. Thirteen
  further controls cover execution options, old-producer refusal, bad settings
  and selective extra-fact capture. Four generated-C/diagnostic equalities cover
  ordinary and real macro code with metadata off/on.
- Seven genuine models pass the independent reader with 81 pinned import
  inputs; four malformed source-role bridges are refused.
- Nineteen affected production BASIC files and twelve fixtures pass installed
  strict text/style lint with zero findings. The focused configuration executable
  prints MAGIC_OPTIONS_PASS. Export matrices do not claim target linking or
  target runtime execution.
- The consumer build reads 750 actual includes with zero drift and zero
  frontend/backend diagnostics. Six exact/whitespace-tolerant patch checks pass.

## Adoption

`build/magic-comparison-work/MAGIC-COMPARISON-ADOPTION01.json` records eleven
consumer/generated-document changes, six compiler units and one reader change
with exact preimages. Apply the parent chain first, then the consumer, compiler
and reader patches. Unchanged quoted-include ancestors in the private graph are
placement witnesses, not extra changes. The actual compiled graph and include
trace are part of READY. No shared production input or installed tool is changed
by this packet; integration must freshly build and qualify the combined source.

Producer SHA256: `30024726ECB87F5251C8319490151DA8A8B156E4BF1D5820621B3A7CBE240C5E`.

Consumer SHA256: `9E0056C1F20929EF3D8E692926ABD49CD0BD54A2863D68CBE1AABB992978B9A7`.

Upstream references are pinned at Ruff commit
`16bc1bc3654f5817fc468dba4ce1e68f0cef695a` in UPSTREAM-RUFF.json and upstream/.
See https://docs.astral.sh/ruff/rules/magic-value-comparison/ and
https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/magic-value-comparison.html.

<!-- end of UPSTREAM-MAGIC-COMPARISON-HANDOFF.md -->
