# Project: fb-linter release publication
# File: publish_081.psd1
# Purpose: Pin the verified independent physical-ending preference batch.
# Responsibilities: Exact images, bounded reviews and installed smoke.
# This file intentionally does NOT rebuild FBC or normalize installed sources.
@{
    Ruleset='2026.10.081'
    LinterSHA256='BD102D0138D07B8C17F5697C07398A1CF4F7966595E97E5C4D29EF79965F7932'
    PreviousSHA256='176F141E9DF3CA7D91A884193B75156585000F0DBE2E991201B19882D5A44DB9'
    CompilerSHA256='D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E'
    PreviousReceipt='docs\UPSTREAM-AUDIT-080-INSTALL.json'
    Receipt='docs\UPSTREAM-AUDIT-081-INSTALL.json'
    CompiledInputs=105
    CatalogRules=561
    AggregateSuiteCount=79
    AffectedSuites=@('source_endings','uniform_endings','todo_comments','todo_links','recurring_rules','string_literal_rules',
        'decoded_suppressions','semantic_status','product_cli','fix_rules','footer_rules','source_unicode_rules',
        'bidi_rules','semantic_schema27','semantic_metadata')
    FocusedEvidence=@(
        @{Suite='uniform_endings';Pattern='policy passed: 166 cases'},
        @{Suite='source_endings';Pattern='policy passed: 125 cases'},
        @{Suite='todo_links';Pattern='policy passed: 47 cases'},
        @{Suite='todo_comments';Pattern='policy passed: 41 cases'}
    )
    NativeControls=6
    LintReport='source-bounded-lint-081.jsonl'
    LintFiles=3
    ReviewedWarnings=13
    LintReview='Eleven main/SDK findings retain the reviewed include cycles, existing long dispatchers and length/complexity advice, newline-only Print intent, plus bounded cache-slot Mid assignment. Both byte and decoded cache writes have allocated lengths and proved line indexes; they deliberately replace one terminator-code byte, not arbitrary source text. Two paired scalar-loop declarations initialize cursors together. No diagnostic is disabled and no new module error remains.'
    BuildLog='linter-build-081.log'
    GccWarnings=11
    GccWarningReview='Eleven reviewed existing initialized locals, outputs and generated loop temporaries remain in CollectPath, PreserveBooleanReplayEncoding, included-suppression and formal-span readers. New preferred-ending helpers emit no GCC warning. Cache style bytes and count ranges are checked; FreeBASIC runtime checks remain enabled. No warning is disabled.'
    Inventory='docs\inventory-candidate-081.csv'
    InventoryCounts=@{mapped=141;partial=384;deferred=447;'not applicable'=2130}
    NewlyCompletedEntries=@('Pylint|C0328')
    SupportPaths=@('README.md','generate_rule_catalog.ps1','generate_upstream_rule_inventory.ps1','test_all.ps1',
        'test_uniform_endings.ps1','docs\RULES.md','docs\SOURCE-ENDING-CHECKS.md',
        'docs\prepare_inventory_081.ps1','docs\publish_verified_linter.ps1','docs\publish_081.psd1')
    Smoke=@(
        @{Name='uniform-mismatch-utf16le';SourceText="Dim ending_value As Integer`r`n";Encoding='utf16le';Rule='FBL-FMT-008';Arguments=@('--expected-line-ending','lf');Sites=1;Line=1;Column=1;HonorSuppressions=$true},
        @{Name='uniform-match-utf32be';SourceText="Dim ending_value As Integer`n";Encoding='utf32be';Rule='FBL-FMT-008';Arguments=@('--expected-line-ending','lf');Sites=0;HonorSuppressions=$true},
        @{Name='mixed-utf16be';SourceText="Dim ending_value As Integer`nDim ending_other As Integer`r`n";Encoding='utf16be';Rule='FBL-FMT-008';Arguments=@('--expected-line-ending','lf');Sites=1;Line=2;Column=1;HonorSuppressions=$true},
        @{Name='suppressed-one-utf32le';SourceText="Dim ending_value As Integer ' NOLINT(FBL-FMT-008)`r`nDim ending_other As Integer`r`n";Encoding='utf32le';Rule='FBL-FMT-008';Arguments=@('--expected-line-ending','lf');Sites=1;Line=2;Column=1;HonorSuppressions=$true},
        @{Name='empty-utf32le';SourceText='';Encoding='utf32le';Rule='FBL-FMT-008';Arguments=@('--expected-line-ending','lf');Sites=0;HonorSuppressions=$true}
    )
    NextImplementation='Decoded trailing-whitespace coverage and exact upstream whitespace contracts'
}
# end of publish_081.psd1
