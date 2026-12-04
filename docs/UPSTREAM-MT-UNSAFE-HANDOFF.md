# Native non-thread-safe C call policy

The medium worker's private packet implements clang-tidy
`concurrency-mt-unsafe` as proposed explicit-only FBL-THREAD-007. All original
POSIX and glibc entries and all three FunctionSet choices are implemented.
The rule belongs to lint; the analyzer publishes no new diagnostic.
No shared source or installed image was modified by this packet.

Work: `C:/fblint/build/mt-unsafe-work`.

## Accepted identities and adoption

| Item | SHA-256 |
| --- | --- |
| Private consumer `fb_linter.exe` | `3583A9AB5012FA73A17FA569013435A39535A9A3FEAAD3E789AD1F74023BFC1C` |
| Reused installed semantic producer | `4A9238FDB96C5E5F7FF54F698F64DD5A8C24660C538A9A7CEF15AE93DF413313` |
| Adoption `mt-unsafe-adoption.patch` | `F08E7F0BB3632BD05F5BACFCF9903D8648D11952901B66E0D13B143A5E1DBA71` |

`MT-READY01.json` pins the handoff, source graph, models, references,
controllers, preimages, patch and final receipts. `MT-STORAGE01.json` records
the bounded removal of owned regenerable outputs after process and hash checks.
One consumer image remains; the producer was reused without copying or building.

Apply the adoption patch, then run the integration registry/catalogue checks.
The patch adds two focused modules and changes only the option hooks,
explanation, contract retention, rule catalogue, explicit-selection policy,
lint dispatch, generated check catalogue and RULES documentation. It does not
adopt the entire private source graph. Nonmutating adoption checks passed
before and after focused qualification.

The frozen baseline contains 647 shared BASIC/JSON inputs from the current
unreleased .268 working source. It already contains other workers' pending
changes and 807 IDs. This packet adds one ID, producing a private 808-ID
catalogue. The qualified build has 651 exact input pins, including the two
new modules, SDK and build controller. The source version string does not
establish a combined .268 release. Integration owns reconciliation, combined
qualification, installation and any inventory update.

The installed .267 acceptance checkpoint was 123 complete and 463 open of the
original 586. This packet offers one upstream mapping, pending integration;
it does not count library function entries as separate completed rules.
The older .263 summary at the top of the audit document is stale relative to
`build/backlog-20261021/STATUS.md` and the .267 acceptance report.

## Predicate and configuration

`--mt-unsafe-function-set <any|posix|glibc>` and configuration
`mt-unsafe-function-set = "any"` choose the list. The default is `any`, matching
clang-tidy. Values are normalized and invalid settings fail with a useful
diagnostic. CLI values override configuration; the selected value reaches
actual parallel root workers and appears in effective settings.

There are 82 POSIX names, 156 glibc names and 184 distinct names in their union.
Membership is exact and case-sensitive. Generated constants preserve every
name in the pinned original checker; no suffix, substring or source-spelling
heuristic selects an API.

The accepted model must select a direct imported C-compatible function or SUB
with the matching linkage alias and no selected source body. Canonical type,
procedure, native-call phase and original source observations identify the
call. Basic translated prototypes with explicit C aliases are supported.
C++ names, ordinary project routines, lookalikes, address references and
indirect calls stay quiet. Win32 STDCALL is not treated as CDECL; Win64's
shared register convention is accepted. The rule does not certify that a
user-written external declaration has the correct library prototype.

This is a configured library-list policy, like the original checker. It does
not guess the linked libc from the target, prove that multiple threads execute,
or establish that locks are missing. An API can be acceptable in a controlled
single-thread context. Per-platform replacement safety is not inferred. The
warning identifies the selected list and suggests review, without rewriting.

Compiler-selected expression or statement origins provide every source site.
Macro calls, includes, remapped lines, nested calls and several calls in one
statement retain their original occurrences. Source revisions, callable
identities, required capabilities and phases are checked before publication.
Missing, reduced, malformed or stale facts refuse atomically. Existing bounded
call indexes, source decoders and publication plans are reused; traversal and
site counts have explicit limits. No compiler modification was required.

## Focused verification

All 49 controls pass:

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| MT-NATIVE01 | 13 | All184 distinct names under any/posix/glibc; original native examples on Linux/win64/win32; local/C++/case/prefix/indirect negatives |
| MT-PROTOCOL01 | 16 | Explanation, invalid option, no rewrite/fallback, product ownership, explicit-only profile, two actual root lanes jobs1/4 with ordered parity, suppression, config precedence/refusal, binary models, includes and physical remapping |
| MT-CONTRACTS01 | 11 | Healthy roundtrip; four unavailable capabilities; missing selected F/T/C linkage; reduced bindings/expressions; stale source, all without partial findings |
| MT-OCCURRENCES01 | 5 | Eight exact call sites under GCC and GAS64, Win32/Win64 calling conventions and strict review of two additional fixtures |
| MT-OPTIONS01 | 2 | POSIX/glibc settings reach two actual root workers with jobs4 |
| MT-LINT01 | 1 | Ten authored/changed private BASIC inputs pass installed strict source lint with zero errors/warnings/info |
| MT-ADOPTION01 | 1 | Nonmutating patch applicability to the shared source |

Twelve distinct BASIC inputs have strict source-lint evidence in the two lint
controls. The list-wide fixture deliberately uses separate translated C aliases
to exercise membership; it is not linked or executed. Native prototype examples
exercise the original gmtime, sleep, dirname and exit policies and the quiet
gmtime_r counterpart. Target exports are not native Unix runtime proof.

MT-BUILD02 is final. BUILD01 compiled, but selecting the new rule alone exposed
the omitted semantic-contract retention hook; BUILD02 includes that hook and all
final controls use its hash. No previous image is reused as final evidence.
Preparation initially lacked a private docs directory for generated registry
output; the retained preparation receipt records that recovery. Registry
generation passes with 360 providers, 92 analyzer IDs and a lint-only new check.
No unrelated broad suite, elapsed-speed claim, whole-compiler acceptance or
installed-pair qualification is claimed by this worker.

## Original references

`upstream-sources.json` pins the original checker, header, three original
fixtures, documentation and LLVM license at revision
`0742599be99f45ec61edead87452dbb4dad52f71`.

The source is [LLVM MtUnsafeCheck.cpp](https://github.com/llvm/llvm-project/blob/0742599be99f45ec61edead87452dbb4dad52f71/clang-tools-extra/clang-tidy/concurrency/MtUnsafeCheck.cpp).
The original documentation explains the configurable policy and legitimate
controlled uses: [concurrency-mt-unsafe](https://github.com/llvm/llvm-project/blob/0742599be99f45ec61edead87452dbb4dad52f71/clang-tools-extra/docs/clang-tidy/checks/concurrency/mt-unsafe.md).
LLVM's Apache-2.0 license with LLVM exceptions is retained alongside the sources.

<!-- end of UPSTREAM-MT-UNSAFE-HANDOFF.md -->
