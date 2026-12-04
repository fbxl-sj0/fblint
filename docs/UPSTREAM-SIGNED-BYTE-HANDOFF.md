<!-- Project: fb-linter semantic byte policies
File: UPSTREAM-SIGNED-BYTE-HANDOFF.md
Purpose: Hand signed encoded-byte advice and missing compiler facts to integration.
Responsibilities: Predicate, compiler patch, options and focused acceptance.
This file intentionally does NOT install tools or grant inventory credit.
-->

# Signed Byte widening, 2026-10-15

Ready private implementation of clang-tidy
`bugprone-signed-char-misuse`, proposed explicit-only warning `FBL-NUM-053`.
The dedicated integration task owns shared compiler/readers/main/catalogue,
version, inventory, combined qualification, installation and promotion.

The unchanged licensed [original checker](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/clang-tidy/bugprone/SignedCharMisuseCheck.cpp)
and header are retained under `build/signed-byte-work`. Its three contexts
are direct integer assignment/initialization, signed/unsigned character
equality and array subscripts. It excludes known nonnegative signed values
and comparisons with known unsigned values at most127, and offers comparison
and typedef exclusions. The [documented CERT alias](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/signed-char-misuse.html)
`cert-str34-c` disables comparisons. The same mode is available here through
`--no-signed-byte-comparisons`.

## Predicate and FreeBASIC behavior

The consumer uses complete original assignment inputs, selected builtin EX
comparisons, original array and pointer indices, compiler numeric values and
target Y types. A direct Byte value or one explicit widening integer cast is
eligible. Grouping is transparent. Arithmetic, nested conversions, UDT
indexing and ordinary call-argument conversions do not become direct uses.
Enums, Boolean, floating and pointer destinations are separate domains.
Explicit UByte conversion and known nonnegative values remain quiet. Equality
requires opposite byte signedness; unsigned constants0..127 are excluded.

FreeBASIC Byte is also an ordinary numeric type. This rule is an explicitly
selected encoded-byte policy. Advice states the actual -128..127 range and
asks whether unsigned interpretation was intended. It does not claim every
numeric Byte is erroneous, and offers no automatic cast rewrite. The runtime
probe deliberately uses a legal array with negative lower bounds: signed -1
and converted UByte255 select different valid elements. Both interpretations
can be intentional.

String, USTRING, fixed string, ZSTRING and WSTRING subscripts use the new
original string-index facts below. The compiler records the index before
integer conversion or address/UTF access lowering. Constant/unevaluated queries
do not acquire runtime conversion advice. Reasons aggregate once per owning
source statement. Physical opening-token locations or compiler macro origins
provide sites, including nested macros, included files and #LINE. Fingerprints
and common staged publication preserve freshness, suppression and atomicity.

Options, including config, CLI precedence, help and effective settings:

| Option | Default | Meaning |
| --- | --- | --- |
| `signed-byte-comparisons` | true | Diagnose Byte/UByte equality and inequality |
| `signed-byte-ignored-types` | empty | Semicolon-separated exact qualified typedef names |

CLI uses `--[no-]signed-byte-comparisons` and
`--signed-byte-ignored-types <names>`. Names are case-insensitive. Exclusions
follow actual selected typedef chains, exact parameter G proxies, canonical
symbols and same-type parser snapshots. Pointee aliases follow proven pointer
accesses of the matching base type. Named constants use existing constant-atom
identities. An unrelated same-named typedef in another namespace stays active.
Selecting a numeric alias also exempts aliases explicitly derived from it.
No source type-name parsing, range propagation from assignments or name-based
joining participates.

## Compiler facts and private patch

Directory: `C:\fblint\build\signed-byte-work`.

`byte-compiler/byte-semantic-inputs.patch` changes eleven private source units.
`prepare_byte_compiler.py` and `prepare_byte_aliases.py` reproducibly generate
the overlays; `byte-compiler/sources.json` lists exact adoption paths.

Capability121, `string-subscript-inputs`, records two K properties on each
selected result E: `string-index-operand` and `string-index-index`. An
independent H `string-index-input` repeats the operand and index identities.
`string-index-count:<module>` closes the module's groups. Operands, indices
and results must belong to the same accepted statement and module. Storage
must be an actual native string kind. Missing groups, count closure or
cross-statement input substitutions refuse the entire rule.

Capability122, `selected-type-alias-inputs`, retains the exact typedef chosen
by `cSymbolType`. Parser callers snapshot this lexical result before nested
initializers/defaults can replace it. Variable, parameter, field, typedef,
constant and procedure-result declarations and explicit casts attach the
selected alias to the actual symbol or E identity. K `type-alias-input:<n>`
and independent H `type-alias-input` observations use one consecutive
per-module ordinal; `type-alias-count:<module>` closes their complete count.
The type alias remains its own symbol, rather than every other spelling of its
canonical type. Missing/duplicate observations, wrong alias class or absent
closure refuse even with an empty exclusion option.

