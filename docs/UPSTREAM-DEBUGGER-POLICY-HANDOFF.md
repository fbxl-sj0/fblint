# Native debugger policy handoff, 2026-10-16

Ruff T100 and Pylint W1515 have a privately qualified FreeBASIC API analogue,
explicit-only `FBL-DBG-001`. Dedicated integration owns adoption, combined-tool
qualification, installation and inventory credit. Neither CSV row is closed
here. The official count remains **586 open: 310 deferred and 276 partial**.

## Packet and ownership

Work: `C:\fblint\build\debugger-policy-work`.

| Artifact | SHA-256 |
| --- | --- |
| `fb_linter_debugger.exe` | `A419E7BAF1138C4BB6C8B662948A66CE5ADEB7F7522F52DABC078EC9D3F5CE6A` |
| `debugger-policy.patch` | `F9D8C1FCF35C0580E952CD35276CBC54D0FF9461C8D566F426F9B837A28A0524` |
| `DEBUGGER-FREEZE01.json` | `08BECA4794A340BD6772DB9275F46962C344A114D8255779BC16056A6C256552` |
| Existing semantic producer | `4B11C8545B2FD1AB4156F265D7FEC28FDF33D30A45FC72231790556A1377D977` |
| Unchanged installed consumer | `30B217D31A7BE91A6C486B772C6F9630CAD2E6E44FA180C845B85E45B4FFF867` |

`DEBUGGER-READY01.json` pins this document, the reviewable adoption delta,
qualified images, all 487 BASIC build inputs, original references, test fixtures,
models, receipts and the actual independent Python reader. Its own hash belongs
in the top audit ledger, not recursively inside this document.

There is one new consumer image and no private producer image. No fbc change,
shared reader change, shared main/catalogue/contract edit, installed image
replacement, inventory override or unrelated broad test was performed.
The existing 4B11 producer reports 1.20.5 and already exports the needed facts.

## Original reference designs

The original checker, fixture and license files are retained under `reference/`.
`reference-pins.json` records every SHA-256.

