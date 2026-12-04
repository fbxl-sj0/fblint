# Project: fb-linter release publication
# File: publish_084.psd1
# Purpose: Pin independent physical indentation policies and scope-preserving proof.
# Responsibilities: Exact products, qualified regressions and installed smoke.
# This file intentionally does NOT rebuild FBC or expand default policy scope.
@{
    Ruleset='2026.10.084'
    LinterSHA256='082EA3FBC80F201505DD55F1CB057F898A31711059D8D6567C21FCDE13E01556'
    PreviousSHA256='185BE2C3470DEBFCE05A2FDBFFA728ACAC735FD56679C8500BABB2031FD83FC5'
    CompilerSHA256='D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E'
    PreviousReceipt='docs\UPSTREAM-AUDIT-083-INSTALL.json'
    Receipt='docs\UPSTREAM-AUDIT-084-INSTALL.json'
    CompiledInputs=108
    CatalogRules=563
    AggregateSuiteCount=82
    AffectedSuites=@('source_indentation','source_budgets','source_endings','uniform_endings','source_whitespace',
        'recurring_rules','string_literal_rules','decoded_suppressions','semantic_status','product_cli',
        'fix_rules','footer_rules','source_unicode_rules','bidi_rules','semantic_schema27','semantic_metadata','parameter_modes')
    FocusedEvidence=@(
        @{Suite='source_indentation';Pattern='policy passed: 114 cases; 6 native encoding frontends'},
        @{Suite='source_budgets';Pattern='policy passed: 123 cases; 6 native encoding frontends'},
        @{Suite='source_whitespace';Pattern='policy passed: 108 cases; 5 native value executions'},
        @{Suite='uniform_endings';Pattern='policy passed: 166 cases'},
        @{Suite='source_endings';Pattern='policy passed: 125 cases'}
    )
    NativeControls=6
    LintReport='source-bounded-lint-084.jsonl'
    LintFiles=3
    ReviewedWarnings=13
    LintReview='Eleven existing main/SDK warnings cover binding include cycles, dispatcher complexity and length, intentional newline Print and the bounded allocated terminator-code Mid write. The new prefix reader pairs its initialized byte cursor and active-prefix state with related local outputs. Its deliberate empty form-feed case is neutral by the documented upstream prefix definition. Both advice warnings were reviewed; neither is suppressed or changed into a meaningless statement. There are no errors, and prefix arrays and source ranges are bounded.'
    BuildLog='linter-build-084.log'
    GccWarnings=11
    GccWarningReview='Eleven reviewed existing initialized locals, outputs and generated loop temporaries remain in CollectPath, PreserveBooleanReplayEncoding, included-suppression and formal-span readers. The new prefix helpers emit no GCC warning. Source views, UTF-8 decoding and candidate arrays are bounded; FreeBASIC runtime checks remain enabled and no warning is disabled.'
    Inventory='docs\inventory-candidate-084.csv'
    InventoryCounts=@{mapped=147;partial=378;deferred=447;'not applicable'=2130}
    NewlyCompletedEntries=@('Ruff|E101','Ruff|W191')
    SupportPaths=@('README.md','generate_rule_catalog.ps1','generate_upstream_rule_inventory.ps1','test_all.ps1',
        'test_source_indentation.ps1','docs\RULES.md','docs\SOURCE-INDENTATION-CHECKS.md',
        'docs\prepare_inventory_084.ps1','docs\publish_verified_linter.ps1','docs\publish_084.psd1',
        'docs\prove_prior_indent_scope_084.ps1','prior-indent-scope-proof-084.json')
    Smoke=@(
        @{Name='mixed-utf16le';SourceText=" `tPrint 1`r`n";Encoding='utf16le';Rule='FBL-FMT-009';Sites=1;Line=1;Column=1;HonorSuppressions=$true},
        @{Name='first-tab-utf32be';SourceText="  `tPrint 1`n";Encoding='utf32be';Rule='FBL-FMT-010';Sites=1;Line=1;Column=3;HonorSuppressions=$true},
        @{Name='interior-only-utf16be';SourceText="Print `"literal`tdata`"`n";Encoding='utf16be';Rule='FBL-FMT-010';Sites=0;HonorSuppressions=$true},
        @{Name='suppressed-utf32le';SourceText="' FB-LINTER: DISABLE-NEXT-LINE FBL-FMT-009`n `tPrint 1`n";Encoding='utf32le';Rule='FBL-FMT-009';Sites=0;HonorSuppressions=$true},
        @{Name='continuation-utf16be';SourceText="Print _`n `t1`n";Encoding='utf16be';Rule='FBL-FMT-009';Sites=1;Line=2;Column=1;HonorSuppressions=$true}
    )
    NextImplementation='Independent per-line character/display budgets C0301/E501/W505, then remaining semantic callability gaps'
}
# end of publish_084.psd1
