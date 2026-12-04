# FBL-CTOR-005 redundant member initialization handoff

Date: 2026-10-24  
Owner: hard-rule producer  
Integration owner: dedicated integration task

## Outcome

clang-tidy `readability-redundant-member-init` is implemented privately for
FreeBASIC as explicit analyzer rule `FBL-CTOR-005`. The shared linter source,
installed linter, compiler, and upstream inventories remain unchanged.

C++ member initializer lists have no direct FreeBASIC equivalent. The
source-faithful FreeBASIC case is a physical, zero-argument `Base()` statement
that selects the same immediate base default constructor which the compiler
would invoke implicitly when the statement is absent. The rule recommends
removing that redundant statement. No automatic rewrite is offered.

The rule requires the exact source constructor, source derived type, immediate
base type, compiler-linked default constructor, selected callee, receiver
storage, source call, written argument count, base relationship, source token,
and physical statement ownership. The selected default constructor may declare
optional parameters, but the source call must write no arguments.

Explicit arguments, copy or incomplete constructors, delegating calls,
ambiguous callees, missing default-constructor links, synthetic compiler calls,
and non-physical statements remain quiet. Macro-produced calls also remain
quiet, including an empty macro argument nested inside the physical `Base()`
source range. Body assignments are not treated as an analogue because their
Let, constructor, or destructor effects can differ.

## Upstream evidence

- Project: LLVM clang-tidy
- Revision: `dc3e2624849a453d7961384d9dd2cb07a38e29dd`
- Revision receipt SHA-256: `ED1B91ECE6ED53A074FF7790926BE217D0C92927E1687D0656B8006D8AA815DD`
- Checker SHA-256: `7DC406AB42C8C20AA3B82E425E15538A552DCE2CD6159FFA464046538925C85F`
- Checker header SHA-256: `F061136C65C826C7F732EBFD0D0E443D8D894E738325F69C95177256E630D7CA`
- Upstream test SHA-256: `5149A2D729EEA10E292B448EC7FEF1656701A2975487BFBE5567B3B7BCC13F35`
- Upstream documentation SHA-256: `B6DA6A667618F595833B8AB3D6EE3E984D38837C63CF222B82DC7B9D0A8FDAC8`
- LLVM licence SHA-256: `8D85C1057D742E597985C7D4E6320B015A9139385CFF4CBAE06FFC0EBE89AFEE`

Pinned checker source, header, tests, documentation and licence are under
`build/redundant-member-init-work/upstream`. Official documentation:

- `https://clang.llvm.org/extra/clang-tidy/checks/readability/redundant-member-init.html`

## Implementation

The new module is
`build/redundant-member-init-work/candidate/src/fb_linter_redundant_member_initialization.bi`,
19,144 bytes, SHA-256
`42E52D2BD1F8F658AE9D667DC76F7749860EF038486ED896A225A2F7105140B3`.
It indexes macro intervals once, uses bounded binary lookup while evaluating
source calls, accumulates findings privately, and publishes only after the
complete analysis succeeds.

Schema 27 already supplies the required type relationships, constructor
identity and definitions, selected calls, written operands, receiver storage,
lowered expression trees, physical statement tokens, macro origins, and source
locations. The rule requires `lowered-ast`, `statement-opening-tokens`,
`macro-reference-origins`, and `procedure-typing-inputs`. No FBC or semantic
reader change is needed.

The optimized multithreaded candidate is
`build/redundant-member-init-work/compile/fb_linter-redundant-member-init.exe`,
13,572,889 bytes, SHA-256
`A4BFFB2C9893DF1DEC1A4DD9386D584D466B66BCD6D17B7131EE69C34B207197`.
`BUILD-RECEIPT.json`, SHA-256
`B5A7FB8D0E08B8250F5DAD13D4E8A9177071BF93079DECE91DAB78405A56AFAA`,
records the successful `-w all -exx -mt -gen gcc -O 2` build. The final build
log contains no warning naming the new rule or module. Existing native compiler
warnings elsewhere in the monolithic program remain outside this packet.

The installed linter checked the four changed FreeBASIC files with zero errors.
It reported only the same two existing `FBL-SEC-004` findings in the candidate
main file. `SOURCE-LINT-RECEIPT.json`, SHA-256
`706AD31F4B8A30AC720D8DAE0455BCEDFE9EDB4B6201AF403D1276B8081A6D17`,
records that baseline parity.

