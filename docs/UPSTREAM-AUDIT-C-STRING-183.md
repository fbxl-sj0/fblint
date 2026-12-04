# Checkpoint .183: LLVM C string semantic rules

## Result

The four applicable LLVM CStringChecker targets have a qualified private
FreeBASIC implementation:

| Upstream rule | fb-linter rule | FreeBASIC implementation |
| --- | --- | --- |
| `clang-analyzer-unix.cstring.NullArg` | `FBL-API-029` | Definite direct and path-constrained null arguments to exact bodyless C declarations |
| `clang-analyzer-unix.cstring.BadSizeArg` | `FBL-API-029` | `strncat` capacity anti-patterns and oversized fixed-destination `strlcpy` or `strlcat` ranges |
| `clang-analyzer-unix.cstring.NotNullTerminated` | `FBL-STR-023` | Function or subroutine addresses passed where a NUL-terminated string is required |
| `clang-analyzer-unix.cstring.UninitializedRead` | `FBL-MEM-004` | Exact first uninitialized byte read by raw C and BSD memory APIs |

This result is private qualification, not a shared release. The implementation
is in `src/fb_linter_c_string_rules.bi`; the normal `fb_linter.exe` was not
replaced. Shared include, dispatch, explanation and release surfaces remain
deferred while checkpoints `.185` and `.186` own overlapping common files.

No FreeBASIC compiler source or executable was changed. Schema 27 already
provides every required fact.

## Upstream evidence

The reference source and tests are pinned to LLVM commit
`35a10827d093d5890948c9ac362ac546464a67bc`.

| Private reference | SHA-256 |
| --- | --- |
| `upstream_CStringChecker.cpp` | `F32CF35563EE9189BFF8E6C3B46BE34BB392C3E94BA5B4D81D73047DDA7BE9D2` |
| `upstream_CStringSyntaxChecker.cpp` | `32FA3FD541581E32591039908B9FE6C238A21585E2EC52355F4EAA2ED9266B6C` |
| `upstream_string.c` | `9DD1D5A2FB46301B53D1E2E25F4EC69FBA628B11F2917D8D9EE2E85F65C78981` |
| `upstream_bstring.c` | `8FF8E74D9780201D041E679E10B6FD91572F2A1280A0B696019CD6B714133C0C` |
| `upstream_bstring_UninitRead.c` | `1B3B993C35F213C9662DD3AFC9DA0D1AEB712F20BC645ADDA54CA79AE0A2919F` |
| `upstream_string_notnullterm.c` | `70EF3F797E84EAFD3883E42325D69B2FF9D8D03CC322340477601AA01B86C457` |
| `upstream_cstring-syntax.c` | `46B72F127BB6E625605BA2000B07BD44D13C2886D0541257E5C7E9738AE8CD69` |
| `upstream_wstring.c` | `F2E26D4A77FCF3FEA34895F1777DFFAC32A261E056C0003100F278AAA863137E` |

The source review established these boundaries:

* `BadSizeArg` is a narrow syntax policy for `strncat`, `strlcpy` and
  `strlcat`. It is not a general buffer-bound checker.
* `NullArg` uses definite program state. An unconstrained pointer is not a null
  pointer merely because one execution could make it null.
* Zero-size exemptions are API and argument specific. Raw memory functions
  exempt a null pointer when the byte count is zero. Bounded string copy,
  concatenation and comparison still require valid pointer arguments. The
  `strnlen` source and the `strxfrm` destination follow their upstream special
  cases.
* `NotNullTerminated` covers function and label addresses upstream. FreeBASIC
  exposes procedure addresses but has no corresponding source-level computed
  label-address facility, so procedure addresses are the complete useful
  language mapping.
* `UninitializedRead` covers raw-memory source ranges. This implementation
  reports the exact first missing byte rather than only a range endpoint.

## Semantic identity and provenance

Calls are selected only when compiler facts prove all of the following:

1. The declaration is a bodyless C-linkage procedure.
2. Its external alias exactly matches a supported C API, including case.
3. Its ABI has the target-sized count and return types expected by that API.
4. The call is reachable in compiler statement control flow.
5. Original argument expressions and lowered argument nodes agree where both
   describe physical storage.
6. The diagnostic has a verified physical source range.

An uppercase alias, a source procedure body, or a declaration with the wrong
target ABI is deliberately ignored. The implementation does not infer an API
from a FreeBASIC procedure name.

Macro-generated calls report at the physical invocation and carry the stable
`Macro expansion at this invocation:` prefix. Calls in an included `.bi` file
report the included file path and physical location rather than the compiling
root.

## Null flow

The null analysis uses three states:

* definite null;
* definite non-null;
* unconstrained.

Equality and inequality guards refine the state on their true and false
control-flow edges. Joins preserve a definite null alternative without turning
an unconstrained parameter into a warning. Assignments, early exits, compiler
evaluation order and `IIf` arms are applied before a selected call is checked.

Immutable local pointer aliases are followed when the source has exactly one
initializing assignment and no later write, address escape or ByRef escape.
Mutable relational aliases are refused instead of guessed. The focused fixture
proves a null base copied through an immutable alias and an address base copied
through the same pattern.

## Fixed storage and byte initialization

The byte engine accepts bounded local fixed arrays and fixed strings only. It
uses compiler-provided element size, rank, bounds, selected subscripts,
initializer status and statement control flow. Array offsets use FreeBASIC's
row-major layout. The supported read roles are:

