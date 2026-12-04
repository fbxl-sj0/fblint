# Native PRINT USING fields / FBL-FMT-044

Private implementation above DOC-PARAGRAPH-READY01.json, SHA256
92CF9BF8C3CF66CF579AFFE35DDC11A803F2DD46F8FB9589842052C0400E848A.
The dedicated integration task owns shared composition, current-source and
installed acceptance, and official upstream inventory credit.

Packet: `C:\fblint\build\print-using-masks-work`
READY: `PRINT-USING-READY01.json`
Consumer: `C9F37D79A09527CEF9D5AFEA907CBC48DFE26915B1AF196DAE47BCDD41EE35DE`
Producer: `C73DA01B95132C88A3E829A4247F768A1270DED2F5A39EF8C13B6794BA269ABF`

## Behavior

FBL-FMT-044 is an explicit analyzer check for native PRINT/LPRINT USING.
The compiler's selected RTL identity establishes each initialization, value
category and end operation. Original typed constant masks drive the runtime
cursor grammar, including escaping, numeric punctuation, fixed-width string
fields, repetition and '&' for both strings and numbers. Original expression
LOC/MR facts establish physical finding positions. A wide mask's generated
UStrFromWstr wrapper is followed through its exact selected inner argument.
No new compiler observation is needed for these cases.

Report the first incompatible or non-consuming field in each known segment:
numeric field with a string, string field with a number, malformed fixed-width
string field, or a mask with no consuming field. Do not cascade after a failure.
Dynamic masks and statements containing user/indirect calls stay unknown:
operand evaluation can replace the thread-local USING context. Non-ASCII wide
mask conversions and embedded-NUL masks stay unknown. Source aliases do not
establish RTL identity. Subject targets qualified: Win64, Win32 and Linux.
Other target grammars are explicitly refused. NuttX has a different runtime.

Ruff's original implementation and license are pinned in `upstream/UPSTREAM01.json`.
[F501](https://docs.astral.sh/ruff/rules/percent-format-invalid-format/) provides
the native field-validity analogue. Python fixed positional-count policies such
as [F507](https://docs.astral.sh/ruff/rules/percent-format-positional-count-mismatch/)
must not be imported: repeated masks and unused trailing fields are valid FB.
This packet grants no upstream row credit or claim of Python grammar support.

## Runtime repair

The production console and RISC OS implementations released a final value's
mask while retaining its cursor. Clear the pointer and remaining count at both
final-value cleanup sites before the compiler's following USING-end call.
The exact two C repairs and one new permanent compiler regression are in
`COMPILER-ADOPTION01.json` and `print-using-runtime-adoption.patch`.
They are already present in the canonical fbc source tree. Installed SDK/runtime
archives are unchanged. Do not blindly reapply those C changes.

The actual console source fragment passed 13 native output cases. The permanent
`tests/string/print_using_end.bas` test passed 11 assertions through the actual
fbcunit harness and production console object. The three harness modules were
compiled with the same SDK because the existing archive predates its current
const-string declarations. The RISC OS source compiled under host headers with
warnings treated as errors; this is not physical RISC OS execution.

## Qualification and adoption

- 53 direct cases on each of Win64, Win32 and Linux, 20 expected findings each.
- Five incomplete-fact controls refuse analysis without publishing staged sites.
- 19 workflow checks: fresh export, workers, ignore/suppression, stale source,
  five encodings, binary bundle, gas64, macro and #Line 0 origins, LPRINT,
  Unicode values and two-root deduplication.
- Four CLI operations: listing, explanation, no-semantic refusal and fix refusal.
- DOC031's 28 sites and ARR024's 24 sites remain byte-identical on frozen models.
- Eight logical linter source edits, ten physical overlays, graph 843/includes 901.
- Exact linter and compiler patches pass replay in bounded temporary directories.
- Strict focused lint: 26 BASIC files, zero errors, eight warnings:
  seven inherited production advisories and one intentional Unicode fixture.
  No new production advisory. All build inputs remained pinned across compilation.

Linter adoption: `PRINT-USING-ADOPTION-LINT01.json` and
`print-using-consumer-adoption.patch`. This is an incremental patch above the
qualified DOC031 parent, including its existing cmark-gfm static archive.
Reuse that archive in place; `LINK-INPUTS01.json` and `COMMAND-SEED01.json`
give exact link paths. No new native dependency is introduced.

Reproduce with the packet's `prepare_consumer.py`, `build_consumer.py`, then
`qualify_direct.py`, `qualify_controls.py`, `qualify_workflow.py`,
`qualify_neighbors.py`, `qualify_runtime.py` and `qualify_adoption_lint.py`.
Do not run unrelated broad tests before integrating this bounded source packet.
Generated C/object/model files are retained with in-place compression under
the packet and its one owned E scratch directory. No old audit tree was removed.

Shared linter source applied: no. Installed: no. Shared/current acceptance: no.
Official inventory credit: zero. Overall rule campaign remains active.
