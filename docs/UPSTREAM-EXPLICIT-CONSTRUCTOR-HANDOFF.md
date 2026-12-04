# fb-linter hard-rule producer handoff

## Rule

- Upstream: clang-tidy `cppcoreguidelines-explicit-constructor`
- Implementation checker: clang-tidy `misc-explicit-constructor`
- FreeBASIC rule: `FBL-CTOR-006`
- Product: analyzer only, explicit selection only
- Result: `READY_FOR_DEDICATED_INTEGRATION`
- Private work root: `build/explicit-constructor-work`

## Implemented FreeBASIC policy

FreeBASIC has no constructor `Explicit` modifier. Reporting constructor
declarations would therefore suggest syntax the language cannot express. This
adaptation reports the actual use where the compiler selected a conversion
constructor without written `TypeName(...)` construction.

A selected constructor qualifies when one source argument is sufficient.
Optional trailing parameters remain eligible. The rule excludes native default
construction, compiler-identified copy constructors, same-type one-parameter
construction, and every selection paired with an explicit temporary in the
same statement, source context, and macro expansion.

The implementation covers compiler-retained initializer, fixed-argument, and
return conversions. Ordinary `udt = scalar` assignment is not a conversion-
constructor context in FreeBASIC: the compiler rejects it unless a compatible
`Operator Let` exists, in which case LET rather than a constructor owns the
conversion contract.

Diagnostics are anchored at the exact compiler coordinate. Argument
construction uses the independently retained `I`-row range because the current
producer deliberately leaves its redundant `implicit-call-coordinate` payload
empty. Macro-originated construction reports the invocation. Included source
reports the included file. All sites are checked against the hash and length of
the current physical source before publication.

No automatic rewrite is offered. Writing `TypeName(...)` can be useful when
the conversion is intentional, but changing a call or interface is not always
behavior-preserving.

## Semantic and failure contract

The rule reuses schema-27 `construction-observation`, selected implicit call,
temporary construction, macro-origin, FILE, SRC, statement, and physical range
receipts. Existing compiler facts are sufficient; no `fbc` source or schema
change is needed.

The analyzer refuses the complete result when any of these conditions occurs:

- a module capability or observation closure is missing or inconsistent;
- a selected implicit call cannot be paired one-to-one with its observation;
- constructor ownership, type identity, or parameter chains disagree;
- a direct conversion coordinate or macro origin is missing or contradictory;
- an argument fallback range is outside its verified source line;
- source bytes differ from the retained FILE size or SHA-256 digest;
- work, site, source-byte, or publication bounds are exceeded.

Findings are staged before publication, so a late failure cannot expose a
partial set.

## Pinned evidence

- Upstream LLVM revision:
  `7177619fd2ca2a468a8725fc26c3264ea2499095`
- Upstream implementation:
  `build/explicit-constructor-work/upstream-llvm-7177619/clang-tools-extra__clang-tidy__misc__ExplicitConstructorCheck.cpp`
  (`0F943928C1051C1B7180D07E78FAD2E616FD5D3263A1D7940F4F16A7A21C22FE`)
- New module:
  `build/explicit-constructor-work/overlay/src/fb_linter_explicit_constructor_rules.bi`
  (`4623798A7F4ED022C43961DA081506D1F9522AC4461C76831BF5C1173A0465F0`)
- Qualified candidate:
  `build/explicit-constructor-work/compile/fb_linter-explicit-constructor-qualified.exe`
  (`3887DC56C2F7CFE41AF12F8FB9EFFE0E1EB91ED2AAF4797933898668B10C8332`)
- Focused receipt: `build/explicit-constructor-work/QUALIFICATION.json`
  (`D239260D90BD6E62B25CDABE8C866630A5BAC4BB96B144DDBEDCBD09DD8D4E00`)
- Exact overlay manifest:
  `build/explicit-constructor-work/ADOPTION-MANIFEST.json`
  (`DBE6267FA98C23CF4D64A405AE24675F7B00DC43114B4167B237AD3060585FD9`)

## Qualification result

The Windows x86-64 and Linux x86-64 schema-27 bundles each produce the same
eight exact warnings:

- two return conversions;
- four initializer conversions, including an optional-parameter constructor,
  one macro invocation, and one included-file declaration;
- two fixed-argument conversions, using the validated `I`-row fallback.

Written construction in return, initializer, argument, macro, and include
contexts stays quiet. Default and copy construction also stay quiet. The
fixture compiles and exits zero.

Four refusal controls pass with exit 2 and zero findings: a missing direct
coordinate, a false observation closure, an out-of-range argument site, and a
stale source bundle. `--no-semantic` is rejected for explicit selection.
Analyzer discovery contains the rule once, combined discovery contains it
once, and lint discovery omits it. `--explain` reports no safe fix. Generated
catalogue check reports 808 rules. All nine changed or new FreeBASIC sources
pass the installed strict source linter at 0 errors, 0 warnings, and 0 info.

## Dedicated integration instructions

The dedicated integration task owns conflict-safe composition, regeneration,
combined qualification, inventory credit, and installation. Verify the base
hashes in `ADOPTION-MANIFEST.json`, then merge the ten-file `overlay`. The
generated catalogue and registry files are included only to prove the isolated
candidate; regenerate them after composing concurrent packets.

The likely merge points are `generate_rule_catalog.ps1`, `docs/RULES.md`,
`fb_linter.bas`, dispatch, semantic selection, and engine policy. Preserve all
other ready packets in those files. Run the combined qualified tool and only
focused constructor/catalogue checks needed to resolve composition conflicts.

Do not install this private candidate. At sealing time:

- all 649 shared source pins still match aggregate digest
  `717D24EF9236532D1CCC7E988F05C87D6C596FFC6D0799A14F2E26DE81BB92A1`;
- installed `fb_linter.exe` remains
  `6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`;
- installed `fbc-semantic.exe` remains
  `A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`;
- no compiler source was changed.

## Open scope

FreeBASIC conversion operators are not constructor declarations and are not
claimed by this constructor rule. Any future constructor context absent from
the compiler's complete observation closure must first be added to the producer
and independently qualified; source spelling is not an acceptable substitute.

<!-- end of UPSTREAM-EXPLICIT-CONSTRUCTOR-HANDOFF.md -->