* source ranges for `memcpy`, `mempcpy` and `memmove`;
* both ranges for `memcmp` and `bcmp`;
* the first range for BSD `bcopy`.

Writes by `memcpy`, `mempcpy`, `memmove`, `memset`, `bzero` and `bcopy` update
the definite-byte state. A byte is definite after a branch join only when it
was written on every incoming path. An opaque escape makes the candidate
ineligible, because the external call may have initialized it.

`wmemcpy`, `wmempcpy`, `wmemmove` and `wmemcmp` counts are elements, not bytes.
The implementation multiplies by schema 27 target wchar width with checked
overflow. Qualification proves two-byte Win32 wchar storage and four-byte
Linux x86-64 wchar storage.

Safety limits bound expression depth, array rank, candidate storage, aggregate
byte-state allocation, work, findings and propagation queues. Conflicting
duplicate facts, an invalid wchar width, an out-of-range memory interval or an
unverified diagnostic origin causes an operational refusal. Findings are
staged and published only after the whole analysis succeeds.

## Bad sizes and procedure addresses

The syntax checker recognizes these upstream `strncat` mistakes:

* `SizeOf(destination)`;
* `SizeOf(source)`;
* `SizeOf(destination) - 1`;
* `SizeOf(destination) - strlen(destination)`.

`SizeOf(destination) - strlen(destination) - 1` is the quiet control.

For `strlcpy` and `strlcat`, literal or immutable single-initializer lengths
are compared with the remaining fixed destination capacity. Subarray offsets
are included. A mutable length is not treated as constant.

Procedure-address diagnostics use the compiler symbol identity and distinguish
source argument roles and zero-size exemptions. They do not scan source text
for `@name` spellings.

## Qualification

`test_c_string_semantics.ps1` is the durable controller. Its successful receipt
is `UPSTREAM-AUDIT-C-STRING-183-PRIVATE-QUALIFICATION.json`.

The final run passed 44 cases:

* 28 exact static sites;
* 7 exact path-sensitive null sites;
* 11 exact byte-initialization sites on Win32;
* the same 11 byte sites on Linux, including the target-specific wchar offset;
* 5 exact macro-invocation sites;
* 3 exact physical include-file sites;
* 11 portable probe sites on Windows gas, Windows gcc and Linux gcc;
* all six supported source encodings on Windows gas and Linux gcc, for 12
  encoding and target cases;
* isolated selection of each of the three fb-linter rule IDs;
* ignore, suppression and semantic-disabled controls;
* non-writing `--fix-dry-run` behavior;
* byte-identical CSV ordering with `--jobs 1` and `--jobs 4`;
* genuine full-model replay through the controlled compiler transport;
* missing, nonzero, legacy, malformed and empty transport refusals;
* unavailable capability, removed argument property, invalid wchar width,
  conflicting fixed bounds and truncated-model refusals.

The controller independently reads every native probe model with FBC's Python
schema-27 reader. It also asserts exact `A`, `K`, `H`, `PH`, `CE` and `EV`
record counts, exact source aliases, required capabilities, target pointer and
wchar widths, and the distinction between `Any` and initialized fixed storage.

Enabling `-semantic-model` produced byte-identical frontend output compared
with export disabled for:

| Target and backend | Pointer bytes | Wchar bytes | Independent rows |
| --- | ---: | ---: | ---: |
| Windows gas | 4 | 2 | 22,586 |
| Windows gcc | 4 | 2 | 22,606 |
| Linux x86-64 gcc | 8 | 4 | 22,650 |

The Win32 byte fixture added a fourth emission-parity model with 48,372 rows.
No declared C function was executed.

## Qualified artifacts

| Artifact | SHA-256 |
| --- | --- |
| Private candidate | `058DF5822F4492A9AAEB6F8A04D01C118762EE1AB9AA119D4AEA507F9757E26D` |
| C string module | `4147F9C1560479580D95EAD4B07FCA014AFB2923C21EFAD2B1A453095F4EC436` |
| Qualification controller | `8B8E6A0FA1994B0E38EF630D0A2C6DF24430AEA5A358C38A19802C638A135E06` |
| Qualification receipt | `529C363D3A444EC0AD3964AEE17536FBCDFF9841F31CADB79DD3731FDE1F15BE` |
| Compiler used for export | `4BCCE8096FB99F75AAEA6C9EF732DB50B70AB990ABB86E912F55533CF2FF5D19` |
| Untouched installed linter | `B43A6BAFE74F9B7A0FB3DD6980EDA152E6561E1AF61D36317DD49309DFE49F13` |

The receipt pins 23 dependencies, including the controller, private candidate,
compiler, independent reader, fixtures, module, private product generator,
upstream references and installed linter. Every case checks its source hashes
before and after linting.

## Remaining boundary

This checkpoint can move to shared integration after the workers owning the
common main, catalog, explanation, version and inventory surfaces release
them. Integration must rebuild a combined candidate and rerun this controller.
It must not replace the installed linter without an explicit installation
decision.

Mutable multi-symbol pointer relationships, dynamic arrays, heap regions and
general bounds or overlap checking remain outside these four upstream rules.
They belong to the existing pointer-flow, lifetime and raw-memory policy
families and were not weakened or duplicated here.

<!-- end of UPSTREAM-AUDIT-C-STRING-183.md -->
