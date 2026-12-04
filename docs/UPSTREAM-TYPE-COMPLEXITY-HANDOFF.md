# Written type complexity: FBL-DESIGN-024

Medium-worker packet, 2026-10-16. Dedicated integration owns adoption,
combined qualification, installed images and inventory credit. This packet
does not modify shared build inputs or installed tools. Read
`TYPE-COMPLEXITY-READY01.json` and verify its pins before adoption; earlier
receipts superseded below are development history.

The [original Clippy visitor](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/types/type_complexity.rs)
scores written type structure. Its caller deliberately ignores type alias
definitions, and the visitor does not expand a named alias into its resolved
type graph. The checker, caller, UI/configuration tests, expected diagnostics
and licenses are pinned in `build/type-complexity-work/upstream-sources.json`.

## FreeBASIC policy

`FBL-DESIGN-024` is explicit-only `design` information. It reports a written
declaration type whose score strictly exceeds `--max-type-complexity`. The
default is 250; configuration key `max-type-complexity` and command-line
values accept 0 through 1,000,000. Zero exposes every nonzero score. CLI values
override configuration and are forwarded to worker processes.

The policy starts at nesting level one:

| Written component | Contribution | Child nesting |
| --- | --- | --- |
| Primitive, named type or `TypeOf` leaf | 10 times nesting | none |
| Native inline callback | 50 times nesting | plus one |
| Explicit foreign convention or foreign-language callback context | no callback overhead | unchanged |
| Written pointer level | one | unchanged |
| Native array container | 10 times nesting | plus one |

A multidimensional FreeBASIC array is one container. Parameter passing modes,
constant qualifiers, names, sizes and bound expressions are not extra types.
Named aliases and `TypeOf` remain written leaves; alias definitions, inferred
declarations and type syntax inside casts, `New` or size queries are outside
the declaration family. Callback arguments and results contribute only their
actually written type components. Generated trees remain quiet, including
physical callback declarations with generated descendants.

Normal variable, constant, field, parameter and result `AS` declarations are
observed by the parser. Array ownership follows the actual native declaration
choice. Omitted or suffixed types in a legacy multi-variable statement cannot
attach their arrays to a preceding callback's `AS` type. A shared leading
`Dim As ...` type can legitimately acquire one array wrapper when one of its
declarators is an array.

Advice proposes named type aliases while preserving the existing signature
and calling conventions. No automatic rewrite or purity claim is made.
Unavailable or incomplete compiler facts produce analysis failure before any
finding; there is no source-text fallback.

## Compiler facts and boundaries

The existing compiler erased written alias boundaries and inline callback
parentage. The additive producer patch supplies capability
`written-type-shapes`, without adding a linter score or threshold to fbc.

- A serial parser frame retains the actual base kind, immediate callback
  parent, written pointer levels, array status, explicit convention and
  foreign-language context. It distinguishes declaration entries from alias
  definitions and expression type operands before recursively parsing them.
- Opening receipts reserve native detail-stream identities before recursion;
  matching closing receipts retain the tree, original statement/source,
  child count, generated status, module ordinal and physical/macro origins.
  The detail identity API is a stream position, not an incrementing allocator.
- Variable/field array uses have explicit root ownership, native rank and
  counted module closure. Callback array parameters carry their container
  directly on their type node. Empty node and array sets still require closure.
- State resets between compiler modules. Depth and accepted-node limits bound
  observation storage. Failed parses cannot publish an accepted incomplete tree.
- Observation is disabled outside full macro-provenance export. The compiler
  capability reports this availability, and user code generation is unchanged.

The consumer validates opening/closing agreement, native namespace ownership,
source and statement identity, complete ordinals, module counts, parent/root
ordering, exact child sets, generated propagation, physical ranges and array
ownership. It uses a sparse index and bounded traversal. Numeric scores and
finding publication are checked separately. The small reader patch prevents
immutable type receipts from inheriting generic mutable-K duplicate refresh.

## Adoption

Private directory: `C:\fblint\build\type-complexity-work`.

