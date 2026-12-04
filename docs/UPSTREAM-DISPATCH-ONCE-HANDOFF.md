# dispatch_once_t declaration storage

The medium worker's private packet implements clang-tidy
`darwin-dispatch-once-nonstatic` as proposed explicit-only lint FBL-THREAD-008.
It checks compiler-selected `dispatch_once_t` declarations, without requiring
a dispatch call. Shared implementation inputs and installed tools are unchanged.

Work: `C:/fblint/build/dispatch-once-work`.

## Identities and adoption

| Item | SHA-256 |
| --- | --- |
| Private consumer `fb_linter.exe` | `82D31E377C1DE5BDC217AC8939BCC591C80B2CEAEDA5BAEB1375BCCFF35164B7` |
| Reused installed producer | `4A9238FDB96C5E5F7FF54F698F64DD5A8C24660C538A9A7CEF15AE93DF413313` |
| `dispatch-once-adoption.patch` | `A76F63481838224D5BACB6E27A55BDFC9F7DDD0524004C5DD7028D28953F0805` |

The patch adds one focused consumer module and changes only its include and
explanation, contract-retention hook, rule catalogue, explicit-selection policy,
dispatch hook, generated check catalogue and RULES documentation. It passes a
nonmutating applicability check against the current main tree. It does not
adopt the complete private snapshot. Integration owns registry reconciliation,
combined qualification, installation and inventory credit.

The frozen baseline is the unreleased .268 shared graph: 647 BASIC/JSON inputs,
807 IDs and 359 providers. The private graph has 808 IDs and 360 providers.
BUILD02 is final, with 650 exact source/SDK/controller pins and no input drift.
The prototype BUILD01 was rejected for a reserved parameter identifier; that
identifier was corrected before the qualified build. No compiler rebuild or
compiler source change is needed. One private consumer image remains and no
producer copy was made.

`DISPATCH-ONCE-READY01.json` pins the sources, preimages, reference manifest,
models, controllers, final receipts, patch and handoff.
`DISPATCH-ONCE-STORAGE01.json` records bounded removal of owned regenerable
outputs after exact path/hash and process checks. Earlier READY packets remain
unchanged. The installed .267 checkpoint remains 123 complete and 463 open of
the original 586; this one proposed mapping is pending integration. The older
.263 audit opening summary is stale relative to that checkpoint.

## Original policy and native implementation

LLVM's [original checker](https://github.com/llvm/llvm-project/blob/adfd81be40d889d9bf44c0bcaea61b52fc52cbd3/clang-tools-extra/clang-tidy/darwin/DispatchOnceNonstaticCheck.cpp)
matches automatic variables and parameters whose printed type is exactly
`dispatch_once_t`. It also diagnoses Objective-C instance variables, and
explicitly leaves ordinary record fields alone. Its matcher does not require
an actual call or gate on the compilation target. The original source, header,
UI test, documentation and LLVM license are pinned at revision
`adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in `upstream-sources.json`.

The native rule identifies the actual compiler-selected global typedef
`DISPATCH_ONCE_T` using its qualified symbol identity. Identifier case follows
FreeBASIC resolution. An alias to this type remains a distinct written alias;
another namespace's same leaf name is distinct. The consumer never searches
declaration text for a type name or recovers a typedef from an integer width.
It does not certify an arbitrary user declaration's Darwin ABI.

The selected alias and value must have the same full dtype and subtype.
Added pointer levels or qualifiers, array declarations, constants and ordinary
fields are excluded. Actual typedefs retain their own selected representation.
Automatic source variables require native local storage and attributes, with
bounded lexical-scope ownership up to the actual procedure. Static, global,
shared and external storage, reference variables and generated parameter/result
proxies are distinct. Value parameters warn in prototypes, definitions and
callback signatures, including unnamed parameters. BYREF preserves the
caller's object, and pointer/descriptor parameters are distinct from a token
copy. FreeBASIC has no native Objective-C ivar declaration counterpart.

The warning is anchored at the native value declaration or formal span, and
at the physical invocation for generated declarations. This follows existing
FreeBASIC declaration reporting rather than reconstructing C++ type-specifier
locations. Grouped declarations retain separate native value sites. It is a
declaration policy on every target where the matching typedef is declared;
Darwin is not inferred from a filename or routine spelling.

Required capabilities are `selected-type-alias-inputs` and
`type-alias-declaration-sites`. The existing shared index validates independent
H/K observations, counted module closures, declaration/reference kind, array
rank, parameter mode, source ownership and original locations. Missing or
contradictory facts refuse before publication. Source revisions are verified
and findings are staged atomically. Work and depth use existing explicit
limits; the rule permits at most 100000 pending sites and 64000000 work units.

The rule gives advice only. Unlike LLVM's optional insertion hint, it does
not insert STATIC, which can change initialization and lifetime behavior.
There is no API-call, threading-state or lock-coverage analysis. No alias is
expanded into another spelling and no transient storage is inferred from a
variable name.

## Focused verification

All 38 controls pass:

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| DISPATCH-ONCE-NATIVE01 | 6 | Eleven independently reviewed exact sites on Darwin/Win64/Win32/Linux GCC, GAS64 and binary models; named/unnamed/callback parameters, grouped locals, scopes and macro declarations; static/global/field/array/reference/pointer/qualifier/alias/namespace negatives |
| DISPATCH-ONCE-CONTRACTS01 | 17 | Healthy recount; two unavailable capabilities; six missing observations; three duplicate observations; wrong count; invalid site; reduced bindings/expressions; stale source. Every refusal has zero partial findings |
| DISPATCH-ONCE-PROTOCOL01 | 13 | Explanation, lint/analyzer ownership, no semantic fallback, explicit-only profile, unchanged source under fix, included sites/suppression, UTF-8 BOM/UTF-16LE exact sites, physical line remapping and actual two-root jobs1/4 ordered parity |
| DISPATCH-ONCE-LINT01 | 1 | Seven authored/changed BASIC inputs pass installed strict source lint with zero errors/warnings/info |
| DISPATCH-ONCE-ADOPTION01 | 1 | Current nonmutating patch applicability |

The profile check uses automatic compilation so the compiler receives the
optional fact requests needed by the whole profile. A raw selected-rule export
does not contain all unrelated profile facts; that prototype control was
corrected without changing production code. The selected-rule controls use
explicit exported models. Native declaration fixtures define the typedef
directly, as the original LLVM test does; they are compiled, not linked to or
executed against libdispatch. No native Darwin runtime or whole-suite claim is
made. Integration must rebuild and qualify the combined source before any
installed acceptance or inventory update.

<!-- end of UPSTREAM-DISPATCH-ONCE-HANDOFF.md -->
