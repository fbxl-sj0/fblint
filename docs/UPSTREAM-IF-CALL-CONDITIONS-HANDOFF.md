# Original repeated-call conditions

The medium worker's private packet expands existing lint rule FBL-BOOL-025
for Clippy `same_functions_in_if_condition`. It compares multiple, nested and
indirect selected calls across the entire compiler-owned IF/ELSEIF chain.
It also fixes false positives caused by different discarded IIF operands.
No shared implementation source, catalogue, version or installed image was
changed by this packet. Dedicated integration owns adoption and promotion.

Work: `C:/fblint/build/if-call-conditions-work`.

## Qualified identities and adoption

| Item | SHA-256 |
| --- | --- |
| Private consumer `fb_linter.exe` | `524EFC1B0C6666957F535A2921D921B4C1C09BB608431814DD3D8F096459B21C` |
| Private producer `fbc-original-calls.exe` | `E83416CF5A89652D38DDEB67F4B50ED75B3C4198A4ED3C7B3E56A0D504CF9D81` |
| Consumer adoption patch | `7CDC866151853C180D607BA46A20DC2446CD2B2E60440E74D2AFEEDC0B2C9F8D` |
| Compiler `original-call-compiler/original-calls.patch` | `DA895DE8527355EF274E6FC002903B276BE5D9305B92241D2B6B9FA04C27487A` |

Both patches pass nonmutating applicability checks against the current main
trees. The consumer patch changes only the existing explanation, two IF-chain
modules, two new focused modules and two maintained test files. The compiler
patch changes `tooling/semantic-model.bas` and `ast/nodes/ast-node-call.bas`.
Apply the compiler observation patch together with the consumer capability
requirement. Neither patch adopts the rest of the private source snapshot.

The frozen source graph contains 647 shared BASIC/JSON inputs from unreleased
.268, including peers' pending work and 807 IDs. No new ID is added. BUILD04
pins 651 inputs including the two new modules, SDK and controller. Integration
must reconcile its current source graph and run the combined build and tests.
The installed .267 checkpoint remains 123 complete and 463 open of the
original 586. This packet offers one pending mapping; no official inventory
credit was taken. The opening .263 audit summary is older than that checkpoint.

`IF-CALL-READY01.json` pins the final receipts, sources, original references,
models, patches and this handoff. `IF-CALL-STORAGE01.json` records removal of
owned regenerable outputs after process and exact path/hash checks. One
consumer image and one producer image remain. Earlier READY packets are
unchanged.

## Compiler facts and rule behavior

The full-provenance capability `original-call-snapshots` preserves immutable
CALL metadata before folding can discard CALL/ARG nodes. It records the
selected target, static virtual interface, arguments, formal identities,
selected types, passing modes, omitted defaults and original inputs. It
retains the original receiver identity through returned-UDT materialization
without changing AST ownership or executable operations.

K `original-call` contains kind, argument count and callee-input kind. K
`original-call-argument:N` contains passing mode, default flag, selected dtype
and input kind. H relations carry remappable targets, source inputs, formals
and subtypes. An independent module-global H marker covers each source CALL.
Explicit argument availability distinguishes source, native, default and
unsupported inputs. Full typed CALL/header/marker coverage is required before
any warning can be published.

Implicit receiver and indirect-callee shapes preserve selected typed
VAR/IDX/DEREF/OFFSET/FIELD/ADDROF/CONV/operator/constant trees when separately
parsed input E records do not exist. The `v1:` keys are length-delimited,
limited to 2048 bytes, and contain module-local symbol comparison tokens.
They are compared only within the same actual module and IF block. They are
not globally remapped entity references. Shape work is bounded by 65536 units
per call and depth 64; unsupported shapes remain explicitly unsupported.

Consumer keys preserve order, callee expressions, receivers, formal identities,
selected conversions, original IIF tests and both arms. They do not equate
changed discarded arms with the selected folded leaf. Direct, indirect,
virtual, overloaded, ByRef-returned, string, factory-returned and array-member
receivers have native coverage. Multiple earlier matches are found through a
chain-local hash index with exact string equality; nested and sibling chains
remain independent. Index admission and retained key storage are bounded at
128 MiB, in addition to existing work/depth/key limits and atomic publication.

