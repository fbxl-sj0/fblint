# FBL-CTOR-004 default member initialization handoff

Date: 2026-10-24  
Owner: hard-rule producer  
Integration owner: dedicated integration task

## Outcome

clang-tidy `modernize-use-default-member-init`, also exposed through the
`cppcoreguidelines-use-default-member-init` alias, is implemented privately for
FreeBASIC as explicit analyzer rule `FBL-CTOR-004`. The shared linter source,
installed linter, compiler, and upstream inventories remain unchanged.

C++ constructor initializer lists have no direct FreeBASIC equivalent. The
FreeBASIC adaptation finds a source scalar field that every complete source
constructor directly assigns the same compiler-valued constant. It recommends
an in-declaration field initializer only when compiler control flow proves that
the one direct store occurs on every normal exit before any read, address use,
ByRef use, whole-receiver observation, or observable call.

The rule requires exact compiler field ownership, receiver identity, field
offset, declaration type, expression type, storage width, original assignment
syntax, value, access roles, constructor set, and normal control flow. Pointer
fields accept only a compiler-valued null pointer. Findings are reported at the
field declaration and are published atomically after the complete analysis.

Unions, bitfields, arrays, inheritance, virtual layouts, copy constructors,
managed or lifecycle-sensitive aggregates, existing field initializers,
`= Any`, incomplete constructor sets, implicit receivers, aliases, macros,
conditional or repeated stores, differing values, parameter-dependent values,
and unknown flow remain quiet. An explicit initializer on any sibling field
also excludes the whole type because moving a body store across that sibling
initializer can change observable initialization order. No automatic rewrite
is offered.

## Upstream evidence

- Project: LLVM clang-tidy
- Revision: `dc3e2624849a453d7961384d9dd2cb07a38e29dd`
- Revision receipt SHA-256: `58413AF9B138F4C552014D81D86ACCD6A352D09B959EF03007B0539EE36187DC`
- Checker SHA-256: `02A8AAFDB87F8ADD354097DA8D9AF50B1B034E9D2A532962D3CC7D0F559DB565`
- Checker header SHA-256: `E4EFC31959301A0324BFB8D79E295B3B7D43ADE8C306B7E5DAA11882E8AB137F`
- Upstream test SHA-256: `25D7DF8A8A7E97F169441DDBB94BC7F5EFCF3E879E7F32CA43C1DFEC4E3BA114`
- Alias registration SHA-256: `88141E3E29FD8D99BDED4178B32379E834525739C6B9CD11F4644E043440D021`

Pinned checker source, tests, documentation, alias registration and licence are
under `build/default-member-init-work/upstream`. Official documentation:

- `https://clang.llvm.org/extra/clang-tidy/checks/modernize/use-default-member-init.html`
- `https://clang.llvm.org/extra/clang-tidy/checks/cppcoreguidelines/use-default-member-init.html`

## Implementation

The new module is
`build/default-member-init-work/candidate/src/fb_linter_default_member_initialization.bi`,
40,428 bytes, SHA-256
`A802FE3B50461C64285DD49EA18725008B176D274C938A439A70BD875973CD19`.
It performs bounded indexing and flow work, rejects incomplete evidence as a
unit, accumulates findings privately, and publishes only after all candidate
types and constructors have been checked.

Schema 27 already supplies the required aggregate field order, constructor
identity and definitions, direct source writes, lowered expression trees,
source access roles, declaration locations, constant values, exact storage
types, receiver variables, CFG edges, reachability and normal exits. No FBC or
semantic reader change is needed.

The optimized multithreaded candidate is
`build/default-member-init-work/compile/fb_linter-default-member-init.exe`,
13,594,419 bytes, SHA-256
`AD5A214AF86AD9A1B64A3D7A36C4E7A4F0B813D5C71654E0C1A7B671A8BE10E9`.
`BUILD-RECEIPT.json`, SHA-256
`18954CDED9C8D60958D04266971F69263AEA656C41625EBAEFE0B8FAEFD81E7C`,
records the successful `-w all -exx -mt -gen gcc -O 2` frontend and native
builds. The installed linter reports no errors and the same two existing
`FBL-SEC-004` warnings for the four changed FreeBASIC source files as for the
shared monolithic main file.

