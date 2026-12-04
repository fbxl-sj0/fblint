<!-- Project: fb-linter upstream audit
File: UPSTREAM-STDERR-OUTPUT-HANDOFF.md
Purpose: Hand off direct standard-error policy and reusable compiler facts.
Responsibilities: Native scope, qualification, adoption and resource accounting.
This file intentionally does NOT install tools or close inventory rows.
-->

# Direct standard-error output and external-variable linkage

Easy-worker packet, 2026-10-16, coordination `throughput-handoff-20261010`.
Private work: `build/stderr-output-work`. Authoritative seal:
`STDERR-READY01.json`. Dedicated integration owns shared adoption, combined
qualification, installed acceptance, promotion and inventory credit. The
official inventory remains586 open:310 deferred and276 partial. This packet
does not close Clippy `print_stderr` before that acceptance.

## Original rule and native policy

The original [Clippy checker](https://github.com/rust-lang/rust-clippy/blob/aa80f9e2cf8e01661a1b679f65d3831b05b58c16/clippy_lints/src/write/mod.rs),
its `print_stderr.rs` UI test and MIT license are retained with immutable URLs
and SHA-256 hashes. The original restriction resolves `eprint!`/`eprintln!`;
it does not prove debugging intent or cover arbitrary writes to a stream.
Its optional test exemption uses compiler-owned Rust test context, not a file
name. FreeBASIC has no equivalent builtin test marker. This implementation
does not invent one; existing explicit selection, suppression and path policy
remain available.

Explicit-only warning `FBL-IO-027` reviews direct native CRT standard-error
output. It validates selected C linkage, procedure kind, fixed/variadic formal
ownership, result types, actual FILE subtype and original stream operands.
Reviewed interfaces are `fprintf`, `fwprintf`, `vfprintf`, `vfwprintf`, `fputs`,
`fputws`, `fputc`, `putc`, `fputwc`, `putwc`, `fwrite`, `perror` and `_wperror`.
Narrow/wide pointers follow the target's actual wchar representation, not the
Windows host or a typedef spelling. `va_list` retains its target-owned type.

Qualified stream models are Linux's external C `stderr`, Win64's selected
`__acrt_iob_func(2)` and Win32's original address of `_iob(2)`. The latter uses
compiler-owned array index and address-of receipts, never a guessed byte offset.
Named/computed constant stream indices retain native values. Source-local
lookalikes, C++-mangled declarations, stdout, arbitrary streams and numbered
BASIC file2 remain quiet. Stored aliases and indirect calls are not resolved
by name. No output is executed, deleted, reordered or automatically rewritten.
The rule adds no unselected default-profile warning.

The implementation also contains reviewed direct-pointer/array table entries
for several other CRT targets. These are not native-qualified by this packet.
No complete Cygwin/OpenBSD/DOS/Wii accessor model, interprocedural wrapper
analysis, arbitrary stream flow or runtime redirection analysis is claimed.
Windows-hosted Linux exports are not native Linux runtime qualification.

## Reusable infrastructure

### External-variable linkage

A native counterexample proves that an alias is insufficient: a variable
declared under `EXTERN "C++"` with alias text `stderr` emits
`_ZN7MANGLED6stderrE`, while the C declaration emits `stderr`.

Two private compiler overlays add capability `external-variable-linkage` and
`K symbol <id> variable-linkage <value>` for external variable snapshots.
Values describe accepted declaration linkage: `basic`, `c`, `windows`,
`windows-ms`, `c++`, `pascal` or `rtlib`. Repeated identical snapshots are
allowed. This is declaration metadata, not a generated linker-symbol name.
The observer reads accepted mangling without invoking the mangler or changing
code generation. Full output supplies it; bindings/expressions-only modes do
not. The consumer requires complete external-variable metadata and refuses
missing/invalid receipts. The reader's immutable-property guard also rejects
conflicting linkage refreshes instead of accepting the last value.

Private producer65FC66DB is based on the exact qualified installed4B11 link
recipe. Only `tooling/semantic-symbols.bas` and `tooling/semantic-model.bas`
are recompiled. One frozen primitive header preserves that graph's ABI; newer
committed compiler sources remain untouched and pending their owner's producer.
No shared object, normal compiler, public semantic compiler or runtime is changed.

### Exact call-site indexing

The shared native-call query now indexes the compiler's exact CALL-to-binding
edge once and prefers its checked physical LOC. It no longer needs a repeated
scan of same-name references when that exact edge exists. This fixes consumed
output results with multiple calls in one statement on Win64, where an operand's
`stderr` expansion could otherwise become the callee's reporting site. Existing
fallback behavior remains for other consumers without an exact physical edge.
This policy additionally requires a physical call binding or the separately
counted macro-call reference, so deleting links cannot yield partial success.

### Trustworthy private staging

The failed first call-site repair exposed a build-input problem: nested includes
loaded a canonical helper before the private override. A copied header beside
the main file did not prove it was compiled. `prepare-stderr.py` now routes
private overrides through the actual reverse include dependency graph while
preserving include order. `private-include-routing.json` pins the routed files.
The policy uses the new index field directly, so an old helper causes a compile
error. These ancestor copies and absolute includes are build-only routing, not
whole-file adoption replacements. The generic staging method is reusable by
later audit packets that need private reader/helper changes.

## Accepted evidence

All91 focused controls pass. Seventy-one consumer/freeze controls use the final
private image7568DA65; twenty producer controls use unchanged65FC66DB.

- `STDERR-LINKAGE-PRODUCER02.json`:20 controls. GCC output is byte-identical
  across full/text/binary/bindings/expressions/off modes on Linux, Win64 and
  Win32, and against installed4B11 with output disabled. Win64 GAS64 full/off
  assembly also agrees. Independent readers validate the real linkage facts.
- `STDERR-QA03.json`:24 actual CLI controls and12 independently accepted
  models. Five main and eight boundary sites agree across all three targets,
  text/binary and supplied-model jobs1/4. Cases include wide output, renamed
  selected APIs, nested macros, continuations, grouping, separate colon calls
  and independent C++/local/other-stream negatives.
- `STDERR-CONTRACTS04.json`:16 controls: two healthy originals/encoded
  roundtrips and14 atomic refusals. Missing/invalid/conflicting variable
  linkage, missing exact call bindings and seven unavailable prerequisites
  produce zero findings. The new transport mutator percent-escapes decoded
  payloads before recounting; the healthy roundtrip proves valid transport.
- `STDERR-PROTOCOLS02.json`:18 controls. Five BOM encodings, suppression and
  forced reporting, physical #LINE, included bodies, empty units, actual
  nonwriting `--fix`, default opt-out, disabled semantics, legacy producer and
  reduced-mode refusals pass. Actual live two-root jobs1/4 runs agree on13
  findings and accept both models without operational errors.
- `STDERR-FAMILIES02.json`:three native target controls exercise va_list,
  narrow/wide character/text APIs, Windows wide perror and an indirect-call
  exclusion. Five Linux/six Windows sites are exact.
- `STDERR-RESULTS03.json`:three target controls prove seven exact used-result
  sites each: return, declaration initializer, compound assignment, two calls
  in one expression and two IIf arms. Reporting uses actual callee coordinates.
- `STDERR-FREEZE02.json`:seven controls. Installed/private neighboring-rule
  findings agree exactly, and one console finding coexists with five stderr
  findings. Catalogue697 IDs are unique, match the header and compiled order,
  and explain the new rule with no fix. Both adoption dry-runs pass. All515
  BASIC input pins reverify. Installed strict nonsemantic lint of ten authored
  or modified BASIC files reports0 errors/0 warnings/0 info.

Successful original/repaired emission comparisons in
`STDERR-EMISSION-DIAGNOSIS02.json` are supplemental, not counted twice.
The first parity oracle used different output filenames, which legitimately
changed module-constructor names; later comparisons fix that compiler input
and do not normalize generated output.

Historical failed probes/receipts remain explicit: SDK include lookup and a
fixture pointer-type error; the original private contract include not being
used; wide CRT typedef handling; a decoded-field mutator's unrelated parse
failures; the first nested-helper routing attempt; missing binding acceptance;
and a catalogue regex omitting the undelimited last ID. They are not acceptance
receipts. The final image, fixtures, routing and current controllers are pinned
separately. No unrelated broad suite was repeated.

## Adoption and resources

`stderr-output.patch` contains the policy, native-call index improvement,
immutable linkage guard and minimal dispatcher, selection, catalogue and
explanation hooks. `linkage-compiler/external-variable-linkage.patch` contains
only the two compiler observation changes; its dry-run succeeds against the
current compiler tree without overwriting its later committed changes.
Apply reviewed hunks rather than staged whole files or build-only absolute paths.
The policy's source and includes are canonical-relative in the adoption patch.

Integration must review the native adaptation, build the combined actual source,
run target and damaged-model controls with its producer, prove installed
acceptance, then update the CSV and durable generator override together. This
packet neither promotes the private images nor assumes that91 focused controls
qualify the whole compiler/linter graph or any consumer project.

One private linter and one necessary private producer image are retained. The
two intermediate compiler objects,331,592 bytes total, were removed after
qualification; retained overlays and build commands regenerate them.
`STDERR-CLEANUP01.json` records exact paths, sizes and hashes. No generated
C/ASM/object files remain in this packet. Earlier audit packets are unchanged.

<!-- end of UPSTREAM-STDERR-OUTPUT-HANDOFF.md -->
