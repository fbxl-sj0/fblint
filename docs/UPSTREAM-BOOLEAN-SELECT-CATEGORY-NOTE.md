<!-- Project: fb-linter upstream audit
File: UPSTREAM-BOOLEAN-SELECT-CATEGORY-NOTE.md
Purpose: Preserve a category-selector correction for the pending Boolean handoff.
Responsibilities: Exact owner adoption delta without mutating frozen inputs.
This file intentionally does NOT rebuild images or count inventory closure.
-->

# Boolean category adoption correction, 2026-10-15

The frozen FBL-BOOL-038 worker packet used category boolean in its private
consumer and staged retention hooks. Exact ID/prefix selection was qualified,
but established FBL-BOOL rules use category bool. Before accepting the pending
target, the integration owner should use bool in both canonical
RuleIsEnabled calls and ConstantReportAt, including contract/constant
retention gates. Preserve the published original worker files/images/pins;
make this correction in the canonical adoption, not by overwriting frozen
qualification inputs.

In addition to the two existing frozen controllers, require actual --select
bool and --select FBL-BOOL-038 --ignore bool controls on a minimal native
Boolean two-clause fixture. The first must report the target and the second
must suppress it. Neither prior exact-ID acceptance nor clean source lint
proves category selection. This is an additional installed-acceptance
requirement, not an inventory closure. Current590 open remains authoritative.

<!-- end of UPSTREAM-BOOLEAN-SELECT-CATEGORY-NOTE.md -->
