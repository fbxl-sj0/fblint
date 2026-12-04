# Ruff PLC2403: compiler-observed include request portability

Status: ready for dedicated integration after validating
`build/include-name-work/INCLUDE-READY01.json`. The packet has 110 successful
focused controls and two separately recorded existing-default failure
reproductions. Shared adoption, combined acceptance, installation and inventory
credit belong to the integration owner. PLC2403 remains deferred; official
open count remains 586 (310 deferred, 276 partial).

## Policy and original reference

Explicit-only `FBL-FILE-NAME-002` reviews non-ASCII characters in the actual
path requested by a source include. It is an optional portability policy, not
a claim that the file or an identifier is invalid. It has no automatic rename
or fix. Existing profiles and FBL-FILE-NAME-001 remain unchanged.

The original [Ruff checker](https://github.com/astral-sh/ruff/blob/c4d0597b5c5b3e532fe8be7a129e307bef70147d/crates/ruff_linter/src/rules/pylint/rules/non_ascii_module_import.rs)
and license are pinned in `build/include-name-work/reference`. Ruff checks
Python import bindings and permits ASCII aliases. FreeBASIC includes introduce
no such module binding or alias. The useful adaptation is the explicit path
portability policy already identified in the inventory, not a Python identifier
ban. An ASCII macro name does not change the filename FBC actually requests.

The native INC request, not the opened FILE basename or resolved search path,
establishes the spelling. An ASCII request resolved below a Unicode include
directory stays quiet. Nested headers, repeated/include-once outcomes, inactive
text, continued directives, macro expansion and physical #LINE origins retain
their actual compiler meaning. Compiler-argument preincludes are distinguished
explicitly from source directives and are not attributed to an invented source
line. Suppressions are ordinary source-local policy controls.

## Reusable infrastructure

Three real boundary defects or gaps were encountered and addressed:

1. Include observations lacked request closure. The private producer adds
   capability `counted-include-requests`, a per-source-occurrence
   `K symbol GLOBAL include-request-count:SOURCE COUNT` property, and a per-INC
   `include-request-origin:INC` property (`source` or `compiler`). Counts include
   skipped requests and zero-request sources. A skipped quiet ASCII request can
   be erased along with its dependent transport rows and repaired footer, yet
   the new consumer still refuses its independently valid model.
2. Expanded include literals had no physical attachment. The existing proven
   expansion observer now also exports `LOC include INC invocation ...` while
   preserving the noneditable replacement token. Ordinary directives keep
   their original LOC. No source filename or logical-line guessing is used.
3. Unicode paths exposed mismatched filesystem boundaries. FBC's Windows
   runtime accepts strict UTF-8 first and otherwise CP_ACP, but the independent
   Python reader and the linter's C-stream hashing did not follow that contract.
   A private reader I/O-boundary patch preserves wire identities and retains
   stale-source refusal. `fb_linter_native_paths.bi` centralizes the same bounded
   UTF-16 conversion for the linter. Its stream opener uses CRT `_wfopen`,
   retaining private FILE ownership, binary modes, descriptor locks and existing
   hashing/copy/cache algorithms. POSIX still uses its original fopen byte path.

`fb_linter_json_path.bi` applies the same Windows path interpretation to JSON
finding/fix path fields, without changing stored source keys, suppression lookup
or I/O identity. Invalid POSIX filename bytes use reversible surrogateescape in
JSON rather than being dropped or replaced. UTF-8, ANSI aliases, emoji, quotes,
controls, invalid/truncated UTF-8 and unchanged input bytes are executed controls.
The common UTF-8 scalar decoder is reused, not reimplemented.

The full-only native request counter is bounded to one million per source and
uses the existing transaction/detail budgets. Reduced models advertise
unavailable. Consumer source/lookup/work/finding and source-byte reads are
bounded, receipt refreshes are immutable, every quiet and positive source
request must have an authoritative location, and findings are published only
after complete closure and a successful publication plan.

## Exact packet and adoption

Work is entirely under `C:\fblint\build\include-name-work`. No worker-owned E:
tree was created. The other owner's existing .244 archive/link receipts are
read-only inputs to two private observation objects. The frozen primitive-types
header is ABI scaffolding, NOT an adoption replacement. Nine pending compiler
source revisions and all shared objects remain preserved.

- Consumer: `B3B3E6459C2DEA4966603ABF0B5B2EB3812DBD344421FD4AD20A94727CA996C1`.
- Producer: `9FD143C75F71AE343D53FED9A584EA94FCB7D7BF787644D3964B9783D5A23A94`.
- Linter delta: `include-name-policy.patch`, `74AA1E36`.
- Compiler delta: `include-compiler/counted-include-requests.patch`, `AD9DCEC4`.
- Reader adoption delta: `windows-source-path-reader-adoption.patch`, `DA75FE8E`.

Apply those minimal deltas, not complete frozen source files or absolute private
dependency-routing copies. The original reader patch/copy is frozen as exact
test evidence. The adoption reader patch differs only by correcting its old
Cygwin-only docstring; `INCLUDE-ADOPTION01.json` checks that difference and its
dry-run. The reverse include router preserves actual include order and routes
all ancestors of private overrides, including the native stream implementation.

## Focused evidence

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| INCLUDE-QA03 | 31 | Exact direct/repeated/macro sites; Linux/Win64/Win32 text/binary jobs1/4; five BOMs; healthy rewritten model, ten damaged contracts, old/reduced producer refusals |
| INCLUDE-PROTOCOLS02 | 18 | Nested UTF-8/ANSI header JSON paths in six encodings; remaps, nested macros, continuations, suppressions, nonwriting fix, default selection, requested/resolved distinction, compiler preincludes, empty source and actual two-root jobs1/4 |
| INCLUDE-PRODUCER01 | 22 + 2 | Nonempty namespace/function/array/String/loop program: GCC three-target full/off/text/binary/reduced/installed parity; GAS64 parity; healthy quiet skipped request and independently valid quiet-erasure refusal |
| INCLUDE-JSON-PATHS02 | 18 | Executed exact JSON helper, Windows decoding and POSIX byte views; generated harness strict lint clean |
| INCLUDE-STREAMS01 | 7 | Actual stream binary roundtrip across UTF-8/ANSI aliases, digests, copy, bounds, no-overwrite and real same/cross-process leases with reacquisition; harness lint clean |
| INCLUDE-READER01 | 3 | Original ANSI-path counterexample, unchanged wire rows, native source verification and retained stale-source rejection |
| INCLUDE-FREEZE01 | 8 | Positive installed/candidate operator parity, new-rule coexistence, 697-ID catalogue/explanation, eight changed BASIC files at 0/0/0, three adoption dry-runs and all 491 BASIC source pins |
| INCLUDE-ADOPTION01 | 1 | Documentation-corrected reader adoption dry-run, qualified reader unchanged |

Both linter builds are warning-clean, with zero BASIC source-read drift. Failed
first-image source-context receipts are historical and superseded by the final
stream-corrected image. No full-image receipt is borrowed for another image.
The producer is not rebuilt for linter-only changes. Two intermediate objects,
291,945 bytes, were removed after recording their hashes; rebuild commands and
sources remain. No C/ASM/object files or extra unit-test executables are retained.

## Explicit remaining boundary

The first full-default Unicode fixture hit an unrelated existing include host
path failure. `INCLUDE-BASELINE01.json` reproduces it on both installed and
candidate images. The original failed protocol receipt is retained. The default
enablement control uses an independent ASCII fixture; it is not presented as a
whole-default-profile Unicode pass. That existing rule family is not silently
changed, retired or taken from the heuristic-replacement worker. This packet's
new policy and native path/stream controls pass independently.

The initial encoding measurement also observes the existing hosted compiler
reopening some BOM-decoded non-ASCII include-once requests. This policy counts
the actual outcomes instead of assuming a skip. No include-search/cache behavior
is modified here; the observation is retained in INCLUDE-MEASURE01.json.

No shared compiler/readers/main/catalogue/inventory/build input or installed
image changed. Installed .244 remains 30B217D3/4B11C854. No whole-tree, CI,
native Linux execution, installed acceptance or inventory closure is claimed.
Dedicated integration must combine this with other pending work and qualify
the resulting installed pair before crediting PLC2403.

<!-- end of UPSTREAM-INCLUDE-NAME-HANDOFF.md -->
