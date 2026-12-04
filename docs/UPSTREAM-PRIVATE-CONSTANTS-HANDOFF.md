# Complete private constant uses: private integration handoff

Owner: `01a11122-c112-7b00-9ebe-3a57f9e92562`. Packet:
`C:\fblint\build\unused-constants-work`, above private-procedures READY `7EB51F02`.
Existing rule: `FBL-DATA-002`. Profile membership is unchanged.
Consumer: `216BCDFED2F5F3718EC088551F6A58A36BD3FB5726613BF5DCCEAD3817C73452`.
Reused producer: `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`.
The final exact pin set is `PRIVATE-CONSTANTS-READY01.json`.

## Behavior and upstream reference

Private module/namespace constant declarations are now reviewed across the
accepted translation unit, including headers, continued and compound/colon
declarations and generated declarations with verified macro invocation sites.
The previous root-path report exclusion is removed. SDK source remains excluded.
Public/default-public, member/enum-owned and local constants remain outside
this private module policy; it makes no project-wide public API claim.

Accepted native declaration groups supply every candidate's symbol, storage,
private visibility, owner and original site. References are joined by canonical
symbol identity. Physical B references retain folded/unevaluated uses, argument
defaults, array bounds, selected CASE values and assembler uses. Generated MR
references retain macro uses. A selected DEFINED probe uses the declaration's
existence even without an ordinary expression B reference; its PPT symbol now
preserves that dependency. Original preprocessor identifier-symbol facts also
retain selected condition uses. No source name search, identifier token guess,
value inference or case-insensitive spelling match establishes a use.

The use index is built only when the constant rule is enabled. It replaces the
provider's unconditional macro-reference tally and its shared binding Boolean
with one focused physical/macro/preprocessing index. Missing required native
capabilities, malformed selected symbol links, incomplete declaration groups,
missing report coordinates and stale source refuse before publication. Sources
are verified before classification and again before pending findings publish;
existing finite work and publication budgets remain in force.

This remains reference-based analysis of the selected translation unit. A
reference from another unused declaration still counts. Other translation
units, inactive configurations, host string lookup and ABI conventions are not
inferred. No deletion or source rewrite is offered. Broader header coverage
applies when the existing rule is enabled; no profile toggle was changed.

The original Rubberduck checker, test and license are pinned at
`fae50adab188126a5e7d2a1cefc3328cc18af482` in `upstream/PIN01.json`.
Reference: [ConstantNotUsedInspection](https://github.com/rubberduck-vba/Rubberduck/blob/fae50adab188126a5e7d2a1cefc3328cc18af482/Rubberduck.CodeAnalysis/Inspections/Concrete/ConstantNotUsedInspection.cs).
The original no-reference policy transfers through native FreeBASIC identities;
VBA exposed-class and host conventions are not guessed from BASIC source names.

## Existing compiler facts and qualification

The actual producer probe confirms that folding, SizeOf type-only operands,
preprocessing values and assembler constants already export native B uses;
consumed macros export MR references, and DEFINED exports its exact PPT target.
Therefore no compiler rebuild, new fact, schema, runtime or parser change is
needed. The sealed private-procedure producer is reused in place. Its existing
historical object/header boundary does not qualify the current shared compiler.

All 37 focused checks pass on the exact pair: direct4, project2, edges4,
controls13, workflows8, native1, neighbors4 and adoption1.

Four Win64 native-text / Win64 stable-v1 binary / Win32 stable-v1 text / Linux
native-text cases each report ten exact sites. Those include strings, private
headers/namespaces, compound/colon/continued declarations and a generated
declaration. Controls retain folded, type-only, preprocessor, macro, assembly,
default, bound and CASE uses; the DEFINED-only declaration stays quiet.

Three encodings preserve both same-line declaration sites after a non-ASCII
literal. A private test-prefix/inc header proves SDK exclusion while the root
project constant still reports; no installed SDK file was modified. Actual
two-root jobs1/2 runs retain the same three findings and one shared-header site.
Twelve atomic refusals plus their baseline cover unavailable capabilities,
missing declaration groups/inputs/end markers/coordinates, bad preprocessing
targets/domains, a bad source digest and stale includes.

Eight automatic-model, worker, ignore, no-semantic, configuration, suppression
and no-write-fix workflows pass. A native program observes three folded/type/
preprocessing dependency results while the genuinely unused constant reports.
FBL-DATA-003/005 retain the same two sites on parent/current consumers. Disabling
the constant-only preprocessing capability still permits their selected checks,
proving independent feature demand. The explanation is checked.

Strict installed source lint checks 21 BASIC files, including the
owned SDK-boundary fixture: errors0, warnings4, all inherited main-program
help/pattern text. The changed provider/helper have no findings. Consumer
compilation streams assembly and retains runtime checks. Owned generated C and
consumer/native objects were removed, freeing 112050422 bytes.
No producer copy, source tree copy or executable archive was made; no unrelated
broad suite was run.

## Adoption boundary

`private-constants-consumer-adoption.patch` replays three exact changes over
the sealed private-procedures parent: the private-use provider, its focused
constant-use helper and the existing explanation. The patch passes byte-exact
preimage/postimage replay. FBL-DATA-003/005, registry/default membership and
reader grammar remain unchanged. No compiler adoption patch is needed.

Dedicated integration owns shared composition, combined acceptance, official
upstream mappings, versions and installation. Shared application0, combined
acceptance0, installed0 and inventory credit0 are claimed here. The full global
campaign remains active.

<!-- end of UPSTREAM-PRIVATE-CONSTANTS-HANDOFF.md -->
