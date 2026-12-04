# FBL-SEC-030 signal-handler handoff

Project: fb-linter upstream-rule audit

File: `UPSTREAM-SIGNAL-HANDLER-HANDOFF.md`

Purpose: Freeze the private implementation and qualification evidence for
clang-tidy `bugprone-signal-handler` and its CERT aliases.

Responsibilities: Record upstream semantics, the FreeBASIC boundary, exact
inputs, focused results and the remaining integration gates.

This file intentionally does not claim shared adoption, installed-tool
qualification, inventory closure or release acceptance.

## Upstream rule

The implementation is pinned to the current LLVM documentation and checker:

- [bugprone-signal-handler documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/signal-handler.html)
- [SignalHandlerCheck.cpp](https://clang.llvm.org/extra/doxygen/SignalHandlerCheck_8cpp_source.html)
- [upstream signal-handler tests](https://github.com/llvm/llvm-project/blob/main/clang-tools-extra/test/clang-tidy/checkers/bugprone/signal-handler.c)
- [`cert-sig30-c` alias](https://clang.llvm.org/extra/clang-tidy/checks/cert/sig30-c.html)

LLVM resolves an exact two-argument system `signal` call, takes its direct
function target, walks direct calls through visible function bodies and reports
standard or declaration-only functions that cannot be proved async-signal-safe.
The configured safe set is `minimal` or `POSIX`, with `POSIX` as the default.
The minimal set is `_Exit`, `abort`, `quick_exit` and `signal`. The source and
documentation list the complete POSIX.1-2017 set retained in the private
consumer. LLVM identifies `cert-sig30-c` and `cert-msc54-cpp` as aliases of the
same check.

## FreeBASIC boundary

The proposed explicit-only warning is `FBL-SEC-030`, category `sec`.

`fb_linter_signal_handler.bi` uses only accepted compiler facts. It:

- recognizes a selected external C symbol whose exact alias is `signal` and
  whose accepted procedure has two explicit parameters;
- accepts only a direct procedure symbol in the second original argument;
- requires a defined callback to be an exact `Cdecl Sub(ByVal Long)`;
- traverses physical compiler-owned direct source-call edges through accepted
  procedure bodies, with a visited set for recursion and mutual recursion;
- reports a declaration-only registered handler at the registration site;
- reports a reachable declaration-only or non-safe external call at its call
  site;
- reports reachable indirect or virtual calls as unverifiable without choosing
  a guessed target;
- treats only exact imported C aliases as safe and enables the larger POSIX set
  only for Android, Cygwin, FreeBSD, Haiku and Linux target families;
- supports `minimal` and `POSIX` through
  `ConfigureSignalHandlerAsyncSafeFunctionSet`, defaulting to `POSIX`;
- accumulates findings before publication and refuses the complete rule on a
  missing capability, malformed identity, exhausted work budget or failed
  publication plan.

The implementation intentionally does not match handler names, follow a
callback stored in a variable, infer an indirect target, or classify every
lowered runtime helper as unsafe. B73 does not advertise the later private
`source-call-macro-references` capability, so this handoff covers physical
source calls only. Macro-generated call edges remain an integration-era
extension rather than a lexical guess. FreeBASIC has no C++ language mode, so
the C++-only construct portion of `cert-msc54-cpp` is not applicable; the
registered callback's C ABI is still checked.

## Frozen private inputs

The work is contained in `build/signal-handler-work`.

| File | SHA-256 |
| --- | --- |
| `fb_linter_signal_handler.bi` | `88BDB0E5EEE0F82D7E83123B8E9ECC539D61F3D31523C5BAF8A17C86393A566E` |
| `compile_signal_handler.bas` | `DF092A7AFE365B538F15C9D4638DF595720989DBECEC2D0AEF786DCEE20E7D63` |
| `signal_handler_probe.bas` | `4C16ADE498B98AEDDB798742910881FD56CE219C939852AFC4EB4ECC41CF296F` |
| `signal_handler_probe.fbcsem` | `4CF8D276C092AF6FBFF937C759F9F8422087776E58A0687FA1E6A5DB5C682E1B` |
| `signal_handler_probe_linux.fbcsem` | `6E2AAF507EB6FAF24F3E7185FC23E8FA6016D0777C4012FC80C902D13C62B3C5` |
| `qualify_signal_handler.py` | `8B44C78904DD57E231FFD8DEED571AB6ED6F30BFBD4EE48EDF515A16F289A724` |
| `qualify_signal_handler_malformed.py` | `04730E4EE0B4A380D07C35ECD93DE23EC369098D36FD9E213330761080BA93E5` |
| `qualify_signal_handler_live.py` | `2A01E4461ACC0A5DB7AD4A16EBD4E53E6A5CC9FAE4A393B7EB3EF4D6EDA059A2` |

The compiler was
`C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`, SHA-256
`B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8`.
The installed linter remained SHA-256
`BD09C9B7A6994F983211732F4BFD82133633F7CC89AA8DD6B6BE29083FD6ABD0`.

## Focused qualification

The narrow FreeBASIC consumer compile exited zero against B73 and the current
shared interfaces. The compiler produced accepted Win64 and Linux schema-27
models from the same fixture without diagnostics.

The independent evaluator produced these exact sites:

- Win64 with the `POSIX` setting: lines 35, 39, 46, 55 and 85. POSIX `write`
  is not accepted on a non-POSIX target.
- Linux with the `POSIX` setting: lines 39, 46, 55 and 85.
- Linux with the `minimal` setting: lines 35, 39, 46, 55 and 85.

Those sites cover a target-sensitive `write`, a transitive unsafe call, a
mutually recursive cycle, a direct unsafe call and a declaration-only handler.
`abort`, unregistered unsafe code, a different registrar, a callback variable
and a null handler control stay quiet.

`SIGNAL-HANDLER-MALFORMED01.json` records five atomic rejections: missing
selected arguments, missing source-call bindings, missing original handler
argument, invalid registration binding and missing completion marker. A changed
external identity is valid but quiet. Changing the accepted target to Win64 is
valid and tightens the safe set at the expected `write` site.

Python syntax checks passed. Installed source-only strict lint over the private
consumer, compile harness and fixture reported `errors=0 warnings=0 info=0`.
Temporary objects, generated C and Python bytecode were removed after the
focused checks. No shared build input, compiler source, linter source, catalog,
version, inventory or installed image was changed.

## Dedicated integration steps

The integration task is the sole owner of these actions:

1. Recheck the frozen hashes before copying the consumer to `src`.
2. Include the consumer after the semantic native-call and contract helpers.
3. Register `FBL-SEC-030` as an explicit-only `sec` warning and call
   `RunSignalHandlerChecks` only after a model is accepted.
4. Add `--signal-handler-safe-set <minimal|POSIX>` and the matching config key.
   Feed the accepted value through
   `ConfigureSignalHandlerAsyncSafeFunctionSet`; default to `POSIX`.
5. Document both CERT aliases in `--explain FBL-SEC-030`.
6. Run `qualify_signal_handler_live.py` against the combined candidate with B73
   and the project compiler include directory. It checks serial/parallel parity,
   target gating, both safe sets, explicit-only activation and no-semantic quiet.
7. Reconcile only the three matching inventory rows after the combined and
   installed acceptance gates pass.

No inventory credit is claimed by this handoff. The authoritative open count
remains 590 until the dedicated integration task records an accepted result.

<!-- end of UPSTREAM-SIGNAL-HANDLER-HANDOFF.md -->
