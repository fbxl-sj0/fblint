# Project: fb-linter release publication
# File: publish_082.psd1
# Purpose: Pin decoded whitespace checks and a native value-preserving repair.
# Responsibilities: Exact images, bounded source reviews and installed smoke.
# This file intentionally does NOT rebuild FBC or normalize installed sources.
@{
    Ruleset='2026.10.082'
    LinterSHA256='BFF32DA7D5C7618A2F9DD1576AEF7BB8E05B0D7EB6859D7BEA6317242816950E'
    PreviousSHA256='BD102D0138D07B8C17F5697C07398A1CF4F7966595E97E5C4D29EF79965F7932'
    CompilerSHA256='D9F46B2CB3138DC2956F5C4BCCEAC483512BED145C78A830B95E19B614C4125E'
    PreviousReceipt='docs\UPSTREAM-AUDIT-081-INSTALL.json'
    Receipt='docs\UPSTREAM-AUDIT-082-INSTALL.json'
    CompiledInputs=106
    CatalogRules=561
    AggregateSuiteCount=80
    AffectedSuites=@('source_endings','uniform_endings','source_whitespace','todo_comments','todo_links',
        'recurring_rules','string_literal_rules','decoded_suppressions','semantic_status','product_cli',
        'fix_rules','footer_rules','source_unicode_rules','bidi_rules','semantic_schema27','semantic_metadata','legacy_keywords')
    FocusedEvidence=@(
        @{Suite='source_whitespace';Pattern='policy passed: 108 cases; 5 native value executions'},
        @{Suite='uniform_endings';Pattern='policy passed: 166 cases'},
        @{Suite='source_endings';Pattern='policy passed: 125 cases'},
        @{Suite='todo_comments';Pattern='policy passed: 41 cases'},
        @{Suite='todo_links';Pattern='policy passed: 47 cases'}
    )
    NativeControls=5
    LintReport='source-bounded-lint-082.jsonl'
    LintFiles=6
    ReviewedWarnings=22
    LintReview='Eleven main/SDK warnings retain reviewed include cycles, long dispatchers and complexity/length advice, intentional newline Print and a bounded allocated terminator-code Mid write. Eight existing shared-lexer Mid writes deliberately preserve exact token/comment coordinates within proved text bounds. Three paired scalar-loop declarations initialize related cursors together. The new whitespace pass validates the entire declared source before publication and bounds its temporary column array; there are no errors and no broad suppression.'
    BuildLog='linter-build-082.log'
    GccWarnings=11
    GccWarningReview='Eleven reviewed existing initialized locals, outputs and generated loop temporaries remain in CollectPath, PreserveBooleanReplayEncoding, included-suppression and formal-span readers. New whitespace and repair-boundary helpers emit no GCC warning. All column-array and cache ranges are checked; FreeBASIC runtime checks remain enabled and no warning is disabled.'
    Inventory='docs\inventory-candidate-082.csv'
    InventoryCounts=@{mapped=144;partial=381;deferred=447;'not applicable'=2130}
    NewlyCompletedEntries=@('Pylint|C0303','Ruff|W291','Ruff|W293')
    SupportPaths=@('README.md','generate_rule_catalog.ps1','generate_upstream_rule_inventory.ps1','test_all.ps1',
        'test_source_whitespace.ps1','docs\RULES.md','docs\SOURCE-WHITESPACE-CHECKS.md',
        'docs\prepare_inventory_082.ps1','docs\publish_verified_linter.ps1','docs\publish_082.psd1',
        'docs\prove_prior_whitespace_repair_082.ps1','prior-whitespace-repair-proof-082.json')
    Smoke=@(
        @{Name='unicode-utf16le';SourceText="' whitespace$([char]0x2003)`n";Encoding='utf16le';Rule='FBL001';Sites=1;Line=1;Column=13;HonorSuppressions=$true},
        @{Name='blank-utf32be';SourceText="$([char]0xA0)`n";Encoding='utf32be';Rule='FBL001';Sites=1;Line=1;Column=1;HonorSuppressions=$true},
        @{Name='literal-content-utf16be';SourceText="Print `"x $([char]0xA0)`"`n";Encoding='utf16be';Rule='FBL001';Sites=0;HonorSuppressions=$true},
        @{Name='suppressed-utf32le';SourceText="' FB-LINTER: DISABLE-NEXT-LINE FBL001`n' whitespace$([char]0x2003)`n";Encoding='utf32le';Rule='FBL001';Sites=0;HonorSuppressions=$true},
        @{Name='empty-utf32le';SourceText='';Encoding='utf32le';Rule='FBL001';Sites=0;HonorSuppressions=$true}
    )
    NextImplementation='Decoded module-size C0302, then per-line length C0301/E501 and indentation policies'
}
# end of publish_082.psd1
