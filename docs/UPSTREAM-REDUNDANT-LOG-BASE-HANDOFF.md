# Ruff FURB163 / existing FBL-NUM-058 context repair

Private implementation and focused qualification are complete. Combined
composition, acceptance and installation belong to the dedicated integration
task. This packet adds no lint ID and claims zero official inventory credit.

- Root: `C:\fblint\build\redundant-log-base-work`.
- READY: `LOG-BASE-READY01.json`, SHA256
  `5A51FD88821F9EB23E23E7F2EE758BA823BE9B1850001B65EA96E34BA50B9333`.
- Consumer: `fb_linter.exe`, SHA256
  `DADF674BCD4930351A0B48026DDF29DBE54989109AC6F2B069BE6735968355B7`.
- Unchanged producer, reused by reference:
  `C:\fblint\build\implicit-index-conversion-work\compiler\fbc-index-conversion.exe`,
  SHA256 `7B9DBDF2D82D55A12D01762E1E9AC0371ACD4F497637A559F78C34473B8B46D8`.
- Parent: implicit-index READY
  `096A5262995E7FE8F06C7A70F05A06FB78EB9F21BEAC8C0E4E11B124EBA36E22`.

The actual parent already implements the FURB163 counterpart through NUM-058,
including CRT log/logf, bases 2/10 and canonical e. Initial inspection of an
older module falsely suggested those patterns were missing. The source manifest
and actual include graph resolved that: this is a focused operational repair
and a mapping receipt for existing semantic logic, not newly added patterns.

`crt/math.bi` includes parsed `#if` operations from `crt/long.bi` that have no
executable statement. The floating policy previously required statement context
before querying executable value use, producing an operational error on a valid
accepted model. The repair asks the accepted value-use graph first for ownerless
expressions and skips those with no executable use. Existing ownership/context
checks still apply to executable expressions. Two damaged-ownership models are
rejected atomically by the common reader before policy dispatch.

Adoption is one small patch, `log-base-adoption.patch`, changing only
`src/fb_linter_floating_accuracy.bi`. Its preimage is the parent manifest's
`integer-abs-work\src\fb_linter_floating_accuracy.bi`. An unchanged private main
file makes the thin overlay reachable; it needs no shared source change.
`LOG-BASE-ADOPTION01.json` records successful check/apply replay and five unchanged
registry outputs. Both private inputs were verified in the actual 743-include
build trace. No compiler or reader-format change is required.

Evidence is in the READY receipts and `COVERAGE.md`: five target/transport cases,
85 exact sites, eleven quiet controls per case, ten CLI/damage controls, two
neighbor analyses with ten findings, six strict text/style files and a paired
baseline that recovers twelve findings from a prior operational failure.
Win64/Win32 text and binary plus Linux text are covered. Neighbor coverage is
focused on integer/floating absolute value, exp2, expm1 and log1p.

No numerical rewrite, runtime identity, full-tree acceptance or target math
library availability is claimed. The existing diagnostic keeps its precision,
rounding, exception and evaluation qualifications. The pinned Ruff source,
fixture and license are included; no Ruff differential execution is claimed.
The packet retains 30,112,501 bytes before its READY manifest, with generated C
removed after export. All 1,048 unique receipt/artifact pins verify. No sibling
packet, installed tool or shared build input was modified.

Reservation is released with this handoff. Preserve all peer reservations and
sealed packets. The medium-worker global goal remains active.

<!-- end of UPSTREAM-REDUNDANT-LOG-BASE-HANDOFF.md -->