## Qualification

`build/redundant-member-init-work/QUALIFICATION.json`, SHA-256
`45AA4BC3464D5D5B98213092FA1625A77C3AAB9E98754BF2906B4AD65D54D5F9`,
records 21 passing focused cases:

- exact positive findings for redundant zero-argument base calls
- explicit argument, copy, incomplete, delegating, ambiguous, synthetic, and
  missing-link controls
- physical macro ownership, including an empty nested macro argument
- source-line suppression and physical include ownership
- Windows win64 and win32, Linux, binary and text semantic transport
- jobs 4, combined-engine routing, lint-engine isolation and explicit-only default
- unchanged source under `--fix`
- refusal when semantic analysis is disabled
- atomic zero-finding refusal when a required capability is removed
- rule, analyzer and explanation discovery
- exact installed-baseline parity for neighboring `FBL-CTOR-001..003` output

The primary probe reports findings at 22:5 and 46:5. The macro probe reports
only its physical non-macro case at 44:5, while the empty macro argument at
36 remains quiet. The included-source case reports at 21:5 in the included
file. Suppression qualification explicitly uses `--no-config
--honor-suppressions` because the repository configuration disables source
suppressions by default.

No unrelated broad suite was repeated. The qualification runner is
`build/redundant-member-init-work/qualify_redundant_member_initialization.ps1`,
SHA-256 `EF3FE8FB5363E504B566C8D94B6E911EC2CF46FCDFC0A7B82FB4407844D076FA`.

The installed linter SHA-256 remains
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.
The semantic producer SHA-256 remains
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.

## Adoption

The text patch is
`build/redundant-member-init-work/FBL-CTOR-005-redundant-member-initialization.patch`,
28,884 bytes, SHA-256
`6D8E5A4D585CB545FD535116CC5F405D46860EFF330E87DFD11C78B179095393`.
Strict `git apply --check` and actual `git apply` both pass against a scratch
copy of the sealed shared preimages. All ten applied files match the candidate
after newline normalization. `PATCH-APPLY-RECEIPT.json`, SHA-256
`F03BE0C4B8B59497DAAC07C24D0DD79110E0FD14D647C2BF948DE896DB283020`,
records that proof.

An exact byte overlay is provided as
`FBL-CTOR-005-redundant-member-initialization-overlay.zip`, 213,084 bytes,
SHA-256 `28F3EDE6090974ABF49706292F9787AB6EFA9A4B24DFE70E6F41BD4C4D348D08`.
`ADOPTION-MANIFEST.json`, SHA-256
`E0C707BE7E5816F26DB49228331A3EACD794D0FD629F797AAE141CC03663E77E`,
contains exact before, after and normalized hashes for all ten paths. All shared
preimages matched at packet seal time.

The patch contains the new analyzer; main, semantic-contract, dispatch, policy,
rule-catalog and check-catalog hooks; the generator description; and the two
generated documents. Generator check reports 808 rules. The check registry
reports 360 checks, including 93 analyzer rules, 304 lint routes, 52 analyzer
routes, and four shared routes.

Integration must recheck preimages before adoption. If another READY packet has
changed a shared hook, merge this additive delta and regenerate the catalogues
instead of overwriting the newer file. The dedicated integration task owns
shared adoption, the upstream inventory row, combined qualification,
installation, rollback proof, and the final installed hash.

## Resource cleanup

Two failed-build intermediates remain in the private candidate source directory:

- `fb_linter.fbc-00006C20-0DC63990.c`, 65,669,632 bytes
- `fb_linter.fbc-00006C20-0DC63990.fbc-00006C20-0DC63990.asm`, 42,466,813 bytes

Their removal was attempted only after exact path and size validation, but the
execution safety layer rejected the deletion. They are reproducible and are not
part of the adoption packet. Integration may remove them manually after
confirming the same paths. Retain the qualified executable, authored sources,
fixtures, qualification runner, upstream evidence, receipts, patch, and exact
overlay.

<!-- end of UPSTREAM-REDUNDANT-MEMBER-INITIALIZATION-HANDOFF.md -->
