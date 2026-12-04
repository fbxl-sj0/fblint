<!-- Project: fb-linter semantic qualifier policies
File: UPSTREAM-CONST-ALIAS-HANDOFF.md
Purpose: Hand Const pointer typedef advice and exact declaration sites to integration.
Responsibilities: Qualifier predicate, compiler patch and focused acceptance.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Const pointer aliases, 2026-10-15

Ready private implementation of clang-tidy `misc-misplaced-const`, proposed
explicit-only warning `FBL-PTR-049`. Shared compiler/readers/main/catalogue,
version, inventory, combined qualification and promotion remain with the
dedicated integration task.

The unchanged licensed [original checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/misc/MisplacedConstCheck.cpp)
and header are retained under `build/const-alias-work`. Its value-declaration
predicate selects a Const-qualified pointer typedef whose immediate pointee
is neither Const nor a function. The [documented example](https://clang.llvm.org/extra/clang-tidy/checks/misc/misplaced-const.html)
distinguishes a read-only pointer value from read-only pointed storage. The
FreeBASIC implementation uses actual selected typedef identities and qualifier
levels, rather than declaration text.

## Actual FreeBASIC behavior and predicate

The native probe proves these types differ:

```freebasic
Type IntegerPointer As Integer Ptr
Dim As Const IntegerPointer AliasValue = @TargetValue
Dim As Const Integer Ptr DirectValue = @TargetValue
```

The first protects the pointer binding and permits writing its pointee. The
second protects the pointee. Runtime writes through the first and a chained
alias succeed. Separate native negative controls reject pointer reassignment
and writing through the second. No automatic rewrite is offered: both
interpretations can be intentional.

The consumer requires a complete selected typedef observation and exact value
declaration site. Native qualifier bit512 is the pointer value's Const;
bit1024 is the immediate pointee's Const. Pointer depth must equal the selected
alias depth, so extra written pointer levels stay outside the predicate.
Immediate function pointers are quiet; a pointer to a mutable function-pointer
slot remains eligible. Deeper Const does not imply the immediate pointee is
Const. Forward UDT pointers need no spelling-based subtype join: the predicate
uses their proven pointer depth and qualifier levels.

Source VAR, FIELD and PARAM declarations qualify, including FreeBASIC ByRef
parameters with a read-only pointer binding. Named CONST pointer values have
immutable bindings through their actual symbol class, and receive a distinct
message. Explicit rank excludes arrays and BYDESC parameters. Concrete pointer
spelling, casts, typedef declarations themselves and procedure result types are
quiet. Already-Const immediate pointees are quiet. Several declarations on one
line retain separate name sites. Repeated EXTERN declarations point to the
actual alias-using declaration, never the symbol's earlier concrete spelling.

Physical bindings, macro declaration origins and named/unnamed formal spans
provide sites. Source fingerprints and staged publication precede all reports;
suppression uses the common publication path. Under #LINE, mapped raw token
coordinates remain usable even when a legacy physical flag is false. Macro
origins take precedence for generated tokens. No first-binding search, source
type-name inference or guessed macro expansion participates.

## New compiler fact and private build

Capability123, `type-alias-declaration-sites`, extends the frozen signed-Byte
capability122 observations. Each value-declaration selection has
`K symbol <id> type-alias-declaration-site:<ordinal>` with this escaped TSV
payload:

| Kind | Reference | Final field |
| --- | --- | --- |
| binding | Actual B ordinal, including its declaration/reference role | Explicit rank |
| macro-declaration | Exact declaration MR expansion ID | Explicit rank |
| macro-reference | Exact reference MR detail ID | Explicit rank |
| formal | Actual DCL occurrence | Explicit rank |
| formal-source | Current SRC context for an unnamed generated formal | Explicit rank |

Scalar rank is explicit0; fixed/runtime array rank is nonzero, with -1 meaning
unknown rank. Native A/field shape and accepted parameter modes corroborate it.
Reference uses are not treated as new declarations. The existing counted
alias K/H family enforces a site record for every eligible value observation
and rejects stray site records.

The model keeps only owner-keyed B/MR/DCL identities and one pending-formal
flag. It clears formal caches per declaration. No source span, lexer buffer or
AST pointer is retained. An unnamed expanded formal can have no DCL; its later
`formal-start` MR supplies the invocation. When #LINE leaves a real first token
without a DCL/name extent, an exact source-context
`type-alias-formal-source:<parameter>` LOC preserves that parser token. It is
not a fabricated identifier.

`alias-compiler/type-alias-declaration-sites.patch` changes only
`src/compiler/tooling/semantic-model.bas`, against the frozen signed-Byte
overlay. `prepare_const_alias_compiler.py` generates it.
`build_const_alias_compiler.py` recompiles one object, borrows ten frozen
signed-Byte private objects and reuses the185-object Make graph. No shared
object, compiler image, RTL or installed tool was changed.

Private compiler `fbc-const-alias.exe`, SHA-256
`0A23A51377156A30DE9FC65D170558072A993D156002C6438E60F7CA7D403E4C`,
is pinned by `CONST-ALIAS-COMPILER06.json`. There is no AST/symbol ABI or
type-resolution change. Full/off C and assembly output is byte-identical in
all five qualified frontend contexts. The incremental patch does not replace
the parent's private capability120 placeholder; preserve the integrator's
actual recursion callback implementation when combining the handoffs.

## Consumer and focused acceptance

Directory: `C:\fblint\build\const-alias-work`.

- `fb_linter_const_alias.bi`: value predicate and atomic warning publication.
- `fb_linter_type_alias_inputs.bi`: counted selections and exact site/rank
  validation; no symbol-first-binding fallback.
- `const_alias.bas`:21 independently marked declaration sites and quiet controls.
- `const_alias_probe.bas`: executed native qualifier behavior probe.
- `const_alias.fbcsem` / `.fbcdia`: one retained real full Win64 model with39
  selected aliases and33 declaration sites:28 bindings, one formal, one
  formal-source and three macro declarations.
- `build_const_alias_candidate.py`: structured include, dispatch, explanation,
  catalogue and native-retention hooks. Generated snapshots must not replace
  shared files.
- Five reusable `qualify_const_alias*.py` controllers and
  `prepare_const_alias_handoff.py` preserve exact current input pins.

Private `fb_linter_const_alias_candidate.exe`, SHA-256
`D4A94EBE24C895E1749B19C98F9D8EB84AFC9E6FCE9A6D615A64C04ABA8C8E0E`,
was built O0/-exx/-mt with no diagnostics or input drift. All36 final controls
pass:

- `CONST-ALIAS-NATIVE02.json`: nine controls. Exact21 sites and jobs1/4 parity;
  binary transport, Win32/Win64/Linux, physical remapping, included ownership,
  automatic live generation and empty input.
- `CONST-ALIAS-CONTRACTS02.json`: twelve controls. Healthy wire roundtrip,
  missing selection/K-H/count/site, invalid reference or contradictory rank,
  missing actual generated-name origin, parameter mode or selected physical
  binding location, unavailable capability and bindings-only refusal.
  Invalid evidence publishes no partial findings.
- `CONST-ALIAS-POLICY01.json`: three live controls without a supplied bundle
  or require-semantic flag. Exact21 unhonored and19 honored physical/nested
  macro sites; another explicit selection stays quiet.
- `CONST-ALIAS-SOURCE01.json`: four controls. Native runtime passes; the two
  invalid writes each produce error119; strict source lint is clean across
  four authored FB inputs and the compiler overlay.
- `CONST-ALIAS-PRODUCER01.json`: seven controls. Exact39 selections and33
  sites, explicit array ranks and the second EXTERN binding in Win64
  text/binary, Win32, Linux and gas64; full/off parity; reduced-mode absence;
  and two-unit source-cache/ordinal reset.
- `CONST-ALIAS-PARENT-COMPATIBILITY02.json`: one control. The frozen signed-Byte
  consumer retains all36 exact baseline sites with this extended compiler.

Exploratory compiler01..05, native01, contracts01 and parent-compatibility01
are superseded and not counted again. The remapping and wholly generated
unnamed-formal failures led to the final physical-token/source-context repair.
No unrelated broad suite or compiler/RTL rebuild was repeated. Fixed image
slots, the shared POSIX helper pool and the frozen parent objects are reused.

## Integration gates

Adopt the incremental compiler patch and generic input validator on top of
the signed-Byte handoff. Preserve its exact source tags, scalar/array rank
and unnamed formal origins. Apply `const-alias-candidate-build.json` hooks
to current sources and register the ID through the catalogue generator.
Include after the assertions/helper surface and dispatch
`FblintRunContextRule(RunConstAliasChecks, FilePath)`.

Qualify the actual combined and installed compiler/tool pair before granting
inventory credit or updating the durable generator override.
`CONST-ALIAS-READY01.json` pins the frozen private inputs and parent dependency.
This worker claims zero installed closures, whole-source or capacity credit.
No shared source hold is needed.

<!-- end of UPSTREAM-CONST-ALIAS-HANDOFF.md -->
