# Writable executable mapping policy

Status: privately qualified, pending combined and installed acceptance.
Target: clang-analyzer `security.MmapWriteExec`; proposed explicit-only
`FBL-SEC-028`. This offers one new target. Official inventory remains
586 open: 310 deferred and 276 partial. No inventory row is closed here.

## Adoption

Work: `C:\fblint\build\mmap-wx-work`.

- Consumer: `fb_linter_mmap_wx.exe`, SHA-256
  `EC7CC6912AB244D4ACA0F731CC1064973E60F250AA54FCC0380CD469132817D3`.
- Reused combined producer: `build/misnamed-getter-work/fbc-member-expressions.exe`,
  SHA-256 `DAF6F6B40755A8B05AD6CA63817C096D726B3A21EF9ACA7A15ADD9225AA0DFA2`.
- Policy: `fb_linter_mmap_wx.bi`, SHA-256
  `E52F58BF59D59B946452730E8D11CD3D0BC98B48AE8BA172FB15A93422D8DEAD`.
- Reusable provider: `fb_linter_native_definitions.bi`, SHA-256
  `3566241F48E8C7F5D8440551A5544CBB6D38BBEF9F20CCD9C11E7F7958DBEB5C`.
- Own-after-spinlock adoption: `mmap-wx-policy.patch`, SHA-256
  `EAB4363AE72BF69B346430E7FCFA3E320E151A8AE164B90EB473961729439C30`.
- Combined consumer adoption: `mmap-wx-combined.patch`, SHA-256
  `F10F80B6AB869FC33FB1027240A0775BBB7C3D12EBF44EEC1E401D897D9BE35D`.

Only BUILD04 is accepted. All 501 BASIC build inputs were stable at the
frontend boundary, with zero compiler diagnostics. The combined catalogue has
703 unique IDs and preserves the include/getter/similar-name/spinlock policies.
There is no compiler rebuild, producer copy, new semantic schema, heuristic-ID
replacement or installed change. Shared integration inputs remain owner-owned.

Adopt the two new modules and the narrow main/catalogue/constant/contract
retention hooks. The native definition provider must be included after the
existing indirect-call helpers, not beside the earlier spinlock include.
Both combined and after-spinlock patches pass nonmutating adoption checks.
Qualify the actual combined and installed pair before changing this target's
inventory row and durable override. Earlier frozen packets remain unchanged.

## Predicate and source origins

The rule selects bodyless external C functions by their actual case-sensitive
aliases `mmap`, Linux/Android `mmap64`, or `mprotect`. BASIC procedure names can
be renamed, qualified or differently cased. Native calling convention,
parameter modes, counts, size_t, int and off_t widths and return types must
match the selected platform interface. Local bodies, C++ declarations,
unrelated aliases, incompatible signatures and unsupported targets stay quiet.

Native Linux/Android, Darwin and FreeBSD target facts determine eligibility.
Their authentic protection contracts use write=2 and execute=4. Windows host
constants, the generic analysis-profile label, and variables merely named
PROT_WRITE/PROT_EXEC do not determine semantics. A Linux/Android 32-bit mmap
offset is distinct from mmap64 and the 64-bit Darwin/FreeBSD off_t contract.

The selected third argument is obtained through native formal identities,
not reversed CDECL argument order. A warning requires both protection bits to
be known set. Original expression origins supply exact argument coordinates;
generated expressions use the actual introducing macro invocation. Immutable
source bytes, included declarations and native facts are checked before
atomic publication. Missing linkage, formals, native types, original arguments,
CFG edges, required capabilities, reduced bundles and stale files refuse
without publishing partial findings. There is no source-text name matcher.

Advice asks for review of write-then-execute transitions or the platform's
supported JIT policy. It does not claim successful allocation, executable
payload, actual exploitation, or a universally safe automatic rewrite.

## Reusable local value provenance

`NativeDefinitionContext` connects the existing native CFG and bounded finite
MAY-fact solver to local scalar definitions. Entry/reset unknowns, assignment
GEN/KILL sets and actual in-place operator writes retain definition histories
through copies, branches and loops. Known-bit queries intersect the proven
bits of all reaching alternatives; typed procedure-address queries require
all reaching alternatives to select the same compatible native function.

This covers the original LLVM f2 example: assign mmap to a local function
pointer, initialize a local protection value, and invoke the selected pointer.
Unknown CFGs, shared/static storage, escaped addresses, ByRef calls, raw writes,
multiple writes inside one root and unsupported value shapes supply no proof.
Recursive queries, facts, graph storage and work are bounded. Lifetime reset
roots cannot borrow a prior iteration's initializer. Native ALLOCRES bits and
branch-target identities distinguish pure results, in-place writes and branch
comparisons, rather than treating every non-allocating operator as a write.

This is not a general symbolic-execution engine. It does not solve path
predicates, correlate conditions across joins, infer heap/global effects, or
report a value when only one mixed reaching alternative has the two bits.
Unknown parameter bits remain quiet unless the actual expression independently
sets both required bits, such as `unknown_bits Or 6`. These limits are explicit
so later consumers can reuse the provider without inventing stronger facts.

## Qualification and resource accounting

All 48 focused controls pass on consumerEC7CC691/producerDAF6F6B4:

- `MMAP-QA03.json`: 28 native predicate, provenance, API/ABI/target, nonwriting,
  suppression and atomic-refusal controls. This includes original LLVM cases,
  masks 0 through 7, negative masks, macros, namespaces, branch joins, copies,
  value changes, loops, escaped/unknown storage and separate included declarations.
- `MMAP-PROTOCOLS01.json`: 14 controls covering six physical encodings, source
  case, narrow suppression, binary models, default-off behavior, native-target
  authority, combined policies and real two-root jobs1/jobs4 ordered parity.
- `MMAP-BACKENDS03.json`: two native GAS64/GAS flow checks. The 32-bit GAS
  model includes actual in-place AND and ADD writes; GAS64 includes branch
  operators that must not be mistaken for writes. Both preserve exact findings
  and remain quiet after the execute bit is cleared.
- `MMAP-SOURCE01.json` and `MMAP-FIXTURES01.json`: two installed-linter scoped
  lexical checks, respectively 21 product and 20 fixture files, all 0/0/0.
  These are source-quality checks, not full semantic lint of the linter itself.
- `MMAP-ADOPTION02.json`: two nonmutating adoption contexts.

The original LLVM checker, fixture and license are pinned at revision
`7fbbf411721f5fe473a7c941102e7ca5975515ef`. Authentic Linux UAPI, Apple XNU
and FreeBSD protection/type headers and their licenses are also retained with
exact revisions, URLs and hashes in `reference/reference.json`. The upstream
fixture deliberately redefines arbitrary protection masks; this FreeBASIC
adaptation tests actual native platform bits instead of importing those test
macros as API contracts. No original OS implementation is copied.

Earlier failed builds, the pointer-only prototype, incorrect numeric-site and
Android-width expectations, the GCC-only emission helper mistake, and the
initial overbroad GAS metadata label remain historical. BUILD04, QA03,
PROTOCOLS01 and BACKENDS03 alone are final functional evidence. Unix target
models are not native Unix execution or whole-compiler qualification.

`MMAP-STORAGE01.json` records removal of 69 owned regenerable cache, adoption
and backend files, 3,737,709 bytes, after a durable exact deletion plan, tool/
source pin checks and a no-owned-process check. Sources, models, references,
receipts and one consumer remain. No generated C/ASM/objects or owned cache/
adoption files remain. The retained upstream C test is source, not an artifact.

<!-- end of UPSTREAM-MMAP-WX-HANDOFF.md -->
