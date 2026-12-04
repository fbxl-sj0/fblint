# Unsafe function reference policies

The medium worker's private packet implements clang-tidy
`bugprone-unsafe-functions` and its `cert-msc24-c`/`cert-msc33-c` aliases as
proposed explicit-only lint FBL-API-050. All 69 original entries and the
default/additional/custom selection paths have native evidence. It examines
resolved references, including function addresses, methods and selected
operators. No shared implementation input or installed tool was changed.

Work: `C:/fblint/build/unsafe-functions-work`.

## Qualified identities and adoption

| Item | SHA-256 |
| --- | --- |
| Private consumer `fb_linter.exe` | `61D423181366C6632061D8FCDB3F62688FAF06D412935C26BB70924E975DEFCE` |
| Reused installed semantic producer | `414057217B5F1785CEDC5CD40CBBDBDF3216ECF46F13D6427275CCCDC15B9FC3` |
| `unsafe-functions-adoption.patch` | `8816B90AEF06CC2377E32BC59D57F674392BBB67DC327DC4063368BFA52E7A8E` |

The patch adds three focused modules and changes the option fields/defaults,
CLI/configuration/effective-settings hooks, explanation, include, contract
retention, catalogue, explicit-selection policy, dispatch, generated check
catalogue and RULES documentation. It passes current nonmutating applicability
checks. It does not adopt the rest of the private graph. Dedicated integration
owns reconciliation with pending workers, combined tests, installation and
official inventory credit.

The frozen baseline was captured from the then-unreleased .268 shared graph: 647 BASIC/JSON inputs,
807 IDs and 359 providers. The private graph has 808 IDs and 360 providers.
BUILD06 is final and pins 652 inputs, including the three new modules, SDK and
controller. Integration promoted .268 during this packet. The final receipts all pin its
41405721 producer, and strict source review pins installed core EB619125.
The current checkpoint is 125 complete and 461 open of the original 586;
these three proposed upstream mappings remain pending.
The older .263 opening audit summary is stale relative to that checkpoint.
No compiler source change, producer build or producer copy was needed.

`UNSAFE-FUNCTIONS-READY01.json` pins this handoff, final receipts, sources,
reference manifest, fixtures, models, preimages and adoption patch.
`UNSAFE-FUNCTIONS-STORAGE01.json` records bounded removal of owned regenerable
outputs after process and exact path/hash checks. One private consumer image
remains. Earlier READY packets are unchanged.

## Original policy and native configuration