1. Copy `fb_linter_type_shape_inputs.bi` and `fb_linter_type_complexity.bi`
   into `src`; review `type-complexity-adoption.patch` for the main hooks,
   option/config/help/settings plumbing, contract retention, catalogue entry
   and immutable reader receipts.
2. Review `type-compiler/written-type-shapes.patch` in fbc. It changes seven
   source units and adds `tooling/semantic-type-shapes.bi`. The observer
   fragment is already included in that patch's `semantic-model.bas` change.
3. Build and qualify the combined source with the other pending producer
   changes. Source manifests, version/count updates and CSV disposition belong
   to dedicated integration. Both patches must pass `git apply --check`.

The private compiler is linked on the exact installed 4B11C854 object graph,
with seven private replacement objects and the frozen matching primitive-type
header. That old header is a private build dependency, not an adoption change.
The shared source already contains later changes, which this private producer
does not claim to include.

Consumer `fb_linter_type_complexity_candidate.exe`:
`9D49045E3B950E210507178B313DDBD69CD0448EF3FD2070DA8011B4F911513C`.

Producer `fbc-type-shapes.exe`:
`13D607FBEF3A577AA8F3BD8B6A3DE61E4CB3D7532F099C0E2B41143D7CA68830`.

Compiler delta:
`4B8825B4DED937115719B3F13174DEB74857A34BA51EB08A11E2372B7759F0D5`.

## Focused evidence

Final receipts must all say `Passed: true`:

- `TYPE-COMPLEXITY-NATIVE03.json`: 15 controls; exact independently written
  scores, 250/251 boundaries, 16 nonzero source sites, Win64 text/binary and
  Win32/Linux models, jobs parity, checked instrumentation, physical `#Line`,
  include ownership, live analysis and an empty set.
- `TYPE-SHAPES-PRODUCER03.json`: 15 controls; byte-identical GCC emission
  against installed 4B11C854 on three targets with export off/full/bindings
  and off after a full export, plus GAS64 off/full parity and a native tree
  probe with 34 nodes, eight roots and two array uses. Emission comparisons use
  the same output pathname because fbc incorporates it into generated names.
- `TYPE-SHAPES-MODULES03.json`: three controls; two modules in one real compiler
  request retain independent seven-node closures, preserve both generated C
  outputs and produce the two correct consumer findings from the combined model.
- `TYPE-COMPLEXITY-CONTRACT02.json`: 27 controls; one healthy round-trip and
  26 atomic refusals for missing/invalid capabilities, opens, closes, counts,
  physical ranges, parents, kinds, ordinals, arrays and duplicates, plus an old
  producer, reduced bindings and an empty set without its required closure.
- `TYPE-COMPLEXITY-PROTOCOL02.json`: 14 controls; explanation, help/settings,
  actual nonwriting fix, two-root jobs 1/4 parity, configuration propagation,
  CLI precedence, invalid option values and no-semantic quiet behavior.
- `TYPE-COMPLEXITY-RUNTIME02.json`: four checked executions with SDK and private
  producer code generation. Original inline and factored aliases invoke native
  and C callbacks through scalars, fields and arrays with equal values and sizes.
  Producer object generation uses the SDK linker driver for runtime compatibility.
- `TYPE-COMPLEXITY-LEGACY01.json`: six controls; default and zero thresholds on
  three targets prove omitted/suffixed arrays stay separate while common-AS
  arrays retain their wrapper. The saved pre-repair reproduction shows the
  incorrect 410 score where the actual scalar callback scores 250.

Readiness adds three replays of the already-qualified retained target bundles,
for 87 focused controls total. It also records strict lint of the product
modules and source lint of the authored files and changed compiler/reader
inputs. This is focused qualification, not installed-pair or whole-compiler-tree
acceptance. Win32/Linux results are model/code-generation proof, not runtime
execution on those operating systems.

Only one consumer and one producer image are retained. Aborted-build C/ASM
files and completed private object outputs are removed with literal owned-file
lists, reparse and pin guards. No copied object graph, backup image, shared
object replacement or broad test is queued. Readiness records final storage
and image counts and requires no generated C, assembly or object files.
