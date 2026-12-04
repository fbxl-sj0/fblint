<!-- Project: fb-linter upstream-rule audit
File: UPSTREAM-IMPLICIT-INDEX-HANDOFF.md
Purpose: Hand over native floating index conversion policy and facts.
Responsibilities: Semantic predicate, compiler/reader contracts and evidence.
This file intentionally does NOT claim shared acceptance or installation.
-->

# Implicit floating index conversions, 2026-10-29

Explicit-only warning `FBL-ARR-022`, category `array`, adapts Ruff
[`invalid-index-type` / RUF016](https://docs.astral.sh/ruff/rules/invalid-index-type/).
Pinned source and fixtures from Ruff revision
`dc988f67760053f7e7e2456dff2aed146b6accb9` are retained with their license and
hashes in `build/implicit-index-conversion-work/UPSTREAM-RUFF.json`.
No differential Ruff executable test is claimed.

Python rejects non-integral sequence index types. FreeBASIC instead permits
Single/Double expressions and selects an Integer conversion before native
subscript offset calculation. This policy reviews that implicit conversion;
it does not declare valid FreeBASIC to be a language error. Exactly integral
floating literals also qualify. Rounding and target representable range need
review, and an explicit truncation can change behavior. No rewrite is offered.

The consumer uses the original expression type and actual selected Integer
snapshot, not a variable name, literal spelling or reconstructed byte offset.
It covers fixed/dynamic/descriptor arrays, dimensions, fields and WITH access,
reads and writes, strings including fixed/ZString/WString/UString storage,
and qualified pointers. Explicit integer results remain distinct. User-defined
subscript operators are outside the native family. An object supplying an
intentional integer cast is accepted and stays quiet. Written unevaluated
indexes retain this source type policy; no executed conversion is claimed.

## Compiler observations

The three changed compiler units are parser-expr-variable.bas,
semantic-expressions.bas and semantic-model.bas. The producer also reconstitutes
one discarded parent prerequisite object from its exact retained recipe.
It rebuilds no RTL and changes no canonical compiler source. The unchanged
baseline matches the sealed parent after PE timestamp/checksum normalization.
The parser baseline uses its original header search recipe; later semantic
headers alone do not reproduce that older object byte for byte.

Arrays already retain original/selected indices. Strings and pointers now
retain the selected value immediately after hCheckIntegerIndex and before
string/element address scaling. Exporting the snapshot does not create a cast,
clone a runtime expression or change the selected result. Native UDT [] calls
never enter this observer. Per-frontend counters reset with expression state.

Full models advertise `native-index-conversion-inputs`. Each result E owns:

```text
K expression <result> native-index-kind array|string|pointer
K expression <result> native-index-rank <rank>
K expression <result> native-index-original:<zero-based-dimension> <original-E>
K expression <result> native-index-selected:<zero-based-dimension> <selected-E>
H expression <result> expression <original-E> native-index-conversion:<dimension> <selected-E>
```

The global namespace owns `native-index-counts:<module>`, an escaped five-field
payload: version1, array groups, array dimensions, string groups and pointer
groups. Zero counts are explicit. The consumer cross-checks complete dimensions,
typed pairs, statement/module ownership, target Integer storage, old source
receipts and independently captured counts. Whole-group deletion still refuses
when a forged lower count is supplied but the original subscript remains.
Findings and physical source sites are staged before atomic publication.

The native storage reader formerly rejected every UDT pointer index, although
FBC accepts a selected integer cast. Its bounded extension requires the new
capability, exact original/selected pair, integral result, same source owner
and exact edge. Older models retain their refusal boundary. The private Python
reference reader adopts the same proof; six healthy/damaged paired controls
verify it. No cast is inferred from a procedure or type name.

## Qualification and adoption

`build/implicit-index-conversion-work/IMPLICIT-INDEX-READY01.json` is the final
identity and evidence manifest. It binds:

- 11 target/transport models and 135 exact sites across Win64, Win32 and Linux
  x86-64, including binary transport, macros, custom operators and storage types.
- 23 policy/completeness controls, including atomic refusals, live export,
  disabled semantics, ignored selection and unchanged fix bytes.
- Six native/reference reader cases for intentional object index conversions.
- Three explanation/suppression/empty-model controls.
- 58 native finite rounding/offset comparisons at O0 and O2. These use
  independently tabulated quarter fractions in the default Windows environment.
- 24 full/off compiler comparisons with byte-identical generated C and console
  diagnostics on the three target models.
- Two inherited-rule analyses with 12 unchanged sites, clean installed strict
  text/style lint on 28 BASIC inputs, six consumer/compiler/reference patch
  replay checks and exact regeneration of all five registry outputs.

The SDK include trace records 743 actual inputs and verifies every private
BASIC overlay was selected. Three unchanged ancestor modules are copied only
to defeat relative include shadowing in this thin overlay; they need no shared
source patch. Actual project paths agree with the source graph. Two inherited
unreferenced modules remain listed as possible source inputs, not compiled
dependencies. The fresh include manifest identifies the actual dependency set.

Adopt the eleven changed consumer files, six-file compiler patch and one-file
reference-reader patch together above the sealed decimal packet EB114F24.
Preserve later shared parser/reader edits during composition. Keep one dispatch
entry and explicit-only registration with its generated accepted-model input
contract. The dedicated integration task owns shared placement, combined
qualification, installation and official inventory credit. This private packet
does not close the global task or claim new installed acceptance.

<!-- end of UPSTREAM-IMPLICIT-INDEX-HANDOFF.md -->
