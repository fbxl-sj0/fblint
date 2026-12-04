# Project: fb-linter release publication
# File: publish_083.psd1
# Purpose: Pin physical native module budgets and their installed evidence.
# Responsibilities: Exact images, bounded source review and installed smoke.
# This file intentionally does NOT rebuild FBC or claim an entire audit pass.
@{
    Ruleset='2026.10.083'
    LinterSHA256='185BE2C3470DEBFCE05A2FDBFFA728ACAC735FD56679C8500BABB2031FD83FC5'
    PreviousSHA256='BFF32DA7D5C7618A2F9DD1576AEF7BB8E05B0D7EB6859D7BEA6317242816950E'
    CompilerSHA256='D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E'
    PreviousReceipt='docs\UPSTREAM-AUDIT-082-INSTALL.json'
    Receipt='docs\UPSTREAM-AUDIT-083-INSTALL.json'
    CompiledInputs=107
    CatalogRules=561
    AggregateSuiteCount=81
    AffectedSuites=@('source_budgets','source_endings','uniform_endings','source_whitespace',
        'recurring_rules','string_literal_rules','decoded_suppressions','semantic_status','product_cli',
        'fix_rules','footer_rules','source_unicode_rules','bidi_rules','semantic_schema27','semantic_metadata','declaration_budgets')
    FocusedEvidence=@(
        @{Suite='source_budgets';Pattern='policy passed: 123 cases; 6 native encoding frontends'},
        @{Suite='source_whitespace';Pattern='policy passed: 108 cases; 5 native value executions'},
        @{Suite='uniform_endings';Pattern='policy passed: 166 cases'},
        @{Suite='source_endings';Pattern='policy passed: 125 cases'}
    )
    NativeControls=6
    LintReport='source-bounded-lint-083.jsonl'
    LintFiles=4
    ReviewedWarnings=19
    LintReview='Eleven existing main/SDK warnings cover binding include cycles, dispatcher complexity and length, intentional newline Print and the bounded allocated terminator-code Mid write. Eight existing comprehensive warnings retain branch/empty-case/array review and two assigned-but-unread locals outside this change. The new source-budget module has no finding. Source ranges and count bounds are explicit, the old byte-only aggregate is removed, and no broad suppression is added.'
    BuildLog='linter-build-083.log'
    GccWarnings=11
    GccWarningReview='Eleven reviewed existing initialized locals, outputs and generated loop temporaries remain in CollectPath, PreserveBooleanReplayEncoding, included-suppression and formal-span readers. The physical budget helper emits no GCC warning. Retained cache ranges and physical line counts are bounded; FreeBASIC runtime checks remain enabled and no warning is disabled.'
    Inventory='docs\inventory-candidate-083.csv'
    InventoryCounts=@{mapped=145;partial=380;deferred=447;'not applicable'=2130}
    NewlyCompletedEntries=@('Pylint|C0302')
    SupportPaths=@('README.md','generate_rule_catalog.ps1','generate_upstream_rule_inventory.ps1','test_all.ps1',
        'test_source_budgets.ps1','docs\RULES.md','docs\SOURCE-BUDGET-CHECKS.md',
        'docs\prepare_inventory_083.ps1','docs\publish_verified_linter.ps1','docs\publish_083.psd1')
    Smoke=@(
        @{Name='over-limit-utf16le';SourceText="' first`r`n' second`r`n";Encoding='utf16le';Rule='FBL-DESIGN-003';Arguments=@('--max-module-lines','1');Sites=1;Line=1;Column=1;HonorSuppressions=$true},
        @{Name='at-limit-utf32be';SourceText="' one`n";Encoding='utf32be';Rule='FBL-DESIGN-003';Arguments=@('--max-module-lines','1');Sites=0;HonorSuppressions=$true},
        @{Name='mixed-utf16be';SourceText="' one`r`n' two`n' three`r";Encoding='utf16be';Rule='FBL-DESIGN-003';Arguments=@('--max-module-lines','2');Sites=1;Line=1;Column=1;HonorSuppressions=$true},
        @{Name='suppressed-utf32le';SourceText="' NOLINT(FBL-DESIGN-003)`n' second`n";Encoding='utf32le';Rule='FBL-DESIGN-003';Arguments=@('--max-module-lines','1');Sites=0;HonorSuppressions=$true},
        @{Name='empty-utf32le';SourceText='';Encoding='utf32le';Rule='FBL-DESIGN-003';Arguments=@('--max-module-lines','1');Sites=0;HonorSuppressions=$true}
    )
    NextImplementation='Per-line length C0301/E501, then indentation policies and remaining semantic callability gaps'
}
# end of publish_083.psd1
