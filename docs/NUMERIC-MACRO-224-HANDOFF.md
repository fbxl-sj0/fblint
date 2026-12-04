# NUM-041 compiler fact handoff, .224

Project: fb-linter / fbc common semantic contract
File: NUMERIC-MACRO-224-HANDOFF.md
Purpose: Record the qualified macro numeric facts and the next reserved worker action.
Responsibilities: Installed pair identity, receipt references and compatibility limits.
This file intentionally does not reserve another rule or close the rounding target.

Current tool update: `.226` is installed with the same semantic compiler and
numeric-payload contract. Use `CALL-ARGUMENT-226-HANDOFF.md` for current linter
and integration-candidate hashes. The `.224` linter identities below describe
that historical compiler-contract release; the fixed rollback now retains `.225`.
The payload contract and reserved NUM-041 next action below still apply.

The integration owner's common-contract phase is closed. The installed `.224`
pair passes six smoke checks through automatic adjacent compiler discovery.
The compiler pointer is unchanged. The ordinary compiler and preserved `.199`
producer are unchanged. Final read-only verification matched 731 installation,
rollback, source and evidence hashes. No shared-input freeze remains active.

| Tool | Path | SHA-256 |
| --- | --- | --- |
| Installed linter | `C:\fblint\fb_linter.exe` | `9928E170F04818C253D5FD628055AA8670D625901FCC52535B363CE9AFA6ECB8` |
| Installed semantic compiler | `C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe` | `E8930592CBA7C9A3B1DA295175A81FBC0D7E32C16C75418130A5DE2CDF15D209` |

The fixed integration candidate `C:\fblint\fb_linter_integration_release_candidate.exe`
and private producer `fbc\bin\fbc-audit-numeric-macro.exe` contain these same
qualified images. Fixed `linter.rollback.exe` and `fbc-semantic.rollback.exe`
retain the previous `.223` pair; installation receipt records their hashes.

The additive schema-27 capability is `macro-numeric-payloads`. When available,
each original floating literal requires `K expression <id>
original-float-provenance`, with an escaped three-field value:

| Kind | Macro attempt identity | Replacement-unit offset | Meaning |
| --- | --- | --- | --- |
| `source` | 0 | 0 | Written physical source payload. |
| `transported` | Nonzero | Valid offset | Captured definition or argument payload retained through expansion. |
| `generated` | Nonzero | Valid offset | Newly re-lexed replacement text without a captured source payload. |

Both readers validate the macro identity, module ownership, expression MR start,
existing `macro-input-unit` receipt and result-unit bound. Conflicting, missing
or unavailable-capability receipts refuse. Older producers without the capability
retain the six-field original-float contract. The new field does not replace
`original-float-text-complete` or the existing length and digit-count checks.

Original observations retain the 1024-character bound and honest incomplete
status. Definition and argument payloads survive nested expansion, trimming,
repeated parameters and module resets. Physically adjacent split leading-dot
tokens share the written payload. Token pastes keep generated provenance.
Lookahead counts toward logical replacement offsets. Canonical numeric parsing,
clipping, suffix/type decisions, warnings and emitted code remain unchanged.
Consumers must still compare written spelling with the native typed constant.

The assigned easy worker's next action is to update `UnusedRoundingLiteralText`
in its reserved `src/fb_linter_unused_rounding.bi` so verified source/transported
provenance can discharge the old generated-prefix uncertainty guard, including
cases where original and canonical text have the same length. Retain refusal
for ambiguous generated prefixes and incomplete payloads. Keep native value,
result-type, ownership, freshness and atomic publication checks. Refresh the
reserved complete-rounding controller and fixtures against this installed pair;
hand back exact current pins and focused acceptance before another shared build.
The integration owner has not edited the reserved rule/controller/fixture files.

Evidence is pinned by `NUMERIC-MACRO-224-QUALIFICATION.json`:

- Seven focused compiler methods, including six encodings, nested/leading-dot
  transport, growing storage, module reset, bounded incomplete payloads and
  disabled/full/compact code and warning parity.
- Fourteen native contract cases and ten malformed provenance controls refused
  by both the independent and native readers.
- Selected grouping (29), Putenv (18), omitted-exponent (6) and partial rounding
  (19 Windows and 19 Linux compiler-fact replay) sites retained in exact order.
- Thirty legacy boundary cases with nine independent native frontends.
- One all-default gate: 23.100337 seconds and 247 unchanged ordered findings.
- Six installed smoke checks: version, callbacks, branch, Putenv, omitted
  exponents and the macro payload reproducer; zero operational errors.

Native Linux execution is not claimed. No unrelated broad tests were repeated.
This release supplies the requested compiler prerequisite, closes no audit row
and leaves `unused_rounding` partial. The overall migration remains unfinished:
626 upstream entries remain open. Shared inputs must remain stable throughout
the next qualification boundary.

<!-- end of NUMERIC-MACRO-224-HANDOFF.md -->
