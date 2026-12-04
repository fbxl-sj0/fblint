# clang-analyzer-security.SetgidSetuidOrder handoff

Date: 2026-10-15

Owner boundary: the hard-rule worker owns the frozen private implementation
and focused evidence below. The dedicated integration task owns every shared
source include, enablement predicate, call site, catalog, version, inventory,
build, install, qualification and promotion surface.

## Proposed FreeBASIC rule

- Rule: `FBL-SEC-029`
- Category: `sec`
- Severity: warning
- Activation: explicit selection only
- Upstream rule: `clang-analyzer-security.SetgidSetuidOrder`
- Upstream source:
  <https://github.com/llvm/llvm-project/blob/main/clang/lib/StaticAnalyzer/Checkers/SetgidSetuidOrderChecker.cpp>
- Upstream documentation:
  <https://releases.llvm.org/23.1.0/tools/clang/tools/extra/docs/clang-tidy/checks/clang-analyzer/security.SetgidSetuidOrder.html>

Proposed message:

> setgid(getgid()) follows setuid(getuid()) on an accepted path; the earlier
> user-ID drop may make the group-ID drop fail. Change the group ID before
> changing the user ID and check both results.

## Implemented semantic boundary

The private consumer reproduces the upstream state machine using compiler
identities and accepted procedure paths:

- Only selected, bodyless C functions with exact external aliases and arities
  participate. Similar source names and C++ linkage do not participate.
- Only the original direct forms `setuid(getuid())` and
  `setgid(getgid())` create the remembered states. Grouping parentheses are
  accepted. Storing either getter result first is deliberately outside the
  rule, matching upstream documentation.
- Nonmatching `setuid` or `setgid` calls and exact `seteuid`, `setegid`,
  `setreuid`, `setregid`, `setresuid` and `setresgid` calls reset the state.
- A `setgid(getgid())`, then `setuid(getuid())`, then
  `setgid(getgid())` sequence stays quiet, matching the upstream transition
  that clears `Setgid` when the following exact `setuid` is observed.
- The analysis propagates separate states over compiler control-flow joins and
  cycles. A conditional path containing `setuid` can therefore reach a later
  `setgid` without requiring the call to dominate the join.
- A direct assignment of the `setuid` result to a stable local scalar is
  remembered. Source-level integer comparisons and bare truth tests clear the
  state only on the branch that excludes zero. Reassignment or address
  exposure invalidates the tracked value without erasing the underlying
  `setuid` state.
- Unknown procedure flow, ambiguous call observations, multiple relevant
  calls in one lowered root and unsupported result predicates never create a
  warning by source-order guess.
- Work, expression depth and path-state cardinality are bounded. Publication
  is planned atomically before any finding is emitted.

The accepted B73 model already exports the required selected calls, original
arguments, source assignments, IF inputs, physical bindings and native
control-flow graph. No compiler change is required for this rule.

## Frozen private inputs

| File | SHA-256 |
| --- | --- |
| `build/setgid-setuid-order-work/fb_linter_setgid_setuid_order.bi` | `FB8EA14D1706A5A7F36553774C5205239AC753E4545DA30DBCA99D68AD9D6FDD` |
| `build/setgid-setuid-order-work/compile_setgid_setuid_order.bas` | `123E36A8F5D78CAB443811761C117FD01FF7F4052903AD794CCE1DD1FDFC75B2` |
| `build/setgid-setuid-order-work/setgid_setuid_order_probe.bas` | `88EE5D1C6CF6959A136FDDF2FF37E12816B36A39A3455AD3FA6453BA6B76A6D8` |
| `build/setgid-setuid-order-work/setgid_setuid_order_probe.tsv` | `704E308785BA31192DB9B07C959160D4687915C7544B3941DA280E35D95A4DE4` |
| `build/setgid-setuid-order-work/qualify_setgid_setuid_order.py` | `4F69D97C0A9169173E23E74B4A4299272793CFF30B516E9F250927868B73A3C3` |
| `build/setgid-setuid-order-work/qualify_setgid_setuid_order_malformed.py` | `4A3D0F01672E409892E7322BFE3F1320A57A5370734E77CD856D06ACDD12D189` |
| `build/setgid-setuid-order-work/qualify_setgid_setuid_order_live.py` | `43A67E2E25AC92B6BE77B1EE7E74065CFB1FDDBFACC18455F598070076D3DD11` |
| `build/setgid-setuid-order-work/SETGID-SETUID-ORDER-PREDICATE01.json` | `D84FD3BBEEB8A5AC86AC5ED1C6EC4EBFAAD9E6D19DABBC4A3805273A64BC9299` |
| `build/setgid-setuid-order-work/SETGID-SETUID-ORDER-MALFORMED01.json` | `2316D085EBE1E0DC4FC6D40D6EAB268A85369E26A0A7470CE634149FC13DA3C5` |
| `C:/Nextcloud/games/FreeBASIC_packages/fbc/bin/fbc-semantic.exe` | `B73CDB58991A9F42F3A8AC3DB0A7A4E9E74A42913DCBFADA5AB9CE8F89C6D2E8` |

Do not edit these private files during adoption. Copy the consumer into the
shared source tree, then make integration changes in the dedicated integration
task.

## Focused evidence

- Narrow consumer compile: exit 0 with compiler B73.
- Real semantic fixture compile: exit 0, complete schema-27 model.
- Independent predicate: passed with exact warning sites `(30,5)`, `(36,9)`,
  `(44,5)`, `(73,9)`, `(82,9)`, `(90,9)` and `(189,5)`.
- Fifteen negative sites stayed quiet. They cover a proved nonzero failure
  branch, explicit `-1`, bare truth, correct order, the three-call
  suppression, two nonmatching setters, six reset APIs and a stored UID.
- The overwritten-result case still warns because its later condition no
  longer proves that the original `setuid` return was nonzero.
- Malformed qualification passed eight controls. Six damaged capability,
  argument, location, flow and condition models reject. C++ linkage remains
  valid but quiet. An unaccepted procedure phase remains valid and contributes
  no finding.
- Installed `.242` source lint passed on the consumer, compile harness and
  fixture with zero errors, warnings and information findings.
- The live integrated controller compiled as Python source. It has not run
  because no combined candidate containing this rule exists yet.
- Generated object files and Python bytecode were deleted after qualification.

## Integration sequence

1. Verify every frozen hash above before copying the consumer.
2. Copy the consumer to `src/fb_linter_setgid_setuid_order.bi` without changing
   its policy boundary.
3. Add the include, explicit-only enablement predicate and one orchestration
   call in the integration-owned surfaces. Keep the native-call, expression,
   IF-input and flow-graph providers ahead of this include.
4. Register `FBL-SEC-029` as an explicit warning in the security family and
   add the explanation and rule documentation.
5. Build the combined candidate without modifying compiler B73.
6. Run the pending controller with the combined candidate, compiler B73 and
   `C:/Nextcloud/games/FreeBASIC_packages/fbc/inc`. It must prove jobs 1 and 4
   parity, the seven exact sites, default-profile silence, no-semantic silence
   and explanation registration.
7. Run only the integration task's planned combined acceptance gates. Do not
   repeat unrelated broad suites for this private handoff.
8. Update the upstream inventory row only after combined and installed
   qualification succeeds. Until then the authoritative open count remains
   590.

No shared source, compiler, catalog, version, inventory, candidate or installed
image was changed by this handoff.

<!-- end of UPSTREAM-SETGID-SETUID-ORDER-HANDOFF.md -->