The [original checker](https://github.com/llvm/llvm-project/blob/adfd81be40d889d9bf44c0bcaea61b52fc52cbd3/clang-tools-extra/clang-tidy/bugprone/UnsafeFunctionsCheck.cpp),
name matcher, Annex K detector, four focused test files, documentation, CERT
registration and alias pages, and LLVM license are pinned at revision
`adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in `upstream-sources.json`.
The original CERT module registers both aliases with the same checker class.
The generated native API sets, replacement choices and rationale strings are
adapted from that Apache-2.0 WITH LLVM-exception source; its original notices
and full license are retained in the packet.

There are 58 Annex K entries, six normal entries and five additional entries.
The normal set includes the C++ `std::get_temporary_buffer` entry. Every
original name appears in the compiled fixture and the independently marked
source oracle. With default policy and Annex K unavailable, eleven entries
warn; disabling the additional set leaves six. With Annex K available, 69
warn, or 64 without the additional set. Disabling defaults disables both
built-in sets while leaving custom rules active.

| CLI/configuration key | Default | Meaning |
| --- | --- | --- |
| `unsafe-functions-defaults` | `true` | Original ReportDefaultFunctions, including the additional set when enabled |
| `unsafe-functions-more` | `true` | Original ReportMoreUnsafeFunctions |
| `unsafe-functions-annex-k` | `unavailable` | Explicit `available`/`unavailable` library contract |
| `unsafe-functions-custom` | empty | `regex[,replacement[,reason]];...` |

CLI forms add `--` and take a value. Configuration booleans use ordinary TOML
true/false. An empty configuration string or CLI `;` clears custom entries.
CLI values override configuration. All nondefault choices reach actual root
workers, including a multi-entry custom policy with spaces and reason text.

The original Annex K detector requires a C11 translation unit and C
preprocessor opt-in macros. FreeBASIC has no corresponding C11 source mode.
The native policy therefore exposes availability as an explicit library
contract and defaults to unavailable. It does not infer the linked C library
or its bounds-checking interfaces from a target, macro spelling, header name
or replacement declaration. `strlen`/`wcslen` use `strnlen_s`/`wcsnlen_s`;
other Annex K entries use their exact original `_s` choices. Normal and
additional replacements retain their original availability-dependent choices.
Replacement names refer to C/C++ APIs and are review advice, not FreeBASIC
source edits or guarantees of signature/behavior equivalence.

Custom entries preserve the original first-comma/second-comma grammar, empty
replacement/reason fields, later commas in a reason, ignored empty entries,
default reason and `>` full-message form. The first matching custom entry
takes precedence over the built-in policy at that native occurrence. The
native finding store emits one warning per rule/site rather than duplicate
custom/default messages at the same site. No rewrite is offered.

## Compiler identities and source occurrences

Built-in C policies require an exact case-sensitive external alias, a
compiler-selected function/SUB, complete F/T/linkage facts, no receiver or
reference result, C-compatible linkage/convention and no selected source body.
Win64's shared CDECL/STDCALL ABI is accepted; Win32 STDCALL and non-C linkage
are distinct. A project body with the same alias is quiet. The C++ entry
requires the exact compiler-owned `STD.GET_TEMPORARY_BUFFER` identity and
`c++` linkage. These checks do not certify a user-written imported prototype.

Custom policies match canonical native procedure identities, including project
bodies and methods. POSIX extended regexes use FreeBASIC's case-insensitive
identifier semantics. Fixed external C aliases stay case-sensitive. Patterns
without `:` match the leaf identifier. Patterns containing `:` match the
qualified name; initial `:` or `^:` selects the leading `::` form. Native
namespace/type components are represented with `::`, preserving LLVM's matcher
modes. The existing TRE POSIX ERE engine is used, with explicit compilation,
matching failure handling and cleanup. This is not a PCRE policy.

Physical B references and generated MR references identify calls, function
addresses, member uses and unevaluated references such as SizeOf inputs.
Indirect invocation does not invent another target reference. Typed original
operator expressions provide exact selected operator references where no B
identifier exists. For example, `^::OPERATOR::ADD$` selects a global ADD
overload. As in LLVM's IdentifierInfo path, an unnamed operator does not match
an unqualified regex. Group expressions selecting the same callee are followed
to the actual operator occurrence, preventing a second warning on parentheses.
Generated operators use the physical invocation anchor.

Canonical symbol links and the accepted procedure body inventory are indexed
once. Missing signatures, types, linkage, origins, locations or source revisions
refuse atomically. All required source files are verified before publication.
The rule requires procedure-linkage and macro-reference-origins; custom rules
also require typed-source-expressions and parsed-expression-origins. No call
text is parsed, and neither the callee nor a procedure's effect is guessed.

Configuration is bounded to 128 entries, 16384 characters total and 1024
characters per regex. Owned indexes, retained strings and ordering scratch
have a 128 MiB cap; work is bounded to 64000000 units and pending findings to
100000. Regexes are freed on success and failure. A stable merge sort of
indexes preserves physical path/line/column order without quadratic insertion
or repeatedly copying strings. Publication remains an atomic plan.

## Focused evidence

All 60 focused controls pass against the final image:

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| UNSAFE-FUNCTIONS-NATIVE05 | 17 | All 69 exact API-address sites under default/additional/Annex K choices; actual prototypes, addresses, macros and SizeOf references on Win64/Win32/Linux and GAS64; binary model; all three custom name modes, substring/anchors, methods, first-match reason and full-message behavior |
| UNSAFE-FUNCTIONS-OPERATORS03 | 4 | Exact direct/macro/parenthesized operator sites; unqualified and wrong-qualifier negatives; Win32 parity |
| UNSAFE-FUNCTIONS-CONTRACTS02 | 12 | Healthy recount; four missing capabilities; missing F/T/linkage/reference location; reduced bindings/expressions; stale source; refusals publish zero partial findings |
| UNSAFE-FUNCTIONS-PROTOCOL02 | 19 | Explanation, invalid flags/regex/empty name/configuration bounds, no semantic fallback, lint/analyzer ownership, explicit-only profile, no rewrite, includes/suppressions, physical remapping, config/CLI precedence and empty custom entries |
| UNSAFE-FUNCTIONS-OPTIONS02 | 6 | Actual two-root jobs1/4 ordered parity for defaults, Annex K with additional APIs disabled, and custom-only nondefault policy |
| UNSAFE-FUNCTIONS-LINT02 | 1 | Eleven authored/changed BASIC inputs pass installed strict source lint with zero errors/warnings/info |
| UNSAFE-FUNCTIONS-ADOPTION01 | 1 | Current nonmutating adoption applicability |

Prototype receipts are not final qualification. The first C++ probe exposed a
`cpp`/`c++` metadata spelling mistake; the corrected rule covers that entry.
A reserved WIDTH identifier in the sorting prototype was renamed. An operator
probe demonstrated duplicate group-expression sites, which were fixed using
compiler-owned groups. The final main explanation was wrapped to satisfy
strict physical-line length. BUILD06 and the receipts above alone identify the
qualified product. Synthetic list-wide prototypes are address-only membership
fixtures, not ABI-valid callable declarations. Native examples are compiled
but not executed against external libraries. No whole-suite, native Unix
runtime, automatic replacement safety or installed-pair qualification is claimed.

<!-- end of UPSTREAM-UNSAFE-FUNCTIONS-HANDOFF.md -->