- Ruff revision `8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb`:
  [checker](https://github.com/astral-sh/ruff/blob/8d122c1fd2b8f16d494ff8a8f8ee6f264bba7ceb/crates/ruff_linter/src/rules/flake8_debugger/rules/debugger.rs),
  `flake8_debugger/T100.py`, license.
- Pylint revision `2fc059187cdd6e9eb332f7b6747c183f111599c5`:
  [checker](https://github.com/pylint-dev/pylint/blob/2fc059187cdd6e9eb332f7b6747c183f111599c5/pylint/checkers/stdlib.py),
  `forgotten_debug_statement.py`, its expected output and license.

Both designs use selected API identity, not debugger-looking source text.
Pylint's fixture also assigns `breakpoint` to a local alias before calling it.
The new consumer therefore includes real local procedure-pointer analysis,
not just direct source-name matching.

Python debugger modules and their explicit imports have no literal FreeBASIC
equivalent. Merely including Windows declarations does not mean a debugger is
used. The FreeBASIC analogue diagnoses actual native API calls instead.

API contracts:

- [DebugBreak](https://learn.microsoft.com/en-us/windows/win32/api/debugapi/nf-debugapi-debugbreak):
  Win32/Win64 bodyless void WINAPI call with no arguments.
- [DebugBreakProcess](https://learn.microsoft.com/en-us/windows/win32/api/debugapi/nf-debugapi-debugbreakprocess):
  Win32/Win64 bodyless WINAPI call with one BYVAL `Any Ptr` process handle and
  a signed 32-bit result. A zero handle is not required to diagnose this policy.
- Linux C `raise` with signed 32-bit argument/result, whose original selected
  argument is proved to be SIGTRAP, value 5 on Linux.
  [Signal behavior and target values](https://man7.org/linux/man-pages/man7/signal.7.html).

The external alias is case-sensitive. C++/Pascal linkage, source-defined bodies,
hidden receivers, BYREF results, different signatures and different targets do
not establish these APIs. Win32 requires STDCALL for the Windows interfaces;
Win64 accepts its compatible CDECL or STDCALL declaration ABI. Link aliases
and declarations establish an FFI contract, not inspection of the linked DLL.

## Policy and proof boundaries

Explicit rule selection supplies release-audit intent. Neither `-g`, its
absence, a routine's name nor a compiler invocation proves a release build or
an accidental breakpoint. The message asks for review and never asserts that
the programmer forgot to remove an intentional debugger call.

Active native calls, folded Linux trap constants, macro invocations and
physical calls under `#Line` are covered. Exact native CALL-to-binding edges
anchor repeated calls to the same API and prevent an argument macro from
stealing the call's reporting location. A source-written direct API requires
its binding or its counted macro reference; erasing that edge refuses analysis.
Physical bytes and source revisions are verified before publication.

Local procedure pointers require all of the following:

- Native scalar function-pointer storage, local rather than static/shared.
- Exactly one plain scalar assignment in the accepted native AST.
- A selected procedure address or a bounded chain of equally proved local
  aliases; arbitrary numeric casts do not establish a procedure identity.
- The writer strictly dominates the use in the same complete native phase.
- No address escape or opaque variable use; all phase control flow is known.

Reassignment, BYREF/address escape, bypassed initialization, same-block ordering
that has not been proved, opaque assembly/control flow, global/static slots,
unknown casts and unproved indirect targets stay quiet. This is not a whole
program points-to engine. The remaining uncertainty is documented, not filled
in by spelling, statement order or a guessed call graph.

Ordinary output, assertions, STOP, process termination, unused declarations,
wrong aliases, source bodies and arbitrary inline assembly are outside this
API policy. The assembler probe retains native token evidence for future
instruction-specific work but adds no assembly diagnostic or inventory credit.
Other operating systems' signal contracts are not inferred from the host.

The rule is quiet by default and with `--no-semantic`; `--ignore FBL-DBG-001`
disables it. Strict runs that should respect a deliberate breakpoint use
`--honor-suppressions` with a narrow native `FB-LINTER: DISABLE-NEXT-LINE`
directive. There is no automatic fix or unsafe removal.

## Qualification

All **35 focused controls pass** with the same qualified consumer and existing
producer. No debugger trap is executed.

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| `DEBUGGER-QA02.json` | 12 | Win64, Win32 and Linux direct APIs; repeated sites; actual local and transitive aliases; lookalike bodies/linkage/signatures; macro and physical remap sites; suppression on/off |
| `DEBUGGER-CONTRACTS01.json` | 19 | Five unavailable-capability refusals; erased source binding and stale-source refusals; source-only/default quiet; nonwriting fix; conditional initialization, escaped aliases and nested call sites; Win32/64 ABI distinction; binary and reduced models; two live roots at jobs 1/4; catalogue and explanation |
| `DEBUGGER-FREEZE01.json` | 4 | Semantic-enabled default quiet; ignored-rule quiet; minimal patch dry-run; installed strict lint of the five exact authored/routed BASIC inputs |

The jobs 1/4 runs actually analyze two separately exported roots and produce
identical ordered findings, with two accepted models and zero operational
errors. The three-target models are frontend evidence, not claims of native
Linux/Win32 consumer execution.

Capability mutations that remain independently model-valid reach the native
consumer's gate. An unavailable source-call-macro-reference capability with
retained observations is already rejected by the independent reader. Both
paths are refusals, not silent negative rule results. Erased direct binding
edges independently validate but the candidate refuses them.

`DEBUGGER-BUILD01.json` records a silent successful GCC build, no timeout and
zero source drift at the BASIC-to-GCC boundary. The temporary 45,540,427-byte
generated C and subsequent assembly/object outputs are not retained.
Installed strict source lint reports **5 files, 0 errors, 0 warnings, 0 info**.
The compiled catalogue has 697 unique IDs and its explanation states the proof
and policy limits.

Initial qualification controllers needed corrections for strict suppression
selection, absent optional summary counters and a warning-producing GOTO
fixture. The final bypass fixture is compiler-clean. These were test setup
corrections, not changes to the qualified policy or another consumer rebuild.
Completed pinned cases were resumed rather than rerunning unrelated work.

## Adoption

The minimal patch adds one policy module, one main include/callback, one
explanation, one catalogue entry/count increment and one semantic-core gate.
Private reverse-include routing is build-only and is not part of the patch.
The patch currently passes `git apply --check` against C:\fblint.

Integration should merge the small hunks with its other reserved packets,
rebuild the combined tool, run these focused controls on that exact pair,
perform installed acceptance and then decide credit for Ruff T100/Pylint W1515.
Do not replace shared files with the private routed copies. Do not adopt
unrelated frozen worker snapshots, install this private image as the combined
release or decrement the official count from private evidence alone.

<!-- end of UPSTREAM-DEBUGGER-POLICY-HANDOFF.md -->