The parser's result slot is documented and immediately copied by callers.
Semantic records retain immutable IDs, not ASTs or parser pointers. No symbol
or AST structure layout, existing public parser signature, type resolution or
native program ABI changed. Full/off emitted C/assembly is byte-identical in
the five qualified frontend contexts. Bindings mode advertises both facts
unavailable and emits no payload. A two-unit compile verifies count reset.

**Merge note:** capability120 belongs to the recursion callback handoff. This
private producer advertises that family unavailable. Preserve the integrator's
real capability120 implementation when merging; do not copy this placeholder
over the callback implementation. Adopt named families and current source
changes, not whole generated compiler/linter snapshots.

Private compiler `fbc-signed-byte.exe`, SHA-256
`1CD74B1DA285239E2874D644AA7F4A36115BBF30011C2D37061F990F450F9AC8`,
is pinned by `SIGNED-BYTE-COMPILER03.json`. Eleven replacement objects reuse
the qualified185-object Make graph. Shared source/object drift is zero.
No shared object, compiler image, RTL library or installed pair was replaced.

## Consumer and focused acceptance

- `fb_linter_signed_byte.bi`: original contexts, values and atomic publication.
- `fb_linter_string_subscript_inputs.bi`: independent string-index validation.
- `fb_linter_selected_type_alias_inputs.bi`: counted aliases and bounded exclusions.
- `signed_byte.bas`:36 independently marked statement sites and quiet controls.
- `byte_runtime.bas`: deliberately executed, valid signed/unsigned behavior probe.
- `signed_byte.fbcsem` / `.fbcdia`: one retained real Win64 full model, with15
  alias observations, thirteen exact symbol pairs, two casts and five string
  subscript groups.
- `build_byte_candidate.py`: structured include/dispatch/explanation/catalogue,
  native retention and option/config/settings/help hooks.
- Five `qualify_*.py` controllers and `prepare_byte_handoff.py` retain exact
  image/compiler/fixture/receipt pins. Frozen POSIX helpers are reused.

Private `fb_linter_signed_byte_candidate.exe`, SHA-256
`56A3EE1B9C17E618EF010859DF3D94D646091A722A5226D6E1AFC6C3C01A567E`,
was built O0/-exx/-mt with no diagnostics or input drift. All44 final controls
pass on unchanged pins:

- `SIGNED-BYTE-NATIVE01.json`:14 controls. Exact36-site baseline and jobs1/4
  parity, binary transport, Win32/Win64/Linux, physical remapping, includes,
  automatic live generation, empty input and five comparison/alias modes.
  Numeric-alias exclusion yields23 sites; the qualified namespace exclusion35;
  both22; comparison-off32; numeric exclusion with comparisons off19.
- `SIGNED-BYTE-CONTRACTS01.json`:13 controls. Healthy wire roundtrip,
  missing alias K/H/count, invalid alias class or ordinal, missing string
  origin/count, cross-statement index, missing original assignment/count,
  unavailable alias capability and bindings-only refusal. Damaged evidence
  publishes no partial findings.
- `SIGNED-BYTE-POLICY03.json`: eight controls. Live unhonored/honored physical
  and nested-macro suppression gives exact36/34-site sets; another selection
  stays quiet. Three config/CLI precedence modes, settings/help and malformed
  qualified-name rejection pass without supplied bundles or require-semantic.
- `SIGNED-BYTE-SOURCE01.json`: two controls. Native runtime assertions pass;
  strict source lint is clean for five authored and eleven compiler-overlay
  FB inputs, with no errors, warnings or information findings.
- `SIGNED-BYTE-PRODUCER02.json`: seven controls. Exact15 alias uses and five
  string-index groups in Win64 text/binary, Win32, Linux and gas64 exports;
  byte-identical full/off code generation; reduced-mode unavailability;
  and two-module parser/count reset.

Exploratory compiler01/02, baseline01/02, alias probe01, producer01 and
policy01/02 are superseded and not counted again. No unrelated broad suite
or full compiler/RTL rebuild was run. One compiler image, one linter image,
one small runtime image and one real model are retained in fixed slots.

## Integration gates

Adopt the compiler patch and common validation helpers. Apply the consumer's
structured hooks from `byte-candidate-build.json` to current sources, add the
ID through the catalogue generator and preserve its explicit-only boundary.
Include after the assertions/helper surface and dispatch
`FblintRunContextRule(RunSignedByteChecks, FilePath)`. Retain native symbol
metadata for this selection and both new named capabilities.

Qualify the actual combined compiler/tool pair and installed pair with these
controllers before updating the inventory and durable generator override.
`SIGNED-BYTE-READY01.json` pins the frozen private inputs. This handoff grants
zero installed closures, whole-source or capacity credit. No shared source
hold is needed.

<!-- end of UPSTREAM-SIGNED-BYTE-HANDOFF.md -->
