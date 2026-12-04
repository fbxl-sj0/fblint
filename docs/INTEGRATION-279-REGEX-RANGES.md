# Native regex and FOR range policies, ruleset 2026.10.279

The composed Windows consumer and semantic compiler passed all 21 qualification
phases, were adopted and installed, and passed public compiler discovery for all
three products plus eight installed rule controls. The existing acceptance
controller closed six original entries: 136 are complete and 450 remain open.

The core has 810 diagnostic IDs and 362 providers. Analyzer ownership remains
92 IDs. Regex validation and repeated compilation are explicit lint policies;
existing string append and FOR ownership providers handle their expanded
checks. The preceding numeric, Boolean and loop work remains included.

## Behavior

* FBL-STR-034 validates compiler-proved constant compilation requests using
  pinned TRE, PCRE and PCRE2 parsers with selected flags and code-unit widths.
  Plain regcomp has ambiguous provider ownership and is excluded. Unknown
  contexts, mutable pattern storage, unsupported locales/flags and bounded
  resource limits refuse validation. This does not infer a target application's
  dependency versions or execute regex matching.
* FBL-STR-035 reports a constant native compilation request on a reachable
  cycle inside a source loop. One-pass paths and varying requests remain
  distinct. Reusing the compiled object requires manual ownership review.
* FBL-STR-015 proves one-byte append values and representable String$ counts
  from original FOR start/end/selected-step facts. Descriptor-backed NUL and
  zero-terminated storage differ. Observable counter state must be preserved.
* FBL-LOOP-018 reviews selected writes and mutable borrows of original FOR
  start/end storage on paths that can still reach NEXT. Const borrows,
  unrelated storage and immediate exits remain distinct.

None of these policies automatically rewrites the source.

## Qualification

The exact optimized image passed the preceding Boolean, floating-loop,
immutable-loop and reader packets, 110 numeric controls, 12 maintained widening
cases, 22 maintained loop cases, product-engine/cache gates and diagnostic
dispatch checks. All four new handoffs passed their own authored positive and
quiet-site, transport, malformed-input, source-form and neighboring-rule
controls. String and captured-range programs executed with the native runtime.

Installed strict source lint reported zero errors and warnings across all 26
private BASIC files. Static engine qualification passed 42 parser cases and
forced allocation failure, restoring its allocator hook. The FreeBASIC/C ABI
probe executed successfully. The published backend build recipe reproduced
the adapter archive byte for byte without rebuilding third-party libraries.

The final image starts with a system-only PATH and imports no regex DLLs.
The compiler is reused from the preceding qualification, with no additional
compiler or runtime object rebuild. All private include bodies were confirmed
as the first active includes. Win32, Win64 and Linux model-target controls do
not imply qualification of a Linux-hosted or 32-bit-hosted linter executable.

Optimized consumer SHA256: `9D2F0894571C4948293EB330053577561F86A561EF7B48FAF46D8A5BFD5A6459`

Semantic compiler SHA256: `FABBDF8AB09FEEF4A9EA4C92EFD9E11EDA2B7E2CEC2A1FB431850C9A176131D6`

Full source, library and receipt identities are in qualification.json and the
candidate build manifest. Failed staging/count checks and memory-guard logs
are retained separately; passing authored controls were preserved rather than
silently changing their expected diagnostic sites.

## Building the Windows native backend

The qualified recipe uses an existing UCRT toolchain with PCRE, PCRE2, TRE,
gettext and iconv static archives and matching headers. It compiles only the
two small adapter C files. Library archives are hard-linked when possible;
cross-volume output copies only those bounded archives.

```text
python audit-tools/build_regex_backend.py --toolchain C:/path/to/ucrt64 --output-dir build/regex-backend
fbc -mt -gen gcc -O 2 -p build/regex-backend -l intl -l iconv src/fb_linter.bas -x build/fb_linter.exe
```

Native ABI, parser and startup controls must be repeated for a different host
toolchain or library set. The source-manifest options in generate_rule_catalog.ps1
allow exact private graph checks without copying an entire source tree.

## Coverage accounting

Installed acceptance recorded six closures from the original 586-row ledger,
reducing its remaining count from 456 to 450.
manual_str_repeat remains partial: an executed loop appending "ab" produces
"abababab", while String$(4, "ab") produces "aaaa". The improved one-byte fill
policy does not cover that upstream whole-string repetition scope.
FBL-STR-035 implements an additional policy outside that original ledger and
earns no original-ledger closure. Its old inventory applicability decision is
kept outside this acceptance request.

The original goal remains incomplete until every original entry is implemented
or receives a justified language/API inapplicability decision. Installed image
hashes, public compiler discovery and installed controls passed before the
existing inventory acceptance controller changed these six coverage entries.
The exact receipt is `build/backlog-20261021/stage36-regex-ranges/inventory-acceptance.json`.

<!-- end of INTEGRATION-279-REGEX-RANGES.md -->
