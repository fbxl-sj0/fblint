# Clippy similar_names: easy-worker handoff

Status: privately qualified, pending combined and installed acceptance.
Target: Clippy `similar_names`. Proposed explicit-only rule: `FBL-NAME-019`.
Official inventory remains 586 open: 310 deferred and 276 partial. This packet
offers one new target, not credit for the prerequisite include/getter policies.

## Adoption

Work is in `C:\fblint\build\similar-names-work`. Shared compiler, readers, main,
catalogue, inventory, installation and other workers' packets were not changed.
The shared audit ledger contains only this worker's reservation/handoff entry.

- Consumer: `fb_linter_similar_names.exe`, SHA-256
  `57137F10069ACE48078059ACBBDE1AC29B372AA4F82FF2FA70D7CA8DD4B7D2A4`.
- Reused producer: `build/misnamed-getter-work/fbc-member-expressions.exe`, SHA-256
  `DAF6F6B40755A8B05AD6CA63817C096D726B3A21EF9ACA7A15ADD9225AA0DFA2`.
- Policy: `fb_linter_similar_names.bi`, SHA-256
  `8B3670B18063EE01989BE28AB7DC573BD013850A0935AE0550C6B6C4DCCDCD16`.
- Own-after-getter adoption: `similar-names-policy.patch`, SHA-256
  `D1985E2BE664762C740947222A1E3318C42C09DD2B1D5E24A97305E1388FBD76`.
- Combined consumer adoption: `similar-names-combined.patch`, SHA-256
  `468B334D22BB4481359ED4B50DD6536B89B63584C1CD9B47742E746E6C536274`.

`SIMILAR-READY01.json` pins final receipts, original reference, retained sources,
models and tools. `SIMILAR-BUILD02.json` is the accepted build: all 499 BASIC
inputs were stable at the frontend boundary, with zero compiler diagnostics.
BUILD01 is historical. No producer was rebuilt or copied. The combined consumer
has 701 unique IDs and retains FILE-NAME-002, INC-021, INC-022 and GET-001.
The prerequisite producer's qualification remains its own evidence, not a new
whole-compiler or native Linux execution claim by this packet.

Review/adopt the new module and narrow main/catalogue/contract-retention hooks,
qualify the actual combined/installed pair, then update only the Clippy
`similar_names` inventory row and its durable generator override. The supplied
own-after-prerequisite and combined consumer patch checks both pass. No new
compiler patch or capability is required by this rule.

## Policy

The original checker and fixture are pinned at Clippy revision
`f4260efeb5c06779a086e3d27b7cd3c6f1187ae2`. The original Apache/MIT licenses and
source URLs are retained under `reference/`. This implements the checker's
specific single-character substitution/internal-insertion predicate, not an
unrestricted edit-distance heuristic. It preserves the nine allowed affix-pair
groups, numeric-equivalence treatment, three-character pair exception, word
separator exceptions and visually similar initial characters. Exact source
spelling is preserved for diagnostics; comparison is case folded because
FreeBASIC identifiers are case insensitive.

Actual body formals are processed in native explicit ordinal order, independently
of prototype spellings and the reader's reverse retention chain. Native DECL
roots order ordinary, STATIC, FOR and implicit QB local bindings. Native scope
starts/ends and owner ancestry prove lexical lifetimes. Siblings and later parent
declarations do not combine; shadowing an identical name is not itself a warning.
REDIM of existing storage does not create another binding. Reported new names
are not remembered, just as in the original checker. Narrow suppression affects
publication, not comparison history.

Module/namespace storage, constants, members, prototypes, hidden receivers,
formal-variable aliases, array descriptors and compiler temporaries do not enter
the local-name history. Unlike Rust's expansion exclusion, this FreeBASIC
adaptation includes compiler-confirmed generated bindings, matching the existing
native single-character policy. Their honest location is the introducing macro
invocation; multiple generated bindings can share that anchor. BASIC has no
native Rust test attribute, so no filename- or procedure-name-based exemption is
invented. Users can select/ignore the rule or apply a narrow normal suppression.
There is no automatic rename.

All required quiet inputs participate in native closure and physical-source
verification before publication. Missing declaration order, scope closure,
formal roles, spellings, capabilities, reduced models and stale source refuse
without partial findings. Quiet spelling deletion still refuses after repairing
its module count, and altered quiet original case refuses despite unchanged
case-insensitive identity. Pairwise traversal, scope walks, source validation
and publication have bounded work budgets and explicit failure paths.

## Evidence and limits

All 42 focused controls pass on final consumer57137F10/producerDAF6F6B4:

- `SIMILAR-QA01.json`: 19 native, predicate, target, nonwriting and refusal
  controls. The independent ASCII oracle agrees on 195 native identifier pairs,
  including 101 positives. Original fixture translations, definition/prototype
  separation, scope order, macros, whole generated bodies, STATIC/FOR storage,
  arrays and implicit QB bindings are covered. Win32 and Linux are native
  compiler target/model checks, not native operating-system execution.
- `SIMILAR-PROTOCOLS01.json`: 14 controls for six encodings, independent names,
  case folding, narrow suppression, binary transport, default-off behavior,
  include/getter coexistence and jobs1/4 ordered parity over two explicit roots.
  Both live lanes accept two models with zero operational errors.
- `SIMILAR-HISTORY01.json`: five controls proving reported-name history,
  suppression independence, independent quiet-spelling closure and the added
  history fixture's installed-linter check.
- `SIMILAR-SOURCE01.json` and `SIMILAR-FIXTURES01.json`: two scoped installed-
  linter controls. All 19 product and 20 unique fixture files have zero errors,
  warnings and information findings. The fixtures receipt contains 19; the
  separately pinned history fixture is the twentieth.
- `SIMILAR-ADOPTION01.json`: two nonmutating adoption-context checks. The first
  controller attempt passed both native checks but failed its Python string-path
  postcheck. The final controller corrects the wrapper and repeats both checks.

Early QA receipts remain historical: BUILD01 reversed formal ordering, the
initial macro expectation counted one instead of two generated bindings at a
shared anchor, and the initial random fixture included invalid BASIC identifiers.
BUILD02 and all final passing receipts supersede those attempts. No failing
prototype receipt is represented as accepted evidence. The installed compiler
and linter are unchanged; no heuristic-backed ID was replaced and no unrelated
broad source test was run.

`SIMILAR-STORAGE01.json` records the exact disposable files removed after a
durable pre-deletion plan and source/tool pin verification. Source, models,
reference licenses, receipts and one consumer remain. There is no producer copy.
Generated backend files, owned lane caches and disposable adoption contexts do
not form part of the retained ready seal.

<!-- end of UPSTREAM-SIMILAR-NAMES-HANDOFF.md -->
