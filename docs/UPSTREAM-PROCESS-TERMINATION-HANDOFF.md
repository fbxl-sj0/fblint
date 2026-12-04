# Procedure-scope C termination: FBL-CF-005

Private implementation handoff, 2026-11-07. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`.

This packet extends the existing compiler-backed `FBL-CF-005` native `End`
policy to direct C `exit`, `_exit`, `_Exit` and `quick_exit` calls inside source
procedures. There is no new diagnostic ID, selection/default change or automatic
rewrite. Module-level termination remains allowed. A FreeBASIC procedure named
`Main` is an ordinary procedure, so its body receives the same review as other
source procedures.

## Original rule and native contract

The original Clippy checker is retained at commit
`cc7cd2775187b6bef8e97737e96eee17432fbb00`, with its licenses and exact hashes in
`C:\fblint\build\process-termination-work\upstream\PIN01.json`.
Its [implementation](https://github.com/rust-lang/rust-clippy/blob/cc7cd2775187b6bef8e97737e96eee17432fbb00/clippy_lints/src/methods/exit.rs)
identifies the selected standard termination function and reviews its source
owner rather than matching call spelling. The FreeBASIC adaptation uses the
compiler's actual source-procedure ownership in place of Rust's named `main`
exception.

The external contract requires a selected direct bodyless C-compatible import,
void return, one BYVAL signed 32-bit C-int argument, accepted native evaluation,
supported target family, and exact case-sensitive linker alias. Win64's shared
CDECL/STDCALL ABI is accepted; incompatible Win32 STDCALL is excluded. Wrong
return types, arities, passing modes, widths, signedness and C++ linkage stay
quiet. BASIC source identifiers are not C API identities.

Source-defined replacement aliases are excluded across all supplied model
modules, including when a different BASIC declaration selects the same linker
symbol. Native root nodes and source-statement owners independently check that
the procedure-body inventory is complete before its absence is used as evidence.
Calls through procedure pointers and arbitrary wrappers are outside
this direct-call contract. Definitions linked from translation units absent
from the supplied model are not a whole-program interposition proof.

[`exit`, `_Exit` and `_exit`](https://learn.microsoft.com/en-us/cpp/c-runtime-library/reference/exit-exit-exit?view=msvc-170)
terminate the process without unwinding automatic local objects. Their C-library
cleanup behavior differs, and [`quick_exit`](https://learn.microsoft.com/en-us/cpp/c-runtime-library/reference/quick-exit1?view=msvc-170)
uses its own registered cleanup path. The diagnostic describes skipped local
destructors and does not claim that every form skips all cleanup. `_cexit` and
`_c_exit` return to their caller, so they are explicit quiet controls. `abort`
is not folded into this normal-termination policy.

## Implementation and source sites

`fb_linter_process_termination.bi` stages into the existing control-symbol queue.
Native `End` findings and imported termination findings are validated before
publication together. A missing capability or required fact refuses the rule
without leaving already-staged `End` findings in the output. Native call and
source-body indexes, counted contracts, source revisions, work bounds and
suppression handling are reused.
Roots without any compiler-selected termination alias take a bounded scan and
retain the existing `End` path without building a complete native call index.

The first candidate exposed a limitation in the legacy statement-location
helper after `#Line`. The final C-call path uses checked physical compiler
origins and validates the resulting source ranges before publication. Included,
mapped and macro calls therefore identify actual source locations. The native
`End` diagnostic and its existing location behavior are preserved byte for byte
in the focused parent parity case.

No compiler change is required. This packet reuses the sealed assertion-replay
producer and its explicitly documented compatibility boundary. See
[the assertion replay handoff](UPSTREAM-ASSERTION-REPLAY-HANDOFF.md); integration
still owns compilation and acceptance of the combined current compiler sources.

## Qualified packet

Root: `C:\fblint\build\process-termination-work`.

| Artifact | SHA-256 |
| --- | --- |
| Private consumer `fb_linter.exe` | `F02EE61A3FFAC19D484D5D36FE81F9945518A71957D91F44D7C89B8372A9679F` |
| Reused `assertion-replay-work\compiler\fbc-procedure-inputs.exe` | `5681FD0610303CBED073387C48B686F09E9F312F5ADE9D71F814FEF8A6AE1AAC` |
| Parent `CONSTRUCTOR-ORDER-READY01.json` | `FA2A055E23A714F2A5B3161DA4A1CAA507F4F1673BC35635F6D3EBBF794469CA` |

The successful build records 782 source entries and 840 actual includes, with
zero input drift and no compiler diagnostics. `PROCESS-TERMINATION-READY01.json`
pins the exact final sources, scripts, raw output, receipts and this handoff.

All 36 focused checks pass. The receipts cover:

- `DIRECT01`: four target/transport cases, 42 exact findings; Win64 text/binary,
  Win32 and Linux frontends, with incompatible APIs and module scope quiet.
- `SCOPE01`: seven cases for includes with physical `#Line` reporting, actual
  source interposition, three source encodings, FBLite and Deprecated dialects.
- `CONTROLS01`: unavailable linkage/selected-input/origin/opening capabilities,
  and missing linkage, formal, physical call origin and body facts. Repaired
  independent footer counts prevent stale totals from substituting for closure.
- `WORKFLOW01`: automatic requests, disabled semantics, non-writing `--fix`,
  ignore, suppressions, two-root workers, cache and exact parent `End` parity.
- `RUNTIME01`: actual producer objects linked by the SDK and executed. Normal
  return runs an active local destructor; `exit` and `_exit` skip it and expose
  their selected process statuses. One object and executable are reused.
- `MULTI01`: real two-module export, atomic module-two capability refusal and
  source-defined interposition in another supplied module.
- `LINT01`: installed strict source review of all 19 owned BASIC files: zero
  errors and one inherited 416-character help-line warning. File hashes and
  the advisory are retained for review.

No native Win32/Linux execution or runtime `quick_exit`/`_Exit` execution is
claimed; their target/contract coverage is from actual compiler models and the
documented C contract.

## Integration action

Review `process-termination-consumer-adoption.patch` and
`PROCESS-TERMINATION-ADOPTION01.json`. The exact four-file delta is replayed
against the sealed constructor-order parent in bounded scratch before READY.
It changes the existing control-symbol provider, semantic contract retention,
explanation/include wiring, and adds the focused C-call staging module. Rule
catalog and dispatcher identities remain unchanged.

The dedicated integration task owns composition with newer shared changes,
current-source builds, combined acceptance, installation and upstream inventory
credit. Shared application, shared acceptance, installation and inventory
credit are all zero for this private packet. The full upstream goal remains
active.

<!-- end of UPSTREAM-PROCESS-TERMINATION-HANDOFF.md -->
