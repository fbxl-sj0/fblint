# FBL-PTR-054 crosspointer_transmute handoff

Date: 2026-10-24  
Owner: hard-rule producer  
Integration owner: dedicated integration task

## Outcome

Clippy `crosspointer_transmute` is implemented privately for FreeBASIC as
explicit analyzer rule `FBL-PTR-054`. The shared linter source, installed
linter, compiler, and upstream inventory remain unchanged.

Rust Clippy checks transmutes in both directions between `T` and a raw pointer
to exactly the same `T`. Rust separately rejects unequal-size transmutes.
FreeBASIC has no direct transmute intrinsic, so this packet recognizes the
transferable operation: compiler-selected C `memcpy` of one complete
pointer-width representation between direct source-owned scalar `T` and
`T Ptr` storage.

Both directions are covered. The rule requires exact primitive identity,
matching declaration and expression types, one pointer level, source-owned
scalar variables, target-selected storage widths, original address operands,
and a constant copy size equal to the target pointer width. The implementation
reuses the accepted `FBL-PTR-045` call, address, target-width, size, and source
location predicates without changing that rule.

Partial and dynamic copies, pointer-to-pointer and value-to-value copies,
different primitive types, `Any Ptr`, aggregates, arrays, fields, ByRef
aliases, temporaries, managed or lifecycle-bearing values, compiler storage,
local same-name procedures, explicit `CPtr` or `Cast`, and ordinary assignment
remain quiet. No automatic rewrite is offered.

## Upstream evidence

- Project: rust-clippy
- Revision: `4e2a51faef383650d36a282d0b04b86c83e9d773`
- Revision receipt SHA-256: `095D5D95682D1CF15413C664BAA18D659005A03CD5568B72735CFE1B823CBC12`
- Checker SHA-256: `37DA6B54F5B1ECA13D482E4A6D3CFBAEF8CEF2B330FDEB8A0DB5F1A21093499B`
- Transmute dispatcher SHA-256: `560BD916E29D4F08E2171CC07041C61ECEF62472DD662FEF269E2F3452989630`
- UI source SHA-256: `3BD13F637741B9B280AA2800C2F6D821E5364A4BA1A6BA6E070AD234CEA97E93`
- UI stderr SHA-256: `E406BB87F83621CBE5F542DBADB27082F4DF9B5E2BED3F211F600D8DBDD0D478`

Pinned source, tests, copyright, and Apache/MIT licences are under
`build/crosspointer-transmute-work/upstream`. The official documentation is
`https://rust-lang.github.io/rust-clippy/master/index.html#crosspointer_transmute`.
The pinned checker is
`https://github.com/rust-lang/rust-clippy/blob/4e2a51faef383650d36a282d0b04b86c83e9d773/clippy_lints/src/transmute/crosspointer_transmute.rs`.

## Implementation

The new module is
`build/crosspointer-transmute-work/candidate/src/fb_linter_crosspointer_transmute.bi`,
SHA-256 `D2CED245CBFB9AE5C21A8F54BBB7522094C43E1F1F0926765563A7182B9DA78C`.
It performs bounded work, accumulates findings privately, and publishes only
after the full semantic pass succeeds. Missing or inconsistent compiler facts
produce an operational refusal with no partial findings.

Schema 27 already supplies the required selected-call identity, formal ABI,
original argument inputs, address provenance, symbol ownership, declaration
types, expression storage widths, constant values, target pointer width, and
physical source location. No FBC change or semantic reader change is needed.

The optimized multithreaded candidate is
`build/crosspointer-transmute-work/compile/fb_linter-crosspointer-transmute.exe`,
13,571,281 bytes, SHA-256
`1C81639AE49A570615DC27DB01519B2FE95A8AB2A7D7B23EF7A47B8B64A07F5E`.
`BUILD-RECEIPT.json`, SHA-256
`A6CBD92D1ED2D9EC3698B4640097C74D0648CD82BB8DFD956B7AB2419129BDAA`,
records the `-mt -gen gcc -O 2 -exx -w all` build. The existing monolithic
generated-C warnings do not name the new routine.

The first build used the checkout compiler with an incomplete checkout runtime
library and failed at link with unresolved `fb_*` symbols. This was classified
and retained as `FAILED-BUILD-RECEIPT.json`, SHA-256
`288FCD8FC25D44C466482D32F0A378F27CACAACF5C8E46794F00A0D92C95AE10`.
No source change was made in response.

## Qualification

`build/crosspointer-transmute-work/CROSSPOINTER-TRANSMUTE-QUALIFICATION.json`
has SHA-256
`6ECFDB0B4803A482C38EAE19EFEA535B54D55BF713411D245511DC1B85F50B99`.
All 17 focused cases pass:

- Win64, Win32, and Linux semantic models in text and binary transport
- exact findings at fixture lines 18, 19, 20, and 21 only
- jobs 4, combined-engine routing, and live compiler mode
- byte-identical source under `--fix`
- analyzer ownership, with the lint-only engine quiet
- explicit-only default behavior
- refusal without semantic analysis
- atomic refusal when parsed pointer-address capability is removed
- resolved local `memcpy` lookalike rejection
- array-element, field, and ByRef-alias storage rejection
- analyzer discovery and explanation

The reused neighbor is independently pinned by
`FBL-PTR-045-NEIGHBOR.json`, SHA-256
`C82F2D63AF7C8D3C0CFFE5B9F06245C3604E630AA47944BB8E3038B215DDB3CC`.
The private candidate and installed linter produce the same single
`FBL-PTR-045` finding at line 15, column 1, and candidate jobs 1 and jobs 4
agree exactly.

The installed linter reports `files=4 errors=0 warnings=0 info=0` for the new
module and three fixtures. `SOURCE-LINT-RECEIPT.json`, SHA-256
`766F553F35A539BE772591E9157BB305868CFF8569804B68DA65741F4102FED7`,
records that source-only check. The installed linter SHA-256 remains
`6514490F3C8148B33CBA3A085E0F833BC2B5D9DB36CF45426FED7912EAA19E93`.
The semantic producer SHA-256 remains
`A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
No unrelated broad suite was repeated.

## Adoption

Apply
`build/crosspointer-transmute-work/crosspointer-transmute-adoption.patch`,
SHA-256 `F8CC033C6A5A21AB787E440C54E8E06BBC13F9BB50E81AD899D3A584C86DFF67`.
`git apply --check` passes against the pinned current shared preimages. The
patch contains ten paths: the new analyzer; main, semantic-contract, dispatch,
policy, rule-catalog, and check-catalog hooks; the rule generator description;
and the two generated documents. Generator `-Check` reports 808 rules.

The seven compiled source paths in the adoption tree are byte-identical to the
qualified candidate. Integration must still recheck the pinned preimages before
applying the patch. If another READY packet changes a shared hook, rebase this
small delta instead of overwriting the newer file.

After composing READY packets, the dedicated integration task owns shared
adoption, metadata wording, registry regeneration, both upstream inventory
rows, combined build and qualification, installation, rollback proof, and the
final installed hash.

## Resource cleanup

The failed checkout-runtime attempt produced 179,495,972 bytes of private
compiler output, all removed after the bounded failure receipt was written.
Another 10,094,066 bytes of reproducible private logs, model files, generated C,
and disposable fixture executables were removed after qualification. The
qualified candidate executable, authored sources, fixtures, scripts, upstream
evidence, receipts, adoption tree, and patch are retained.

<!-- end of UPSTREAM-CROSSPOINTER-TRANSMUTE-HANDOFF.md -->