## Qualification

`build/default-member-init-work/QUALIFICATION.json`, SHA-256
`608C6CE7333004C1608ACEF5172EE01B54594DE39733A1157475B4B9D3A3ECB9`,
records 23 passing focused cases:

- exact positive findings for Integer, Boolean and null pointer fields
- differing, conditional, repeated, parameter-dependent and observed stores
- call-before-store and call-after-store ordering
- implicit receiver, macro, `= Any`, existing initializer, sibling initializer,
  managed scaffold and missing constructor exclusions
- Windows win64 and win32, Linux, binary and text semantic transport
- jobs 4, combined-engine routing, lint-engine isolation and explicit-only default
- unchanged source under `--fix`
- refusal when semantic analysis is disabled
- atomic zero-finding refusal when direct-source-write capability is removed
- rule, analyzer and explanation discovery
- installed-linter source check with zero errors and baseline warning parity

The candidate and installed baseline also produce identical diagnostics for
all 46 findings in the focused neighboring fixtures for `FBL-CTOR-001`,
`FBL-CTOR-002`, `FBL-CTOR-003`, `FBL-INIT-002`, `FBL-INIT-003` and
`FBL-INIT-004`. No unrelated broad suite was repeated.

The qualification runner is
`build/default-member-init-work/qualify_default_member_initialization.ps1`,
SHA-256 `1C6D1B9665BB8FED8B3E240AB1C8825F91F42A8CA9FEDE0349F2E4EF2689162D`.
It pins every executable, fixture and changed source it reads, so concurrent
integration changes cannot create a mixed receipt.

The installed linter SHA-256 remains
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.
The semantic producer SHA-256 remains
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.

## Adoption

The text patch is
`build/default-member-init-work/FBL-CTOR-004-default-member-initialization.patch`,
52,235 bytes, SHA-256
`FE16EAE0FD2532CD299EF1F807BD31DABC06E8461022B1CAAC845BD7CF917360`.
`git apply --check` passes against the sealed shared preimages. An applied
scratch tree matches all ten after files after newline normalization. Because
`git diff --no-index` normalizes CRLF when used outside a repository, an exact
byte overlay is also provided as
`FBL-CTOR-004-default-member-initialization-overlay.zip`, 216,118 bytes,
SHA-256 `700278F7C15991499CF6A8E84C3E40949C04B84973FA481FBB6F17C7A91B8A09`.
Its extraction round trip matches every qualified adoption file byte for byte.

`ADOPTION-MANIFEST.json`, SHA-256
`ED623C59F736C53F8B0D1AA87F78BA9B6F75708D5238AB1A0713DB560E86EE0F`,
contains exact before, after and normalized hashes for all ten paths. All shared
preimages matched at packet seal time. The patch contains the new analyzer;
main, semantic-contract, dispatch, policy, rule-catalog and check-catalog hooks;
the generator description; and the two generated documents. Generator
`-Check` reports 808 rules.

Integration must recheck the preimages before adoption. If another READY packet
has changed a shared hook, merge this small additive delta and regenerate both
catalogs instead of overwriting the newer file. The dedicated integration task
owns shared adoption, both upstream inventory rows, combined qualification,
installation, rollback proof and the final installed hash.

## Resource cleanup

The generated C file, semantic models, transient CSV files and apply/extraction
check trees are reproducible and may be removed after the final packet hashes
are sealed. Retain the qualified executable, authored sources, fixtures,
qualification runner, upstream evidence, receipts, patch and exact overlay.

<!-- end of UPSTREAM-DEFAULT-MEMBER-INITIALIZATION-HANDOFF.md -->