BOOL-008 and BOOL-010 keep their adjacent stable-value behavior and precedence.
Expanded root predicates are excluded as in the original checker; supported
physical predicates with macro arguments remain eligible. Each later matching
ELSEIF receives the established native warning site. Clippy groups matching
conditions into a multispan diagnostic at the first condition, so grouping and
primary site intentionally follow the existing FreeBASIC reporting convention.

This is a structural copy/paste review. It does not prove call purity, equal
results, unreachable branches or redundant execution. Unsupported opaque
expressions retain conservative silence, with the existing selected-node
fallback where sufficient facts survive. No target is guessed and no fix is
offered. This is not an unrestricted structural matcher for every possible
FreeBASIC AST form.

## Focused evidence

All 58 focused controls pass:

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| IF-CALL-NATIVE01 | 4 | 23 independently marked sites on GCC Win64/Win32/Linux and binary Win64 models; changed inputs/callees/receivers, macros, dead IIF arms, virtual/indirect/array/factory cases and separate chains |
| IF-CALL-FOCUSED01 | 20 | Eight retained native CLI checks for BOOL-025 and unchanged BOOL-008/010; twelve exact generated-code comparisons against installed producer in off/full/bindings modes on GCC Win64/Win32/Linux and GAS64 |
| IF-CALL-CONTRACTS01 | 19 | Healthy footer recount; four unavailable capabilities; eight missing call receipts; three duplicate receipts; reduced bindings/expressions; stale source, all refusals atomic |
| IF-CALL-PROTOCOL01 | 9 | No rewrite/fallback, lint/analyzer ownership, physical included sites and suppressions, actual two-root jobs1/4 ordered parity, strict lint of four generated inputs |
| IF-CALL-LINT01 | 1 | Nine changed/authored BASIC files pass installed strict source lint, 0 errors/warnings/info |
| IF-CALL-PRODUCER01 | 4 | Variadic/unrelated and unevaluated calls, complete actual two-module observations, 24 exact serial-model findings, strict boundary fixture lint |
| IF-CALL-ADOPTION01 | 1 | Both patches pass current applicability checks; updated maintained reader passes strict source lint |

The final maintained call fixture expectation is 20 sites: original physical
sites retained, new multi-call and nested-call warnings at lines 120 and 215,
and macro-generated predicate line 82 excluded. The reviewer fixture has the
original call warning at line 50 plus overloaded comparison at line 74.
The adoption patch updates those expectations and replaces five old faults
in discarded selected-N data with eight faults in the authoritative original
call receipts. The full maintained reader suites were not executed here;
integration must rebuild that reader and run the updated suites. The focused
native consumers, actual malformed wire packets and retained policy sites were
executed directly. Failed prototype build/controller receipts are not final
qualification evidence; BUILD04 and COMPILER08 are final.

## Producer build provenance and limits

The producer uses the exact 189-object archived stage22 link graph and rebuilds
only the two changed units against frozen compiler includes. The graph's old
`build/source-facts` runtime directory was retired. The current project runtime
archive could not reproduce that link. The driver therefore selects the SDK
linker explicitly with `-BC:/FreeBASIC/bin/win64/` and uses SDK fbrt0/libfb.a.
No runtime source was rebuilt and nothing was installed.

An untouched relink with this SDK runtime is not byte-identical to installed
producer `4A9238FD`, even after PE timestamp/checksum normalization. COMPILER08
records this limitation rather than claiming exact executable reproduction.
Before rebuilding the changed units it proves identical complete semantic
model, diagnostics and generated C for the native corpus on Win64, Win32 and
Linux against the installed producer. The changed producer then passes the
twelve backend/mode code comparisons and focused semantic tests above.
This is bounded observation/backend parity, not an installed-runtime or
whole-compiler qualification. Integration should rebuild with its chosen
qualified runtime and repeat combined acceptance before promotion.

The original implementation, dispatcher, UI tests, expected diagnostics and
MIT/Apache licenses are pinned at Clippy revision
`953370a5d631cb7f56ba2d9c37394a29976882bf` in `upstream-sources.json`.

<!-- end of UPSTREAM-IF-CALL-CONDITIONS-HANDOFF.md -->
